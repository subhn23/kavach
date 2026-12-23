package dev.kavach.kavach.autofill

import android.app.PendingIntent
import android.os.Build
import android.os.CancellationSignal
import android.service.autofill.AutofillService
import android.service.autofill.FillCallback
import android.service.autofill.FillRequest
import android.service.autofill.FillResponse
import android.service.autofill.SaveCallback
import android.service.autofill.SaveInfo
import android.service.autofill.SaveRequest
import android.widget.RemoteViews
import androidx.annotation.RequiresApi
import dev.kavach.kavach.R

/**
 * Android's entry point. It never sees vault contents: filling always goes
 * through [AutofillActivity], where the user unlocks and chooses.
 */
@RequiresApi(Build.VERSION_CODES.O)
class KavachAutofillService : AutofillService() {
    private var requestCode = 0

    override fun onFillRequest(request: FillRequest, cancellationSignal: CancellationSignal, callback: FillCallback) {
        try {
            val structure = request.fillContexts.last().structure
            val pkg = structure.activityComponent.packageName
            if (pkg == packageName) return callback.onSuccess(null)
            val form = StructureReader.parse(structure)
            val ids = listOfNotNull(form.username, form.password)
            if (ids.isEmpty()) return callback.onSuccess(null)

            val flags = PendingIntent.FLAG_CANCEL_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0)
            val auth = PendingIntent.getActivity(
                this, requestCode++, AutofillActivity.fillIntent(this, pkg, form.webDomain), flags,
            )
            val presentation = RemoteViews(packageName, R.layout.autofill_item).apply {
                setTextViewText(R.id.autofill_text, getString(R.string.autofill_unlock))
            }
            @Suppress("DEPRECATION")
            val response = FillResponse.Builder()
                .setAuthentication(ids.toTypedArray(), auth.intentSender, presentation)
            if (form.password != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                var type = SaveInfo.SAVE_DATA_TYPE_PASSWORD
                if (form.username != null) type = type or SaveInfo.SAVE_DATA_TYPE_USERNAME
                val save = SaveInfo.Builder(type, arrayOf(form.password))
                form.username?.let { save.setOptionalIds(arrayOf(it)) }
                response.setSaveInfo(save.build())
            }
            callback.onSuccess(response.build())
        } catch (e: Exception) {
            callback.onSuccess(null)
        }
    }

    override fun onSaveRequest(request: SaveRequest, callback: SaveCallback) {
        try {
            val contexts = request.fillContexts
            val structure = contexts.last().structure
            val pkg = structure.activityComponent.packageName
            val form = StructureReader.parse(structure)
            val password = form.passwordValue.orEmpty()
            // On two-step logins the username was on an earlier screen.
            val username = form.usernameValue?.takeIf { it.isNotBlank() }
                ?: contexts.asReversed().drop(1).firstNotNullOfOrNull {
                    StructureReader.parse(it.structure).usernameValue?.takeIf(String::isNotBlank)
                }
                ?: ""
            if (password.isEmpty() || Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
                return callback.onSuccess()
            }
            val pi = PendingIntent.getActivity(
                this, requestCode++,
                AutofillActivity.saveIntent(this, pkg, form.webDomain, username, password),
                PendingIntent.FLAG_CANCEL_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            callback.onSuccess(pi.intentSender)
        } catch (e: Exception) {
            callback.onFailure("Kavach could not read this form")
        }
    }
}
