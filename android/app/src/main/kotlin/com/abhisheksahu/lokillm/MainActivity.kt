package com.abhisheksahu.lokillm

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                val intent = Intent(this, PickerKeepAliveService::class.java)
                when (call.method) {
                    "start" -> try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(null)
                    } catch (e: Exception) {
                        // For example ForegroundServiceStartNotAllowedException.
                        // Report it so the Dart side logs the real reason.
                        result.error("start_failed", e.toString(), null)
                    }
                    "stop" -> {
                        // Sent as a command, not stopService(): the service
                        // handles commands in order, so this stop always runs
                        // after the start has called startForeground(), even
                        // when the pick ends at once.
                        try {
                            startService(intent.setAction(PickerKeepAliveService.ACTION_STOP))
                        } catch (e: IllegalStateException) {
                            // App in the background and the service already
                            // gone (it timed out). Nothing is left to order.
                            stopService(intent)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    companion object {
        // Must match pickerKeepAliveChannel in picker_keep_alive.dart.
        // test/picker_keep_alive_test.dart checks that it does.
        private const val CHANNEL = "loki/picker_keep_alive"
    }
}
