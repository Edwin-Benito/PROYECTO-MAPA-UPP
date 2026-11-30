package com.example.potro_mapa

import java.io.IOException
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.Proxy
import java.net.SocketTimeoutException
import java.net.URI
import java.util.concurrent.TimeUnit

internal fun interface FuenteGrafo {
    fun open(name: String, limit: Long, job: DescargaGrafo): InputStream
}

internal class DescargaGrafo {
    private val started = System.nanoTime()
    @Volatile private var cancelled = false
    @Volatile var phase = "consulting"
    @Volatile var received = 0L
    @Volatile var total = 0L

    fun check() {
        if (cancelled) throw ErrorOffline("cancelled")
        if (System.nanoTime() - started > TimeUnit.MINUTES.toNanos(3)) throw ErrorOffline("timeout")
    }

    fun cancel() {
        // Reads use a bounded timeout and observe cancellation between chunks.
        cancelled = true
    }

}

internal class FuenteHttpGrafo private constructor(private val base: URI) : FuenteGrafo {
    override fun open(name: String, limit: Long, job: DescargaGrafo): InputStream {
        require(name in setOf("manifest.json", "manifest.sig", "tiles.tar"))
        val connection = base.resolve(name).toURL().openConnection(Proxy.NO_PROXY) as HttpURLConnection
        connection.instanceFollowRedirects = false
        connection.useCaches = false
        connection.connectTimeout = 5000
        connection.readTimeout = 5000
        connection.setRequestProperty("Accept-Encoding", "identity")
        try {
            job.check()
            if (connection.responseCode != 200 ||
                connection.getHeaderField("Content-Encoding")?.lowercase() !in listOf(null, "identity") ||
                connection.getHeaderField("Content-Range") != null
            ) throw ErrorOffline("http_invalid")
            val length = connection.getHeaderField("Content-Length")
            if (length != null && (length.toLongOrNull() ?: -1) !in 1L..limit) {
                throw ErrorOffline("size_invalid")
            }
            val input = connection.inputStream
            return object : java.io.FilterInputStream(input) {
                override fun close() {
                    try { super.close() } finally { connection.disconnect() }
                }
            }
        } catch (error: Exception) {
            connection.disconnect()
            throw error
        }
    }

    companion object {
        fun lab(value: String): FuenteHttpGrafo {
            val uri = try { URI(value) } catch (_: java.net.URISyntaxException) {
                throw ErrorOffline("source_invalid")
            }
            if (uri.scheme !in setOf("http", "https") ||
                uri.host !in setOf("10.0.2.2", "127.0.0.1") || uri.rawUserInfo != null ||
                uri.rawQuery != null || uri.rawFragment != null || uri.port !in 1..65535 ||
                !Regex("/(?:[A-Za-z0-9_-]+/)*").matches(uri.rawPath.orEmpty())
            ) throw ErrorOffline("source_invalid")
            return FuenteHttpGrafo(uri)
        }
    }
}

internal fun transferError(error: Exception, job: DescargaGrafo): ErrorOffline {
    job.check()
    return when (error) {
        is ErrorOffline -> error
        is SocketTimeoutException -> ErrorOffline("timeout")
        is IOException -> ErrorOffline("download_failed")
        else -> ErrorOffline("storage_error")
    }
}
