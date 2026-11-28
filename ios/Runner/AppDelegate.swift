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
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method != "obtenerActual" {
        result(FlutterMethodNotImplemented)
      } else if let self = self {
        self.ubicacion.solicitar(result)
      } else {
        result(FlutterError(code: "sin_posicion", message: nil, details: nil))
      }
    }
  }
}

private final class UbicacionActual: NSObject, CLLocationManagerDelegate {
  private lazy var manager: CLLocationManager = {
    let manager = CLLocationManager()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    return manager
  }()
  private var pending: FlutterResult?
  private var timeout: DispatchWorkItem?

  func solicitar(_ result: @escaping FlutterResult) {
    guard pending == nil else {
      result(FlutterError(code: "ocupado", message: nil, details: nil))
      return
    }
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
    switch manager.authorizationStatus {
    case .notDetermined:
      manager.requestWhenInUseAuthorization()
    case .authorizedAlways, .authorizedWhenInUse:
      capturar()
    default:
      terminar(FlutterError(code: "denegado", message: nil, details: nil))
    }
  }

  private func capturar() {
    guard pending != nil, timeout == nil else { return }
    guard manager.accuracyAuthorization == .fullAccuracy else {
      terminar(FlutterError(code: "imprecisa", message: nil, details: nil))
      return
    }
    let limit = DispatchWorkItem { [weak self] in
      self?.terminar(FlutterError(code: "sin_posicion", message: nil, details: nil))
    }
    timeout = limit
    DispatchQueue.main.asyncAfter(deadline: .now() + 18, execute: limit)
    manager.requestLocation()
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    guard pending != nil, manager.authorizationStatus != .notDetermined else { return }
    autorizar()
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let actual = locations.last else {
      terminar(FlutterError(code: "sin_posicion", message: nil, details: nil))
      return
    }
    terminar([
      "lat": actual.coordinate.latitude,
      "lng": actual.coordinate.longitude,
      "precision": actual.horizontalAccuracy,
      "fecha": Int64(actual.timestamp.timeIntervalSince1970 * 1000),
    ])
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    let code = (error as? CLError)?.code == .denied ? "denegado" : "sin_posicion"
    terminar(FlutterError(code: code, message: nil, details: nil))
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
