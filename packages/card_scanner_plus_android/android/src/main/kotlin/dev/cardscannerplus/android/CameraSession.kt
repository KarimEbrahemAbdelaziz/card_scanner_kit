package dev.cardscannerplus.android

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Matrix
import android.hardware.camera2.CameraCharacteristics
import android.os.SystemClock
import android.util.Size
import androidx.camera.camera2.interop.cameraCharacteristics
import androidx.camera.core.Camera
import androidx.camera.core.CameraSelector
import androidx.camera.core.CameraState
import androidx.camera.core.FocusMeteringAction
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.SurfaceOrientedMeteringPointFactory
import androidx.camera.core.resolutionselector.AspectRatioStrategy
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import androidx.lifecycle.Observer
import io.flutter.view.TextureRegistry
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * One camera scanning session: CameraX preview into a Flutter texture, and
 * rate-limited ML Kit recognition of the analysis frames.
 *
 * Threads:
 * - The main thread binds CameraX, serves the texture, and emits events.
 * - [analysisExecutor] receives analysis frames and runs recognition, one
 *   frame at a time. CameraX keeps only the latest frame while it is busy.
 * Flags read by both are volatile.
 *
 * @param displayRotation the display's `Surface.ROTATION_*`; frames are
 *   reported upright relative to it.
 * @param emit sends an event to Dart; called on the main thread.
 * @param onStopped called on the main thread when the session stops itself
 *   after a fatal camera error.
 */
