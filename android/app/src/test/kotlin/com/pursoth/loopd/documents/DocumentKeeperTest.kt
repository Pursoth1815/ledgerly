package com.pursoth.loopd.documents

import com.pursoth.loopd.journeys.Stage
import java.time.LocalDateTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** A Vault document's expiry reminder (mockup V10), on a fake clock. Made-up documents and dates. */
class DocumentKeeperTest {
    private val zone = ZoneId.of("Asia/Kolkata")

    private fun at(month: Int, day: Int, hour: Int, minute: Int = 0) =
        LocalDateTime.of(2026, month, day, hour, minute).atZone(zone).toInstant().toEpochMilli()

    private var now = at(12, 11, 12)
    private var exact = true
    private var boot = 1
    private val store = FakeStore()
    private val output = FakeOutput()
    private val keeper = DocumentKeeper(store, output, { now }, { zone }, { exact }, { boot })

    /** Bike insurance, expiring on [expires]; its reminder day is 14 days before. */
    private fun document(
        id: String = "bike",
        expires: String = "2027-01-02",
        date: String = java.time.LocalDate.parse(expires).minusDays(14).toString(),
        name: String = "Bike insurance policy",
    ) = DocumentRecord(
        documentId = id,
        date = date,
        expires = expires,
        minute = 9 * 60,
        name = name,
        expiresText = "2 Jan",
        version = name,
    )

    private fun fireAt(time: Long) {
        now = time
        keeper.refresh()
    }

    @Test
    fun `it comes once, at 9 am 14 days before, with an alarm clock`() {
        keeper.sync(listOf(document()))
        assertEquals(at(12, 19, 9), output.alarms["bike"])
        assertEquals(true, output.exactAlarms["bike"])
        assertTrue(output.drawn.isEmpty())

        fireAt(at(12, 19, 9))
        assertEquals(listOf("bike alert"), output.drawn)
        assertEquals("Bike insurance policy expires in 14 days", output.titles["bike"])
        assertEquals("It expires on 2 Jan. Renew it, then add the new copy to the Vault.", output.texts["bike"])
        // Then only an ordinary alarm, to take it away when it expires.
        assertEquals(LocalDateTime.of(2027, 1, 3, 0, 0).atZone(zone).toInstant().toEpochMilli(), output.alarms["bike"])
        assertEquals(false, output.exactAlarms["bike"])
    }

    @Test
    fun `snoozed it rings again, and stopped it stays gone`() {
        keeper.sync(listOf(document()))
        fireAt(at(12, 19, 9))
        keeper.snooze("bike", at(12, 19, 9, 10))
        assertFalse("bike" in output.showing())
        fireAt(at(12, 19, 9, 10))
        assertEquals(listOf("bike alert", "bike alert"), output.drawn)
        keeper.stop("bike")
        keeper.sync(listOf(document()))
        fireAt(at(12, 20, 9))
        assertEquals(2, output.drawn.size)
        assertEquals(Stage.GONE, store.records.single().stage)
    }

    @Test
    fun `without exact alarms it comes 10 minutes earlier`() {
        exact = false
        keeper.sync(listOf(document()))
        assertEquals(at(12, 19, 8, 50), output.alarms["bike"])
    }

    @Test
    fun `a date fewer than 14 days away comes the next morning, and stays on that day`() {
        keeper.sync(listOf(document(expires = "2026-12-20")))
        assertEquals(at(12, 12, 9), output.alarms["bike"])
        // Opened again the next morning, before 9: the day does not move on.
        now = at(12, 12, 8)
        keeper.sync(listOf(document(expires = "2026-12-20")))
        assertEquals(at(12, 12, 9), output.alarms["bike"])
        fireAt(at(12, 12, 9))
        assertEquals("Bike insurance policy expires in 8 days", output.titles["bike"])
    }

    @Test
    fun `an expiry tomorrow comes tomorrow, and one today or past gets none`() {
        keeper.sync(listOf(document(id = "a", expires = "2026-12-12"), document(id = "b", expires = "2026-12-11")))
        assertEquals(at(12, 12, 9), output.alarms["a"])
        assertNull(output.alarms["b"])
        fireAt(at(12, 12, 9))
        assertEquals("Bike insurance policy expires today", output.titles["a"])
        assertEquals(listOf("a alert"), output.drawn)
    }

    @Test
    fun `once over, the same date never brings it again`() {
        keeper.sync(listOf(document(expires = "2026-12-20")))
        fireAt(at(12, 12, 9))
        output.swipe("bike")
        keeper.swiped("bike")
        now = at(12, 13, 10)
        keeper.sync(listOf(document(expires = "2026-12-20")))
        fireAt(at(12, 14, 9))
        assertEquals(listOf("bike alert"), output.drawn)
        assertNull(output.alarms["bike"])
        assertEquals(Stage.GONE, store.records.single().stage)
    }

