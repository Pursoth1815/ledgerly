package com.pursoth.loopd.spikes

import android.Manifest
import android.content.Context
import android.provider.Telephony
import androidx.work.Data
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequest
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import com.pursoth.loopd.background.BackgroundJobWorker
import com.pursoth.loopd.background.IdleExit
import java.io.File
import java.time.Instant
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.concurrent.TimeUnit

/**
 * The background test (Phase 12, part 4): does Loopd wake four times a day
 * for three days on the owner's phone, with normal background jobs and no
 * icon, and do payment SMS still come as fast as before?
 *
 * Each check only writes down the time it ran. It passes when at least three
 * of the four checks each day run within an hour of their time.
 */
class BackgroundChecks(private val context: Context) {
    private val zone = ZoneId.systemDefault()

    fun start(report: Report) {
        val now = System.currentTimeMillis()
        val running = plannedFrom(read(context))
        if (running != null && now < running.last() + HOUR) {
            report("Already running since ${time(running.first())}. Nothing was changed.")
            return
        }
        val slots = slots(Instant.ofEpochMilli(now).atZone(zone))
        file(context).apply { parentFile?.mkdirs() }.writeText("start ${slots.first()}\n")
        val work = WorkManager.getInstance(context)
        slots.forEachIndexed { index, at ->
            val request = OneTimeWorkRequest.Builder(CheckWorker::class.java)
                .setInitialDelay(at - now, TimeUnit.MILLISECONDS)
                .setInputData(Data.Builder().putInt(CheckWorker.KEY_INDEX, index).build())
                // Lets IdleExit wait for it, like Loopd's own jobs.
                .addTag(BackgroundJobWorker.TAG)
                .build()
            work.enqueueUniqueWork("spike_check_$index", ExistingWorkPolicy.REPLACE, request).result.get()
        }
        report("Started. ${slots.size} checks, from ${time(slots.first())} to ${time(slots.last())}.")
        report("Use the phone as always. Nothing will show.")
    }

    fun results(report: Report) {
        val lines = read(context)
        val slots = plannedFrom(lines)
        if (slots == null) {
            report("Not started yet (tap button 19)")
            return
        }
        val now = System.currentTimeMillis()
        summary(slots, runsFrom(lines), now, zone).forEach(report)
        val start = slots.first()
        sms("3 days before", start - TimeUnit.DAYS.toMillis(DAYS.toLong()), start, report)
        if (now > start) sms("During the test", start, minOf(now, slots.last() + HOUR), report)
    }

