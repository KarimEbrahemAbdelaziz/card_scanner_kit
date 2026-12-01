package dev.cardscannerplus.android

// Wire types of PROTOCOL.md (in card_scanner_plus_platform_interface). Pure
// Kotlin, without Android classes, so the JVM unit tests can use them.

/** Why a call or a session failed, by its wire name. */
enum class ScannerErrorCode(val wire: String) {
    PERMISSION_DENIED("permissionDenied"),
    PERMISSION_RESTRICTED("permissionRestricted"),
    CAMERA_UNAVAILABLE("cameraUnavailable"),
    UNSUPPORTED("unsupported"),
    NOT_STARTED("notStarted"),
    INVALID_IMAGE("invalidImage"),
    RECOGNITION_FAILED("recognitionFailed"),
    UNKNOWN("unknown"),
}

/** A failure reported to Dart with a [ScannerErrorCode]. */
class ScannerException(val code: ScannerErrorCode, message: String) : Exception(message)

/**
 * A rectangle normalized to the whole upright image, with a top-left origin.
 * On the wire: `[left, top, width, height]`.
 */
data class NormalizedBox(
    val left: Double,
    val top: Double,
    val width: Double,
    val height: Double,
) {
    val right: Double get() = left + width
    val bottom: Double get() = top + height
    val centerX: Double get() = left + width / 2
    val centerY: Double get() = top + height / 2

    /** This box limited to the unit square. */
    fun clampedToUnit(): NormalizedBox {
        val l = left.coerceIn(0.0, 1.0)
        val t = top.coerceIn(0.0, 1.0)
        val r = right.coerceIn(0.0, 1.0)
        val b = bottom.coerceIn(0.0, 1.0)
        return NormalizedBox(l, t, (r - l).coerceAtLeast(0.0), (b - t).coerceAtLeast(0.0))
    }

    fun toWire(): List<Double> = listOf(left, top, width, height)

    companion object {
        val FULL = NormalizedBox(0.0, 0.0, 1.0, 1.0)

        /** Decodes `[left, top, width, height]`, or returns null for anything else. */
        fun fromWire(value: Any?): NormalizedBox? {
            val list = value as? List<*> ?: return null
            if (list.size != 4) return null
            val numbers = list.map { (it as? Number)?.toDouble() ?: return null }
            return NormalizedBox(numbers[0], numbers[1], numbers[2], numbers[3])
        }
    }
}

/** The capture resolution Dart asks for; the camera picks the closest size. */
enum class CameraResolution(val wire: String, val width: Int, val height: Int) {
    MEDIUM("medium", 1280, 720),
    HIGH("high", 1920, 1080),
    VERY_HIGH("veryHigh", 3840, 2160);

    companion object {
        /** Unknown names read as [HIGH]. */
        fun fromWire(value: Any?): CameraResolution = entries.firstOrNull { it.wire == value } ?: HIGH
    }
}

/** The argument of `start`. `recognitionMode` is iOS-only and ignored here. */
data class ScannerConfiguration(
    val resolution: CameraResolution = CameraResolution.HIGH,
    val regionOfInterest: NormalizedBox? = null,
    val maxFramesPerSecond: Int = 10,
    val secureScreen: Boolean = false,
) {
    companion object {
        fun fromWire(value: Any?): ScannerConfiguration {
            val map = value as? Map<*, *> ?: return ScannerConfiguration()
            return ScannerConfiguration(
                resolution = CameraResolution.fromWire(map["resolution"]),
                regionOfInterest = NormalizedBox.fromWire(map["regionOfInterest"])?.clampedToUnit(),
                maxFramesPerSecond = ((map["maxFramesPerSecond"] as? Number)?.toInt() ?: 10).coerceIn(1, 30),
                secureScreen = map["secureScreen"] as? Boolean ?: false,
            )
        }
    }
}

/** One recognized line of text. */
data class RecognizedLine(val text: String, val box: NormalizedBox, val confidence: Double?) {
    fun toWire(): Map<String, Any> = buildMap {
        put("text", text)
        put("box", box.toWire())
        confidence?.let { put("confidence", it) }
    }
}

/** A frame as the protocol describes it. */
fun frameWire(
    lines: List<RecognizedLine>,
    imageWidth: Int,
    imageHeight: Int,
    timestampMs: Long,
    recognitionMs: Long?,
): Map<String, Any> = buildMap {
    put("lines", lines.map { it.toWire() })
    put("imageWidth", imageWidth)
    put("imageHeight", imageHeight)
    put("timestampMs", timestampMs)
    recognitionMs?.let { put("recognitionMs", it) }
}

/** The camera permission, by its wire name. */
enum class PermissionStatus(val wire: String) {
    NOT_DETERMINED("notDetermined"),
    GRANTED("granted"),
    DENIED("denied"),
    PERMANENTLY_DENIED("permanentlyDenied");

    /** Whether the system prompt can still be shown. */
    val canRequest: Boolean get() = this == NOT_DETERMINED || this == DENIED

    companion object {
        /**
         * Android has no "never asked" state, so the plugin remembers whether
         * it has asked. After a denial, the rationale flag tells "may ask
         * again" apart from "Don't ask again".
         */
        fun resolve(granted: Boolean, requestedBefore: Boolean, showRationale: Boolean): PermissionStatus =
            when {
                granted -> GRANTED
                showRationale -> DENIED
                requestedBefore -> PERMANENTLY_DENIED
                else -> NOT_DETERMINED
            }
    }
}

/** Why a session stopped delivering frames for a while, by its wire name. */
enum class InterruptionReason(val wire: String) {
    BACKGROUND("background"),
    CAMERA_IN_USE("cameraInUse"),
    SYSTEM_PRESSURE("systemPressure"),
    UNKNOWN("unknown"),
}

/** The events of the event channel. */
object ScannerEvents {
    fun frame(frame: Map<String, Any>): Map<String, Any> = mapOf("type" to "frame", "frame" to frame)

    fun interrupted(reason: InterruptionReason): Map<String, Any> =
        mapOf("type" to "interrupted", "reason" to reason.wire)

    fun resumed(): Map<String, Any> = mapOf("type" to "resumed")

    fun error(code: ScannerErrorCode, message: String): Map<String, Any> =
        mapOf("type" to "error", "code" to code.wire, "message" to message)
}
