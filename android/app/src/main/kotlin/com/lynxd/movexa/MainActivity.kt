package com.lynxd.movexa

import android.app.ActivityManager
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.os.BatteryManager
import android.view.KeyEvent
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var playerChannel: MethodChannel? = null
    private var volumeKeysEnabled = false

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
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.lynxd.movexa/share",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "shareText" -> {
                    val text = call.argument<String>("text") ?: ""
                    val intent = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_TEXT, text)
                    }
                    try {
                        startActivity(
                            Intent.createChooser(intent, "Share MOVEXA"),
                        )
                        result.success(true)
                    } catch (error: ActivityNotFoundException) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
        playerChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.lynxd.movexa/player",
        ).also { channel ->            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getBatteryLevel" -> {
                        val manager =
                            getSystemService(Context.BATTERY_SERVICE) as BatteryManager
                        result.success(manager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY))
                    }
                    "getVolume" -> {
                        val audio =
                            getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                        val current = audio.getStreamVolume(AudioManager.STREAM_MUSIC)
                        result.success(if (max <= 0) 0.0 else current.toDouble() / max)
                    }
                    "setVolume" -> {
                        val value = call.argument<Double>("value") ?: 0.5
                        val audio =
                            getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                        val target = (value.coerceIn(0.0, 1.0) * max).toInt()
                        audio.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
                        result.success(true)
                    }
                    "setBrightness" -> {
                        val value = call.argument<Double>("value") ?: -1.0
                        val params = window.attributes
                        params.screenBrightness = if (value < 0) {
                            WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                        } else {
                            value.coerceIn(0.01, 1.0).toFloat()
                        }
                        window.attributes = params
                        result.success(true)
                    }
                    "setKeepScreenOn" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        if (enabled) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                        result.success(true)
                    }
                    "setVolumeKeysEnabled" -> {
                        volumeKeysEnabled = call.argument<Boolean>("enabled") ?: false
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (volumeKeysEnabled &&
            (event.keyCode == KeyEvent.KEYCODE_VOLUME_UP ||
                event.keyCode == KeyEvent.KEYCODE_VOLUME_DOWN)
        ) {
            if (event.action == KeyEvent.ACTION_DOWN) {
                playerChannel?.invokeMethod(
                    "volumeKey",
                    if (event.keyCode == KeyEvent.KEYCODE_VOLUME_UP) "up" else "down",
                )
            }
            return true
        }
        return super.dispatchKeyEvent(event)
    }
}
