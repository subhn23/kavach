package dev.kavach.kavach

import android.os.Bundle
import dev.kavach.kavach.autofill.AutofillBridge
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

// FlutterFragmentActivity is required by the biometric prompt (local_auth).
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        EngineHolder.get(this)
        super.onCreate(savedInstanceState)
    }

    override fun getCachedEngineId(): String = EngineHolder.ID

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ScreenChannel.attach(flutterEngine, this)
        AutofillBridge.attach(flutterEngine, this)
        LauncherIcons.attach(flutterEngine)
    }

    override fun onStop() {
        super.onStop()
        if (!isChangingConfigurations) LauncherIcons.apply(this)
    }
}
