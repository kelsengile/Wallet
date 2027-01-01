package com.example.wallet // <- KEEP your existing package line

import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var channel: MethodChannel? = null
    private var pending: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Don't reopen the sheet on recreation or when launched from Recents.
        if (savedInstanceState == null) read(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        read(intent)
        if (pending != null) channel?.invokeMethod("open", null)
    }

    private fun read(intent: Intent) {
        val old = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (intent.action == WalletWidget.ACTION && !old) {
            pending = intent.getStringExtra(WalletWidget.EXTRA)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wallet/widget")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "takeAction" -> {
                    result.success(pending)
                    pending = null
                }
                "colors" -> {
                    val edit = getSharedPreferences(WalletWidget.PREFS, Context.MODE_PRIVATE).edit()
                    (call.arguments as Map<*, *>).forEach { (k, v) ->
                        edit.putInt(k as String, (v as Number).toInt())
                    }
                    edit.apply()
                    WalletWidget.refresh(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
