package com.example.potro_mapa

import com.squareup.moshi.JsonReader
import java.io.IOException
import java.security.AlgorithmParameters
import java.security.KeyFactory
import java.security.Signature
import java.security.interfaces.ECPublicKey
import java.security.spec.ECGenParameterSpec
import java.security.spec.ECParameterSpec
import java.security.spec.X509EncodedKeySpec
import okio.Buffer

internal class ErrorOffline(val code: String, val engineCode: Int? = null) : Exception(code)

internal const val MAX_MANIFEST = 8192
internal const val MAX_SIGNATURE = 80
internal const val MAX_TILES = 64L * 1024 * 1024
internal const val GRAPH_ID = "potro-campus"
internal const val APK_KEY = "apk"
internal const val LAB_KEY = "lab"
internal const val SHA256_GRAFO = "3f64df79e79facf89e0ee6dffd870bcb850d8f2cbf8bf31e651939dce4881358"

internal data class PuntoGrafo(val lon: Double, val lat: Double)

internal data class ManifestGrafo(
    val version: Int,
    val bounds: List<Double>,
    val size: Long,
    val sha256: String,
    val keyId: String,
    val probe: List<PuntoGrafo>,
) {
    fun contiene(lon: Double, lat: Double) =
        lon in bounds[0]..bounds[2] && lat in bounds[1]..bounds[3]

    fun channelValues() = mapOf(
        "sha256" to sha256, "bbox" to bounds.joinToString(","),
        "version" to version.toString(), "origin" to if (keyId == APK_KEY) "apk" else "download",
    )

    companion object {
        fun parse(bytes: ByteArray): ManifestGrafo = jsonGrafo(bytes) {
            val fields = obj()
            fields.exact(
                "schema", "graph_id", "version", "engine", "generator", "wrapper",
                "native", "profile", "bbox", "artifact", "key_id", "probe",
            )
            val schema = fields.integer("schema")
            val graph = fields.string("graph_id")
            val version = fields.integer("version")
            val key = fields.string("key_id")
            if (schema != 1L || fields.string("engine") != "valhalla" ||
                fields.string("generator") != "3.9.3" || fields.string("wrapper") != "0.6.6" ||
                fields.string("native") != "3.9.2" || fields.string("profile") != "pedestrian"
            ) throw ErrorOffline("graph_incompatible")
            if (graph != GRAPH_ID || version !in 1L..Int.MAX_VALUE.toLong() ||
                !Regex("[a-z][a-z0-9-]{0,31}").matches(key)
            ) throw ErrorOffline("manifest_invalid")
            val bounds = fields.numbers("bbox", 4)
            if (bounds[0] !in -180.0..180.0 || bounds[2] !in -180.0..180.0 ||
                bounds[1] !in -90.0..90.0 || bounds[3] !in -90.0..90.0 ||
                bounds[0] >= bounds[2] || bounds[1] >= bounds[3]
            ) throw ErrorOffline("manifest_invalid")
            val artifact = fields.objectAt("artifact")
            artifact.exact("name", "size", "sha256")
            val size = artifact.integer("size")
            val hash = artifact.string("sha256")
            if (artifact.string("name") != "tiles.tar" || size !in 512L..MAX_TILES ||
                size % 512 != 0L || !Regex("[a-f0-9]{64}").matches(hash)
            ) throw ErrorOffline("manifest_invalid")
            val points = fields.objectAt("probe")
            points.exact("from", "to")
            val probe = listOf("from", "to").map { keyName ->
                val (lon, lat) = points.numbers(keyName, 2)
                if (lon !in bounds[0]..bounds[2] || lat !in bounds[1]..bounds[3]) {
                    throw ErrorOffline("manifest_invalid")
                }
                PuntoGrafo(lon, lat)
            }
            if (probe[0] == probe[1]) throw ErrorOffline("manifest_invalid")
            ManifestGrafo(version.toInt(), bounds, size, hash, key, probe)
        }
    }
}

