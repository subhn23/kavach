package dev.kavach.kavach.autofill

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import java.security.MessageDigest

/** Who is asking: the app's label and its signing certificate digest. */
object AppIdentity {
    fun label(context: Context, pkg: String): String? = try {
        val pm = context.packageManager
        pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
    } catch (_: Exception) {
        null
    }

    /** SHA-256 of the signing certificate(s), hex, sorted and joined with '+'. */
    @Suppress("DEPRECATION")
    fun certSha256(context: Context, pkg: String): String = try {
        val pm = context.packageManager
        val sigs = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val info = pm.getPackageInfo(pkg, PackageManager.GET_SIGNING_CERTIFICATES).signingInfo
            if (info == null) emptyArray()
            else if (info.hasMultipleSigners()) info.apkContentsSigners else info.signingCertificateHistory
        } else {
            pm.getPackageInfo(pkg, PackageManager.GET_SIGNATURES).signatures
        } ?: emptyArray()
        val digest = MessageDigest.getInstance("SHA-256")
        sigs.map { s -> digest.digest(s.toByteArray()).joinToString("") { "%02x".format(it) } }
            .sorted().joinToString("+")
    } catch (_: Exception) {
        ""
    }
}
