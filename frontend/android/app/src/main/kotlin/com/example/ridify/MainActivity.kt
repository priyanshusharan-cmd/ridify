package com.example.ridify

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.PowerManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var power: MethodChannel? = null
    private val changed = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            power?.invokeMethod("saving", saving())
        }
    }

    // Tells the app when Battery Saver is on, so films can rest
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        power = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ridify/power").apply {
            setMethodCallHandler { call, result ->
                if (call.method == "saving") result.success(saving()) else result.notImplemented()
            }
        }
        registerReceiver(changed, IntentFilter(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED))
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        unregisterReceiver(changed)
        power = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun saving() = (getSystemService(Context.POWER_SERVICE) as PowerManager).isPowerSaveMode
}