class CameraSession(
    private val context: Context,
    private val textures: TextureRegistry,
    private val configuration: ScannerConfiguration,
    private val displayRotation: Int,
    hostStarted: Boolean,
    deliversFrames: Boolean,
    private val emit: (Map<String, Any>) -> Unit,
    private val onStopped: (CameraSession) -> Unit,
) {
    private val mainExecutor = ContextCompat.getMainExecutor(context)
    private val analysisExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val recognizer = TextRecognizer()
    private val lifecycle = SessionLifecycle(hostStarted)

    private var provider: ProcessCameraProvider? = null
    private var camera: Camera? = null
    private var preview: Preview? = null
    private var analysis: ImageAnalysis? = null
    private var producer: TextureRegistry.SurfaceProducer? = null
    private var startCallback: ((Result<Map<String, Any>>) -> Unit)? = null

    // Main thread.
    private var interruptedInBackground = !hostStarted
    private var interruptedByCamera = false

    // Shared with the analysis thread.
    @Volatile private var running = false
    @Volatile private var paused = false
    @Volatile private var interrupted = !hostStarted
    @Volatile var deliversFrames = deliversFrames
    @Volatile private var region: NormalizedBox? = configuration.regionOfInterest

    // Analysis thread.
    private val limiter = FrameRateLimiter(configuration.maxFramesPerSecond)
    private var firstTimestampNanos: Long? = null

    /** The latest analysis frame's pixels, reused so each frame doesn't allocate a full-size bitmap. */
    private var frameBitmap: Bitmap? = null

    private val cameraStateObserver = Observer<CameraState> { onCameraState(it) }

    val isRunning: Boolean get() = running

    /** Starts the camera and calls back on the main thread with the preview description. */
    fun start(callback: (Result<Map<String, Any>>) -> Unit) {
        running = true
        startCallback = callback
        val future = ProcessCameraProvider.getInstance(context)
        future.addListener({
            if (!running) return@addListener
            try {
                provider = future.get()
                bind()
            } catch (error: Exception) {
                val failure = error as? ScannerException
                    ?: ScannerException(ScannerErrorCode.CAMERA_UNAVAILABLE, error.message ?: "The camera could not start")
                finishStart(Result.failure(failure))
                release()
            }
        }, mainExecutor)
    }

    /** Stops the camera, turns the torch off and releases the texture. Safe to call more than once. */
    fun stop() {
        if (!running) return
        finishStart(Result.failure(ScannerException(ScannerErrorCode.CAMERA_UNAVAILABLE, "The session was stopped while starting")))
        release()
    }

    fun setPaused(value: Boolean) {
        paused = value
    }

    /** Turns the torch on or off; calls back on the main thread with an error or null. */
    fun setTorch(enabled: Boolean, callback: (ScannerException?) -> Unit) {
        val camera = camera ?: return callback(ScannerException(ScannerErrorCode.NOT_STARTED, "No scanning session is running"))
        if (!camera.cameraInfo.hasFlashUnit()) {
            return callback(if (enabled) ScannerException(ScannerErrorCode.UNSUPPORTED, "This camera has no torch") else null)
        }
        val future = camera.cameraControl.enableTorch(enabled)
        future.addListener({
            val error = try {
                future.get()
                null
            } catch (error: Exception) {
                ScannerException(ScannerErrorCode.CAMERA_UNAVAILABLE, error.message ?: "The torch could not be switched")
            }
            callback(error)
        }, mainExecutor)
    }

    fun setRegionOfInterest(value: NormalizedBox?) {
        region = value?.clampedToUnit()
        applyFocus()
    }

    /** Follows the host activity: the camera closes in the background and reopens in the foreground. */
    fun setHostStarted(started: Boolean) {
        if (!running) return
        lifecycle.setHostStarted(started)
        interruptedInBackground = !started
        updateInterrupted(InterruptionReason.BACKGROUND)
    }

    // region Binding (main thread)

    private fun bind() {
        val provider = provider ?: return
        if (!provider.hasCamera(CameraSelector.DEFAULT_BACK_CAMERA)) {
            throw ScannerException(ScannerErrorCode.CAMERA_UNAVAILABLE, "This device has no back camera")
        }
        val resolution = ResolutionSelector.Builder()
            .setAspectRatioStrategy(AspectRatioStrategy.RATIO_16_9_FALLBACK_AUTO_STRATEGY)
            .setResolutionStrategy(
                ResolutionStrategy(
                    Size(configuration.resolution.width, configuration.resolution.height),
                    ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER,
                ),
            )
            .build()
        val preview = Preview.Builder()
            .setResolutionSelector(resolution)
            .setTargetRotation(displayRotation)
            .build()
        val analysis = ImageAnalysis.Builder()
            .setResolutionSelector(resolution)
            .setTargetRotation(displayRotation)
            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
            .build()
        analysis.setAnalyzer(analysisExecutor, ::analyze)

        val producer = textures.createSurfaceProducer()
        producer.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
            // The engine recreates the surface after the app returns from the
            // background; ask CameraX for a new surface request.
            override fun onSurfaceAvailable() {
                if (running) this@CameraSession.preview?.setSurfaceProvider(mainExecutor, surfaceProvider)
            }
        })
        this.producer = producer
        this.preview = preview
        this.analysis = analysis
        preview.setSurfaceProvider(mainExecutor, surfaceProvider)

        lifecycle.setRunning(true)
        val camera = provider.bindToLifecycle(lifecycle, CameraSelector.DEFAULT_BACK_CAMERA, preview, analysis)
        this.camera = camera
        camera.cameraInfo.cameraState.observeForever(cameraStateObserver)
        applyCloseFocusZoom(camera)
        applyFocus()
    }

    private val surfaceProvider = Preview.SurfaceProvider { request ->
        val producer = producer
        if (producer == null || !running) {
            request.willNotProvideSurface()
            return@SurfaceProvider
        }
        val size = request.resolution
        producer.setSize(size.width, size.height)
        request.provideSurface(producer.surface, mainExecutor) { /* CameraX is done with this surface. */ }
        reportPreview(producer, size)
    }

    /** Answers `start` once the first surface request shows the preview size. */
    private fun reportPreview(producer: TextureRegistry.SurfaceProducer, size: Size) {
        if (startCallback == null) return
        val rotation = camera?.cameraInfo?.getSensorRotationDegrees(displayRotation) ?: 0
        // A SurfaceTexture-backed producer applies the camera's transform, so
        // the texture shows upright; an ImageReader-backed one (Impeller) shows
        // the raw buffer, and Dart rotates it.
        val (width, height, quarterTurns) = if (producer.handlesCropAndRotation()) {
            val (w, h) = FrameGeometry.uprightSize(size.width, size.height, rotation)
            Triple(w, h, 0)
        } else {
            Triple(size.width, size.height, rotation / 90)
        }
        finishStart(
            Result.success(
                mapOf(
                    "textureId" to producer.id(),
                    "width" to width,
                    "height" to height,
                    "quarterTurns" to quarterTurns,
                    "hasTorch" to (camera?.cameraInfo?.hasFlashUnit() ?: false),
                ),
            ),
        )
    }

    private fun finishStart(result: Result<Map<String, Any>>) {
        val callback = startCallback ?: return
        startCallback = null
        callback(result)
    }

    /** Zooms in when the lens can't focus on a card held close; see [CloseFocusZoom]. */
    private fun applyCloseFocusZoom(camera: Camera) {
        val characteristics = camera.cameraInfo.cameraCharacteristics
        val sensor = characteristics.get(CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE) ?: return
        val ratio = CloseFocusZoom.ratio(
            minFocusDiopters = characteristics.get(CameraCharacteristics.LENS_INFO_MINIMUM_FOCUS_DISTANCE) ?: return,
            calibrated = characteristics.get(CameraCharacteristics.LENS_INFO_FOCUS_DISTANCE_CALIBRATION) !=
                CameraCharacteristics.LENS_INFO_FOCUS_DISTANCE_CALIBRATION_UNCALIBRATED,
            focalLengthMm = characteristics.get(CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS)
                ?.firstOrNull() ?: return,
            sensorWidthMm = sensor.width,
            sensorHeightMm = sensor.height,
            maxZoomRatio = camera.cameraInfo.zoomState.value?.maxZoomRatio ?: 1f,
        )
        // Fails harmlessly when the camera is closing.
        if (ratio > 1f) camera.cameraControl.setZoomRatio(ratio)
    }

    /** Focus and exposure follow the centre of the region of interest. */
    private fun applyFocus() {
        val camera = camera ?: return
        val analysis = analysis ?: return
        val target = region ?: NormalizedBox.FULL
        val rotation = camera.cameraInfo.getSensorRotationDegrees(displayRotation)
        val (x, y) = FrameGeometry.bufferPoint(target.centerX, target.centerY, rotation)
        val point = SurfaceOrientedMeteringPointFactory(1f, 1f, analysis).createPoint(x.toFloat(), y.toFloat())
        val action = FocusMeteringAction.Builder(point, FocusMeteringAction.FLAG_AF or FocusMeteringAction.FLAG_AE)
            .disableAutoCancel()
            .build()
        // Fails harmlessly when the camera is closing or can't meter.
        camera.cameraControl.startFocusAndMetering(action)
    }

    private fun release() {
        running = false
        camera?.cameraInfo?.cameraState?.removeObserver(cameraStateObserver)
        analysis?.clearAnalyzer()
        val useCases = listOfNotNull(preview, analysis)
        if (useCases.isNotEmpty()) provider?.unbind(*useCases.toTypedArray())
        lifecycle.destroy()
        producer?.release()
        producer = null
        camera = null
        preview = null
        analysis = null
        // Close the recognizer after any recognition still running.
        analysisExecutor.execute {
            recognizer.close()
            frameBitmap?.recycle()
            frameBitmap = null
        }
        analysisExecutor.shutdown()
    }

    // endregion

    // region Camera state (main thread)

    private fun onCameraState(state: CameraState) {
        if (!running) return
        val error = state.error
        if (error != null) {
            when (val reaction = CameraErrorReaction.of(error.code)) {
                is CameraErrorReaction.Interrupt -> {
                    interruptedByCamera = true
                    updateInterrupted(reaction.reason)
                }
                is CameraErrorReaction.Fail -> {
                    emit(ScannerEvents.error(ScannerErrorCode.CAMERA_UNAVAILABLE, reaction.message))
                    release()
                    onStopped(this)
                }
            }
        } else if (state.type == CameraState.Type.OPEN && interruptedByCamera) {
            interruptedByCamera = false
            updateInterrupted(InterruptionReason.UNKNOWN)
        }
    }

    /** Emits `interrupted` when frames stop for [reason], and `resumed` when every cause has cleared. */
    private fun updateInterrupted(reason: InterruptionReason) {
        val now = interruptedInBackground || interruptedByCamera
        if (now == interrupted) return
        interrupted = now
        emit(if (now) ScannerEvents.interrupted(reason) else ScannerEvents.resumed())
    }

    // endregion

    // region Analysis (analysis thread)

    private fun analyze(image: ImageProxy) {
        val timestamp = image.imageInfo.timestamp
        val first = firstTimestampNanos ?: timestamp.also { firstTimestampNanos = it }
        if (!running || paused || interrupted || !deliversFrames || !limiter.tryAcquire(timestamp)) {
            image.close()
            return
        }
        val rotation = image.imageInfo.rotationDegrees
        val (uprightWidth, uprightHeight) = FrameGeometry.uprightSize(image.width, image.height, rotation)
        val crop = FrameGeometry.uprightCrop(region, uprightWidth, uprightHeight)
        val source = FrameGeometry.bufferRect(crop, image.width, image.height, rotation)
        val started = SystemClock.elapsedRealtime()
        val upright = try {
            Bitmap.createBitmap(
                copyFrame(image),
                source.left,
                source.top,
                source.width,
                source.height,
                Matrix().apply { postRotate(rotation.toFloat()) },
                false,
            )
        } finally {
            image.close()
        }
        // As on iOS, a failed recognition reads as a frame without text.
        val lines = try {
            recognizer.recognize(upright, crop, uprightWidth, uprightHeight)
        } catch (_: Exception) {
            emptyList()
        }
        val frame = frameWire(
            lines,
            uprightWidth,
            uprightHeight,
            timestampMs = (timestamp - first) / 1_000_000,
            recognitionMs = SystemClock.elapsedRealtime() - started,
        )
        mainExecutor.execute {
            // Frames go out even without lines: Dart uses them for diagnostics.
            if (running && deliversFrames && !paused && !interrupted) emit(ScannerEvents.frame(frame))
        }
    }

    /**
     * Copies an RGBA frame into [frameBitmap], which may be wider than the
     * image when its rows are padded; the crop skips the padding.
     */
    private fun copyFrame(image: ImageProxy): Bitmap {
        val plane = image.planes[0]
        val width = plane.rowStride / plane.pixelStride
        val bitmap = frameBitmap?.takeIf { it.width == width && it.height == image.height }
            ?: Bitmap.createBitmap(width, image.height, Bitmap.Config.ARGB_8888).also {
                frameBitmap?.recycle()
                frameBitmap = it
            }
        plane.buffer.rewind()
        bitmap.copyPixelsFromBuffer(plane.buffer)
        return bitmap
    }

    // endregion
}
