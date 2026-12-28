package com.pursoth.loopd.mail

import java.io.ByteArrayInputStream
import java.io.IOException
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URI
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

/** Made-up pictures only; no test reaches the internet. */
class ShowPicturesTest {
    private val url = "https://in.bmscdn.com/events/moviecard/made-up.jpg"
    private val jpeg = byteArrayOf(0xFF.toByte(), 0xD8.toByte(), 0xFF.toByte(), 0xE0.toByte(), 1, 2, 3)

    private class Answer(address: URI, val status: Int, val body: ByteArray) : HttpURLConnection(address.toURL()) {
        val sent = mutableMapOf<String, String>()

        override fun connect() = Unit
        override fun disconnect() = Unit
        override fun usingProxy() = false
        override fun getResponseCode() = status
        override fun getInputStream(): InputStream = ByteArrayInputStream(body)
        override fun setRequestProperty(key: String, value: String) {
            sent[key] = value
        }
    }

    @Test
    fun aPictureIsDownloadedWithoutNamingThePhone() {
        lateinit var answer: Answer
        val pictures = ShowPictures { Answer(it, 200, jpeg).also { made -> answer = made } }
        assertArrayEquals(jpeg, pictures.fetch(url))
        assertEquals(mapOf("User-Agent" to "Mozilla/5.0"), answer.sent)
        assertFalse(answer.instanceFollowRedirects)
    }

    @Test
    fun onlyThePictureServerOverHttpsIsAsked() {
        val pictures = ShowPictures { throw AssertionError("asked $it") }
        for (other in listOf(
            "http://in.bmscdn.com/a.jpg",
            "https://bmscdn.com.example.com/a.jpg",
            "https://notbmscdn.com/a.jpg",
            "https://www.district.in/a.jpg",
            "https://cdn.district.in.example.com/a.jpg",
            "https://in.bmscdn.com@example.com/a.jpg",
            "https://in.bmscdn.com:8443/a.jpg",
            "file:///data/a.jpg",
            "not a link",
            "",
        )) assertNull(other, pictures.fetch(other))
        assertNotNull(ShowPictures.allowed(url))
        assertNotNull(ShowPictures.allowed("https://cdn.district.in/movies-assets/images/cinema/made%20up%20(1).jpg"))
    }

    @Test
    fun theMoviesPageIsAskedForWithNoMovieInIt() {
        val asked = mutableListOf<String>()
        val page = "<html>made up</html>"
        val pictures = ShowPictures { Answer(it, 200, page.toByteArray()).also { _ -> asked += it.toString() } }
        assertEquals(page, pictures.moviePage())
        assertEquals(listOf("https://www.district.in/movies/"), asked)
        assertNull(ShowPictures { Answer(it, 200, ByteArray(ShowPictures.MAX_PAGE + 1)) }.moviePage())
        assertNull(ShowPictures { Answer(it, 301, page.toByteArray()) }.moviePage())
    }

    @Test
    fun anythingButAPictureIsRefused() {
        assertNull(ShowPictures { Answer(it, 302, jpeg) }.fetch(url))
        assertNull(ShowPictures { Answer(it, 404, jpeg) }.fetch(url))
        assertNull(ShowPictures { Answer(it, 200, "<html>".toByteArray()) }.fetch(url))
        assertNull(ShowPictures { Answer(it, 200, ByteArray(0)) }.fetch(url))
        assertNull(ShowPictures { Answer(it, 200, jpeg + ByteArray(ShowPictures.MAX_BYTES)) }.fetch(url))
        assertNull(ShowPictures { throw IOException("offline") }.fetch(url))
    }
}
