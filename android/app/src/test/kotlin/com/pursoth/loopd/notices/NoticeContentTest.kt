package com.pursoth.loopd.notices

import com.pursoth.loopd.bridge.NoticeAction
import com.pursoth.loopd.bridge.NoticeSetup
import com.pursoth.loopd.bridge.NoticeTone
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** What each payment notification offers (screens N1 to N5). */
class NoticeContentTest {
    @Test
    fun `only a ready payment can be saved, and any payment deleted`() {
        for (tone in NoticeTone.entries) {
            val actions = listOfNotNull(NoticeContent.firstAction(tone), NoticeContent.lastAction(tone))
            val expected = when (tone) {
                NoticeTone.READY -> listOf(NoticeAction.LOOKS_GOOD, NoticeAction.DELETE)
                NoticeTone.REVIEW -> listOf(NoticeAction.DELETE)
                else -> listOf(NoticeAction.DISMISS)
            }
            assertEquals(tone.name, expected, actions)
        }
    }

    @Test
    fun `a question shows the answer Dart offers, and nothing else does`() {
        assertEquals(NoticeAction.SELF_TRANSFER, NoticeContent.firstAction(NoticeTone.REVIEW, NoticeAction.SELF_TRANSFER))
        assertEquals(NoticeAction.LOOKS_GOOD, NoticeContent.firstAction(NoticeTone.READY, NoticeAction.SELF_TRANSFER))
        assertEquals(NoticeAction.DISMISS, NoticeContent.firstAction(NoticeTone.TRANSFER, NoticeAction.SELF_TRANSFER))
        assertEquals("Yes, self transfer", NoticeContent.label(NoticeAction.SELF_TRANSFER))
        assertEquals("selfTransfer", NoticeContent.wireName(NoticeAction.SELF_TRANSFER))
    }

    @Test
    fun `a card bill paid more shows Review and Dismiss, and no Delete (B6)`() {
        val actions = listOfNotNull(
            NoticeContent.firstAction(NoticeTone.REVIEW, NoticeAction.DISMISS),
            NoticeContent.lastAction(NoticeTone.REVIEW, NoticeAction.DISMISS),
        )
        assertEquals(listOf(NoticeAction.DISMISS), actions)
        assertEquals(NoticeAction.DELETE, NoticeContent.lastAction(NoticeTone.REVIEW, NoticeAction.SELF_TRANSFER))
    }

    @Test
    fun `the group's summary stays while one notification is left, so that one is not removed with it`() {
        assertEquals(NoticeContent.SummaryChange.REMOVE, NoticeContent.summaryChange(0))
        assertEquals(NoticeContent.SummaryChange.KEEP, NoticeContent.summaryChange(1))
        for (count in 2..12) assertEquals(NoticeContent.SummaryChange.SHOW, NoticeContent.summaryChange(count))
    }

    @Test
    fun `the button says only Looks Good`() = assertEquals("Looks Good", NoticeContent.label(NoticeAction.LOOKS_GOOD))

    @Test
    fun `the payload is the action and codes, or nothing`() {
        assertEquals("looksGood:ab12:9f", NoticeContent.payload("looksGood", "ab12", "9f"))
        assertNull(NoticeContent.payload("looksGood", null, "9f"))
        assertNull(NoticeContent.payload("looksGood", "", "9f"))
        assertNull(NoticeContent.payload("looksGood", "a:b", "9f"))
    }

    @Test
    fun `each setup step is asked once, and the lock screen only after Allow in Loopd`() {
        fun next(
            declared: Boolean = true,
            granted: Boolean = true,
            enabled: Boolean = granted,
            asked: Boolean = true,
            allowedHere: Boolean = true,
            explained: Boolean = false,
        ) = NoticeContent.nextSetup(declared, granted, enabled, asked, allowedHere, explained)
        assertEquals(NoticeSetup.NONE, next(declared = false))
        assertEquals(NoticeSetup.PERMISSION, next(granted = false, asked = false, allowedHere = false))
        assertEquals(NoticeSetup.NONE, next(granted = false, allowedHere = false))
        assertEquals(NoticeSetup.LOCK_SCREEN, next())
        // Already allowed before, or allowed in the phone's settings.
        assertEquals(NoticeSetup.NONE, next(asked = false, allowedHere = false))
        assertEquals(NoticeSetup.NONE, next(allowedHere = false))
        assertEquals(NoticeSetup.NONE, next(enabled = false))
        assertEquals(NoticeSetup.NONE, next(explained = true))
    }

    @Test
    fun `the group counts what is ready, needs Review and is not spending`() {
        assertEquals(
            "3 payments to confirm" to "1 ready · 2 need Review",
            NoticeContent.summary(listOf(NoticeTone.READY, NoticeTone.REVIEW, NoticeTone.REVIEW)),
        )
        assertEquals(
            "3 to check" to "1 needs Review · 2 not spending",
            NoticeContent.summary(listOf(NoticeTone.REVIEW, NoticeTone.CASH, NoticeTone.MONEY_IN)),
        )
    }
}