    /** Payment SMS from [from] to [to]: how many Loopd heard as they came, and how long they took. */
    private fun sms(label: String, from: Long, to: Long, report: Report) {
        val spike = SmsSpike(context)
        if (!spike.hasPermission(Manifest.permission.READ_SMS)) {
            report("Payment SMS: not allowed (tap button 11)")
            return
        }
        var inbox = 0
        context.contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            arrayOf(Telephony.Sms.BODY),
            "${Telephony.Sms.DATE} >= ? AND ${Telephony.Sms.DATE} < ?",
            arrayOf("$from", "$to"),
            null,
        )?.use { while (it.moveToNext()) if (SmsSpike.looksTransactional(it.getString(0))) inbox++ }
        val log = SmsSpike.logFile(context).let { if (it.exists()) it.readLines() else emptyList() }
        report("Payment SMS, $label: ${smsLine(inbox, delays(log, from, to, zone))}")
    }

    private fun time(at: Long) = Instant.ofEpochMilli(at).atZone(zone).format(DAY_TIME)

    companion object {
        const val DAYS = 3
        const val PASS_PER_DAY = 3
        val HOURS = listOf(9, 13, 17, 21)
        private const val HOUR = 60 * 60_000L
        private val DAY_TIME = DateTimeFormatter.ofPattern("EEE d MMM HH:mm", Locale.US)
        private val STAMP = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss", Locale.US)
        private val SMS_LINE = Regex("""^(\S+ \S+) sms_received .*delay_s=(-?\d+) .*money=true$""")

        private fun file(context: Context) = File(context.noBackupFilesDir, "spikes/checks.log")

        private fun read(context: Context) = file(context).let { if (it.exists()) it.readLines() else emptyList() }

        /** Three whole days of checks, from the next 9:00. */
        fun slots(now: ZonedDateTime): List<Long> {
            val today = now.toLocalDate().atTime(HOURS.first(), 0).atZone(now.zone)
            val first = if (now.isBefore(today)) now.toLocalDate() else now.toLocalDate().plusDays(1)
            return List(DAYS) { first.plusDays(it.toLong()) }.flatMap { day ->
                HOURS.map { day.atTime(it, 0).atZone(now.zone).toInstant().toEpochMilli() }
            }
        }

        /** The test's checks, from its `start` line. */
        fun plannedFrom(lines: List<String>, zone: ZoneId = ZoneId.systemDefault()): List<Long>? {
            val first = lines.firstOrNull()?.removePrefix("start ")?.toLongOrNull() ?: return null
            return slots(Instant.ofEpochMilli(first).atZone(zone).minusMinutes(1))
        }

        /** When each check first ran; Android may run one twice. */
        fun runsFrom(lines: List<String>): Map<Int, Long> = buildMap {
            for (line in lines.drop(1)) {
                val (index, at) = line.split(' ').mapNotNull(String::toLongOrNull).takeIf { it.size == 2 } ?: continue
                putIfAbsent(index.toInt(), at)
            }
        }

        fun record(context: Context, index: Int) = file(context).appendText("$index ${System.currentTimeMillis()}\n")

        /** Every check with how late it ran, then each day's mark. */
        fun summary(slots: List<Long>, runs: Map<Int, Long>, now: Long, zone: ZoneId): List<String> {
            val lines = mutableListOf<String>()
            var failed = false
            var waiting = false
            slots.indices.chunked(HOURS.size).forEachIndexed { day, checks ->
                val onTime = checks.count { runs[it] != null && runs.getValue(it) - slots[it] <= HOUR }
                val open = checks.count { runs[it] == null && now <= slots[it] + HOUR }
                val mark = when {
                    onTime >= PASS_PER_DAY -> "PASS"
                    onTime + open < PASS_PER_DAY -> "FAIL".also { failed = true }
                    else -> "not finished".also { waiting = true }
                }
                lines += "Day ${day + 1}: $onTime of ${checks.size} within 1 hour · $mark"
                checks.forEach { index ->
                    val planned = Instant.ofEpochMilli(slots[index]).atZone(zone).format(DAY_TIME)
                    val ran = runs[index]
                    lines += "  $planned: " + when {
                        ran != null -> "ran ${Instant.ofEpochMilli(ran).atZone(zone).format(DAY_TIME)}, ${(ran - slots[index]) / 60_000} min late"
                        now < slots[index] -> "still to come"
                        else -> "has not run"
                    }
                }
            }
            lines += "Checks overall: ${if (failed) "FAIL" else if (waiting) "not finished" else "PASS"}"
            return lines
        }

        /** The delay in seconds of each payment SMS heard from [from] to [to]. */
        fun delays(log: List<String>, from: Long, to: Long, zone: ZoneId): List<Long> = log.mapNotNull { line ->
            val (stamp, delay) = SMS_LINE.find(line)?.destructured ?: return@mapNotNull null
            val at = LocalDateTime.parse(stamp, STAMP).atZone(zone).toInstant().toEpochMilli()
            delay.toLong().takeIf { at in from until to }
        }

        fun smsLine(inbox: Int, delays: List<Long>): String =
            "${delays.size} heard at once, $inbox in the inbox" +
                if (delays.isEmpty()) "" else " · usually ${median(delays)} s, slowest ${delays.max()} s"
    }
}

/** One check: writes down the time, then lets Loopd close, so HiOS has nothing to freeze. */
class CheckWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        IdleExit.poke(applicationContext)
        return try {
            BackgroundChecks.record(applicationContext, inputData.getInt(KEY_INDEX, -1))
            Result.success()
        } finally {
            IdleExit.poke(applicationContext)
        }
    }

    companion object {
        const val KEY_INDEX = "index"
    }
}
