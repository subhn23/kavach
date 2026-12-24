package dev.kavach.kavach.autofill

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri

/**
 * Chrome only asks other autofill services once the user turns that on. It
 * publishes the setting through a content provider:
 * https://developer.android.com/guide/topics/text/autofill-services
 */
object ChromeAutofill {
    private val channels = listOf("com.android.chrome", "com.chrome.beta")
    private const val COLUMN = "autofill_third_party_state"

    /** Null when the Chrome is absent, too old or does not answer. */
    private fun isOff(activity: Activity, pkg: String): Boolean? {
        val uri = Uri.Builder()
            .scheme(ContentResolver.SCHEME_CONTENT)
            .authority("$pkg.AutofillThirdPartyModeContentProvider")
            .path("autofill_third_party_mode")
            .build()
        return try {
            activity.contentResolver.query(uri, arrayOf(COLUMN), null, null, null)?.use {
                val i = it.getColumnIndex(COLUMN)
                if (i >= 0 && it.moveToFirst()) it.getInt(i) == 0 else null
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun firstOff(activity: Activity) = channels.firstOrNull { isOff(activity, it) == true }

    fun needsSetup(activity: Activity): Boolean? {
        val states = channels.mapNotNull { isOff(activity, it) }
        return if (states.isEmpty()) null else states.any { it }
    }

    fun openSettings(activity: Activity) {
        val intent = Intent(Intent.ACTION_APPLICATION_PREFERENCES)
            .addCategory(Intent.CATEGORY_DEFAULT)
            .addCategory(Intent.CATEGORY_APP_BROWSER)
            .addCategory(Intent.CATEGORY_PREFERENCE)
            .setPackage(firstOff(activity) ?: channels.first())
        try {
            activity.startActivity(intent)
        } catch (_: Exception) {
            // No such page: the card's text says where to look.
        }
    }
}
