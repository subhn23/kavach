package dev.kavach.kavach

import android.app.Activity
import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * One launcher alias per accent preset, only one enabled. Switching can close
 * the app on some launchers, so it waits until the app is left.
 */
object LauncherIcons {
    private val ids = listOf(
        "cobalt",
        "indigo",
        "teal",
        "green",
        "orange",
        "purple",
        "slate",
        "crimson",
    )
    private var wanted: String? = null

    fun attach(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "dev.kavach/launcher_icon")
            .setMethodCallHandler { call, result ->
                if (call.method == "set") {
                    wanted = (call.arguments as? String)?.takeIf { it in ids }
                    result.success(null)
                } else result.notImplemented()
            }
    }

    fun apply(activity: Activity) {
        val id = wanted ?: return
        // The new icon is enabled first, so there is always one to launch.
        set(activity, id, true)
        ids.filter { it != id }.forEach { set(activity, it, false) }
    }

    private fun set(activity: Activity, id: String, on: Boolean) {
        val alias = ComponentName(
            activity.packageName,
            "${MainActivity::class.java.`package`!!.name}.Launcher${id.replaceFirstChar { it.uppercase() }}",
        )
        val state =
            if (on) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            else PackageManager.COMPONENT_ENABLED_STATE_DISABLED
        val pm = activity.packageManager
        if (pm.getComponentEnabledSetting(alias) != state) {
            pm.setComponentEnabledSetting(alias, state, PackageManager.DONT_KILL_APP)
        }
    }
}
