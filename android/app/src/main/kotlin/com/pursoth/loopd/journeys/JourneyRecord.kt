package com.pursoth.loopd.journeys

import java.time.LocalDate
import java.time.ZoneId
import org.json.JSONArray
import org.json.JSONObject

/** Where a notification is: still to come, on the screen, or over. */
enum class Stage { WAITING, SHOWN, GONE }

/** One detail on the ticket, such as "Coach" and "S7". */
data class Cell(val label: String, val value: String)

/**
 * A saved ticket and where its two notifications are (ADR 0008, proposal
 * section 7). What it shows comes from Dart; the stages are Kotlin's own.
 */
data class JourneyRecord(
    val tripId: String,
    val train: Boolean,
    /** yyyy-mm-dd, and minutes after midnight, as printed on the ticket. */
    val date: String,
    val departMinute: Int,
    val departText: String,
    val kicker: String,
    val route: String,
    val detail: String,
    val cells: List<Cell>,
    val reference: Cell?,
    val version: String,
    /** A bus conductor's phone, for the call button on the ticket (29p). */
    val conductor: String? = null,
    /** `bookMyShow` or `district` for a show; null for a train or bus. */
    val show: String? = null,
    val reminder: Stage = Stage.WAITING,
    val ticket: Stage = Stage.WAITING,
    /** The phone's boot count when its notification was last drawn. */
    val shownBoot: Int = -1,
    /** Whether that drawing already said "Left at". */
    val drawnLeft: Boolean = false,
) {
    /** When it leaves, in the phone's time zone now. */
    fun departAt(zone: ZoneId): Long =
        LocalDate.parse(date).atStartOfDay(zone).plusMinutes(departMinute.toLong()).toInstant().toEpochMilli()

    /** A show's ticket comes 30 minutes before, a trip's 15 (owner, 28 Dec 2026). */
    val ticketBefore: Long get() = (if (show == null) 15 else 30) * 60_000L

    val showing: Boolean get() = reminder == Stage.SHOWN || ticket == Stage.SHOWN

    /** Nothing more to show or keep. */
    val finished: Boolean get() = reminder != Stage.WAITING && ticket != Stage.WAITING && !showing

    /** Same trip and time, so the stages carry over. */
    fun sameDeparture(other: JourneyRecord) = date == other.date && departMinute == other.departMinute

    /** What Dart sent now, with the stages kept. */
    fun withContentOf(other: JourneyRecord) = other.copy(
        reminder = reminder,
        ticket = ticket,
        shownBoot = shownBoot,
        drawnLeft = drawnLeft,
    )

    fun toJson(): JSONObject = JSONObject()
        .put("trip", tripId)
        .put("train", train)
        .put("date", date)
        .put("minute", departMinute)
        .put("depart", departText)
        .put("kicker", kicker)
        .put("route", route)
        .put("detail", detail)
        .put("cells", JSONArray().apply { cells.forEach { put(it.toJson()) } })
        .put("reference", reference?.toJson() ?: JSONObject.NULL)
        .put("version", version)
        .put("reminder", reminder.name)
        .put("ticket", ticket.name)
        .put("boot", shownBoot)
        .put("left", drawnLeft)
        .apply {
            conductor?.let { put("conductor", it) }
            show?.let { put("show", it) }
        }

    companion object {
        fun fromJson(json: JSONObject) = JourneyRecord(
            tripId = json.getString("trip"),
            train = json.getBoolean("train"),
            date = json.getString("date"),
            departMinute = json.getInt("minute"),
            departText = json.getString("depart"),
            kicker = json.getString("kicker"),
            route = json.getString("route"),
            detail = json.getString("detail"),
            cells = json.getJSONArray("cells").let { array -> List(array.length()) { cellOf(array.getJSONObject(it)) } },
            reference = json.optJSONObject("reference")?.let(::cellOf),
            version = json.getString("version"),
            reminder = Stage.valueOf(json.getString("reminder")),
            ticket = Stage.valueOf(json.getString("ticket")),
            shownBoot = json.getInt("boot"),
            drawnLeft = json.getBoolean("left"),
            conductor = if (json.has("conductor")) json.getString("conductor") else null,
            // Missing in what an older Loopd kept.
            show = if (json.has("show")) json.getString("show") else null,
        )

        fun listToJson(records: List<JourneyRecord>): String =
            JSONArray().apply { records.forEach { put(it.toJson()) } }.toString()

        fun listFromJson(text: String?): List<JourneyRecord> {
            if (text.isNullOrEmpty()) return emptyList()
            val array = JSONArray(text)
            return List(array.length()) { fromJson(array.getJSONObject(it)) }
        }

        private fun Cell.toJson() = JSONObject().put("label", label).put("value", value)

        private fun cellOf(json: JSONObject) = Cell(json.getString("label"), json.getString("value"))
    }
}
