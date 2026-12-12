package com.lynxd.movexa

import android.Manifest
import android.app.ActivityManager
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.KeyEvent
import android.view.WindowManager
import androidx.appcompat.app.AppCompatActivity
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.lagradost.cloudstream3.CommonActivity
import com.lynxd.movexa.extensions.CfClearance
import com.lynxd.movexa.extensions.CloudStreamHost
import com.lynxd.movexa.mihon.MihonCloudflare
import com.lynxd.movexa.extensions.CloudStreamSettingsActivity
import com.lynxd.movexa.mihon.MihonHost
import com.lynxd.movexa.mihon.MihonRuntime
import com.lynxd.movexa.mihon.MihonSettingsActivity
import io.flutter.embedding.android.FlutterEngineConfigurator
import io.flutter.embedding.android.FlutterFragment
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.plugins.util.GeneratedPluginRegister
import io.flutter.plugin.common.MethodChannel

/**
 * Hosts Flutter in a [FlutterFragment] so this activity can be an
 * [AppCompatActivity]. CloudStream plugins cast their load context to
 * AppCompatActivity and keep it for later dialogs/settings; FlutterActivity
 * cannot satisfy that cast, which is what blocked sources such as AnimePahe
 * from running their Cloudflare flow.
 */
class MainActivity : AppCompatActivity(), FlutterEngineConfigurator {
    private var playerChannel: MethodChannel? = null
    private var volumeKeysEnabled = false
    private lateinit var flutterFragment: FlutterFragment

    private companion object {
        private const val TAG = "MainActivity"
        private const val TAG_FLUTTER = "flutter_fragment"
        private const val NORMAL_THEME_META_DATA_KEY =
            "io.flutter.embedding.android.NormalTheme"
        private const val WEB_VIEW_REQUEST = 4412
        private const val NOTIFICATION_PERMISSION_REQUEST = 4413
    }

    /** Set while a source WebView is open; completed in [onActivityResult]. */
    private var pendingWebViewResult: MethodChannel.Result? = null

    /** Android 13+ only asks once per process; repeated prompts are noisy. */
    private var notificationPermissionRequested = false

    override fun onCreate(savedInstanceState: Bundle?) {
        switchLaunchThemeForNormalTheme()
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        val existing =
            supportFragmentManager.findFragmentByTag(TAG_FLUTTER) as? FlutterFragment
        flutterFragment = existing ?: FlutterFragment.withNewEngine()
            .shouldAttachEngineToActivity(true)
            .shouldAutomaticallyHandleOnBackPressed(true)
            .build<FlutterFragment>()
            .also {
                supportFragmentManager.beginTransaction()
                    .add(R.id.flutter_container, it, TAG_FLUTTER)
                    .commit()
            }
    }

