package com.pursoth.loopd.tasks

import com.pursoth.loopd.journeys.Stage
import java.time.LocalDateTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Task reminders and the daily summary (mockup 10g), on a fake clock. Made-up tasks. */
class TaskKeeperTest {
    private val zone = ZoneId.of("Asia/Kolkata")

    private fun at(day: Int, hour: Int, minute: Int) =
        LocalDateTime.of(2026, 12, day, hour, minute).atZone(zone).toInstant().toEpochMilli()

    private var now = at(15, 9, 0)
    private var exact = true
    private var boot = 1
    private val store = FakeStore()
    private val output = FakeOutput()
    private val keeper = TaskKeeper(store, output, { now }, { zone }, { exact }, { boot })
    private val rules = TaskRules(snoozeMinutes = 30, quietHours = false)

    private fun task(id: String = "a1", date: String = "2026-12-15", minute: Int = 18 * 60, title: String = "Call electrician") =
        TaskRecord(TaskRecord.TASK + id, date, minute, title, "Due today at 18:00", title)

    private fun summary(date: String = "2026-12-15", title: String = "2 tasks today") =
        TaskRecord(TaskRecord.SUMMARY + date, date, 8 * 60, title, "Call electrician\nWater the plants", title)

    private fun fireAt(time: Long) {
        now = time
        keeper.refresh()
    }

    @Test
    fun `a reminder comes at its time with an alarm clock, and stays`() {
        keeper.sync(listOf(task()), rules)
        assertEquals(at(15, 18, 0), output.alarms["task:a1"])
        assertEquals(true, output.exactAlarms["task:a1"])
        fireAt(at(15, 18, 0))
        assertEquals(listOf("task:a1 alert"), output.drawn)
        assertNull(output.alarms["task:a1"])
        // Still there the next day: the task is still to do.
        fireAt(at(16, 9, 0))
        assertTrue("task:a1" in output.showing())
    }

    @Test
    fun `a payment stays one when saved, snoozed and sent again`() {
        val payment = task(title = "Skytel recharge").copy(payment = true)
        assertTrue(TaskRecord.listFromJson(TaskRecord.listToJson(listOf(payment))).single().payment)
        keeper.sync(listOf(payment), rules)
        fireAt(at(15, 18, 0))
        keeper.snooze("task:a1")
        assertTrue(store.load().single().payment)
        // Its amount taken away, it is a task again.
        keeper.sync(listOf(task(title = "Skytel")), rules)
        assertFalse(store.load().single().payment)
    }

    @Test
    fun `a reminder saved by an older Loopd is read as a task`() {
        val old = """[{"key":"task:a1","date":"2026-12-15","minute":1080,"title":"Call electrician",""" +
            """"text":"Due today at 18:00","version":"v1","stage":"WAITING","boot":-1}]"""
        val record = TaskRecord.listFromJson(old).single()
        assertFalse(record.payment)
        assertEquals("a1", record.taskId)
    }

    @Test
    fun `without exact alarms it comes 10 minutes earlier`() {
        exact = false
        keeper.sync(listOf(task()), rules)
        assertEquals(at(15, 17, 50), output.alarms["task:a1"])
    }

    @Test
    fun `a task done, deleted or without a reminder is taken away`() {
        keeper.sync(listOf(task()), rules)
        fireAt(at(15, 18, 0))
        keeper.sync(emptyList(), rules)
        assertFalse("task:a1" in output.showing())
        assertNull(output.alarms["task:a1"])
        assertTrue(store.records.isEmpty())
    }

    @Test
    fun `one sent after its time is skipped, but one missed while the phone was off still comes`() {
        now = at(15, 19, 0)
        keeper.sync(listOf(task()), rules)
        assertNull(output.alarms["task:a1"])

        now = at(15, 9, 0)
        keeper.sync(listOf(task(id = "b2")), rules)
        boot = 2
        fireAt(at(16, 8, 0))
        assertEquals(listOf("task:b2 alert"), output.drawn)
    }

    @Test
    fun `Done takes it away and gives back its version`() {
        keeper.sync(listOf(task()), rules)
        fireAt(at(15, 18, 0))
        val record = keeper.done("task:a1")
        assertEquals("a1", record?.taskId)
        assertEquals("Call electrician", record?.version)
        assertFalse("task:a1" in output.showing())
        assertTrue(store.records.isEmpty())
        assertNull(keeper.done("task:a1"))
    }

    @Test
    fun `a repeating task done comes again on its next date`() {
        keeper.sync(listOf(task()), rules)
        fireAt(at(15, 18, 0))
        keeper.done("task:a1")
        keeper.sync(listOf(task(date = "2026-12-16")), rules)
        assertEquals(at(16, 18, 0), output.alarms["task:a1"])
    }

    @Test
    fun `Snooze brings it back after the snooze`() {
        keeper.sync(listOf(task()), rules)
        fireAt(at(15, 18, 0))
        keeper.snooze("task:a1")
        assertFalse("task:a1" in output.showing())
        assertEquals(at(15, 18, 30), output.alarms["task:a1"])
        fireAt(at(15, 18, 30))
        assertEquals(listOf("task:a1 alert", "task:a1 alert"), output.drawn)
        assertNull(store.records.single().snoozedUntil)
    }

