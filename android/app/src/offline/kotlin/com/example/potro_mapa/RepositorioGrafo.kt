package com.example.potro_mapa

import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.security.MessageDigest

internal enum class TipoArchivo { MISSING, FILE, DIRECTORY, OTHER }

internal interface DiscoGrafo {
    fun kind(file: File): TipoArchivo
    fun rename(from: File, to: File)
    fun syncDirectory(file: File)
    fun usableSpace(dir: File): Long = dir.usableSpace
}

internal data class VersionGrafo(
    val manifest: ManifestGrafo,
    val tiles: File,
    val installed: Boolean = false,
)
internal data class CandidatoGrafo(val manifest: ManifestGrafo, val directory: File)

internal data class EstadoGrafo(
    val active: Int = 1,
    val previous: Int? = null,
    val highest: Int = 1,
    val locked: Boolean = false,
) {
    fun activated(next: Int) = copy(active = next, previous = active, highest = maxOf(highest, next))
    fun recovered(next: Int) = copy(active = next, previous = null)
}

internal data class ArranqueGrafo(
    val state: EstadoGrafo, val reason: String?, val withPreviousState: Boolean,
)

internal class RepositorioGrafo(
    private val root: File,
    private val disk: DiscoGrafo,
    private val asset: (String) -> InputStream,
    private val trust: ConfianzaGrafo,
    private val legacyRoot: File = root,
    private val seedHash: String = SHA256_GRAFO,
) {
    private val stateFile = File(root, "state.json")
    private val stateTemp = File(root, "state.tmp")
    private val backupFile = File(root, "state.backup")
    private val backupTemp = File(root, "backup.tmp")
    private val versions = File(root, "versions")
    private val staging = File(root, "staging")

    fun recover(cleanStaging: Boolean): ArranqueGrafo {
        directory(root)
        val versioned = disk.kind(versions) != TipoArchivo.MISSING ||
            disk.kind(stateTemp) != TipoArchivo.MISSING || disk.kind(backupFile) != TipoArchivo.MISSING
        val persisted = try {
            if (disk.kind(stateFile) == TipoArchivo.MISSING) null else readState()
        } catch (_: Exception) {
            null
        }
        val backup = if (persisted == null) {
            try { readState(backupFile) } catch (_: Exception) { null }
        } else null
        val state = persisted ?: backup?.copy(locked = true)
            ?: EstadoGrafo(locked = versioned || disk.kind(stateFile) != TipoArchivo.MISSING)
        val abandoned = if (cleanStaging && disk.kind(staging) == TipoArchivo.DIRECTORY)
            staging.listFiles().orEmpty() else emptyArray()
        val reason = when {
            persisted == null && state.locked -> "state_rebuilt_updates_locked"
            persisted == null && legacy("tiles.tar") != null -> "legacy_migrated"
            abandoned.isNotEmpty() || (cleanStaging && disk.kind(stateTemp) != TipoArchivo.MISSING) ->
                "staging_discarded"
            else -> null
        }
        if (persisted == null) save(state)
        directory(versions)
        directory(staging)
        if (cleanStaging) {
            for (entry in abandoned) remove(entry)
            remove(stateTemp)
            remove(backupTemp)
        }
        return ArranqueGrafo(state, reason, persisted != null)
    }

    private fun readState(file: File = stateFile): EstadoGrafo = jsonGrafo(read(file, MAX_MANIFEST)) {
        val fields = obj()
        fields.exact("schema", "active", "previous", "highest", "locked")
        val active = fields.integer("active")
        val previous = fields.integer("previous")
        val highest = fields.integer("highest")
        val locked = fields["locked"] as? Boolean ?: throw ErrorOffline("state_invalid")
        if (fields.integer("schema") != 1L || highest !in 1L..Int.MAX_VALUE.toLong() ||
            active !in 1L..highest || previous !in 0L..highest || previous == active
        ) throw ErrorOffline("state_invalid")
        EstadoGrafo(active.toInt(), previous.toInt().takeIf { it != 0 }, highest.toInt(), locked)
    }

    fun save(state: EstadoGrafo) {
        val previous = state.previous ?: 0
        val bytes = """{"schema":1,"active":${state.active},"previous":$previous,"highest":${state.highest},"locked":${state.locked}}"""
        val previousBytes = try {
            readState()
            read(stateFile, MAX_MANIFEST)
        } catch (_: Exception) {
            null
        }
        if (previousBytes != null) {
            remove(backupTemp)
            write(backupTemp, previousBytes)
            disk.rename(backupTemp, backupFile)
            syncDirectory(root)
        }
        remove(stateTemp)
        write(stateTemp, bytes.toByteArray())
        disk.rename(stateTemp, stateFile)
        syncDirectory(root)
    }

    fun installSeed(): VersionGrafo {
        val bytes = asset("manifest.json").use { bounded(it, MAX_MANIFEST) }
        val manifest = ManifestGrafo.parse(bytes)
        if (manifest.version != 1 || manifest.keyId != APK_KEY || manifest.sha256 != seedHash) {
            throw ErrorOffline("graph_incompatible")
        }
        val installed = versionPath(1)
        val current = try { open(1) } catch (_: Exception) { null }
        if (current != null && current.manifest == manifest) return current

        val temporary = newCandidate()
        try {
            write(File(temporary, "manifest.json"), bytes)
            val legacy = legacy("tiles.tar")
            if (legacy != null && matches(legacy, manifest)) {
                legacy.inputStream().use { copyTiles(temporary, manifest, it, DescargaGrafo()) }
            } else {
                asset("tiles.tar").use { copyTiles(temporary, manifest, it, DescargaGrafo()) }
            }
            syncDirectory(temporary)
            remove(installed)
            disk.rename(temporary, installed)
            syncDirectory(versions)
            return VersionGrafo(manifest, File(installed, "tiles.tar"), installed = true)
        } finally {
            safeRemove(temporary)
        }
    }

    fun retireLegacy() {
        for (name in listOf("tiles.tar", "valhalla.json")) {
            legacy(name)?.let(::safeRemove)
        }
    }

    private fun legacy(name: String): File? {
        if (disk.kind(legacyRoot) != TipoArchivo.DIRECTORY) return null
        return File(legacyRoot, name).takeIf { disk.kind(it) == TipoArchivo.FILE }
    }

    fun open(version: Int): VersionGrafo {
        if (disk.kind(versions) != TipoArchivo.DIRECTORY) throw ErrorOffline("graph_missing")
        val dir = versionPath(version)
        if (disk.kind(dir) != TipoArchivo.DIRECTORY) throw ErrorOffline("graph_missing")
        val bytes = read(File(dir, "manifest.json"), MAX_MANIFEST)
        val manifest = ManifestGrafo.parse(bytes)
        if (manifest.version != version) throw ErrorOffline("graph_corrupt")
        if (version == 1) {
            if (manifest.keyId != APK_KEY || manifest.sha256 != seedHash ||
                !asset("manifest.json").use { bounded(it, MAX_MANIFEST) }.contentEquals(bytes)
            ) throw ErrorOffline("graph_corrupt")
        } else {
            trust.verify(manifest, bytes, read(File(dir, "manifest.sig"), MAX_SIGNATURE))
        }
        val tiles = File(dir, "tiles.tar")
        if (!matches(tiles, manifest)) throw ErrorOffline("graph_corrupt")
        return VersionGrafo(manifest, tiles)
    }

    fun download(source: FuenteGrafo, state: EstadoGrafo, job: DescargaGrafo): CandidatoGrafo {
        if (state.locked) throw ErrorOffline("updates_locked")
        val bytes = source.open("manifest.json", MAX_MANIFEST.toLong(), job).use {
            bounded(it, MAX_MANIFEST, job)
        }
        val manifest = ManifestGrafo.parse(bytes)
        val signature = source.open("manifest.sig", MAX_SIGNATURE.toLong(), job).use {
            bounded(it, MAX_SIGNATURE, job)
        }
        trust.verify(manifest, bytes, signature)
        newer(manifest, state)
        val retained = versions.listFiles()?.size ?: throw ErrorOffline("storage_error")
        if (retained > 3 || disk.usableSpace(staging) < manifest.size + 8L * 1024 * 1024) {
            throw ErrorOffline("space_low")
        }
        val directory = newCandidate()
        try {
            write(File(directory, "manifest.json"), bytes)
            write(File(directory, "manifest.sig"), signature)
            job.total = manifest.size
            job.phase = "downloading"
            source.open("tiles.tar", manifest.size, job).use { copyTiles(directory, manifest, it, job) }
            job.check()
            syncDirectory(directory)
            return CandidatoGrafo(manifest, directory)
        } catch (error: Exception) {
            safeRemove(directory)
            throw error
        }
    }

    fun promote(candidate: CandidatoGrafo, state: EstadoGrafo): VersionGrafo {
        newer(candidate.manifest, state)
        if (disk.kind(versions) != TipoArchivo.DIRECTORY ||
            disk.kind(staging) != TipoArchivo.DIRECTORY ||
            candidate.directory.parentFile != staging ||
            disk.kind(candidate.directory) != TipoArchivo.DIRECTORY
        ) throw ErrorOffline("storage_error")
        val destination = versionPath(candidate.manifest.version)
        if (disk.kind(destination) != TipoArchivo.MISSING) throw ErrorOffline("version_exists")
        disk.rename(candidate.directory, destination)
        syncDirectory(versions)
        return open(candidate.manifest.version)
    }

    fun discard(candidate: CandidatoGrafo) = safeRemove(candidate.directory)

    fun cleanup(state: EstadoGrafo) {
        if (disk.kind(versions) != TipoArchivo.DIRECTORY) return
        val protected = setOf(1, state.active, state.previous)
        for (entry in versions.listFiles().orEmpty()) {
            val version = entry.name.takeIf { it.matches(Regex("v[1-9][0-9]{0,9}")) }
                ?.drop(1)?.toIntOrNull() ?: continue
            if (version !in protected) safeRemove(entry)
        }
    }

    private fun newer(manifest: ManifestGrafo, state: EstadoGrafo) {
        if (state.locked) throw ErrorOffline("updates_locked")
        if (manifest.keyId == APK_KEY || manifest.version <= state.highest) throw ErrorOffline("replayed_version")
    }

    private fun versionPath(version: Int) = File(versions, "v$version")

    private fun newCandidate(): File {
        if (disk.kind(staging) != TipoArchivo.DIRECTORY) throw ErrorOffline("storage_error")
        return try {
            val dir = File.createTempFile("candidate-", ".part", staging)
            if (!dir.delete() || !dir.mkdir()) throw ErrorOffline("storage_error")
            dir
        } catch (_: java.io.IOException) {
            throw ErrorOffline("storage_error")
        }
    }

    private fun directory(file: File) {
        if (disk.kind(file) == TipoArchivo.MISSING && !file.mkdir()) throw ErrorOffline("storage_error")
        if (disk.kind(file) != TipoArchivo.DIRECTORY) throw ErrorOffline("storage_error")
    }

    private fun remove(file: File) {
        if (disk.kind(file) == TipoArchivo.DIRECTORY) {
            for (child in file.listFiles() ?: throw ErrorOffline("storage_error")) remove(child)
        }
        if (disk.kind(file) != TipoArchivo.MISSING && !file.delete()) throw ErrorOffline("storage_error")
    }

    private fun safeRemove(file: File) {
        try { remove(file) } catch (_: Exception) { /* Recovered on a subsequent startup. */ }
    }

    private fun syncDirectory(file: File) {
        try { disk.syncDirectory(file) } catch (_: Exception) { /* Some filesystems reject directory fsync. */ }
    }

    private fun read(file: File, max: Int): ByteArray {
        if (disk.kind(file) != TipoArchivo.FILE) throw ErrorOffline("graph_missing")
        return file.inputStream().use { bounded(it, max) }
    }

    private fun write(file: File, bytes: ByteArray) = write(file) { it.write(bytes) }

    private fun write(file: File, block: (FileOutputStream) -> Unit) {
        try {
            if (!file.createNewFile()) throw ErrorOffline("storage_error")
            FileOutputStream(file).use {
                block(it)
                it.fd.sync()
            }
        } catch (_: java.io.IOException) {
            throw ErrorOffline("storage_error")
        }
    }

    private fun matches(file: File, manifest: ManifestGrafo): Boolean {
        if (disk.kind(file) != TipoArchivo.FILE || file.length() != manifest.size) return false
        return file.inputStream().use { input ->
            val digest = MessageDigest.getInstance("SHA-256")
            val buffer = ByteArray(32768)
            while (true) {
                val count = input.read(buffer)
                if (count < 0) break
                digest.update(buffer, 0, count)
            }
            digest.hex() == manifest.sha256
        }
    }

    private fun copyTiles(dir: File, manifest: ManifestGrafo, input: InputStream, job: DescargaGrafo) {
        val digest = MessageDigest.getInstance("SHA-256")
        var count = 0L
        write(File(dir, "tiles.tar")) { output ->
            val buffer = ByteArray(32768)
            while (true) {
                job.check()
                val read = try { input.read(buffer) } catch (error: java.io.IOException) {
                    throw transferError(error, job)
                }
                if (read < 0) break
                count += read
                if (count > manifest.size) throw ErrorOffline("size_invalid")
                output.write(buffer, 0, read)
                digest.update(buffer, 0, read)
                job.received = count
            }
            if (count != manifest.size) throw ErrorOffline("size_invalid")
            job.phase = "verifying"
            if (digest.hex() != manifest.sha256) throw ErrorOffline("hash_invalid")
        }
    }
}

internal fun bounded(input: InputStream, max: Int, job: DescargaGrafo? = null): ByteArray {
    val buffer = ByteArray(1024)
    val output = ByteArrayOutputStream()
    while (true) {
        job?.check()
        val count = input.read(buffer)
        if (count < 0) break
        if (output.size() + count > max) throw ErrorOffline("size_invalid")
        output.write(buffer, 0, count)
    }
    return output.toByteArray()
}

internal fun MessageDigest.hex() = digest().joinToString("") { "%02x".format(it) }