/** Keys are supplied by the app, never by the manifest or its transport. */
internal class ConfianzaGrafo(private val keys: Map<String, ECPublicKey>) {
    fun verify(manifest: ManifestGrafo, bytes: ByteArray, signature: ByteArray) {
        val key = keys[manifest.keyId] ?: throw ErrorOffline("unknown_key")
        val valid = try {
            Signature.getInstance("SHA256withECDSA").run {
                initVerify(key)
                update(bytes)
                verify(signature)
            }
        } catch (_: java.security.GeneralSecurityException) {
            false
        }
        if (!valid) throw ErrorOffline("signature_invalid")
    }

    companion object {
        fun publicKey(der: ByteArray): ECPublicKey {
            val key = KeyFactory.getInstance("EC")
                .generatePublic(X509EncodedKeySpec(der)) as ECPublicKey
            val expected = AlgorithmParameters.getInstance("EC").run {
                init(ECGenParameterSpec("secp256r1"))
                getParameterSpec(ECParameterSpec::class.java)
            }
            val actual = key.params
            require(actual.curve == expected.curve && actual.generator == expected.generator &&
                actual.order == expected.order && actual.cofactor == expected.cofactor)
            return key
        }
    }
}

internal fun <T> jsonGrafo(bytes: ByteArray, read: JsonReader.() -> T): T {
    if (bytes.isEmpty() || bytes.size > MAX_MANIFEST) throw ErrorOffline("manifest_invalid")
    try {
        return JsonReader.of(Buffer().write(bytes)).use { reader ->
            val result = reader.read()
            if (reader.peek() != JsonReader.Token.END_DOCUMENT) throw ErrorOffline("manifest_invalid")
            result
        }
    } catch (_: IOException) {
        throw ErrorOffline("manifest_invalid")
    } catch (_: IllegalStateException) {
        throw ErrorOffline("manifest_invalid")
    } catch (_: com.squareup.moshi.JsonDataException) {
        throw ErrorOffline("manifest_invalid")
    }
}

internal data class NumeroJson(val text: String)

internal fun JsonReader.obj(depth: Int = 0): Map<String, Any?> {
    if (depth > 3) throw ErrorOffline("manifest_invalid")
    beginObject()
    val fields = mutableMapOf<String, Any?>()
    while (hasNext()) {
        val name = nextName()
        if (fields.containsKey(name)) throw ErrorOffline("manifest_invalid")
        fields[name] = when (peek()) {
            JsonReader.Token.BEGIN_OBJECT -> obj(depth + 1)
            JsonReader.Token.BEGIN_ARRAY -> {
                beginArray()
                val values = mutableListOf<NumeroJson>()
                while (hasNext()) {
                    if (values.size == 4 || peek() != JsonReader.Token.NUMBER) {
                        throw ErrorOffline("manifest_invalid")
                    }
                    values.add(NumeroJson(nextString()))
                }
                endArray()
                values
            }
            JsonReader.Token.NUMBER -> NumeroJson(nextString())
            JsonReader.Token.STRING -> nextString()
            JsonReader.Token.BOOLEAN -> nextBoolean()
            JsonReader.Token.NULL -> nextNull<Unit>()
            else -> throw ErrorOffline("manifest_invalid")
        }
    }
    endObject()
    return fields
}

internal fun Map<String, Any?>.exact(vararg names: String) {
    if (keys != names.toSet()) throw ErrorOffline("manifest_invalid")
}
internal fun Map<String, Any?>.string(name: String) =
    this[name] as? String ?: throw ErrorOffline("manifest_invalid")
internal fun Map<String, Any?>.integer(name: String) =
    (this[name] as? NumeroJson)?.text?.toLongOrNull() ?: throw ErrorOffline("manifest_invalid")
@Suppress("UNCHECKED_CAST")
private fun Map<String, Any?>.objectAt(name: String) =
    this[name] as? Map<String, Any?> ?: throw ErrorOffline("manifest_invalid")
private fun Map<String, Any?>.numbers(name: String, count: Int): List<Double> {
    val list = this[name] as? List<*> ?: throw ErrorOffline("manifest_invalid")
    if (list.size != count) throw ErrorOffline("manifest_invalid")
    return list.map {
        (it as? NumeroJson)?.text?.toDoubleOrNull()?.takeIf(Double::isFinite)
            ?: throw ErrorOffline("manifest_invalid")
    }
}
