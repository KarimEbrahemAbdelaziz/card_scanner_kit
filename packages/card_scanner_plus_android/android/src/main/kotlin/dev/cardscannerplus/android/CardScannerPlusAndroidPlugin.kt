package dev.cardscannerplus.android

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.Surface
import android.view.WindowManager
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.LifecycleOwner
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import io.flutter.view.TextureRegistry
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Flutter entry point for the Android implementation of card_scanner_plus.
 *
 * Serves the method and event channels described in PROTOCOL.md (in
 * card_scanner_plus_platform_interface). The camera runs in [CameraSession];
 * text recognition in [TextRecognizer]. Card parsing happens in Dart.
 *
 * Channel calls and events use the main thread.
 */
class CardScannerPlusAndroidPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler,
    PluginRegistry.RequestPermissionsResultListener {

    private lateinit var context: Context
    private lateinit var textures: TextureRegistry
    private lateinit var permission: CameraPermission
    private var methods: MethodChannel? = null
    private var events: EventChannel? = null
    private var eventSink: EventChannel.EventSink? = null

    private var activityBinding: ActivityPluginBinding? = null
    private var hostLifecycle: Lifecycle? = null
    private var secureFlagAdded = false

    private var session: CameraSession? = null
    private var imageExecutor: ExecutorService? = null
    private var stillImages: StillImageRecognizer? = null
    private val main = Handler(Looper.getMainLooper())

    private val hostObserver = LifecycleEventObserver { _, event ->
        when (event) {
            Lifecycle.Event.ON_START -> session?.setHostStarted(true)
            Lifecycle.Event.ON_STOP -> session?.setHostStarted(false)
            else -> Unit
        }
    }

    // region FlutterPlugin

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        textures = binding.textureRegistry
        permission = CameraPermission(context)
        methods = MethodChannel(binding.binaryMessenger, METHOD_CHANNEL).also { it.setMethodCallHandler(this) }
        events = EventChannel(binding.binaryMessenger, EVENT_CHANNEL).also { it.setStreamHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        stopSession()
        methods?.setMethodCallHandler(null)
        events?.setStreamHandler(null)
        methods = null
        events = null
        eventSink = null
        imageExecutor?.let { executor ->
            executor.execute { stillImages?.close() }
            executor.shutdown()
        }
        imageExecutor = null
    }

    // endregion

    // region ActivityAware

    override fun onAttachedToActivity(binding: ActivityPluginBinding) = attachActivity(binding)

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = attachActivity(binding)

    /** The camera keeps running through a configuration change; only the activity changes. */
    override fun onDetachedFromActivityForConfigChanges() = detachActivity()

    override fun onDetachedFromActivity() {
        if (session?.isRunning == true) {
            eventSink?.success(
                ScannerEvents.error(ScannerErrorCode.CAMERA_UNAVAILABLE, "The activity was closed"),
            )
        }
        stopSession()
        detachActivity()
    }

    private fun attachActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
        permission.activity = binding.activity
        hostLifecycle = (binding.activity as? LifecycleOwner)?.lifecycle?.also { it.addObserver(hostObserver) }
        if (session?.isRunning == true && runningConfiguration?.secureScreen == true) setSecure(true)
    }

    private fun detachActivity() {
        setSecure(false)
        hostLifecycle?.removeObserver(hostObserver)
        hostLifecycle = null
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
        permission.activity = null
        permission.answerPending()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean = permission.onRequestPermissionsResult(requestCode)

    // endregion

    // region Method channel

    private var runningConfiguration: ScannerConfiguration? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkPermission" -> result.success(permission.current().wire)
            "requestPermission" -> permission.request { result.success(it.wire) }
            "openAppSettings" -> result.success(openAppSettings())
            "start" -> start(ScannerConfiguration.fromWire(call.arguments), result)
            "stop" -> {
                stopSession()
                result.success(null)
            }
            "setPaused" -> runningSession(result)?.let {
                it.setPaused(call.argument<Boolean>("paused") ?: false)
                result.success(null)
            }
            "setTorch" -> runningSession(result)?.setTorch(call.argument<Boolean>("enabled") ?: false) { error ->
                if (error == null) result.success(null) else result.error(error)
            }
            "setRegionOfInterest" -> runningSession(result)?.let {
                it.setRegionOfInterest(NormalizedBox.fromWire(call.argument<Any>("region")))
                result.success(null)
            }
            "recognizeImage" -> recognizeImage(call.argument<ByteArray>("bytes"), result)
            else -> result.notImplemented()
        }
    }

    private fun start(configuration: ScannerConfiguration, result: MethodChannel.Result) {
        permission.startError()?.let { return result.error(it) }
        // Starting a running session restarts it with the new configuration.
        stopSession()
        val activity = activityBinding?.activity
        val session = CameraSession(
            context = context,
            textures = textures,
            configuration = configuration,
            displayRotation = displayRotation(activity),
            hostStarted = hostLifecycle?.currentState?.isAtLeast(Lifecycle.State.STARTED) ?: true,
            deliversFrames = eventSink != null,
            emit = { event -> eventSink?.success(event) },
            onStopped = { stopped -> if (this.session === stopped) stopSession() },
        )
        this.session = session
        runningConfiguration = configuration
        session.start { outcome ->
            outcome.fold(
                onSuccess = { preview ->
                    if (this.session === session) setSecure(configuration.secureScreen)
                    result.success(preview)
                },
                onFailure = { error ->
                    if (this.session === session) {
                        this.session = null
                        runningConfiguration = null
                    }
                    result.error(
                        error as? ScannerException
                            ?: ScannerException(ScannerErrorCode.CAMERA_UNAVAILABLE, error.message ?: "The camera could not start"),
                    )
                },
            )
        }
    }

    private fun stopSession() {
        val current = session ?: return
        session = null
        runningConfiguration = null
        current.stop()
        setSecure(false)
    }

    private fun runningSession(result: MethodChannel.Result): CameraSession? {
        val current = session
        if (current == null || !current.isRunning) {
            result.error(ScannerException(ScannerErrorCode.NOT_STARTED, "No scanning session is running"))
            return null
        }
        return current
    }

    private fun recognizeImage(bytes: ByteArray?, result: MethodChannel.Result) {
        if (bytes == null) {
            return result.error(ScannerException(ScannerErrorCode.INVALID_IMAGE, "No image bytes were sent"))
        }
        val executor = imageExecutor ?: Executors.newSingleThreadExecutor().also { imageExecutor = it }
        executor.execute {
            val outcome = try {
                val recognizer = stillImages ?: StillImageRecognizer().also { stillImages = it }
                Result.success(recognizer.recognize(bytes))
            } catch (error: ScannerException) {
                Result.failure(error)
            } catch (error: Exception) {
                Result.failure(ScannerException(ScannerErrorCode.RECOGNITION_FAILED, error.message ?: "Text recognition failed"))
            }
            main.post {
                outcome.fold(
                    onSuccess = { result.success(it) },
                    onFailure = { result.error(it as ScannerException) },
                )
            }
        }
    }

    private fun openAppSettings(): Boolean = try {
        context.startActivity(
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        true
    } catch (_: Exception) {
        false
    }

    /** Blocks screenshots while a session that asked for it runs. Leaves the app's own flag alone. */
    private fun setSecure(enabled: Boolean) {
        val window = activityBinding?.activity?.window ?: return
        if (enabled) {
            val alreadySecure = window.attributes.flags and WindowManager.LayoutParams.FLAG_SECURE != 0
            if (!alreadySecure) {
                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                secureFlagAdded = true
            }
        } else if (secureFlagAdded) {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            secureFlagAdded = false
        }
    }

    // endregion

    // region Event channel

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        eventSink = sink
        session?.deliversFrames = true
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        session?.deliversFrames = false
    }

    // endregion

    private companion object {
        const val METHOD_CHANNEL = "dev.cardscannerplus/scanner"
        const val EVENT_CHANNEL = "dev.cardscannerplus/scanner/events"

        fun MethodChannel.Result.error(error: ScannerException) = error(error.code.wire, error.message, null)

        @Suppress("DEPRECATION")
        fun displayRotation(activity: Activity?): Int {
            val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                activity?.display
            } else {
                activity?.windowManager?.defaultDisplay
            }
            return display?.rotation ?: Surface.ROTATION_0
        }
    }
}
