package com.example.potro_mapa

import java.io.ByteArrayInputStream
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.StandardCopyOption.ATOMIC_MOVE
import java.nio.file.StandardCopyOption.REPLACE_EXISTING
import java.security.KeyPairGenerator
import java.security.MessageDigest
import java.security.Signature
import java.security.spec.ECGenParameterSpec
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class GrafoRepositoryTest {
    @get:Rule val temp = TemporaryFolder()

    private val tiles = ByteArray(512) { it.toByte() }
    private val hash = MessageDigest.getInstance("SHA-256").apply { update(tiles) }.hex()
    private val pair = KeyPairGenerator.getInstance("EC").apply {
        initialize(ECGenParameterSpec("secp256r1"))
    }.generateKeyPair()
    private val trust = ConfianzaGrafo(mapOf(LAB_KEY to ConfianzaGrafo.publicKey(pair.public.encoded)))

    private fun manifest(
        version: Int = 2,
        key: String = LAB_KEY,
        digest: String = hash,
        size: Int = 512,
    ) = """{
        "schema":1,"graph_id":"potro-campus","version":$version,"engine":"valhalla",
        "generator":"3.9.3","wrapper":"0.6.6","native":"3.9.2","profile":"pedestrian",
        "bbox":[-100,19,-98,21],"key_id":"$key",
        "probe":{"from":[-99,20],"to":[-99,20.01]},
        "artifact":{"name":"tiles.tar","size":$size,"sha256":"$digest"}
    }""".toByteArray()

    private fun sign(bytes: ByteArray) = Signature.getInstance("SHA256withECDSA").run {
        initSign(pair.private)
        update(bytes)
        sign()
    }

    private fun source(
        bytes: ByteArray = manifest(),
        signature: ByteArray = sign(bytes),
        content: () -> InputStream = { tiles.inputStream() },
    ) = FuenteGrafo { name, _, _ ->
        when (name) {
            "manifest.json" -> bytes.inputStream()
            "manifest.sig" -> signature.inputStream()
            "tiles.tar" -> content()
            else -> error(name)
        }
    }

    private class TestDisk : DiscoGrafo {
        var failCommit = false
        var space = Long.MAX_VALUE

        override fun kind(file: File): TipoArchivo = when {
            Files.isRegularFile(file.toPath(), NOFOLLOW_LINKS) -> TipoArchivo.FILE
            Files.isDirectory(file.toPath(), NOFOLLOW_LINKS) -> TipoArchivo.DIRECTORY
            Files.exists(file.toPath(), NOFOLLOW_LINKS) -> TipoArchivo.OTHER
            else -> TipoArchivo.MISSING
        }
        override fun rename(from: File, to: File) {
            if (failCommit && to.name == "state.json") throw IOException("injected")
            Files.move(from.toPath(), to.toPath(), ATOMIC_MOVE, REPLACE_EXISTING)
        }
        override fun syncDirectory(file: File) = Unit
        override fun usableSpace(dir: File) = space
    }

    private inner class Scenario {
        val root = temp.newFolder()
        val legacy = temp.newFolder()
        val disk = TestDisk()
        var fail = 0
        var openActors = 0
        val repo = RepositorioGrafo(root, disk, { name ->
            when (name) {
                "manifest.json" -> manifest(1, APK_KEY).inputStream()
                "tiles.tar" -> tiles.inputStream()
                else -> error(name)
            }
        }, trust, legacy, hash)

        val session = session()

        fun session() = SesionGrafo(repo, { graph ->
            check(openActors++ == 0)
            object : ActorGrafo {
                override fun route(request: String) = graph.manifest.version.toString()
                override fun close() { openActors-- }
            }
        }, { actor, manifest ->
            check(actor.route("probe") == manifest.version.toString())
            check(fail != manifest.version)
        })

        fun candidate(version: Int = 2) =
            repo.download(source(manifest(version)), checkNotNull(session.state), DescargaGrafo())
    }

    private fun fails(code: String, block: () -> Unit) {
        try {
            block()
            fail("Expected $code")
        } catch (error: ErrorOffline) {
            assertEquals(code, error.code)
        }
    }

    @Test fun manifestTypesAndCompatibility() {
        val valid = manifest()
        assertEquals(2, ManifestGrafo.parse(valid).version)
        for ((from, to, code) in listOf(
            Triple("\"schema\":1", "\"schema\":2", "graph_incompatible"),
            Triple("\"engine\":\"valhalla\",", "", "manifest_invalid"),
            Triple("-100,19,-98,21", "-181,19,-98,21", "manifest_invalid"),
            Triple("potro-campus", "../outside", "manifest_invalid"),
            Triple("tiles.tar", "../tiles.tar", "manifest_invalid"),
            Triple("\"version\":2", "\"version\":\"2\"", "manifest_invalid"),
            Triple("\"schema\":1", "\"schema\":1,\"schema\":1", "manifest_invalid"),
            Triple("\"native\":\"3.9.2\"", "\"native\":\"3.9.3\"", "graph_incompatible"),
            Triple("-99,20.01", "-110,20.01", "manifest_invalid"),
        )) fails(code) { ManifestGrafo.parse(valid.decodeToString().replace(from, to).toByteArray()) }
    }

    @Test fun authenticatesExactBytesAndRejectsUnknownKeys() {
        val bytes = manifest()
        val signature = sign(bytes)
        trust.verify(ManifestGrafo.parse(bytes), bytes, signature)
        val changed = bytes + ' '.code.toByte()
        fails("signature_invalid") { trust.verify(ManifestGrafo.parse(changed), changed, signature) }
        val unknown = manifest(key = "unknown")
        fails("unknown_key") { trust.verify(ManifestGrafo.parse(unknown), unknown, sign(unknown)) }
    }

    @Test fun installsBundledSeedAndMigratesOldDirectory() {
        val s = Scenario()
        File(s.legacy, "tiles.tar").writeBytes(tiles)
        assertEquals(1, s.session.initialize(true).version)
        assertEquals("legacy_migrated", s.session.recovery)
        assertFalse(File(s.legacy, "tiles.tar").exists())
        assertTrue(File(s.root, "versions/v1/tiles.tar").isFile)
        assertEquals("1", s.session.route("route"))
        assertEquals(1, s.session.initialize(true).version)
        assertEquals(1, s.openActors)
    }

    @Test fun commitsPersistsAndRollsBackWithoutResettingWatermark() {
        val s = Scenario()
        s.session.initialize(true)
        s.session.activate(s.candidate())
        assertEquals("2", s.session.route("route"))
        s.session.close()
        val next = s.session()
        assertEquals(2, next.initialize(true).version)
        next.rollback()
        assertEquals("local_rollback", next.recovery)
        assertEquals("1", next.route("route"))
        fails("replayed_version") { s.repo.download(source(), checkNotNull(next.state), DescargaGrafo()) }
        next.rollback()
        assertEquals("2", next.route("route"))
    }

    @Test fun rejectsSizeHashSpaceAndDamagedPreparedCandidate() {
        val s = Scenario()
        s.session.initialize(true)
        val state = checkNotNull(s.session.state)
        fails("size_invalid") {
            s.repo.download(source(content = { ByteArrayInputStream(tiles.copyOf(511)) }), state, DescargaGrafo())
        }
        fails("hash_invalid") {
            s.repo.download(source(manifest(digest = "0".repeat(64))), state, DescargaGrafo())
        }
        s.disk.space = 0
        fails("space_low") { s.candidate() }
        s.disk.space = Long.MAX_VALUE
        val candidate = s.candidate()
        File(candidate.directory, "tiles.tar").writeBytes(ByteArray(512))
        fails("graph_corrupt") { s.session.activate(candidate) }
        assertEquals("1", s.session.route("route"))
        assertTrue(File(s.root, "staging").list().orEmpty().isEmpty())
    }

    @Test fun routesDuringDownloadAndCancellationLeavesActiveUntouched() {
        val s = Scenario()
        s.session.initialize(true)
        val state = checkNotNull(s.session.state)
        val ready = CountDownLatch(1)
        val continueReading = CountDownLatch(1)
        val job = DescargaGrafo()
        val executor = Executors.newSingleThreadExecutor()
        try {
            val future = executor.submit {
                fails("cancelled") {
                    s.repo.download(source(content = {
                        ready.countDown()
                        check(continueReading.await(5, TimeUnit.SECONDS))
                        tiles.inputStream()
                    }), state, job)
                }
            }
            assertTrue(ready.await(5, TimeUnit.SECONDS))
            assertEquals("1", s.session.route("route"))
            job.cancel()
            continueReading.countDown()
            future.get(5, TimeUnit.SECONDS)
            assertTrue(File(s.root, "staging").list().orEmpty().isEmpty())
            assertEquals(1, s.session.state?.active)
        } finally {
            continueReading.countDown()
            executor.shutdownNow()
        }
    }

    @Test fun interruptedStreamThenRetryKeepsActive() {
        val s = Scenario()
        s.session.initialize(true)
        fails("download_failed") {
            s.repo.download(source(content = {
                object : InputStream() {
                    private var calls = 0
                    override fun read(): Int = if (calls++ == 0) 42 else throw IOException("interrupted")
                }
            }), checkNotNull(s.session.state), DescargaGrafo())
        }
        assertTrue(File(s.root, "staging").list().orEmpty().isEmpty())
        s.session.activate(s.candidate())
        assertEquals("2", s.session.route("route"))
    }

    @Test fun probeOrStateWriteFailureReopensOldActor() {
        val s = Scenario()
        s.session.initialize(true)
        s.fail = 2
        fails("graph_probe_failed") { s.session.activate(s.candidate()) }
        assertEquals("activation_reverted", s.session.recovery)
        assertEquals("1", s.session.route("route"))
        s.fail = 0
        s.disk.failCommit = true
        fails("activation_failed") { s.session.activate(s.candidate()) }
        assertEquals("1", s.session.route("route"))
        s.disk.failCommit = false
        s.session.close()
        val next = s.session()
        assertEquals(1, next.initialize(true).version)
        assertFalse(File(s.root, "state.tmp").exists())
    }

    @Test fun restartDropsPromotedButUncommittedGraphAndAbandonedStage() {
        val s = Scenario()
        s.session.initialize(true)
        s.repo.promote(s.candidate(), checkNotNull(s.session.state))
        File(s.root, "staging/abandoned.part").writeText("partial")
        s.session.close()
        assertEquals(1, s.session().initialize(true).version)
        assertFalse(File(s.root, "versions/v2").exists())
        assertTrue(File(s.root, "staging").list().orEmpty().isEmpty())
    }

    @Test fun corruptStateRestoresCommittedBackupAndLocksRemoteVersions() {
        val s = Scenario()
        s.session.initialize(true)
        s.session.activate(s.candidate(2))
        s.session.activate(s.candidate(3))
        s.session.close()
        File(s.root, "state.json").writeText("{")
        val next = s.session()
        assertEquals(2, next.initialize(true).version)
        assertEquals("state_rebuilt_updates_locked", next.recovery)
        fails("updates_locked") { s.repo.download(source(manifest(4)), checkNotNull(next.state), DescargaGrafo()) }
    }

    @Test fun missingActiveUsesPreviousAndCorruptActiveCanRecoverFromApk() {
        val s = Scenario()
        s.session.initialize(true)
        s.session.activate(s.candidate(2))
        s.session.activate(s.candidate(3))
        s.session.close()
        assertTrue(File(s.root, "versions/v3/tiles.tar").delete())
        val next = s.session()
        assertEquals(2, next.initialize(true).version)
        assertEquals("previous_recovered", next.recovery)
        next.close()
        File(s.root, "versions/v2/tiles.tar").writeBytes(ByteArray(512))
        val seed = s.session()
        assertEquals(1, seed.initialize(true).version)
        assertEquals("apk_recovered", seed.recovery)
        assertEquals(3, seed.state?.highest)
    }

    @Test fun repairsDamagedBundledVersionAndReportsRecovery() {
        val s = Scenario()
        s.session.initialize(true)
        s.session.close()
        File(s.root, "versions/v1/tiles.tar").writeBytes(ByteArray(512))
        val restart = s.session()
        assertEquals(1, restart.initialize(true).version)
        assertEquals("apk_recovered", restart.recovery)
        assertArrayEquals(tiles, File(s.root, "versions/v1/tiles.tar").readBytes())
    }

    @Test fun keepsSeedAndTwoProtectedVersionsAndNeverFollowsSymlink() {
        val s = Scenario()
        s.session.initialize(true)
        for (version in 2..4) s.session.activate(s.candidate(version))
        assertEquals(setOf("v1", "v3", "v4"), File(s.root, "versions").list().orEmpty().toSet())
        val outside = temp.newFolder()
        val sentinel = File(outside, "sentinel").apply { writeText("keep") }
        Files.createSymbolicLink(File(s.root, "versions/v9").toPath(), outside.toPath())
        s.repo.cleanup(checkNotNull(s.session.state))
        assertEquals("keep", sentinel.readText())
        Files.createSymbolicLink(File(s.root, "versions/v3/manifest.sig").apply { delete() }.toPath(),
            sentinel.toPath())
        fails("graph_missing") { s.session.rollback() }
        assertEquals("4", s.session.route("route"))
    }

    @Test fun labSourceRejectsRedirectableOrExternalDestinations() {
        FuenteHttpGrafo.lab("http://127.0.0.1:8090/lab/")
        for (url in listOf(
            "http://localhost:8090/", "https://example.com:8090/", "http://127.0.0.1:8090/%2e%2e/",
            "http://127.0.0.1:8090/?redirect=1", "http://evil@127.0.0.1:8090/",
        )) fails("source_invalid") { FuenteHttpGrafo.lab(url) }
    }
}