    @Test
    fun `with quiet hours, a snooze into the night waits until 7 am`() {
        val quiet = TaskRules(snoozeMinutes = 60, quietHours = true)
        keeper.sync(listOf(task(minute = 21 * 60 + 30)), quiet)
        fireAt(at(15, 21, 30))
        keeper.snooze("task:a1")
        assertEquals(at(16, 7, 0), output.alarms["task:a1"])

        assertEquals(at(15, 7, 0), keeper.holdForQuiet(at(15, 3, 0), quiet))
        assertEquals(at(15, 12, 0), keeper.holdForQuiet(at(15, 12, 0), quiet))
        assertEquals(at(15, 23, 0), keeper.holdForQuiet(at(15, 23, 0), rules))
    }

    @Test
    fun `a snooze is kept when the same task is sent again, and dropped for a new time`() {
        keeper.sync(listOf(task()), rules)
        fireAt(at(15, 18, 0))
        keeper.snooze("task:a1")
        keeper.sync(listOf(task()), rules)
        assertEquals(at(15, 18, 30), output.alarms["task:a1"])
        keeper.sync(listOf(task(minute = 20 * 60)), rules)
        assertEquals(at(15, 20, 0), output.alarms["task:a1"])
    }

    @Test
    fun `a renamed task is drawn again quietly`() {
        keeper.sync(listOf(task()), rules)
        fireAt(at(15, 18, 0))
        keeper.sync(listOf(task(title = "Call the electrician")), rules)
        assertEquals(listOf("task:a1 alert", "task:a1 quiet"), output.drawn)
    }

    @Test
    fun `swiped away it stays gone, and after a restart what was showing is put back quietly`() {
        keeper.sync(listOf(task(), task(id = "b2")), rules)
        fireAt(at(15, 18, 0))
        output.swipe("task:a1")
        keeper.swiped("task:a1")
        output.clearAll()
        boot = 2
        fireAt(at(15, 18, 5))
        assertEquals(listOf("task:a1 alert", "task:b2 alert", "task:b2 quiet"), output.drawn)
    }

    @Test
    fun `the summary comes at its time and goes at midnight`() {
        now = at(15, 7, 0)
        keeper.sync(listOf(summary()), rules)
        assertEquals(at(15, 8, 0), output.alarms["summary:2026-12-15"])
        fireAt(at(15, 8, 0))
        assertEquals(listOf("summary:2026-12-15 alert"), output.drawn)
        assertEquals(false, output.exactAlarms["summary:2026-12-15"])
        fireAt(at(16, 0, 0))
        assertFalse("summary:2026-12-15" in output.showing())
        assertTrue(store.records.isEmpty())
    }

    @Test
    fun `a summary missed all day does not come the next day, and Snooze does not touch it`() {
        now = at(15, 7, 0)
        keeper.sync(listOf(summary()), rules)
        keeper.snooze("summary:2026-12-15")
        assertEquals(Stage.WAITING, store.records.single().stage)
        assertNull(store.records.single().snoozedUntil)
        boot = 2
        fireAt(at(16, 9, 0))
        assertTrue(output.drawn.isEmpty())
    }

    @Test
    fun `it is kept as JSON, rules apart`() {
        val record = task().copy(shownBoot = 3, snoozedUntil = at(15, 18, 30))
        assertEquals(listOf(record), TaskRecord.listFromJson(TaskRecord.listToJson(listOf(record))))
        assertTrue(TaskRecord.listFromJson(null).isEmpty())
        keeper.sync(emptyList(), TaskRules(snoozeMinutes = 10, quietHours = true))
        assertEquals(TaskRules(10, true), store.rules())
    }

    @Test
    fun `the snooze button says 10 min, 30 min or 1 hour`() {
        assertEquals("10 min", TaskNotices.snoozeText(10))
        assertEquals("30 min", TaskNotices.snoozeText(30))
        assertEquals("1 hour", TaskNotices.snoozeText(60))
    }

    private class FakeStore : TaskStore {
        val records = mutableListOf<TaskRecord>()
        private var rules = TaskRules()
        override fun load() = records.toList()
        override fun save(records: List<TaskRecord>) {
            this.records.clear()
            this.records += records
        }
        override fun rules() = rules
        override fun saveRules(rules: TaskRules) {
            this.rules = rules
        }
    }

    private class FakeOutput : TaskOutput {
        private val shown = mutableSetOf<String>()
        val drawn = mutableListOf<String>()
        val alarms = mutableMapOf<String, Long>()
        val exactAlarms = mutableMapOf<String, Boolean>()

        fun swipe(key: String) = shown.remove(key)
        fun clearAll() = shown.clear()

        override fun showing() = shown.toSet()
        override fun draw(record: TaskRecord, alert: Boolean, snoozeMinutes: Int) {
            shown += record.key
            drawn += "${record.key} ${if (alert) "alert" else "quiet"}"
        }
        override fun remove(key: String) {
            shown -= key
        }
        override fun setAlarm(key: String, at: Long, exact: Boolean) {
            alarms[key] = at
            exactAlarms[key] = exact
        }
        override fun cancelAlarm(key: String) {
            alarms -= key
        }
    }
}
