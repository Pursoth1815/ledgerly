package com.pursoth.loopd.notices

import com.pursoth.loopd.bridge.NoticeAction
import com.pursoth.loopd.bridge.NoticeSetup
import com.pursoth.loopd.bridge.NoticeTone

/**
 * What a payment notification offers, with no Android types, so it is tested
 * on the JVM (screens N1 to N5; owner, 30 Nov 2026).
 */
object NoticeContent {
    /**
     * The button that works without opening Loopd, before Review. A question
     * has one only when Dart offers an [answer] ("Is this you?").
     */
    fun firstAction(tone: NoticeTone, answer: NoticeAction? = null): NoticeAction? = when (tone) {
        NoticeTone.READY -> NoticeAction.LOOKS_GOOD
        NoticeTone.REVIEW -> answer.takeIf { it != NoticeAction.DISMISS }
        else -> NoticeAction.DISMISS
    }

    /**
     * After Review: a payment, ready or to review, can be deleted from here
     * (owner, 6 Dec 2026). A card bill paid more is dismissed instead (B6).
     */
    fun lastAction(tone: NoticeTone, answer: NoticeAction? = null): NoticeAction? = when {
        tone == NoticeTone.REVIEW && answer == NoticeAction.DISMISS -> NoticeAction.DISMISS
        isSpending(tone) -> NoticeAction.DELETE
        else -> null
    }

    fun label(action: NoticeAction): String = when (action) {
        NoticeAction.LOOKS_GOOD -> "Looks Good"
        NoticeAction.DELETE -> "Delete"
        NoticeAction.DISMISS -> "Dismiss"
        NoticeAction.SELF_TRANSFER -> "Yes, self transfer"
    }

    /** The name Dart knows it by (`NoticeCommand.parse`). */
    fun wireName(action: NoticeAction): String = when (action) {
        NoticeAction.LOOKS_GOOD -> "looksGood"
        NoticeAction.DELETE -> "delete"
        NoticeAction.DISMISS -> "dismiss"
        NoticeAction.SELF_TRANSFER -> "selfTransfer"
    }

    /** What the job is told: the action, and random codes only. Null if anything is missing. */
    fun payload(action: String?, id: String?, version: String?): String? =
        if (listOf(action, id, version).any { it.isNullOrEmpty() || ':' in it }) null else "$action:$id:$version"

    /**
     * What to ask next. [granted] is Android's permission; [enabled] is also
     * false when the owner turned Loopd's notifications off in the settings.
     * The lock screen is explained only to someone who has just said Allow to
     * Loopd's question ([allowedHere]): Loopd can't tell whether it is already
     * on, and must not ask someone who set it up before (owner, 30 Nov 2026).
     */
    fun nextSetup(
        declared: Boolean,
        granted: Boolean,
        enabled: Boolean,
        askedPermission: Boolean,
        allowedHere: Boolean,
        explainedLockScreen: Boolean,
    ): NoticeSetup = when {
        !declared -> NoticeSetup.NONE
        !granted -> if (askedPermission) NoticeSetup.NONE else NoticeSetup.PERMISSION
        enabled && allowedHere && !explainedLockScreen -> NoticeSetup.LOCK_SCREEN
        else -> NoticeSetup.NONE
    }

    fun isSpending(tone: NoticeTone): Boolean = tone == NoticeTone.READY || tone == NoticeTone.REVIEW

    /** What happens to the group's summary (N4) when [count] payment notifications are left. */
    enum class SummaryChange { SHOW, KEEP, REMOVE }

    /**
     * Two or more: show it. One: leave it alone. Android removes every
     * notification in a group when the app removes the group's summary, so
     * removing it here took the last payment's notification with it (owner,
     * 2 Dec 2026). Android shows a group with one notification as that
     * notification on its own. None: remove it.
     */
    fun summaryChange(count: Int): SummaryChange = when {
        count >= 2 -> SummaryChange.SHOW
        count == 1 -> SummaryChange.KEEP
        else -> SummaryChange.REMOVE
    }

    /** The group's title and line (N4). */
    fun summary(tones: Collection<NoticeTone>): Pair<String, String> {
        val ready = tones.count { it == NoticeTone.READY }
        val review = tones.count { it == NoticeTone.REVIEW }
        val other = tones.size - ready - review
        val title = if (other == 0) "${tones.size} payments to confirm" else "${tones.size} to check"
        val parts = listOfNotNull(
            if (ready > 0) "$ready ready" else null,
            if (review > 0) "$review ${if (review == 1) "needs" else "need"} Review" else null,
            if (other > 0) "$other not spending" else null,
        )
        return title to parts.joinToString(" · ")
    }
}
