package com.example.potro_mapa

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import org.json.JSONObject

internal class CanalRutasOffline(context: Context, engine: FlutterEngine) {
    private val ui = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "potro_mapa/rutas_offline")
    private val graph = GrafoOffline(context.applicationContext)
    private val session by lazy { SesionGrafo(graph.repository, graph::open, graph::probe) }
    @Volatile private var closed = false
    @Volatile private var download: DescargaGrafo? = null
    private var candidate: CandidatoGrafo? = null
    private var phase = "available"
    private var lastError: String? = null

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == "cancelGraphDownload") download?.cancel()
            worker.execute {
                if (closed) {
                    fail(result, "not_initialized")
                    return@execute
                }
                try {
                    handle(call, result)
                } catch (error: ErrorOffline) {
                    fail(result, error.code, error.engineCode)
                } catch (_: LinkageError) {
                    fail(result, "native_link")
                } catch (_: Exception) {
                    fail(result, "native_failure")
                }
            }
        }
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "initialize" -> reply(result, initialize().channelValues())
            "route" -> {
                val manifest = initialize()
                val raw = call.argument<String>("request") ?: throw ErrorOffline("invalid_request")
                checkRequest(raw, manifest)
                val json = session.route(raw)
                reply(result, JSONObject().put("response", json)
                    .put("graph", JSONObject(manifest.channelValues())).toString())
            }
            "graphStatus" -> {
                initialize()
                reply(result, status())
            }
            "downloadGraph" -> download(call.argument<String>("baseUrl"), result)
            "cancelGraphDownload" -> {
                download?.cancel()
                candidate?.let(graph.repository::discard)
                candidate = null
                if (download == null) {
                    phase = "available"
                    lastError = null
                }
                reply(result, status())
            }
            "activateGraph" -> change(result) {
                val prepared = candidate ?: throw ErrorOffline("candidate_missing")
                candidate = null
                session.activate(prepared)
            }
            "rollbackGraph" -> change(result, rollback = true, session::rollback)
            else -> ui.post { result.notImplemented() }
        }
    }

    private fun initialize(): ManifestGrafo {
        if (actorUnsafe) throw ErrorOffline("native_failure")
        if (owner != null && owner !== this) throw ErrorOffline("busy")
        owner = this
        val root = graph.root.path
        val clean = root !in recoveredRoots
        return session.initialize(clean).also { recoveredRoots.add(root) }
    }

    private fun download(url: String?, result: MethodChannel.Result) {
        if (!graph.labEnabled) throw ErrorOffline("distribution_disabled")
        checkIdle()
        if (candidate != null) throw ErrorOffline("candidate_pending")
        val source = FuenteHttpGrafo.lab(url ?: throw ErrorOffline("source_invalid"))
        initialize()
        val state = checkNotNull(session.state)
        val job = DescargaGrafo()
        download = job
        lastError = null
        downloader.execute {
            val outcome = runCatching { graph.repository.download(source, state, job) }
            worker.execute { finishDownload(job, outcome, result) }
        }
    }

    private fun finishDownload(
        job: DescargaGrafo,
        outcome: Result<CandidatoGrafo>,
        result: MethodChannel.Result,
    ) {
        download = null
        try {
            job.check()
            if (closed) throw ErrorOffline("cancelled")
            candidate = outcome.getOrThrow()
            phase = "prepared"
            reply(result, status())
        } catch (error: Exception) {
            outcome.getOrNull()?.let(graph.repository::discard)
            val code = try { transferError(error, job).code } catch (cancelled: ErrorOffline) { cancelled.code }
            phase = if (code == "cancelled") "available" else "error"
            lastError = code
            fail(result, code)
        }
    }

    private fun checkIdle() {
        if (download != null) throw ErrorOffline("busy")
    }

    private fun change(result: MethodChannel.Result, rollback: Boolean = false, block: () -> Unit) {
        checkIdle()
        initialize()
        phase = if (rollback) "recovering" else "activating"
        lastError = null
        try {
            block()
            phase = "updated"
            reply(result, status())
        } catch (error: Exception) {
            phase = "error"
            val code = (error as? ErrorOffline)?.code ?: "activation_failed"
            lastError = code
            fail(result, code)
        }
    }

    private fun status(): Map<String, Any?> {
        val job = download
        val state = session.state
        return mapOf(
            "phase" to (job?.phase ?: phase),
            "active" to session.graph?.manifest?.version,
            "previous" to state?.previous,
            "candidate" to candidate?.manifest?.version,
            "origin" to session.graph?.manifest?.channelValues()?.get("origin"),
            "canRollback" to (state?.previous != null),
            "distributionEnabled" to (graph.labEnabled && state?.locked != true),
            "received" to (job?.received ?: 0L),
            "total" to (job?.total ?: 0L),
            "recovery" to session.recovery,
            "error" to lastError,
        )
    }

    private fun reply(result: MethodChannel.Result, value: Any?) = ui.post {
        if (closed) result.error("not_initialized", null, null) else result.success(value)
    }

    private fun fail(result: MethodChannel.Result, code: String, details: Int? = null) =
        ui.post { result.error(code, null, details) }

    fun close() {
        if (closed) return
        closed = true
        channel.setMethodCallHandler(null)
        download?.cancel()
        worker.execute {
            download?.cancel()
            candidate?.let(graph.repository::discard)
            candidate = null
            try {
                session.close()
            } catch (_: ErrorOffline) {
                actorUnsafe = true
            } finally {
                if (owner === this) owner = null
            }
        }
    }

    private companion object {
        // Shared across Activity recreation. A previous actor closes before a new one starts.
        val worker = serialExecutor()
        val downloader = serialExecutor()
        val recoveredRoots = mutableSetOf<String>()
        var actorUnsafe = false
        var owner: CanalRutasOffline? = null

        fun serialExecutor() =
            ThreadPoolExecutor(0, 1, 30, TimeUnit.SECONDS, LinkedBlockingQueue())
    }
}
