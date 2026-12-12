package com.pursoth.loopd.backup

import com.google.crypto.tink.StreamingAead
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.io.InputStream

/** Something a weekly run backs up, and where to read it again: a file path or a stored file's id. */
data class RunEntry(val name: String, val size: Long, val meta: Map<String, String>, val source: String)

/**
 * The weekly backup's run, written one part per call (ADR 0011), so Android
 * can stop it between parts and the next execution carries on.
 *
 * [start] takes the plan once: which pieces of which entries go into which
 * part, from the same database copy. Each [writeNext] writes the next part
 * and records it in [stateFile]. A part left half written by a stop is
 * discarded and written again. [finish] writes the index last. The state
 * holds no keys: the database copy's key is handed to [finish], and lives
 * only in the app's encrypted database until then.
 *
 * One run at a time. Times are UTC milliseconds.
 */
class ResumableBackup(
    private val stateFile: File,
    /** Opens an entry's plain bytes from its [RunEntry.source]; [BackupFailure.RUN_LOST] when it is gone. */
    private val open: (RunEntry) -> InputStream,
    private val maxPartBytes: Long = 64L * 1024 * 1024,
) {
    /** What is recorded after each step. */
    data class State(
        val run: RunInfo,
        val folderUri: String,
        /** Which backup key the parts are sealed with. */
        val keyId: String,
        val entries: List<RunEntry>,
        val plan: List<List<PlannedMember>>,
        val done: List<PartInfo>,
    ) {
        val left: Int get() = plan.size - done.size
    }

    /** The run in progress, or null. A damaged record counts as none. */
    fun state(): State? {
        if (!stateFile.exists()) return null
        return try {
            decode(JSONObject(stateFile.readText()))
        } catch (e: JSONException) {
            null
        } catch (e: IOException) {
            null
        }
    }

    /** Plans a new run over [entries], replacing any record. Returns how many parts it has. */
    fun start(run: RunInfo, folderUri: String, keyId: String, entries: List<RunEntry>): Int {
        val plan = BackupPlan.parts(entries.map { it.name to it.size }, maxPartBytes)
        save(State(run, folderUri, keyId, entries, plan, emptyList()))
        return plan.size
    }

    /**
     * Writes the next part of [runId] into [folder]; returns how many are
     * left. Fails with [BackupFailure.RUN_LOST] when the record is for
     * another run or another backup key, or what it reads is gone.
     */
    fun writeNext(runId: String, keyId: String, aead: StreamingAead, folder: BackupFolder): Int {
        val state = current(runId, keyId)
        if (state.left == 0) return 0
        val number = state.done.size + 1
        val name = BackupNames.part(runId, number)
        // Whatever a stopped execution left of this part is discarded.
        folder.delete(name)
        val part = try {
            EntryReader(state.entries.map { it.size }) { open(state.entries[it]) }.use { reader ->
                BackupWriter(aead, folder, maxPartBytes).writePart(runId, number, state.plan[number - 1], reader)
            }
        } catch (e: Throwable) {
            runCatching { folder.delete(name) }
            throw e
        }
        save(state.copy(done = state.done + part))
        return state.left - 1
    }

    /**
     * Once every part is written: the index, with [extraMeta] added to the
     * entries it names (the database copy's key). Writing it again replaces
     * it, so a finish cut short can be repeated.
     */
    fun finish(
        runId: String,
        keyId: String,
        aead: StreamingAead,
        folder: BackupFolder,
        wrap: PassphraseWrap,
        extraMeta: Map<String, Map<String, String>>,
    ): WrittenBackup {
        val state = current(runId, keyId)
        if (state.left > 0) throw BackupException(BackupFailure.WRITE_FAILED, "${state.left} parts are not written yet")
        val infos = BackupPlan.entryInfos(state.entries.map { Triple(it.name, it.size, it.meta + extraMeta[it.name].orEmpty()) }, state.plan)
        folder.delete(BackupNames.index(runId))
        return BackupWriter(aead, folder, maxPartBytes).writeIndex(state.run, state.done, infos, wrap)
    }

    /** Forgets the record once the app has recorded the run; its files stay. */
    fun end() {
        stateFile.delete()
    }

    /**
     * Gives run [runId] up: removes its parts and index from [folder] when it
     * can be reached (null: it cannot), then the record. A record of another
     * run is only forgotten: its files may be a finished backup.
     */
    fun abandon(runId: String, folder: (String) -> BackupFolder?) {
        val state = state()
        if (state != null && state.run.runId == runId) {
            runCatching {
                folder(state.folderUri)?.let { target ->
                    val names = state.plan.indices.map { BackupNames.part(state.run.runId, it + 1) } + BackupNames.index(state.run.runId)
                    for (name in names) target.delete(name)
                }
            }
        }
        stateFile.delete()
    }

    private fun current(runId: String, keyId: String): State {
        val state = state() ?: throw BackupException(BackupFailure.RUN_LOST, "No run in progress")
        if (state.run.runId != runId) throw BackupException(BackupFailure.RUN_LOST, "Another run is in progress")
        if (state.keyId != keyId) throw BackupException(BackupFailure.RUN_LOST, "The backup key changed")
        return state
    }

    /** Written whole, then renamed over the old record, so a stop never leaves half of one. */
    private fun save(state: State) {
        stateFile.parentFile?.mkdirs()
        val temp = File(stateFile.path + ".tmp")
        temp.writeText(encode(state).toString())
        if (!temp.renameTo(stateFile)) {
            temp.delete()
            throw IOException("The run's record could not be saved")
        }
    }

    private companion object {
        fun encode(s: State): JSONObject = JSONObject()
            .put("runId", s.run.runId)
            .put("createdAt", s.run.createdAt)
            .put("appVersion", s.run.appVersion)
            .put("schemaVersion", s.run.schemaVersion)
            .put("folderUri", s.folderUri)
            .put("keyId", s.keyId)
            .put(
                "entries",
                JSONArray(
                    s.entries.map {
                        JSONObject().put("name", it.name).put("size", it.size).put("meta", JSONObject(it.meta)).put("source", it.source)
                    },
                ),
            )
            .put(
                "plan",
                JSONArray(
                    s.plan.map { part ->
                        JSONArray(
                            part.map { JSONObject().put("entry", it.entry).put("member", it.member).put("offset", it.offset).put("size", it.size) },
                        )
                    },
                ),
            )
            .put("done", JSONArray(s.done.map { JSONObject().put("name", it.name).put("size", it.size).put("sha256", it.sha256) }))

        fun decode(o: JSONObject): State {
            fun <T> JSONArray.list(item: (Int) -> T): List<T> = (0 until length()).map(item)
            val entries = o.getJSONArray("entries").list { i ->
                val e = o.getJSONArray("entries").getJSONObject(i)
                val meta = e.getJSONObject("meta")
                RunEntry(e.getString("name"), e.getLong("size"), meta.keys().asSequence().associateWith { meta.getString(it) }, e.getString("source"))
            }
            val planArray = o.getJSONArray("plan")
            val plan = planArray.list { p ->
                val part = planArray.getJSONArray(p)
                part.list { m ->
                    part.getJSONObject(m).let { PlannedMember(it.getInt("entry"), it.getString("member"), it.getLong("offset"), it.getLong("size")) }
                }
            }
            val doneArray = o.getJSONArray("done")
            val done = doneArray.list { d -> doneArray.getJSONObject(d).let { PartInfo(it.getString("name"), it.getLong("size"), it.getString("sha256")) } }
            val run = RunInfo(o.getString("runId"), o.getLong("createdAt"), o.getString("appVersion"), o.getInt("schemaVersion"))
            return State(run, o.getString("folderUri"), o.getString("keyId"), entries, plan, done)
        }
    }
}
