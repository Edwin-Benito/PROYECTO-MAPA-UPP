package com.example.potro_mapa

import android.content.Context
import android.content.pm.ApplicationInfo
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import com.valhalla.valhalla.Valhalla
import com.valhalla.valhalla.ValhallaException
import java.io.File
import java.io.FileNotFoundException
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

internal class GrafoOffline(private val context: Context) {
    val root = File(context.noBackupFilesDir, "routing_offline")

    private val keys by lazy {
        if (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE == 0) return@lazy emptyMap()
        try {
            val der = context.assets.open("valhalla_lab_key.der").use { bounded(it, 256) }
            mapOf(LAB_KEY to ConfianzaGrafo.publicKey(der))
        } catch (_: Exception) {
            emptyMap()
        }
    }

    val labEnabled get() = LAB_KEY in keys

    val repository by lazy {
        RepositorioGrafo(
            root, AndroidGraphDisk, ::asset, ConfianzaGrafo(keys),
            File(context.filesDir, "routing_offline"),
        )
    }

    private fun asset(name: String) = try {
        context.assets.open("routing_offline/$name")
    } catch (_: FileNotFoundException) {
        throw ErrorOffline("graph_missing")
    }

    fun open(version: VersionGrafo): ActorGrafo {
        val config = asset("config.json").use { JSONObject(String(bounded(it, 65536), Charsets.UTF_8)) }
        config.getJSONObject("mjolnir").apply {
            put("tile_extract", version.tiles.absolutePath)
            for (key in listOf("tile_dir", "tile_url", "traffic_extract", "admin", "landmarks",
                "timezone", "transit_dir", "transit_feeds_dir")) put(key, "")
            put("tile_url_gz", false)
        }
        config.optJSONObject("additional_data")?.put("elevation", "")
        config.optJSONObject("logging")?.put("file_name", "")
        val temporary = File.createTempFile("actor-", ".json", root)
        try {
            temporary.writeText(config.toString())
            val actor = Valhalla(temporary.path)
            return object : ActorGrafo {
                override fun close() = actor.close()
                override fun route(request: String): String = try {
                    actor.routeRaw(request)
                } catch (error: ValhallaException.Internal) {
                    val code = VALHALLA_ERROR.find(error.message.orEmpty())?.groupValues?.get(1)?.toIntOrNull()
                    throw ErrorOffline("engine_error", code)
                } catch (_: ValhallaException.InvalidResponse) {
                    throw ErrorOffline("invalid_response")
                }
            }
        } finally {
            temporary.delete()
        }
    }

    fun probe(actor: ActorGrafo, manifest: ManifestGrafo) {
        val locations = JSONArray()
        for (point in manifest.probe) locations.put(
            JSONObject().put("lat", point.lat).put("lon", point.lon).put("search_cutoff", 50)
        )
        val request = JSONObject().put("locations", locations)
            .put("costing", "pedestrian").put("units", "kilometers").put("language", "es-ES")
        val trip = JSONObject(actor.route(request.toString())).getJSONObject("trip")
        val leg = trip.getJSONArray("legs").getJSONObject(0)
        val summary = trip.getJSONObject("summary")
        val length = summary.getDouble("length")
        val time = summary.getDouble("time")
        if (trip.getInt("status") != 0 || trip.getString("units") != "kilometers" ||
            !length.isFinite() || length <= 0.0 || !time.isFinite() || time <= 0.0 ||
            leg.getString("shape").isEmpty() || leg.getJSONArray("maneuvers").length() == 0
        ) throw ErrorOffline("graph_probe_failed")
    }

    companion object {
        // Wrapper 0.6.6 exposes ErrorResponse.toString() in the exception message.
        private val VALHALLA_ERROR = Regex("^ErrorResponse\\(code=(\\d+),")
    }
}

internal fun checkRequest(raw: String, manifest: ManifestGrafo) {
    try {
        val input = JSONObject(raw)
        val locations = input.getJSONArray("locations")
        if (locations.length() != 2 || input.optString("costing") != "pedestrian") {
            throw ErrorOffline("invalid_request")
        }
        for (index in 0..1) {
            val point = locations.getJSONObject(index)
            val lat = (point.opt("lat") as? Number)?.toDouble() ?: Double.NaN
            val lon = (point.opt("lon") as? Number)?.toDouble() ?: Double.NaN
            if (lat !in -90.0..90.0 || lon !in -180.0..180.0) throw ErrorOffline("invalid_request")
            if (!manifest.contiene(lon, lat)) throw ErrorOffline("out_of_coverage")
        }
    } catch (_: JSONException) {
        throw ErrorOffline("invalid_request")
    }
}

private object AndroidGraphDisk : DiscoGrafo {
    override fun kind(file: File): TipoArchivo = try {
        val mode = Os.lstat(file.path).st_mode
        when {
            OsConstants.S_ISREG(mode) -> TipoArchivo.FILE
            OsConstants.S_ISDIR(mode) -> TipoArchivo.DIRECTORY
            else -> TipoArchivo.OTHER
        }
    } catch (error: ErrnoException) {
        if (error.errno == OsConstants.ENOENT) TipoArchivo.MISSING else throw error
    }

    override fun rename(from: File, to: File) = Os.rename(from.path, to.path)

    override fun syncDirectory(file: File) {
        val fd = Os.open(file.path, OsConstants.O_RDONLY or OsConstants.O_NOFOLLOW, 0)
        try { Os.fsync(fd) } finally { Os.close(fd) }
    }
}
