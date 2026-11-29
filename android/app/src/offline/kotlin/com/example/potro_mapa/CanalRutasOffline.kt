package com.example.potro_mapa

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.valhalla.valhalla.Valhalla
import com.valhalla.valhalla.ValhallaException
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import org.json.JSONException
import org.json.JSONObject

internal class CanalRutasOffline(context: Context, engine: FlutterEngine) {
    private val worker = Executors.newSingleThreadExecutor()
    private val ui = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "potro_mapa/rutas_offline")
    private val graph = GrafoOffline(context.applicationContext)
    @Volatile private var closed = false
    // Actor and metadata belong to the worker.
    private var actor: Valhalla? = null
    private var metadata: MetadatosGrafo? = null

    init {
        channel.setMethodCallHandler { call, result ->
            val method = call.method
            if (method != "initialize" && method != "route") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            worker.execute {
                if (closed) {
                    ui.post { result.error("not_initialized", null, null) }
                    return@execute
                }
                try {
                    val value = if (method == "initialize") initialize() else route(call.argument<String>("request"))
                    ui.post {
                        if (closed) result.error("not_initialized", null, null)
                        else result.success(value)
                    }
                } catch (error: ErrorOffline) {
                    ui.post { result.error(error.code, null, error.engineCode) }
                } catch (_: LinkageError) {
                    ui.post { result.error("native_link", null, null) }
                } catch (_: Exception) {
                    ui.post { result.error("native_failure", null, null) }
                }
            }
        }
    }

    private fun initialize(): Map<String, String> {
        metadata?.let { return it.channelValues() }
        val (config, info) = graph.prepare()
        actor = Valhalla(config.path)
        metadata = info
        return info.channelValues()
    }

    private fun route(request: String?): String {
        val localActor = actor ?: throw ErrorOffline("not_initialized")
        val raw = request ?: throw ErrorOffline("invalid_request")
        val input = try {
            JSONObject(raw)
        } catch (_: JSONException) {
            throw ErrorOffline("invalid_request")
        }
        val bounds = checkNotNull(metadata).bounds
        val locations = input.optJSONArray("locations") ?: throw ErrorOffline("invalid_request")
        if (locations.length() != 2 || input.optString("costing") != "pedestrian") {
            throw ErrorOffline("invalid_request")
        }
        for (index in 0 until locations.length()) {
            val point = locations.optJSONObject(index)
            val lat = (point?.opt("lat") as? Number)?.toDouble() ?: Double.NaN
            val lon = (point?.opt("lon") as? Number)?.toDouble() ?: Double.NaN
            if (!lat.isFinite() || !lon.isFinite() || lat !in -90.0..90.0 || lon !in -180.0..180.0) {
                throw ErrorOffline("invalid_request")
            }
            if (lon !in bounds[0]..bounds[2] || lat !in bounds[1]..bounds[3]) {
                throw ErrorOffline("out_of_coverage")
            }
        }
        return try {
            localActor.routeRaw(raw)
        } catch (error: ValhallaException.Internal) {
            // Wrapper 0.6.6 exposes ErrorResponse.toString() as the exception message.
            val code = VALHALLA_ERROR.find(error.message.orEmpty())?.groupValues?.get(1)?.toIntOrNull()
            throw ErrorOffline("engine_error", code)
        } catch (_: ValhallaException.InvalidResponse) {
            throw ErrorOffline("invalid_response")
        }
    }

    fun close() {
        if (closed) return
        closed = true
        channel.setMethodCallHandler(null)
        worker.execute {
            try {
                actor?.close()
            } catch (_: LinkageError) {
                // The JNI library may be unavailable during teardown.
            } catch (_: Exception) {
                // No channel remains to report cleanup errors.
            } finally {
                actor = null
                metadata = null
            }
        }
        worker.shutdown()
    }

    private companion object {
        val VALHALLA_ERROR = Regex("^ErrorResponse\\(code=(\\d+),")
    }
}
