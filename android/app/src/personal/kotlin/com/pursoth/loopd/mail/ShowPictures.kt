package com.pursoth.loopd.mail

import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URI
import java.net.URISyntaxException

/**
 * Downloads a show's picture (ADR 0023), and District's public list of
 * movies to find one in: the only things besides Gmail that Loopd fetches.
 * Only over https from the two apps' own servers, never following them
 * anywhere else. It sends no cookie, booking, movie name or phone model, and
 * nothing is logged.
 */
class ShowPictures(private val open: (URI) -> HttpURLConnection = ::openHttps) {
    fun fetch(url: String): ByteArray? = allowed(url)?.let { get(it, MAX_BYTES) }?.takeIf(::isPicture)

    /** District's movies page as it is, for Dart to find a poster in; null when it could not. */
    fun moviePage(): String? = get(URI(MOVIES), MAX_PAGE)?.toString(Charsets.UTF_8)

    private fun get(address: URI, limit: Int): ByteArray? {
        return try {
            val connection = open(address)
            try {
                connection.instanceFollowRedirects = false
                connection.connectTimeout = TIMEOUT_MS
                connection.readTimeout = TIMEOUT_MS
                connection.useCaches = false
                // Android's own names the phone's model.
                connection.setRequestProperty("User-Agent", "Mozilla/5.0")
                if (connection.responseCode != HttpURLConnection.HTTP_OK) return null
                connection.inputStream.use { read(it, limit) }
            } finally {
                connection.disconnect()
            }
        } catch (_: IOException) {
            null
        }
    }

    private fun read(input: InputStream, limit: Int): ByteArray? {
        val out = ByteArrayOutputStream()
        val buffer = ByteArray(16 * 1024)
        while (true) {
            val count = input.read(buffer)
            if (count < 0) return out.toByteArray()
            if (out.size() + count > limit) return null
            out.write(buffer, 0, count)
        }
    }

    companion object {
        const val MAX_BYTES = 4 * 1024 * 1024
        const val MAX_PAGE = 2 * 1024 * 1024
        const val MOVIES = "https://www.district.in/movies/"
        private const val TIMEOUT_MS = 10_000
        private const val HOST = "bmscdn.com"
        private const val DISTRICT = "cdn.district.in"

        private fun openHttps(address: URI): HttpURLConnection = address.toURL().openConnection() as HttpURLConnection

        /** [url] when it is an https address on a picture server; Dart checks the same. */
        fun allowed(url: String): URI? {
            val address = try {
                URI(url)
            } catch (_: URISyntaxException) {
                return null
            }
            val host = address.host?.lowercase() ?: return null
            val onServer = host == HOST || host.endsWith(".$HOST") || host == DISTRICT
            return address.takeIf {
                it.scheme == "https" && onServer && it.rawUserInfo == null && (it.port == -1 || it.port == 443)
            }
        }

        /** JPEG, PNG or WebP, by its first bytes. */
        fun isPicture(bytes: ByteArray): Boolean {
            val head = String(bytes, 0, minOf(bytes.size, 12), Charsets.ISO_8859_1)
            return head.startsWith("\u00FF\u00D8\u00FF") || head.startsWith("\u0089PNG") ||
                (head.startsWith("RIFF") && head.endsWith("WEBP"))
        }
    }
}
