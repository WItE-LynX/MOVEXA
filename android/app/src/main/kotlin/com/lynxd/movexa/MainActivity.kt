package com.lynxd.movexa

import android.app.ActivityManager
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.lynxd.movexa/device",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isLowRamDevice" -> {
                    val manager =
                        getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                    result.success(manager.isLowRamDevice)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.lynxd.movexa/launcher",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "setLauncherIcon" -> {
                    val design = call.argument<String>("design") ?: "x"
                    val aliases = mapOf(
                        "x" to "LauncherX",
                        "m" to "LauncherM",
                        "dragon" to "LauncherDragon",
                    )
                    if (!aliases.containsKey(design)) {
                        result.error("unknown_design", "Unknown icon design", design)
                        return@setMethodCallHandler
                    }
                    try {
                        val manager = packageManager
                        for ((key, alias) in aliases) {
                            val component =
                                ComponentName(packageName, "$packageName.$alias")
                            val state = if (key == design) {
                                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                            } else {
                                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                            }
                            manager.setComponentEnabledSetting(
                                component,
                                state,
                                PackageManager.DONT_KILL_APP,
                            )
                        }
                        result.success(true)
                    } catch (error: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