    /** Mirrors FlutterActivity's launch -> normal theme swap. */
    private fun switchLaunchThemeForNormalTheme() {
        try {
            val activityInfo = packageManager.getActivityInfo(
                componentName,
                PackageManager.GET_META_DATA,
            )
            val normalThemeRID =
                activityInfo.metaData?.getInt(NORMAL_THEME_META_DATA_KEY, -1) ?: -1
            if (normalThemeRID != -1) setTheme(normalThemeRID)
        } catch (error: Exception) {
            Log.w(TAG, "Could not read NormalTheme meta-data", error)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        // FlutterFragment does not register generated plugins itself (that was
        // FlutterActivity's job), so shared_preferences/path_provider and every
        // other Flutter plugin would be missing without this call.
        GeneratedPluginRegister.registerGeneratedPlugins(flutterEngine)
        CloudStreamHost.init(applicationContext)
        MihonHost.init(applicationContext)
        CommonActivity.setActivityInstance(this)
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
            "com.lynxd.movexa/downloads",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val text = call.argument<String>("text")
                        ?: "Downloading in the background"
                    requestDownloadNotificationPermission()
                    try {
                        DownloadForegroundService.start(this, text)
                        result.success(true)
                    } catch (error: Exception) {
                        // Android 12+ can refuse a background FGS start. The
                        // Dart download keeps running while the app lives.
                        Log.w(TAG, "Could not start download service", error)
                        result.success(false)
                    }
                }
                "stop" -> {
                    DownloadForegroundService.stop(this)
                    result.success(true)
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
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.lynxd.movexa/extensions",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "install" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing extension URL", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) {
                        CloudStreamHost.install(
                            url,
                            call.argument<String>("sha256"),
                            call.argument<String>("name"),
                        )
                    }
                }
                "load" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing extension path", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { CloudStreamHost.load(path) }
                }
                "providers" -> runExtension(result) { CloudStreamHost.providers() }
                "search" -> {
                    val provider = call.argument<String>("provider")
                    val query = call.argument<String>("query")
                    if (provider.isNullOrBlank() || query.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or query", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { CloudStreamHost.search(provider, query) }
                }
                "searchStatus" -> {
                    val provider = call.argument<String>("provider")
                    val query = call.argument<String>("query")
                    if (provider.isNullOrBlank() || query.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or query", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) {
                        CloudStreamHost.searchWithStatus(provider, query)
                    }
                }
                "homePage" -> {
                    val provider = call.argument<String>("provider")
                    val data = call.argument<String>("data")
                    if (provider.isNullOrBlank() || data.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or home data", null)
                        return@setMethodCallHandler
                    }
                    val page = call.argument<Int>("page") ?: 1
                    val silent = call.argument<Boolean>("silent") != false
                    runExtension(result) {
                        CloudStreamHost.homePage(provider, data, page, silent)
                    }
                }
                "hasPluginSettings" -> {
                    val provider = call.argument<String>("provider")
                    if (provider.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { CloudStreamHost.hasSettings(provider) }
                }
                "openPluginSettings" -> {
                    val provider = call.argument<String>("provider")
                    if (provider.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider", null)
                        return@setMethodCallHandler
                    }
                    runOnUiThread {
                        try {
                            startActivity(
                                CloudStreamSettingsActivity.intent(this, provider),
                            )
                            result.success(true)
                        } catch (error: Throwable) {
                            result.error(
                                "extension_error",
                                error.message ?: error.javaClass.simpleName,
                                null,
                            )
                        }
                    }
                }
                "liveMainUrl" -> {
                    val provider = call.argument<String>("provider")
                    if (provider.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { CloudStreamHost.liveMainUrl(provider) }
                }
                "openWebView" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing URL", null)
                        return@setMethodCallHandler
                    }
                    val provider = call.argument<String>("provider")
                    val host = runCatching { Uri.parse(url).host }.getOrNull()
                    // Cloudflare binds cf_clearance to the exact UA that solved
                    // it. Use the per-host UA the extension already sent; never
                    // fall back to a generic WebView UA when one is known.
                    val userAgent = if (provider?.startsWith("mihon:") == true) {
                        MihonCloudflare.solveUaFor(host) ?: MihonRuntime.USER_AGENT
                    } else {
                        CfClearance.solveUaFor(host) ?: CfClearance.defaultUserAgent
                    }
                    val title = call.argument<String>("title") ?: "Source"
                    if (pendingWebViewResult != null) {
                        result.error(
                            "busy",
                            "A source browser is already open",
                            null,
                        )
                        return@setMethodCallHandler
                    }
                    pendingWebViewResult = result
                    runOnUiThread {
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(
                                SourceWebViewActivity.intent(
                                    this,
                                    url,
                                    title,
                                    userAgent,
                                    provider = provider,
                                    stayOpen = call.argument<Boolean>("stayOpen") == true,
                                ),
                                WEB_VIEW_REQUEST,
                            )
                        } catch (error: Throwable) {
                            pendingWebViewResult = null
                            result.error(
                                "extension_error",
                                error.message ?: error.javaClass.simpleName,
                                null,
                            )
                        }
                    }
                }
                "resetPluginData" -> {
                    val provider = call.argument<String>("provider")
                    if (provider.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { CloudStreamHost.resetPluginData(provider) }
                }
                "loadMedia" -> {
                    val provider = call.argument<String>("provider")
                    val url = call.argument<String>("url")
                    if (provider.isNullOrBlank() || url.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or title URL", null)
                        return@setMethodCallHandler
                    }
                    val silent = call.argument<Boolean>("silent") == true
                    runExtension(result) {
                        CloudStreamHost.loadMedia(provider, url, silent)
                    }
                }
                "links" -> {
                    val provider = call.argument<String>("provider")
                    val data = call.argument<String>("data")
                    if (provider.isNullOrBlank() || data.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or episode data", null)
                        return@setMethodCallHandler
                    }
                    val fast = call.argument<Boolean>("fast") == true
                    val silent = call.argument<Boolean>("silent") == true
                    runExtension(result) {
                        CloudStreamHost.links(provider, data, fast, silent)
                    }
                }
                "pollLinks" -> {
                    val provider = call.argument<String>("provider")
                    val data = call.argument<String>("data")
                    if (provider.isNullOrBlank() || data.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or episode data", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { CloudStreamHost.pollLinks(provider, data) }
                }
                "cancelLinks" -> {
                    val provider = call.argument<String>("provider")
                    val data = call.argument<String>("data")
                    if (provider.isNullOrBlank() || data.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or episode data", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) {
                        CloudStreamHost.cancelLinks(provider, data)
                        true
                    }
                }
                "uninstall" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing extension path", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { CloudStreamHost.uninstall(path) }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.lynxd.movexa/mihon",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "install" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing extension URL", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) {
                        MihonHost.install(
                            url,
                            call.argument<String>("sha256"),
                            call.argument<String>("name"),
                        )
                    }
                }
                "load" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing extension path", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { MihonHost.load(path) }
                }
                "providers" -> runExtension(result) { MihonHost.providers() }
                "search" -> {
                    val provider = call.argument<String>("provider")
                    val query = call.argument<String>("query")
                    if (provider.isNullOrBlank() || query.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or query", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { MihonHost.search(provider, query) }
                }
                "loadMedia" -> {
                    val provider = call.argument<String>("provider")
                    val url = call.argument<String>("url")
                    if (provider.isNullOrBlank() || url.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or title URL", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) {
                        MihonHost.loadMedia(
                            provider,
                            url,
                            call.argument<String>("name"),
                            call.argument<Boolean>("silent") == true,
                        )
                    }
                }
                "pages" -> {
                    val provider = call.argument<String>("provider")
                    val data = call.argument<String>("data")
                    if (provider.isNullOrBlank() || data.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or chapter", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { MihonHost.pages(provider, data) }
                }
                "hasSettings" -> {
                    val provider = call.argument<String>("provider")
                    if (provider.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { MihonHost.hasSettings(provider) }
                }
                "openSettings" -> {
                    val provider = call.argument<String>("provider")
                    if (provider.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider", null)
                        return@setMethodCallHandler
                    }
                    val title = call.argument<String>("title")
                    runOnUiThread {
                        try {
                            startActivity(
                                MihonSettingsActivity.intent(
                                    this,
                                    provider,
                                    title,
                                ),
                            )
                            result.success(true)
                        } catch (error: Throwable) {
                            result.error(
                                "extension_error",
                                error.message ?: error.javaClass.simpleName,
                                null,
                            )
                        }
                    }
                }
                "sourceUrl" -> {
                    val provider = call.argument<String>("provider")
                    if (provider.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { MihonHost.sourceUrl(provider) }
                }
                "sourceName" -> {
                    val provider = call.argument<String>("provider")
                    if (provider.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { MihonHost.sourceName(provider) }
                }
                "uninstall" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing extension path", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) {
                        MihonHost.uninstall(path)
                        true
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun requestDownloadNotificationPermission() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
        if (granted || notificationPermissionRequested) return
        notificationPermissionRequested = true
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            NOTIFICATION_PERMISSION_REQUEST,
        )
    }

    private fun runExtension(result: MethodChannel.Result, block: () -> Any?) {
        Thread {
            try {
                val value = block()
                runOnUiThread { result.success(value) }
            } catch (error: Throwable) {
                Log.e("MOVEXA", "Extension call failed", error)
                runOnUiThread {
                    result.error(
                        "extension_error",
                        error.message ?: error.javaClass.simpleName,
                        null,
                    )
                }
            }
        }.start()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        // The engine dies with this activity; channels are re-created by the
        // next configureFlutterEngine call.
    }

    // FlutterActivity forwarded these callbacks internally. With a fragment
    // host we must pass them down or Flutter misses lifecycle/permission/
    // activity-result events.
    override fun onPostResume() {
        super.onPostResume()
        flutterFragment.onPostResume()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        flutterFragment.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    /**
     * Plugins such as image_picker launch their picker with
     * `Activity.startActivityForResult`, so the result lands here, not on the
     * FlutterFragment. FlutterActivity forwards it to the engine internally;
     * with a fragment host we must forward it ourselves or the plugin's
     * pending call never completes.
     */
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == WEB_VIEW_REQUEST) {
            pendingWebViewResult?.success(true)
            pendingWebViewResult = null
        }
        super.onActivityResult(requestCode, resultCode, data)
        flutterFragment.onActivityResult(requestCode, resultCode, data)
    }

    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        flutterFragment.onTrimMemory(level)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        flutterFragment.onNewIntent(intent)
        setIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        CommonActivity.setActivityInstance(this)
        CloudStreamHost.setActivity(this)
        MihonRuntime.setActivity(this)
    }

    override fun onPause() {
        MihonRuntime.setActivity(null)
        CloudStreamHost.setActivity(null)
        CommonActivity.setActivityInstance(null)
        super.onPause()
    }

    override fun onDestroy() {
        MihonRuntime.setActivity(null)
        CloudStreamHost.setActivity(null)
        if (CommonActivity.getActivity() === this) {
            CommonActivity.setActivityInstance(null)
        }
        DownloadForegroundService.stop(this)
        super.onDestroy()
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
