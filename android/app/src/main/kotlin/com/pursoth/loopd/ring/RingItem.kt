package com.pursoth.loopd.ring

import com.pursoth.loopd.bills.BillRecord
import com.pursoth.loopd.documents.DocumentRecord
import com.pursoth.loopd.journeys.BookByRecord
import com.pursoth.loopd.tasks.TaskNotices
import com.pursoth.loopd.tasks.TaskRecord
import com.pursoth.loopd.tasks.TaskRules
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import org.json.JSONObject

/** What rings, in its module's colour (mockup 43). */
enum class RingKind(val colour: Int) {
    TASK(0xFF60A5FA.toInt()),
    PAYMENT(0xFF34D399.toInt()),
    TRIP(0xFF8F98FF.toInt()),
    BILL(0xFFC4A5FF.toInt()),
    DOCUMENT(0xFF7C9BFF.toInt()),
}

/**
 * A reminder while it rings (mockup 43): what the alarm screen, which shows
 * over the lock screen, and the strip at the top of an unlocked phone say.
 */
data class RingItem(
    val kind: RingKind,
    /** The reminder's key in its own keeper. */
    val key: String,
    /** When it began to ring, ms since 1970. */
    val at: Long,
    /** In large type on the alarm screen. Nothing private: the phone may be locked. */
    val title: String,
    /** A small line above and below it. */
    val above: String? = null,
    val below: String? = null,
    /** The ticket's lower half: when booking opens, and how soon. */
    val opens: String? = null,
    val soon: String? = null,
    /** The strip's line, seen only on an unlocked phone. */
    val seen: String,
    /** When Snooze brings it back (ms since 1970), from a tap at [at]; and its words. */
    val snoozeMinutes: Int,
    val snoozeAt: Long? = null,
    val snoozeText: String,
    /** "Done" or "Paid"; null when there is nothing to tick. */
    val act: String? = null,
) {
    val endsAt: Long get() = at + RING_MILLIS

    fun toJson(): String = JSONObject()
        .put("kind", kind.name)
        .put("key", key)
        .put("at", at)
        .put("title", title)
        .put("seen", seen)
        .put("snoozeMinutes", snoozeMinutes)
        .put("snoozeText", snoozeText)
        .putOpt("above", above)
        .putOpt("below", below)
        .putOpt("opens", opens)
        .putOpt("soon", soon)
        .putOpt("snoozeAt", snoozeAt)
        .putOpt("act", act)
        .toString()

    companion object {
        /** It rings for a minute, then leaves its notification. */
        const val RING_MILLIS = 60_000L

        /** Snooze for everything but tasks, which have their own setting. */
        const val SNOOZE_MINUTES = 10

        fun fromJson(text: String?): RingItem? {
            val json = runCatching { JSONObject(text ?: return null) }.getOrNull() ?: return null
            fun words(name: String) = if (json.has(name)) json.getString(name) else null
            return RingItem(
                kind = RingKind.valueOf(json.getString("kind")),
                key = json.getString("key"),
                at = json.getLong("at"),
                title = json.getString("title"),
                above = words("above"),
                below = words("below"),
                opens = words("opens"),
                soon = words("soon"),
                seen = json.getString("seen"),
                snoozeMinutes = json.getInt("snoozeMinutes"),
                snoozeAt = if (json.has("snoozeAt")) json.getLong("snoozeAt") else null,
                snoozeText = json.getString("snoozeText"),
                act = words("act"),
            )
        }

        fun of(record: TaskRecord, rules: TaskRules, now: Long): RingItem {
            val due = record.text.lineSequence().first()
            return if (record.payment) {
                RingItem(
                    kind = RingKind.PAYMENT,
                    key = record.key,
                    at = now,
                    title = record.title,
                    // Only past midnight when quiet hours held it to the morning.
                    above = if (due.endsWith("yesterday")) "Was due yesterday" else "Due today",
                    below = "Unlock to see the amount",
                    seen = "${record.title} · $due",
                    snoozeMinutes = rules.snoozeMinutes,
                    snoozeText = TaskNotices.snoozeText(rules.snoozeMinutes),
                    act = "Paid",
                )
            } else {
                RingItem(
                    kind = RingKind.TASK,
                    key = record.key,
                    at = now,
                    title = record.title,
                    // Said only when it rings before its time, or after.
                    below = due.takeUnless { it == "Due today at %02d:%02d".format(record.minute / 60, record.minute % 60) },
                    seen = record.title,
                    snoozeMinutes = rules.snoozeMinutes,
                    snoozeText = TaskNotices.snoozeText(rules.snoozeMinutes),
                    act = "Done",
                )
            }
        }

        fun of(record: BookByRecord, now: Long, zone: ZoneId): RingItem {
            val opensAt = LocalDate.parse(record.date).atStartOfDay(zone).plusMinutes(record.opens.toLong()).toInstant().toEpochMilli()
            // To the nearest minute: an alarm can come a few seconds late.
            val minutes = ((opensAt - now + 30_000) / 60_000).toInt()
            val before = minutes in 1..60
            return RingItem(
                kind = RingKind.TRIP,
                key = record.tripId,
                at = now,
                title = record.ask,
                above = record.about,
                opens = clock(record.opens),
                soon = when {
                    minutes == 1 -> "in 1 minute"
                    before -> "in $minutes minutes"
                    minutes > 60 -> null
                    else -> "open now"
                },
                seen = record.title,
                snoozeMinutes = SNOOZE_MINUTES,
                // Before it opens, the next ring is the moment it does.
                snoozeAt = opensAt.takeIf { before },
                snoozeText = if (before) "until ${clock(record.opens).substringBefore(' ')}" else "$SNOOZE_MINUTES min",
            )
        }

        fun of(record: BillRecord, now: Long) = RingItem(
            kind = RingKind.BILL,
            key = record.accountId,
            at = now,
            title = "Card bill due today",
            seen = record.title,
            snoozeMinutes = SNOOZE_MINUTES,
            snoozeText = "$SNOOZE_MINUTES min",
        )

        fun of(record: DocumentRecord, now: Long, zone: ZoneId) = RingItem(
            kind = RingKind.DOCUMENT,
            key = record.documentId,
            at = now,
            title = "Document expires soon",
            below = "Unlock to see which",
            seen = record.title(Instant.ofEpochMilli(now).atZone(zone).toLocalDate()),
            snoozeMinutes = SNOOZE_MINUTES,
            snoozeText = "$SNOOZE_MINUTES min",
        )

        /** "6:00 pm", from minutes after midnight. */
        fun clock(minute: Int): String {
            val hour = minute / 60
            return "%d:%02d %s".format(if (hour % 12 == 0) 12 else hour % 12, minute % 60, if (hour < 12) "am" else "pm")
        }
    }
}
