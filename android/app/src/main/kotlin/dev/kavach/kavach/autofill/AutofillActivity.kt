package dev.kavach.kavach.autofill

import android.app.Activity
import android.app.assist.AssistStructure
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.service.autofill.Dataset
import android.view.WindowManager
import android.view.autofill.AutofillId
import android.view.autofill.AutofillManager
import android.view.autofill.AutofillValue
import android.widget.RemoteViews
import androidx.annotation.RequiresApi
import dev.kavach.kavach.EngineHolder
import dev.kavach.kavach.R
import dev.kavach.kavach.ScreenChannel
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Opened by Android when the user taps "Fill with Kavach", or after they
 * agree to save a login. Shows the Kavach UI (unlock first if needed) on the
 * shared engine, and returns the chosen login to Android.
 */
@RequiresApi(Build.VERSION_CODES.O)
class AutofillActivity : FlutterFragmentActivity(), AutofillBridge.Handler {
    private var usernameId: AutofillId? = null
    private var passwordId: AutofillId? = null
    private var answered = false

    override fun onCreate(savedInstanceState: Bundle?) {
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        EngineHolder.get(this)
        super.onCreate(savedInstanceState)
        val mode = intent.getStringExtra(EXTRA_MODE) ?: MODE_FILL
        val pkg = intent.getStringExtra(EXTRA_PACKAGE) ?: ""
        val request = mutableMapOf<String, Any?>(
            "mode" to mode,
            "packageName" to pkg,
            "certSha256" to AppIdentity.certSha256(this, pkg),
            "appLabel" to AppIdentity.label(this, pkg),
            "webDomain" to intent.getStringExtra(EXTRA_DOMAIN),
        )
        if (mode == MODE_FILL) {
            @Suppress("DEPRECATION")
            val structure: AssistStructure? = intent.getParcelableExtra(AutofillManager.EXTRA_ASSIST_STRUCTURE)
            if (structure == null) {
                finishWith(Activity.RESULT_CANCELED, null)
                return
            }
            val form = StructureReader.parse(structure)
            usernameId = form.username
            passwordId = form.password
            if (form.webDomain != null) request["webDomain"] = form.webDomain
        } else {
            request["username"] = intent.getStringExtra(EXTRA_USERNAME) ?: ""
            request["password"] = intent.getStringExtra(EXTRA_PASSWORD) ?: ""
        }
        AutofillBridge.begin(request, this)
    }

    override fun getCachedEngineId(): String = EngineHolder.ID

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ScreenChannel.attach(flutterEngine, this)
        AutofillBridge.attach(flutterEngine, this)
    }

    override fun complete(username: String, password: String) {
        if (intent.getStringExtra(EXTRA_MODE) == MODE_SAVE) {
            finishWith(Activity.RESULT_OK, null)
            return
        }
        val presentation = RemoteViews(packageName, R.layout.autofill_item).apply {
            setTextViewText(R.id.autofill_text, "Kavach")
        }
        @Suppress("DEPRECATION")
        val b = Dataset.Builder(presentation)
        var any = false
        usernameId?.let { if (username.isNotEmpty()) { b.setValue(it, AutofillValue.forText(username)); any = true } }
        passwordId?.let { if (password.isNotEmpty()) { b.setValue(it, AutofillValue.forText(password)); any = true } }
        if (!any) {
            finishWith(Activity.RESULT_CANCELED, null)
            return
        }
        finishWith(
            Activity.RESULT_OK,
            Intent().putExtra(AutofillManager.EXTRA_AUTHENTICATION_RESULT, b.build()),
        )
    }

    override fun cancel() = finishWith(Activity.RESULT_CANCELED, null)

    private fun finishWith(code: Int, data: Intent?) {
        answered = true
        setResult(code, data)
        finish()
    }

    override fun onDestroy() {
        if (!answered) AutofillBridge.abandon(this)
        super.onDestroy()
    }

    companion object {
        const val EXTRA_MODE = "kavach.mode"
        const val EXTRA_PACKAGE = "kavach.package"
        const val EXTRA_DOMAIN = "kavach.domain"
        const val EXTRA_USERNAME = "kavach.username"
        const val EXTRA_PASSWORD = "kavach.password"
        const val MODE_FILL = "fill"
        const val MODE_SAVE = "save"

        fun fillIntent(context: Context, pkg: String, domain: String?) =
            Intent(context, AutofillActivity::class.java)
                .putExtra(EXTRA_MODE, MODE_FILL)
                .putExtra(EXTRA_PACKAGE, pkg)
                .putExtra(EXTRA_DOMAIN, domain)

        fun saveIntent(context: Context, pkg: String, domain: String?, username: String, password: String) =
            Intent(context, AutofillActivity::class.java)
                .putExtra(EXTRA_MODE, MODE_SAVE)
                .putExtra(EXTRA_PACKAGE, pkg)
                .putExtra(EXTRA_DOMAIN, domain)
                .putExtra(EXTRA_USERNAME, username)
                .putExtra(EXTRA_PASSWORD, password)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    }
}
