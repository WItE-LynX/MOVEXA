package com.lynxd.movexa

import android.Manifest
import android.app.ActivityManager
import android.app.NotificationChannel
import android.app.NotificationManager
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
import android.provider.Settings
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.util.Log
import android.view.KeyEvent
import android.view.WindowManager
import androidx.appcompat.app.AppCompatActivity
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.lagradost.cloudstream3.CommonActivity
import com.lynxd.movexa.aniyomi.AniyomiHost
import com.lynxd.movexa.aniyomi.AniyomiSettingsActivity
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
import java.io.File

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
        private const val VOICE_PERMISSION_REQUEST = 4414
    }

    /** Set while a source WebView is open; completed in [onActivityResult]. */
    private var pendingWebViewResult: MethodChannel.Result? = null

    /** Android 13+ only asks once per process; repeated prompts are noisy. */
    private var notificationPermissionRequested = false

    /** Held while the RECORD_AUDIO prompt is on screen. */
    private var pendingVoiceResult: MethodChannel.Result? = null
    private var speechRecognizer: SpeechRecognizer? = null
    private var speechResult: MethodChannel.Result? = null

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
        ensurePushChannel()
        CloudStreamHost.init(applicationContext)
        MihonHost.init(applicationContext)
        AniyomiHost.init(applicationContext)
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
                "openNotificationSettings" -> {
                    try {
                        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        } else {
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.parse("package:$packageName"),
                            )
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (error: Exception) {
                        Log.w(TAG, "Could not open notification settings", error)
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.lynxd.movexa/updater",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "abis" -> result.success(Build.SUPPORTED_ABIS.toList())
                "canInstall" -> result.success(canRequestPackageInstalls())
                "openInstallSettings" -> result.success(openInstallPermissionSettings())
                "installApk" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrEmpty()) {
                        result.error("bad_path", "Missing APK path", null)
                        return@setMethodCallHandler
                    }
                    val apk = File(path)
                    if (!apk.isFile) {
                        result.error("missing_apk", "APK file does not exist", null)
                        return@setMethodCallHandler
                    }
                    if (!canRequestPackageInstalls()) {
                        openInstallPermissionSettings()
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val uri = FileProvider.getUriForFile(
                            this,
                            "$packageName.fileprovider",
                            apk,
                        )
                        val intent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(
                                uri,
                                "application/vnd.android.package-archive",
                            )
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            putExtra(Intent.EXTRA_NOT_UNKNOWN_SOURCE, true)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (error: Exception) {
                        Log.w(TAG, "Could not open APK installer", error)
                        result.error(
                            "install_failed",
                            error.message ?: "Could not open installer",
                            null,
                        )
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.lynxd.movexa/speech",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isAvailable" -> result.success(
                    SpeechRecognizer.isRecognitionAvailable(this),
                )
                "listen" -> startVoiceSearch(result)
                "cancel" -> {
                    stopVoiceSearch()
                    result.success(true)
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
                "update" -> {
                    val text = call.argument<String>("text")
                        ?: "Downloading in the background"
                    val percent = call.argument<Int>("percent") ?: -1
                    try {
                        DownloadForegroundService.update(this, text, percent)
                        result.success(true)
                    } catch (error: Exception) {
                        // The service may not be running (or Android may have
                        // stopped it at the dataSync cap); the download itself
                        // keeps going and the UI still shows progress.
                        Log.w(TAG, "Could not update download service", error)
                        result.success(false)
                    }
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
            "com.lynxd.movexa/manga_ai",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "enhance" -> {
                    val inputPath = call.argument<String>("inputPath")
                    val modelPath = call.argument<String>("modelPath")
                    val outputPath = call.argument<String>("outputPath")
                    if (inputPath.isNullOrBlank() ||
                        modelPath.isNullOrBlank() ||
                        outputPath.isNullOrBlank()
                    ) {
                        result.error("bad_arguments", "Missing image or model path", null)
                        return@setMethodCallHandler
                    }
                    Thread {
                        try {
                            val value = MangaAiEnhancer.enhance(
                                inputPath,
                                modelPath,
                                outputPath,
                            )
                            runOnUiThread { result.success(value) }
                        } catch (error: Throwable) {
                            Log.e(TAG, "Manga AI enhance failed", error)
                            runOnUiThread {
                                result.error(
                                    "enhance_failed",
                                    error.message ?: error.javaClass.simpleName,
                                    null,
                                )
                            }
                        }
                    }.start()
                }
                else -> result.notImplemented()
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
                    if (provider.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider", null)
                        return@setMethodCallHandler
                    }
                    // An empty home data is valid: most providers ignore it and
                    // serve their default rows. Only MovieBox needs a feed tag.
                    val data = call.argument<String>("data") ?: ""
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
                    val userAgent = if (provider?.startsWith("mihon:") == true ||
                        provider?.startsWith("aniyomi:") == true
                    ) {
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
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.lynxd.movexa/aniyomi",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "install" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing extension URL", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) {
                        AniyomiHost.install(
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
                    runExtension(result) { AniyomiHost.load(path) }
                }
                "providers" -> runExtension(result) { AniyomiHost.providers() }
                "search" -> {
                    val provider = call.argument<String>("provider")
                    val query = call.argument<String>("query")
                    if (provider.isNullOrBlank() || query.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or query", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { AniyomiHost.search(provider, query) }
                }
                "loadMedia" -> {
                    val provider = call.argument<String>("provider")
                    val url = call.argument<String>("url")
                    if (provider.isNullOrBlank() || url.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or title URL", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) {
                        AniyomiHost.loadMedia(
                            provider,
                            url,
                            call.argument<String>("name"),
                            call.argument<Boolean>("silent") == true,
                        )
                    }
                }
                "links" -> {
                    val provider = call.argument<String>("provider")
                    val data = call.argument<String>("data")
                    if (provider.isNullOrBlank() || data.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or episode data", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) {
                        AniyomiHost.links(
                            provider,
                            data,
                            call.argument<Boolean>("fast") == true,
                            call.argument<Boolean>("silent") == true,
                        )
                    }
                }
                "pollLinks" -> {
                    val provider = call.argument<String>("provider")
                    val data = call.argument<String>("data")
                    if (provider.isNullOrBlank() || data.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or episode data", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { AniyomiHost.pollLinks(provider, data) }
                }
                "cancelLinks" -> {
                    val provider = call.argument<String>("provider")
                    val data = call.argument<String>("data")
                    if (provider.isNullOrBlank() || data.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider or episode data", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) {
                        AniyomiHost.cancelLinks(provider, data)
                        true
                    }
                }
                "hasSettings" -> {
                    val provider = call.argument<String>("provider")
                    if (provider.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { AniyomiHost.hasSettings(provider) }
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
                                AniyomiSettingsActivity.intent(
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
                    runExtension(result) { AniyomiHost.sourceUrl(provider) }
                }
                "sourceName" -> {
                    val provider = call.argument<String>("provider")
                    if (provider.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing provider", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) { AniyomiHost.sourceName(provider) }
                }
                "uninstall" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("bad_arguments", "Missing extension path", null)
                        return@setMethodCallHandler
                    }
                    runExtension(result) {
                        AniyomiHost.uninstall(path)
                        true
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun startVoiceSearch(result: MethodChannel.Result) {
        if (pendingVoiceResult != null) {
            result.error("busy", "Waiting for microphone permission", null)
            return
        }
        if (!SpeechRecognizer.isRecognitionAvailable(this)) {
            result.error(
                "unavailable",
                "No speech recognition service on this device",
                null,
            )
            return
        }
        if (ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.RECORD_AUDIO,
            ) == PackageManager.PERMISSION_GRANTED
        ) {
            beginVoiceListening(result)
            return
        }
        pendingVoiceResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.RECORD_AUDIO),
            VOICE_PERMISSION_REQUEST,
        )
    }

    private fun beginVoiceListening(result: MethodChannel.Result) {
        if (speechResult != null) {
            result.error("busy", "Speech recognition is already running", null)
            return
        }
        speechResult = result
        runOnUiThread {
            try {
                val recognizer = SpeechRecognizer.createSpeechRecognizer(this)
                speechRecognizer = recognizer
                recognizer.setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) {}
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) {}
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() {}
                    override fun onPartialResults(partialResults: Bundle?) {}
                    override fun onEvent(eventType: Int, params: Bundle?) {}

                    override fun onError(error: Int) {
                        finishVoiceSearch(errorCode = error)
                    }

                    override fun onResults(results: Bundle?) {
                        val matches = results?.getStringArrayList(
                            SpeechRecognizer.RESULTS_RECOGNITION,
                        )
                        val text = matches
                            ?.firstOrNull { it.isNotBlank() }
                            ?.trim()
                        if (text.isNullOrEmpty()) {
                            finishVoiceSearch(
                                errorCode = SpeechRecognizer.ERROR_NO_MATCH,
                            )
                        } else {
                            finishVoiceSearch(text = text)
                        }
                    }
                })
                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(
                        RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                        RecognizerIntent.LANGUAGE_MODEL_FREE_FORM,
                    )
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, "en-IN")
                    putExtra(RecognizerIntent.EXTRA_PROMPT, "Search MOVEXA")
                    putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, false)
                }
                recognizer.startListening(intent)
            } catch (error: Exception) {
                Log.w(TAG, "Speech recognition could not start", error)
                finishVoiceSearch(errorCode = -1)
            }
        }
    }

    private fun finishVoiceSearch(text: String? = null, errorCode: Int? = null) {
        val result = speechResult ?: return
        speechResult = null
        val recognizer = speechRecognizer
        speechRecognizer = null
        try {
            recognizer?.cancel()
            recognizer?.destroy()
        } catch (_: Exception) {
            // The recognizer is already gone; nothing else to release.
        }
        if (text != null) {
            result.success(text)
            return
        }
        val code = when (errorCode) {
            SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "permission_denied"
            SpeechRecognizer.ERROR_NO_MATCH -> "no_match"
            SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "no_speech"
            SpeechRecognizer.ERROR_NETWORK,
            SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "network"
            SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "busy"
            SpeechRecognizer.ERROR_AUDIO -> "audio"
            SpeechRecognizer.ERROR_SERVER -> "server"
            SpeechRecognizer.ERROR_CLIENT -> "cancelled"
            else -> "failed"
        }
        val message = when (code) {
            "permission_denied" -> "Microphone permission was denied"
            "no_match" -> "No speech was recognised"
            "no_speech" -> "Nothing was heard"
            "network" -> "Speech recognition needs a network connection"
            "busy" -> "Speech recognition is busy"
            "audio" -> "Microphone could not start"
            "cancelled" -> "Voice search was cancelled"
            else -> "Voice search failed"
        }
        result.error(code, message, null)
    }

    private fun stopVoiceSearch() {
        val result = speechResult
        speechResult = null
        val recognizer = speechRecognizer
        speechRecognizer = null
        try {
            recognizer?.cancel()
            recognizer?.destroy()
        } catch (_: Exception) {
            // Nothing to release.
        }
        if (result != null) {
            result.error("cancelled", "Voice search was cancelled", null)
        }
    }

    /** Creates the FCM tray channel before any message can arrive. */
    private fun ensurePushChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return
        val channel = NotificationChannel(
            "movexa_updates",
            "MOVEXA updates",
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = "Releases, downloads, recommendations and account alerts"
        }
        manager.createNotificationChannel(channel)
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

    private fun canRequestPackageInstalls(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        return packageManager.canRequestPackageInstalls()
    }

    private fun openInstallPermissionSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return try {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName"),
            ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
            startActivity(intent)
            true
        } catch (error: Exception) {
            Log.w(TAG, "Could not open unknown-sources settings", error)
            false
        }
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
        if (requestCode == VOICE_PERMISSION_REQUEST) {
            val pending = pendingVoiceResult
            pendingVoiceResult = null
            if (pending != null) {
                val granted = grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED
                if (granted) {
                    beginVoiceListening(pending)
                } else {
                    pending.error(
                        "permission_denied",
                        "Microphone permission was denied",
                        null,
                    )
                }
            }
        }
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
        stopVoiceSearch()
        pendingVoiceResult = null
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
