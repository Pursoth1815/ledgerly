package com.pursoth.loopd.bridge

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import com.pursoth.loopd.share.AddExpenseActivity
import com.pursoth.loopd.share.AskActivity
import com.pursoth.loopd.share.CopyLinks
import com.pursoth.loopd.share.ShareActivity
import com.pursoth.loopd.share.SharedText
import com.pursoth.loopd.share.SpeakActivity
import java.io.File
import java.io.FileNotFoundException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Pigeon host implementation of [ShareApi]. */
class ShareApiImpl(private val activity: Activity) : ShareApi {
    private var packing = false

    override fun takeText(): SharedTextInfo? = SharedText.take()?.let { SharedTextInfo(it.text, it.selected) }

    override fun takeAddExpense(): Boolean = AskActivity.take(AddExpenseActivity::class.java)

    override fun takeSpeak(): Boolean = AskActivity.take(SpeakActivity::class.java)

    /** Opens Android's share sheet. The owner picks where it goes, if anywhere. */
    override fun shareText(text: String) {
        share(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text))
    }

    override fun shareTextFile(name: String, text: String) = send(copy(name) { it.writeText(text) }, "text/plain")

    override fun sharePicture(name: String, png: ByteArray, text: String) =
        send(copy(name) { it.writeBytes(png) }, "image/png", text)

    override suspend fun shareTesterApp(): Boolean {
        // A second tap while the first is still copying.
        if (packing) return true
        packing = true
        try {
            withContext(Dispatchers.IO) {
                activity.assets.open(TESTER).use { packed -> copy(TESTER) { file -> file.outputStream().use(packed::copyTo) } }
            }.let { send(it, "application/vnd.android.package-archive") }
            return true
        } catch (_: FileNotFoundException) {
            return false
        } finally {
            packing = false
        }
    }

    /** A copy to share, in the same folder as a shared document's: `FileApiImpl` empties it at every start. */
    private fun copy(name: String, write: (File) -> Unit): File {
        val folder = File(activity.cacheDir, "shared")
        folder.deleteRecursively()
        folder.mkdirs()
        return File(folder, name).also(write)
    }

    private fun send(file: File, type: String, text: String? = null) {
        val link = FileProvider.getUriForFile(activity, "${activity.packageName}.files", file)
        val send = Intent(Intent.ACTION_SEND).setType(type).putExtra(Intent.EXTRA_STREAM, link)
        if (text != null) send.putExtra(Intent.EXTRA_TEXT, text)
        send.clipData = ClipData.newRawUri("", link)
        share(send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
    }

    private fun share(send: Intent) {
        // Loopd reads shared bank messages, so it is not a place to send this.
        val loopd = arrayOf(ComponentName(activity, ShareActivity::class.java))
        activity.startActivity(Intent.createChooser(send, null).putExtra(Intent.EXTRA_EXCLUDE_COMPONENTS, loopd))
    }

    override fun copyText(text: String, private: Boolean) = CopyLinks.copy(activity, text, private)

    override fun setCopyLinks(linkedIn: String?, gitHub: String?) =
        CopyLinks.set(activity, linkedIn = linkedIn, gitHub = gitHub)

    override fun openApp(packageName: String, page: String): Boolean {
        val browser = Intent(Intent.ACTION_VIEW, Uri.parse(page)).addCategory(Intent.CATEGORY_BROWSABLE)
        val inApp = Intent(browser).setPackage(packageName)
        val app = activity.packageManager.getLaunchIntentForPackage(packageName)
        for (intent in listOfNotNull(inApp, app, browser)) {
            try {
                activity.startActivity(intent)
                return true
            } catch (_: ActivityNotFoundException) {
                // The app is not here or doesn't know the page, or there is no browser.
            }
        }
        return false
    }

    override fun apps(): Map<String, String> {
        val pm = activity.packageManager
        return pm.queryIntentActivities(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0)
            .filter { it.activityInfo.packageName != activity.packageName }
            .associate { it.loadLabel(pm).toString() to it.activityInfo.packageName }
    }

    override fun startApp(packageName: String): Boolean {
        val app = activity.packageManager.getLaunchIntentForPackage(packageName) ?: return false
        return try {
            activity.startActivity(app)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }

    private companion object {
        /** Packed into the personal build by tool/tester.sh. */
        const val TESTER = "loopd-tester.apk"
    }
}
