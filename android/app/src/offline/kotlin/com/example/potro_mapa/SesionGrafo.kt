package com.example.potro_mapa

internal interface ActorGrafo : AutoCloseable {
    fun route(request: String): String
}

/** Owns one actor. Call from the serial routing worker only. */
internal class SesionGrafo(
    private val repository: RepositorioGrafo,
    private val factory: (VersionGrafo) -> ActorGrafo,
    private val probe: (ActorGrafo, ManifestGrafo) -> Unit,
) {
    private var actor: ActorGrafo? = null
    private var closeFailed = false
    var graph: VersionGrafo? = null
        private set
    var state: EstadoGrafo? = null
        private set
    var recovery: String? = null
        private set

    fun initialize(cleanStaging: Boolean): ManifestGrafo {
        graph?.let { return it.manifest }
        if (closeFailed) throw ErrorOffline("native_failure")
        val recovered = repository.recover(cleanStaging)
        val initial = recovered.state
        state = initial
        recovery = recovered.reason ?: recovery
        var lastError: Exception = ErrorOffline("graph_missing")
        for (version in listOfNotNull(initial.active, initial.previous, 1).distinct()) {
            val opened = try {
                val available = if (version == 1) repository.installSeed() else repository.open(version)
                open(available)
                available
            } catch (error: Exception) {
                if (closeFailed) throw error
                lastError = error
                continue
            }
            try {
                if (version != initial.active) {
                    state = initial.recovered(version).also(repository::save)
                    recovery = if (version == initial.previous) "previous_recovered" else "apk_recovered"
                } else if (version == 1 && opened.installed && recovered.withPreviousState) {
                    recovery = "apk_recovered"
                }
                repository.retireLegacy()
                repository.cleanup(checkNotNull(state))
                return opened.manifest
            } catch (error: Exception) {
                close()
                throw error
            }
        }
        throw lastError
    }

    fun route(request: String): String =
        (actor ?: throw ErrorOffline("not_initialized")).route(request)

    fun activate(candidate: CandidatoGrafo) {
        val current = requireState()
        try {
            val target = repository.promote(candidate, current)
            replace(target, current.activated(target.manifest.version), null)
        } finally {
            repository.discard(candidate)
            repository.cleanup(requireState())
        }
    }

    fun rollback() {
        val current = requireState()
        val target = current.previous ?: throw ErrorOffline("rollback_unavailable")
        val version = if (target == 1) repository.installSeed() else repository.open(target)
        replace(version, current.activated(target), "local_rollback")
    }

    private fun replace(target: VersionGrafo, next: EstadoGrafo, reason: String?) {
        val old = graph ?: throw ErrorOffline("not_initialized")
        close()
        try {
            open(target)
            repository.save(next)
            state = next
            recovery = reason
        } catch (error: Exception) {
            close()
            try {
                open(old)
                recovery = "activation_reverted"
            } catch (_: Exception) {
                if (closeFailed) throw ErrorOffline("recovery_failed")
                initialize(cleanStaging = false)
                recovery = "activation_recovered"
            }
            if (error is ErrorOffline) throw error
            throw ErrorOffline("activation_failed")
        }
    }

    private fun requireState() = state ?: throw ErrorOffline("not_initialized")

    private fun open(version: VersionGrafo) {
        check(actor == null && !closeFailed)
        val candidate = try {
            factory(version)
        } catch (_: LinkageError) {
            throw ErrorOffline("native_link")
        } catch (_: Exception) {
            throw ErrorOffline("graph_probe_failed")
        }
        actor = candidate
        try {
            probe(candidate, version.manifest)
            graph = version
        } catch (_: Exception) {
            close()
            throw ErrorOffline("graph_probe_failed")
        } catch (_: LinkageError) {
            close()
            throw ErrorOffline("native_link")
        }
    }

    fun close() {
        if (closeFailed) throw ErrorOffline("native_failure")
        graph = null
        try {
            actor?.close()
        } catch (_: Exception) {
            closeFailed = true
            throw ErrorOffline("native_failure")
        } catch (_: LinkageError) {
            closeFailed = true
            throw ErrorOffline("native_link")
        } finally {
            actor = null
        }
    }
}
