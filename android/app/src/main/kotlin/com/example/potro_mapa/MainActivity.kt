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
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val handler = Handler(Looper.getMainLooper())
    private val locations by lazy { getSystemService(LOCATION_SERVICE) as LocationManager }
    private var pending: MethodChannel.Result? = null
    private var listener: LocationListener? = null
    private var best: Location? = null
    private val timeout = Runnable {
        val position = best
        if (position == null) finish(error = "sin_posicion") else finish(position)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "potro_mapa/ubicacion")
            .setMethodCallHandler { call, result ->
                when {
                    call.method != "obtenerActual" -> result.notImplemented()
                    pending != null -> result.error("ocupado", null, null)
                    else -> {
                        pending = result
                        if (hasPermission()) {
                            locate()
                        } else {
                            requestPermissions(
                                arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION),
                                LOCATION_REQUEST,
                            )
                        }
                    }
                }
            }
    }

    private fun hasPermission() =
        checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
            checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == LOCATION_REQUEST && pending != null) {
            if (hasPermission()) locate() else finish(error = "denegado")
        }
    }

    private fun locate() {
        val fine = checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val providers = listOf(LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER)
            .filter(locations::isProviderEnabled)
        if (providers.isEmpty()) {
            finish(error = "desactivado")
            return
        }
        if (!fine) {
            finish(error = "imprecisa")
            return
        }
        val currentListener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                if (System.currentTimeMillis() - location.time > 30_000) return
                if (!location.hasAccuracy() || location.accuracy <= 0) return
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
            providers.forEach { locations.requestLocationUpdates(it, 1_000L, 0f, currentListener, Looper.getMainLooper()) }
            handler.postDelayed(timeout, 18_000)
        } catch (_: SecurityException) {
            finish(error = "denegado")
        } catch (_: IllegalArgumentException) {
            finish(error = "sin_posicion")
        }
    }

    private fun finish(location: Location? = null, error: String = "sin_posicion") {
        handler.removeCallbacks(timeout)
        listener?.let(locations::removeUpdates)
        listener = null
        best = null
        val result = pending
        pending = null
        if (location == null) {
            result?.error(error, null, null)
        } else {
            result?.success(mapOf(
                "lat" to location.latitude,
                "lng" to location.longitude,
                "precision" to location.accuracy.toDouble(),
                "fecha" to location.time,
            ))
        }
    }

    override fun onStop() {
        if (listener != null) finish()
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
