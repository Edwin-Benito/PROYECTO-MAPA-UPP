import CoreLocation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let ubicacion = UbicacionActual()

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "potro_mapa/ubicacion",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    FlutterEventChannel(
      name: "potro_mapa/ubicacion/eventos",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setStreamHandler(ubicacion)
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "autorizada" {
        result(self?.ubicacion.autorizada ?? false)
      } else if call.method == "cancelar" {
        self?.ubicacion.cancelar()
        result(nil)
      } else if call.method != "obtenerActual" {
        result(FlutterMethodNotImplemented)
      } else if let self = self {
        self.ubicacion.solicitar(result)
      } else {
        result(FlutterError(code: "sin_posicion", message: nil, details: nil))
      }
    }
  }
}

private final class UbicacionActual: NSObject, CLLocationManagerDelegate, FlutterStreamHandler {
  private lazy var manager: CLLocationManager = {
    let manager = CLLocationManager()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    manager.activityType = .fitness
    return manager
  }()
  private var pending: FlutterResult?
  private var eventos: FlutterEventSink?
  private var ultimaEmision: CLLocation?
  private var timeout: DispatchWorkItem?

  var autorizada: Bool {
    let estado = manager.authorizationStatus
    return (estado == .authorizedAlways || estado == .authorizedWhenInUse) &&
      manager.accuracyAuthorization == .fullAccuracy
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    guard pending == nil else {
      events(FlutterError(code: "ocupado", message: nil, details: nil))
      return nil
    }
    guard manager.authorizationStatus == .authorizedAlways ||
      manager.authorizationStatus == .authorizedWhenInUse else {
      events(FlutterError(code: "denegado", message: nil, details: nil))
      return nil
    }
    guard manager.accuracyAuthorization == .fullAccuracy else {
      events(FlutterError(code: "imprecisa", message: nil, details: nil))
      return nil
    }
    eventos = events
    // El latido de posición estacionaria mantiene la fecha del fix visible.
    manager.pausesLocationUpdatesAutomatically = false
    manager.startUpdatingLocation()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    detenerEventos()
    return nil
  }

  private func detenerEventos(error: String? = nil) {
    guard let eventos = eventos else { return }
    self.eventos = nil
    ultimaEmision = nil
    manager.stopUpdatingLocation()
    if let error = error {
      eventos(FlutterError(code: error, message: nil, details: nil))
      eventos(FlutterEndOfEventStream)
    }
  }

  func solicitar(_ result: @escaping FlutterResult) {
    guard pending == nil else {
      result(FlutterError(code: "ocupado", message: nil, details: nil))
      return
    }
    detenerEventos()
    pending = result
    // CLLocationManager.locationServicesEnabled() puede bloquear el hilo principal.
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      let enabled = CLLocationManager.locationServicesEnabled()
      DispatchQueue.main.async {
        guard let self = self else { return }
        if enabled {
          self.autorizar()
        } else {
          self.terminar(FlutterError(code: "desactivado", message: nil, details: nil))
        }
      }
    }
  }

  private func autorizar() {
    guard pending != nil else { return }
    switch manager.authorizationStatus {
    case .notDetermined:
      manager.requestWhenInUseAuthorization()
    case .authorizedAlways, .authorizedWhenInUse:
      capturar()
    default:
      terminar(FlutterError(code: "denegado_permanente", message: nil, details: nil))
    }
  }

  private func capturar() {
    guard pending != nil, timeout == nil else { return }
    guard manager.accuracyAuthorization == .fullAccuracy else {
      terminar(FlutterError(code: "imprecisa", message: nil, details: nil))
      return
    }
    let limit = DispatchWorkItem { [weak self] in
      self?.terminar(FlutterError(code: "timeout", message: nil, details: nil))
    }
    timeout = limit
    DispatchQueue.main.asyncAfter(deadline: .now() + 18, execute: limit)
    manager.requestLocation()
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    if eventos != nil {
      switch manager.authorizationStatus {
      case .authorizedAlways, .authorizedWhenInUse:
        if manager.accuracyAuthorization != .fullAccuracy { detenerEventos(error: "imprecisa") }
      default:
        detenerEventos(error: "denegado")
      }
    }
    guard pending != nil, manager.authorizationStatus != .notDetermined else { return }
    autorizar()
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let actual = locations.last else {
      terminar(FlutterError(code: "sin_posicion", message: nil, details: nil))
      return
    }
    let datos: [String: Any] = [
      "lat": actual.coordinate.latitude,
      "lng": actual.coordinate.longitude,
      "precision": actual.horizontalAccuracy,
      "fecha": Int64(actual.timestamp.timeIntervalSince1970 * 1000),
    ]
    if let eventos = eventos {
      guard actual.horizontalAccuracy > 0, actual.horizontalAccuracy <= 60,
        (-30.0...5.0).contains(actual.timestamp.timeIntervalSinceNow) else { return }
      if let anterior = ultimaEmision {
        let segundos = actual.timestamp.timeIntervalSince(anterior.timestamp)
        guard segundos >= 10 || (segundos >= 4 && actual.distance(from: anterior) >= 8) else { return }
      }
      ultimaEmision = actual
      eventos(datos)
    } else {
      terminar(datos)
    }
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    let denegado = (error as? CLError)?.code == .denied
    if eventos != nil {
      if denegado { detenerEventos(error: "denegado") }
    } else {
      terminar(FlutterError(code: denegado ? "denegado" : "sin_posicion", message: nil, details: nil))
    }
  }

  func cancelar() {
    guard pending != nil else { return }
    terminar(FlutterError(code: "cancelada", message: nil, details: nil))
  }

  private func terminar(_ valor: Any) {
    timeout?.cancel()
    timeout = nil
    manager.stopUpdatingLocation()
    let result = pending
    pending = nil
    result?(valor)
  }
}
