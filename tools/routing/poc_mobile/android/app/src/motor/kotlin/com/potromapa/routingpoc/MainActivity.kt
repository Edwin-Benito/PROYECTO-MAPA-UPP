package com.potromapa.routingpoc

import android.content.pm.PackageManager
import android.os.Build
import android.os.Debug
import android.os.SystemClock
import android.provider.Settings
import android.system.Os
import android.system.OsConstants
import com.valhalla.valhalla.Valhalla
import com.valhalla.valhalla.ValhallaException
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.io.InputStream
import java.security.MessageDigest
import java.util.concurrent.Executors
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private var channel: MethodChannel? = null
    // State and actor belong exclusively to the worker.
    private var actor: Valhalla? = null
    private var coverage: DoubleArray? = null
    private var startedNs = 0L

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val loader = io.flutter.FlutterInjector.instance().flutterLoader()
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, "potro/routing_poc")
        channel?.setMethodCallHandler { call, result ->
            worker.execute {
                try {
                    val response = when (call.method) {
                        "initialize" -> initialize { name ->
                            assets.open(loader.getLookupKeyForAsset("assets/generated/$name"))
                        }
                        "route" -> route(call.argument<String>("request")
                            ?: throw PocError("invalid_coordinates", "Falta la solicitud JSON"))
                        "negativeGraphChecks" -> negativeGraphChecks()
                        "environment" -> environment()
                        "export" -> export(call.argument<String>("json")
                            ?: throw PocError("invalid_report", "Falta el informe"))
                        "close" -> {
                            closeActor()
                            null
                        }
                        else -> {
                            runOnUiThread { result.notImplemented() }
                            return@execute
                        }
                    }
                    runOnUiThread { result.success(response) }
                } catch (error: PocError) {
                    runOnUiThread { result.error(error.code, error.message, null) }
                } catch (error: LinkageError) {
                    runOnUiThread { result.error("native_link", diagnostic(error), null) }
                } catch (error: Exception) {
                    runOnUiThread { result.error("unexpected", diagnostic(error), null) }
                }
            }
        }
    }

    private fun initialize(asset: (String) -> InputStream): Map<String, Any> {
        closeActor()
        startedNs = SystemClock.elapsedRealtimeNanos()
        try {
            val directory = File(filesDir, "routing").also {
                check(it.isDirectory || it.mkdirs()) { "No se pudo crear el directorio privado" }
            }
            val manifest = asset("manifest.json").bufferedReader().use { JSONObject(it.readText()) }
            val bbox = manifest.getJSONArray("bbox")
            val bounds = DoubleArray(4) { bbox.getDouble(it) }
            val graph = File(directory, "tiles.tar")
            val staging = File(directory, "tiles.tmp")
            try {
                asset("tiles.tar").use { input ->
                    staging.outputStream().use { output -> input.copyTo(output) }
                }
                validateGraph(staging, manifest.getString("graph_version"), manifest.getString("sha256"))
                Os.rename(staging.path, graph.path)
            } finally {
                staging.delete()
            }
            val config = asset("config.json").bufferedReader().use { JSONObject(it.readText()) }
            config.getJSONObject("mjolnir").apply {
                put("tile_extract", graph.absolutePath)
                for (key in listOf("tile_dir", "tile_url", "traffic_extract", "admin",
                    "landmarks", "timezone", "transit_dir", "transit_feeds_dir")) {
                    put(key, "")
                }
                put("tile_url_gz", false)
            }
            config.optJSONObject("additional_data")?.put("elevation", "")
            config.optJSONObject("logging")?.put("file_name", "")
            val configFile = File(directory, "valhalla.json")
            configFile.writeText(config.toString())
            actor = try {
                Valhalla(configFile.absolutePath)
            } catch (error: Exception) {
                throw PocError("actor_open_failed", diagnostic(error))
            }
            coverage = bounds
            return mapOf(
                "wrapper" to "0.6.6",
                "sourceEngine" to "3.9.2",
                "graph" to "3.9.3",
                "initMs" to elapsedMs(startedNs),
            )
        } catch (error: FileNotFoundException) {
            throw PocError("graph_missing", diagnostic(error))
        }
    }

    private fun route(input: String): Map<String, Any> {
        val engine = actor ?: throw PocError("not_initialized", "Inicializa el motor local")
        val points = JSONObject(input).optJSONArray("locations")
        if (points == null || points.length() != 2) {
            throw PocError("invalid_coordinates", "Se requieren dos coordenadas")
        }
        val bounds = checkNotNull(coverage)
        for (index in 0 until points.length()) {
            val location = points.optJSONObject(index)
            val lat = (location?.opt("lat") as? Number)?.toDouble() ?: Double.NaN
            val lon = (location?.opt("lon") as? Number)?.toDouble() ?: Double.NaN
            if (!lat.isFinite() || !lon.isFinite() || lat !in -90.0..90.0 || lon !in -180.0..180.0) {
                throw PocError("invalid_coordinates", "Coordenada inválida en el punto ${index + 1}")
            }
            if (lon !in bounds[0]..bounds[2] || lat !in bounds[1]..bounds[3]) {
                throw PocError("out_of_coverage", "Punto ${index + 1} fuera del extracto")
            }
        }
        val start = SystemClock.elapsedRealtimeNanos()
        val raw = try {
            engine.routeRaw(input)
        } catch (error: ValhallaException.Internal) {
            val code = Regex("^ErrorResponse\\(code=(\\d+),").find(error.message.orEmpty())
                ?.groupValues?.get(1)?.toIntOrNull()
            val kind = when (code) {
                170, 440, 441, 442 -> "no_route"
                171 -> "no_nearby_edge"
                else -> "engine_route_failed"
            }
            throw PocError(kind, diagnostic(error))
        } catch (error: ValhallaException.InvalidResponse) {
            throw PocError("invalid_response", diagnostic(error))
        } catch (error: Exception) {
            throw PocError("engine_route_failed", diagnostic(error))
        }
        return mapOf("body" to raw, "routeMs" to elapsedMs(start), "sinceInitMs" to elapsedMs(startedNs))
    }

    private fun negativeGraphChecks(): Map<String, String> {
        val directory = File(cacheDir, "graph-check-${java.util.UUID.randomUUID()}")
        check(directory.mkdir()) { "No se pudo crear el directorio temporal de pruebas" }
        try {
            val sample = File(directory, "invalid.tar").apply { writeText("invalid archive") }
            val scenarios = listOf(
                Triple("graph_missing", File(directory, "missing.tar"), "3.9.3"),
                Triple("graph_corrupt", sample, "3.9.3"),
                Triple("graph_incompatible", sample, "unknown"),
            )
            return scenarios.associate { (expected, file, version) ->
                val outcome = try {
                    validateGraph(file, version, graphHash)
                    "unexpected_success"
                } catch (error: PocError) {
                    error.code
                }
                expected to outcome
            }
        } finally {
            directory.deleteRecursively()
        }
    }

    private fun validateGraph(file: File, version: String, hash: String) {
        if (!file.isFile) throw PocError("graph_missing", "Falta ${file.name}")
        if (version != "3.9.3") throw PocError("graph_incompatible", "Grafo no admitido: $version")
        val checksum = MessageDigest.getInstance("SHA-256")
        file.inputStream().buffered().use { input ->
            val block = ByteArray(8192)
            while (true) {
                val count = input.read(block)
                if (count < 0) break
                checksum.update(block, 0, count)
            }
        }
        val actual = checksum.digest().joinToString("") { "%02x".format(it) }
        if (hash != graphHash || actual != graphHash) {
            throw PocError("graph_corrupt", "SHA-256 inesperado: $actual")
        }
    }

    private fun environment() = mapOf(
        "model" to Build.MODEL,
        "api" to Build.VERSION.SDK_INT,
        "abis" to Build.SUPPORTED_ABIS.toList(),
        "pageSizeBytes" to Os.sysconf(OsConstants._SC_PAGESIZE),
        "airplane" to (Settings.Global.getInt(contentResolver, "airplane_mode_on", 0) == 1),
        "internetPermission" to (checkSelfPermission("android.permission.INTERNET") == PackageManager.PERMISSION_GRANTED),
        "pssKiB" to Debug.getPss(),
    )

    private fun export(report: String): String {
        val directory = getExternalFilesDir(null)
            ?: throw PocError("export_unavailable", "Almacenamiento de informes no disponible")
        return File(directory, "routing-report.json").apply { writeText(report) }.absolutePath
    }

    private fun closeActor() {
        val current = actor
        actor = null
        coverage = null
        current?.close()
    }

    override fun cleanUpFlutterEngine(engine: FlutterEngine) {
        channel?.setMethodCallHandler(null)
        channel = null
        worker.execute { closeActor() }
        super.cleanUpFlutterEngine(engine)
    }

    override fun onDestroy() {
        super.onDestroy()
        worker.shutdown()
    }

    private class PocError(val code: String, message: String) : Exception(message)

    private companion object {
        const val graphHash = "3f64df79e79facf89e0ee6dffd870bcb850d8f2cbf8bf31e651939dce4881358"
        fun elapsedMs(start: Long) = (SystemClock.elapsedRealtimeNanos() - start) / 1_000_000.0
        fun diagnostic(error: Throwable) =
            generateSequence(error) { it.cause }.take(4).joinToString(" <- ") {
                "${it.javaClass.simpleName}: ${it.message}"
            }
    }
}
