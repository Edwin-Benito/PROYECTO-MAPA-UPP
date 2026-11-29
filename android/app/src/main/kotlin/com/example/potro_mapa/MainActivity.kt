package com.example.potro_mapa

import android.Manifest
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var rutasOffline: CanalRutasOffline? = null
    private val handler = Handler(Looper.getMainLooper())
    private val locations by lazy { getSystemService(LOCATION_SERVICE) as LocationManager }
    private var pending: MethodChannel.Result? = null
    private var listener: LocationListener? = null
    private var events: EventChannel.EventSink? = null
    private var best: Location? = null
    private val timeout = Runnable {
        val position = best
        if (position == null) finish(error = "timeout") else finish(position)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        rutasOffline?.close()
        rutasOffline = CanalRutasOffline(applicationContext, flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "potro_mapa/ubicacion")
            .setMethodCallHandler { call, result ->
                when {
                    call.method == "autorizada" ->
                        result.success(checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED)
                    call.method == "cancelar" -> {
                        finish(error = "cancelada")
                        result.success(null)
                    }
                    call.method != "obtenerActual" -> result.notImplemented()
                    pending != null -> result.error("ocupado", null, null)
                    else -> {
                        if (events != null) finish(error = "cancelada")
                        pending = result
                        if (hasPermission()) {
                            locate()
                        } else if (permissionWasDenied() &&
                            !shouldShowRequestPermissionRationale(Manifest.permission.ACCESS_FINE_LOCATION)) {
                            finish(error = "denegado_permanente")
                        } else {
                            requestPermissions(
                                arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION),
                                LOCATION_REQUEST,
                            )
                        }
                    }
                }
            }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "potro_mapa/ubicacion/eventos")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                    if (pending != null) {
                        sink.error("ocupado", null, null)
                        return
                    }
                    if (!hasPermission()) {
                        sink.error("denegado", null, null)
                        return
                    }
                    events = sink
                    locate()
                }

                override fun onCancel(arguments: Any?) {
                    if (events != null) finish(error = "cancelada")
                }
            })
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        rutasOffline?.close()
        rutasOffline = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun permissionWasDenied() =
        getPreferences(MODE_PRIVATE).getBoolean("ubicacion_denegada", false)

    private fun hasPermission() =
        checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
            checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == LOCATION_REQUEST && pending != null) {
            val concedido = hasPermission()
            if (grantResults.isNotEmpty()) {
                getPreferences(MODE_PRIVATE).edit().putBoolean("ubicacion_denegada", !concedido).apply()
            }
            if (concedido) {
                locate()
            } else {
                val permanente = grantResults.isNotEmpty() &&
                    !shouldShowRequestPermissionRationale(Manifest.permission.ACCESS_FINE_LOCATION)
                finish(error = if (permanente) "denegado_permanente" else "denegado")
            }
        }
    }

    private fun locate() {
        val fine = checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val siguiendo = events != null
        val candidates = if (siguiendo && locations.isProviderEnabled(LocationManager.GPS_PROVIDER)) {
            listOf(LocationManager.GPS_PROVIDER)
        } else {
            listOf(LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER)
        }
        val providers = candidates.filter(locations::isProviderEnabled)
        if (providers.isEmpty()) {
            finish(error = "desactivado")
            return
        }
        if (!fine) {
            finish(error = "imprecisa")
            return
        }
        val currentListener = object : LocationListener {
            private var lastEmission: Location? = null

            override fun onLocationChanged(location: Location) {
                if (System.currentTimeMillis() - location.time !in -5_000L..30_000L) return
                if (!location.latitude.isFinite() || !location.longitude.isFinite() ||
                    location.latitude !in -90.0..90.0 || location.longitude !in -180.0..180.0) return
                if (!location.hasAccuracy() || !location.accuracy.isFinite() || location.accuracy <= 0) return
                if (!hasPermission()) {
                    finish(error = "denegado")
                    return
                }
                if (siguiendo) {
                    if (location.accuracy > 60) return
                    val previous = lastEmission
                    if (previous != null) {
                        val age = location.time - previous.time
                        if (age < 10_000 && (age < 4_000 || location.distanceTo(previous) < 8f)) return
                    }
                    lastEmission = location
                    events?.success(datos(location))
                    return
                }
                if (best?.let { location.accuracy < it.accuracy } != false) best = location
                if (location.accuracy <= 60) finish(location)
            }

            override fun onProviderDisabled(provider: String) {
                if (providers.none(locations::isProviderEnabled)) finish(error = "desactivado")
            }

            override fun onProviderEnabled(provider: String) = Unit

            @Deprecated("Required on older Android versions")
            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) = Unit
        }
        listener = currentListener
        try {
            val intervalo = if (siguiendo) 10_000L else 1_000L
            // Las posiciones estacionarias también renuevan la vigencia.
            providers.forEach { locations.requestLocationUpdates(it, intervalo, 0f, currentListener, Looper.getMainLooper()) }
            if (!siguiendo) handler.postDelayed(timeout, 18_000)
        } catch (_: SecurityException) {
            finish(error = "denegado")
        } catch (_: IllegalArgumentException) {
            finish(error = "sin_posicion")
        }
    }

    private fun finish(location: Location? = null, error: String = "sin_posicion") {
        handler.removeCallbacks(timeout)
        listener?.let { runCatching { locations.removeUpdates(it) } }
        listener = null
        best = null
        val sink = events
        events = null
        if (sink != null && error != "cancelada") {
            sink.error(error, null, null)
            sink.endOfStream()
        }
        val result = pending
        pending = null
        if (location == null) {
            result?.error(error, null, null)
        } else {
            result?.success(datos(location))
        }
    }

    private fun datos(location: Location) = mapOf(
        "lat" to location.latitude,
        "lng" to location.longitude,
        "precision" to location.accuracy.toDouble(),
        "fecha" to location.time,
    )

    override fun onStop() {
        if (listener != null) finish(error = "cancelada")
        super.onStop()
    }

    override fun onDestroy() {
        finish()
        super.onDestroy()
    }

    companion object {
        private const val LOCATION_REQUEST = 8031
    }
}
