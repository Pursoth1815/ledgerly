package com.pursoth.loopd.bridge

import android.annotation.SuppressLint
import android.app.Activity
import android.app.AlarmManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.PowerManager
import android.provider.Settings
import com.pursoth.loopd.bills.BillRecord
import com.pursoth.loopd.bills.Bills
import com.pursoth.loopd.documents.DocumentRecord
import com.pursoth.loopd.documents.Documents
import com.pursoth.loopd.journeys.BookByRecord
import com.pursoth.loopd.journeys.Cell
import com.pursoth.loopd.journeys.JourneyRecord
import com.pursoth.loopd.journeys.Journeys
import com.pursoth.loopd.ring.Rings
import com.pursoth.loopd.tasks.TaskRecord
import com.pursoth.loopd.tasks.TaskRules
import com.pursoth.loopd.tasks.Tasks

/** Pigeon host implementation of [JourneyApi] (ADR 0008). */
class JourneyApiImpl private constructor(private val context: Context) : JourneyApi {
    // Not in the database, which a backup can move to another phone: each
    // phone is asked once. Android's own backup is off (ADR 0011).
    private val asked = context.getSharedPreferences("journey_setup", Context.MODE_PRIVATE)
    private var activity: Activity? = null
    private var opened: String? = null

    fun attach(activity: Activity?) {
        this.activity = activity
    }

    /** Keeps what a journey notification opened Loopd for, until Dart takes it. */
    fun onIntent(intent: Intent?) {
        // Opened again from recent apps, Android repeats the old intent.
        if (intent == null || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        intent.getStringExtra(Journeys.EXTRA_OPEN)?.let {
            opened = it
            Rings.paidOpened(context, it)
        }
    }

    override fun sync(journeys: List<JourneyNotice>) = Journeys.keeper(context).sync(journeys.map(::recordOf))

    override fun syncBookBy(trips: List<BookByNotice>) = Journeys.bookKeeper(context).sync(trips.map(::bookByOf))

    override fun syncBills(bills: List<BillNotice>) = Bills.keeper(context).sync(
        bills.map { BillRecord(it.accountId, it.date, it.minute.toInt(), it.title, it.text, it.version) },
    )

    override fun syncTasks(
        tasks: List<TaskNotice>,
        summaries: List<TaskSummaryNotice>,
        snoozeMinutes: Long,
        quietHours: Boolean,
    ) = Tasks.keeper(context).sync(
        tasks.map {
            TaskRecord(
                TaskRecord.TASK + it.taskId, it.date, it.minute.toInt(), it.title, it.text, it.version,
                payment = it.isPayment,
            )
        } +
            summaries.map { TaskRecord(TaskRecord.SUMMARY + it.date, it.date, it.minute.toInt(), it.title, it.text, it.version) },
        TaskRules(snoozeMinutes = snoozeMinutes.toInt(), quietHours = quietHours),
    )

    override fun syncDocuments(documents: List<DocumentNotice>) = Documents.keeper(context).sync(
        documents.map {
            DocumentRecord(it.documentId, it.date, it.expires, it.minute.toInt(), it.name, it.expiresText, it.version)
        },
    )

    override fun dial(number: String) {
        val intent = Journeys.dialIntent(number)
        val host = activity
        if (host != null) {
            host.startActivity(intent)
        } else {
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    override fun exactAlarms(): Boolean = context.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()

    override fun alarmsAsked(): Boolean = asked.getBoolean(KEY_ALARMS, false)

    override fun markAlarmsAsked() = asked.edit().putBoolean(KEY_ALARMS, true).apply()

    override fun openAlarmSettings() = open(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)

    override fun overOtherApps(): Boolean = Settings.canDrawOverlays(context)

    override fun openOverOtherApps() = open(Settings.ACTION_MANAGE_OVERLAY_PERMISSION)

    override fun batteryUnrestricted(): Boolean =
        context.getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(context.packageName)

    // Loopd is not on Play, whose rules limit this question.
    @SuppressLint("BatteryLife")
    override fun askBatteryUnrestricted() = open(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)

    /** Opens one of Android's pages or questions about Loopd. */
    private fun open(action: String) {
        val intent = Intent(action, Uri.parse("package:${context.packageName}"))
        val host = activity
        if (host != null) {
            host.startActivity(intent)
        } else {
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    override fun takeOpened(): String? = opened.also { opened = null }

    private fun recordOf(notice: JourneyNotice) = JourneyRecord(
        tripId = notice.tripId,
        train = notice.train,
        date = notice.date,
        departMinute = notice.departMinute.toInt(),
        departText = notice.departText,
        kicker = notice.kicker,
        route = notice.route,
        detail = notice.detail,
        cells = notice.cells.map { Cell(it.label, it.value) },
        reference = notice.reference?.let { Cell(it.label, it.value) },
        version = notice.version,
        conductor = notice.conductor,
        show = notice.show,
    )

    private fun bookByOf(notice: BookByNotice) = BookByRecord(
        tripId = notice.tripId,
        train = notice.train,
        date = notice.date,
        minute = notice.minute.toInt(),
        title = notice.title,
        kicker = notice.kicker,
        headline = notice.headline,
        route = notice.route,
        cells = notice.cells.map { Cell(it.label, it.value) },
        version = notice.version,
        opens = notice.opens.toInt(),
        ask = notice.ask,
        about = notice.about,
    )

    companion object {
        private const val KEY_ALARMS = "alarms_asked"

        @Volatile private var instance: JourneyApiImpl? = null

        fun shared(context: Context): JourneyApiImpl =
            instance ?: synchronized(this) {
                instance ?: JourneyApiImpl(context.applicationContext).also { instance = it }
            }
    }
}
