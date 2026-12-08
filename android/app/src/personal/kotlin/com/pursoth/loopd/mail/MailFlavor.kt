package com.pursoth.loopd.mail

import android.content.Context
import com.pursoth.loopd.security.KeystoreKeyWrapper
import java.io.File

/** The personal build reads bank emails from Gmail (ADR 0019). */
object MailFlavor {
    /** Its own Keystore key, apart from the database's. */
    private const val KEY_ALIAS = "loopd_mail_v1"

    fun reader(context: Context): MailReader = GmailMailReader(
        MailPasswords(KeystoreKeyWrapper(KEY_ALIAS), File(context.noBackupFilesDir, "mail")),
    )
}
