package com.pursoth.loopd.share

import android.content.ClipData
import android.content.ClipDescription
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import android.os.PersistableBundle
import com.pursoth.loopd.R
import com.pursoth.loopd.icon.FestivalIcons

/**
 * The menu on Loopd's icon: Speak and Add expense, always, then Copy LinkedIn and Copy
 * GitHub (Phase 12, part 2). Android keeps the two links itself, outside Loopd's encryption, so
 * nothing but public links goes here (owner, 27 Dec 2026).
 */
object CopyLinks {
    /** Shows Speak, Add expense and an entry for each link there is, and takes the others away. */
    fun set(context: Context, linkedIn: String?, gitHub: String?) {
        val manager = context.getSystemService(ShortcutManager::class.java) ?: return
        val links = mapOf("LinkedIn" to linkedIn, "GitHub" to gitHub)
        val shown = links.filterValues { it != null }
        // One the owner dragged to the home screen stays there: it works
        // again with its link, and is greyed out without it.
        manager.enableShortcuts(shown.keys.map(::id))
        val speak = Intent(Intent.ACTION_VIEW).setClass(context, SpeakActivity::class.java)
        val addExpense = Intent(Intent.ACTION_VIEW).setClass(context, AddExpenseActivity::class.java)
        manager.dynamicShortcuts =
            listOf(
                entry(context, "speak", "Speak", R.drawable.shortcut_speak, 0, speak),
                entry(context, "add-expense", "Add expense", R.drawable.shortcut_add, 1, addExpense),
            ) +
            shown.entries.mapIndexed { index, (name, link) ->
                val copy =
                    Intent(Intent.ACTION_VIEW)
                        .setClass(context, CopyLinkActivity::class.java)
                        .putExtra(CopyLinkActivity.LINK, link)
                entry(context, id(name), "Copy $name", R.drawable.shortcut_copy, index + 2, copy)
            }
        manager.disableShortcuts((links.keys - shown.keys).map(::id), "This link is no longer in Loopd")
    }

    /** Moves the menu to the icon that is on now, with the same entries. */
    fun moveToIcon(context: Context) {
        val shown = context.getSystemService(ShortcutManager::class.java)?.dynamicShortcuts ?: return
        if (shown.isEmpty()) return
        fun link(name: String) =
            shown.firstOrNull { it.id == id(name) }?.intent?.getStringExtra(CopyLinkActivity.LINK)
        set(context, linkedIn = link("LinkedIn"), gitHub = link("GitHub"))
    }

    /** Copies [text]. A [private] one is hidden in Android's preview. */
    fun copy(context: Context, text: String, private: Boolean) {
        val clip = ClipData.newPlainText("Loopd", text)
        if (private) {
            clip.description.extras = PersistableBundle().apply { putBoolean(ClipDescription.EXTRA_IS_SENSITIVE, true) }
        }
        context.getSystemService(ClipboardManager::class.java).setPrimaryClip(clip)
    }

    private fun entry(context: Context, id: String, label: String, icon: Int, rank: Int, opens: Intent) =
        ShortcutInfo.Builder(context, id)
            .setActivity(FestivalIcons.current(context))
            .setShortLabel(label)
            .setIcon(Icon.createWithResource(context, icon))
            .setRank(rank)
            .setIntent(opens)
            .build()

    private fun id(name: String) = "copy-${name.lowercase()}"
}
