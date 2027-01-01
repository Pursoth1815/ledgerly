package com.pursoth.loopd.icon

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.time.LocalDate
import java.time.LocalDateTime
import javax.xml.parsers.DocumentBuilderFactory

class FestivalIconsTest {
    private fun on(year: Int, month: Int, day: Int) = FestivalIcons.on(LocalDate.of(year, month, day))

    @Test
    fun `a festival has its icon on its day only`() {
        assertEquals(LoopdIcon.EVERYDAY, on(2026, 12, 31))
        assertEquals(LoopdIcon.NEW_YEAR, on(2027, 1, 1))
        assertEquals(LoopdIcon.EVERYDAY, on(2027, 1, 2))
        assertEquals(LoopdIcon.PONGAL, on(2027, 1, 15))
        assertEquals(LoopdIcon.VINAYAGAR, on(2027, 9, 4))
        assertEquals(LoopdIcon.TEACHERS, on(2027, 9, 5))
        assertEquals(LoopdIcon.DEEPAVALI, on(2027, 10, 28))
    }

    @Test
    fun `fixed days come every year, and a year with no list has no moving ones`() {
        assertEquals(LoopdIcon.INDIA, on(2031, 8, 15))
        assertEquals(LoopdIcon.EVERYDAY, on(2028, 1, 15))
    }

    @Test
    fun `a festival's opening screen plays once that day, from the icon`() {
        val newYear = LocalDate.of(2027, 1, 1)
        assertEquals("new_year", FestivalIcons.opening(newYear, null, fromIcon = true))
        assertEquals("new_year", FestivalIcons.opening(newYear, "2026-12-25", fromIcon = true))
        assertEquals(null, FestivalIcons.opening(newYear, "2027-01-01", fromIcon = true))
        assertEquals(null, FestivalIcons.opening(newYear, null, fromIcon = false))
        assertEquals(null, FestivalIcons.opening(newYear.plusDays(1), null, fromIcon = true))
    }

    @Test
    fun `every festival has its opening screen`() {
        val scenes = File("../../assets/openings").list()!!.map { it.removeSuffix(".json") }.toSet()
        val festivals = LoopdIcon.entries.filter { it != LoopdIcon.EVERYDAY }.map { it.name.lowercase() }.toSet()
        assertEquals(festivals, scenes)
    }

    @Test
    fun `the next look is at midnight before a festival, or soon after Loopd is left on the day`() {
        fun next(at: String, shown: LoopdIcon) = FestivalIcons.nextCheck(LocalDateTime.parse(at), shown)
        // The evening before: an alarm clock, so HiOS lets it through.
        assertEquals(
            FestivalIcons.Check(LocalDateTime.parse("2027-01-15T00:00"), wake = true),
            next("2027-01-14T21:30", LoopdIcon.EVERYDAY),
        )
        // In use at midnight: ten minutes after it is left.
        assertEquals(
            FestivalIcons.Check(LocalDateTime.parse("2027-01-15T00:14:05"), wake = true),
            next("2027-01-15T00:04", LoopdIcon.EVERYDAY),
        )
        // Back to the everyday one, with no alarm clock all day.
        assertEquals(
            FestivalIcons.Check(LocalDateTime.parse("2027-01-16T00:00"), wake = false),
            next("2027-01-15T09:00", LoopdIcon.PONGAL),
        )
        // One festival straight after another.
        assertEquals(
            FestivalIcons.Check(LocalDateTime.parse("2027-09-05T00:00"), wake = true),
            next("2027-09-04T09:00", LoopdIcon.VINAYAGAR),
        )
        assertEquals(null, next("2027-01-20T09:00", LoopdIcon.EVERYDAY))
    }

    @Test
    fun `every icon is used in 2027`() {
        val days = generateSequence(LocalDate.of(2027, 1, 1)) { it.plusDays(1) }.takeWhile { it.year == 2027 }
        assertEquals(LoopdIcon.entries.toSet(), days.map(FestivalIcons::on).toSet())
    }

    @Test
    fun `the manifest has an alias for each, and only the everyday one is on`() {
        val manifest = DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(File("src/main/AndroidManifest.xml"))
        val nodes = manifest.getElementsByTagName("activity-alias")
        val aliases = (0 until nodes.length).associate { i ->
            val attributes = nodes.item(i).attributes
            fun of(name: String) = attributes.getNamedItem("android:$name")?.nodeValue
            assertEquals(".LoopdActivity", of("targetActivity"))
            of("name")!!.removePrefix(".") to (of("enabled") != "false")
        }
        assertEquals(LoopdIcon.entries.associate { it.alias to (it == LoopdIcon.EVERYDAY) }, aliases)
        for (icon in LoopdIcon.entries - LoopdIcon.EVERYDAY) {
            assertTrue(icon.name, File("src/main/res/drawable-nodpi/festival_${icon.name.lowercase()}.webp").exists())
        }
    }
}
