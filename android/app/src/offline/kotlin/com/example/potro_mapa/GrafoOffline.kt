package com.example.potro_mapa

import android.content.Context
import android.system.Os
import java.io.File
import java.io.FileNotFoundException
import java.security.MessageDigest
import org.json.JSONException
import org.json.JSONObject

internal class ErrorOffline(val code: String, val engineCode: Int? = null) : Exception(code)

internal class MetadatosGrafo(val bounds: DoubleArray) {
    fun channelValues() = mapOf("sha256" to SHA256_GRAFO, "bbox" to bounds.joinToString(","))
}

internal class GrafoOffline(private val context: Context) {
    fun prepare(): Pair<File, MetadatosGrafo> {
        try {
            val manifest = readJson("manifest.json")
            if (manifest.optString("graph_version") != "3.9.3") {
                throw ErrorOffline("graph_incompatible")
            }
            val bbox = manifest.getJSONArray("bbox")
            if (bbox.length() != 4 || manifest.optString("sha256") != SHA256_GRAFO) {
                throw ErrorOffline("graph_corrupt")
            }
            val limits = DoubleArray(4) { bbox.getDouble(it) }
            if (limits[0] !in -180.0..180.0 || limits[2] !in -180.0..180.0 ||
                limits[1] !in -90.0..90.0 || limits[3] !in -90.0..90.0 ||
                limits[0] >= limits[2] || limits[1] >= limits[3]
            ) {
                throw ErrorOffline("graph_corrupt")
            }
            val directory = File(context.filesDir, "routing_offline")
            check(directory.isDirectory || directory.mkdirs() || directory.isDirectory)
            val graph = File(directory, "tiles.tar")
            if (!graph.isFile || sha256(graph) != SHA256_GRAFO) {
                writeAtomically(graph) { staging ->
                    context.assets.open("routing_offline/tiles.tar").use { input ->
                        staging.outputStream().use { input.copyTo(it) }
                    }
                    if (sha256(staging) != SHA256_GRAFO) throw ErrorOffline("graph_corrupt")
                }
            }
            val config = readJson("config.json")
            config.getJSONObject("mjolnir").apply {
                put("tile_extract", graph.absolutePath)
                for (key in listOf("tile_dir", "tile_url", "traffic_extract", "admin", "landmarks",
                    "timezone", "transit_dir", "transit_feeds_dir")) {
                    put(key, "")
                }
                put("tile_url_gz", false)
            }
            config.optJSONObject("additional_data")?.put("elevation", "")
            config.optJSONObject("logging")?.put("file_name", "")
            val configFile = File(directory, "valhalla.json")
            writeAtomically(configFile) { it.writeText(config.toString()) }
            return configFile to MetadatosGrafo(limits)
        } catch (_: FileNotFoundException) {
            throw ErrorOffline("graph_missing")
        } catch (_: JSONException) {
            throw ErrorOffline("graph_corrupt")
        }
    }

    private fun readJson(name: String): JSONObject =
        context.assets.open("routing_offline/$name").bufferedReader().use { JSONObject(it.readText()) }

    private fun writeAtomically(destination: File, write: (File) -> Unit) {
        val staging = File.createTempFile(destination.name, ".tmp", destination.parentFile)
        try {
            write(staging)
            Os.rename(staging.path, destination.path)
        } finally {
            staging.delete()
        }
    }

    private fun sha256(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().buffered().use { input ->
            val block = ByteArray(8192)
            while (true) {
                val count = input.read(block)
                if (count < 0) break
                digest.update(block, 0, count)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }
}

private const val SHA256_GRAFO = "3f64df79e79facf89e0ee6dffd870bcb850d8f2cbf8bf31e651939dce4881358"