    @Test
    fun `a new rule for its day doesn't bring back one that came already`() {
        keeper.sync(listOf(document()))
        fireAt(at(12, 19, 9))
        keeper.swiped("bike")
        keeper.sync(listOf(document(date = "2026-12-02")))
        assertEquals(listOf("bike alert"), output.drawn)
        assertEquals(Stage.GONE, store.records.single().stage)
    }

    @Test
    fun `tapped, it stays gone`() {
        keeper.sync(listOf(document()))
        fireAt(at(12, 19, 9))
        output.swipe("bike") // a tap takes it away too
        fireAt(at(12, 19, 10))
        assertEquals(listOf("bike alert"), output.drawn)
        assertEquals(Stage.GONE, store.records.single().stage)
    }

    @Test
    fun `a new expiry date starts again`() {
        keeper.sync(listOf(document(expires = "2026-12-20")))
        fireAt(at(12, 12, 9))
        keeper.sync(listOf(document(expires = "2027-12-20")))
        assertFalse("bike" in output.showing())
        assertEquals(LocalDateTime.of(2027, 12, 6, 9, 0).atZone(zone).toInstant().toEpochMilli(), output.alarms["bike"])
    }

    @Test
    fun `a document deleted or without a date is taken away, alarm and all`() {
        keeper.sync(listOf(document()))
        fireAt(at(12, 19, 9))
        keeper.sync(emptyList())
        assertFalse("bike" in output.showing())
        assertNull(output.alarms["bike"])
        assertTrue(store.records.isEmpty())
    }

    @Test
    fun `a new name is drawn again quietly`() {
        keeper.sync(listOf(document()))
        fireAt(at(12, 19, 9))
        keeper.sync(listOf(document(name = "Scooter insurance")))
        assertEquals(listOf("bike alert", "bike quiet"), output.drawn)
        assertEquals("Scooter insurance expires in 14 days", output.titles["bike"])
    }

    @Test
    fun `after a restart, what was showing is put back quietly`() {
        keeper.sync(listOf(document()))
        fireAt(at(12, 19, 9))
        output.clearAll()
        boot = 2
        fireAt(at(12, 20, 9))
        assertEquals(listOf("bike alert", "bike quiet"), output.drawn)
        assertEquals("Bike insurance policy expires in 13 days", output.titles["bike"])
    }

    @Test
    fun `missed while the phone was off, it still comes later, but not once expired`() {
        keeper.sync(listOf(document(), document(id = "old", expires = "2026-12-26")))
        boot = 2
        fireAt(at(12, 27, 8))
        assertEquals(listOf("bike alert"), output.drawn)
        assertNull(output.alarms["old"])
    }

    @Test
    fun `it is taken away when the document expires`() {
        keeper.sync(listOf(document()))
        fireAt(at(12, 19, 9))
        fireAt(LocalDateTime.of(2027, 1, 3, 0, 0).atZone(zone).toInstant().toEpochMilli())
        assertFalse("bike" in output.showing())
        assertNull(output.alarms["bike"])
    }

    @Test
    fun `it is kept as JSON`() {
        val record = document().copy(stage = Stage.SHOWN, comesOn = "2026-12-19", shownBoot = 3)
        assertEquals(listOf(record), DocumentRecord.listFromJson(DocumentRecord.listToJson(listOf(record))))
        assertTrue(DocumentRecord.listFromJson(null).isEmpty())
    }

    private class FakeStore : DocumentStore {
        val records = mutableListOf<DocumentRecord>()
        override fun load() = records.toList()
        override fun save(records: List<DocumentRecord>) {
            this.records.clear()
            this.records += records
        }
    }

    private class FakeOutput : DocumentOutput {
        private val shown = mutableSetOf<String>()
        val drawn = mutableListOf<String>()
        val titles = mutableMapOf<String, String>()
        val texts = mutableMapOf<String, String>()
        val alarms = mutableMapOf<String, Long>()
        val exactAlarms = mutableMapOf<String, Boolean>()

        fun swipe(documentId: String) = shown.remove(documentId)
        fun clearAll() = shown.clear()

        override fun showing() = shown.toSet()
        override fun draw(record: DocumentRecord, title: String, text: String, alert: Boolean) {
            shown += record.documentId
            drawn += "${record.documentId} ${if (alert) "alert" else "quiet"}"
            titles[record.documentId] = title
            texts[record.documentId] = text
        }
        override fun remove(documentId: String) {
            shown -= documentId
        }
        override fun setAlarm(documentId: String, at: Long, exact: Boolean) {
            alarms[documentId] = at
            exactAlarms[documentId] = exact
        }
        override fun cancelAlarm(documentId: String) {
            alarms -= documentId
        }
    }
}
