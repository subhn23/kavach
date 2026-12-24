package dev.kavach.kavach.autofill

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.autofill.AutofillManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The one request currently waiting for the user, and the channel Dart uses
 * to read it and answer.
 */
object AutofillBridge {
    interface Handler {
        fun complete(username: String, password: String)
        fun cancel()
    }

    private var pending: Map<String, Any?>? = null
    private var handler: Handler? = null
    private var channel: MethodChannel? = null

    fun begin(request: Map<String, Any?>, h: Handler) {
        handler?.cancel()
        pending = request
        handler = h
        notifyDart()
    }

    /** The waiting activity went away without an answer. */
    fun abandon(h: Handler) {
        if (handler === h) {
            handler = null
            pending = null
            notifyDart()
        }
    }

    private fun notifyDart() {
        channel?.invokeMethod("requestAvailable", null)
    }

    fun attach(engine: FlutterEngine, activity: Activity) {
        val ch = MethodChannel(engine.dartExecutor.binaryMessenger, "dev.kavach/autofill")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "getPending" -> result.success(pending)
                "complete" -> {
                    val h = handler
                    handler = null
                    pending = null
                    h?.complete(
                        call.argument<String>("username") ?: "",
                        call.argument<String>("password") ?: "",
                    )
                    result.success(null)
                }
                "cancel" -> {
                    val h = handler
                    handler = null
                    pending = null
                    h?.cancel()
                    result.success(null)
                }
                "isEnabled" -> {
                    val enabled = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                        activity.getSystemService(AutofillManager::class.java)?.hasEnabledAutofillServices() == true
                    result.success(enabled)
                }
                "openSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        // Android closes this screen at once if the package named
                        // is already the service. To change away from Kavach,
                        // name one that does not exist and the list is shown.
                        val manager = activity.getSystemService(AutofillManager::class.java)
                        val name =
                            if (manager?.hasEnabledAutofillServices() == true) "${activity.packageName}.none"
                            else activity.packageName
                        try {
                            activity.startActivity(
                                Intent(Settings.ACTION_REQUEST_SET_AUTOFILL_SERVICE)
                                    .setData(Uri.parse("package:$name")),
                            )
                        } catch (_: Exception) {
                            activity.startActivity(Intent(Settings.ACTION_SETTINGS))
                        }
                    }
                    result.success(null)
                }
                "chromeNeedsSetup" -> result.success(ChromeAutofill.needsSetup(activity))
                "openChromeSettings" -> {
                    ChromeAutofill.openSettings(activity)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
