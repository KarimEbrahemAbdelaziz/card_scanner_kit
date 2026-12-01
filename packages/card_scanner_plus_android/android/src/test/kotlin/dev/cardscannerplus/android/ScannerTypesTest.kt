package dev.cardscannerplus.android

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

internal class ScannerTypesTest {
    @Test
    fun `decodes the start configuration`() {
        val config = ScannerConfiguration.fromWire(
            mapOf(
                "resolution" to "veryHigh",
                "regionOfInterest" to listOf(0.05, 0.3, 0.9, 0.4),
                "maxFramesPerSecond" to 6,
                "recognitionMode" to "fast",
                "secureScreen" to true,
            ),
        )
        assertEquals(CameraResolution.VERY_HIGH, config.resolution)
        val region = config.regionOfInterest!!
        assertEquals(0.05, region.left, 1e-9)
        assertEquals(0.3, region.top, 1e-9)
        assertEquals(0.9, region.width, 1e-9)
        assertEquals(0.4, region.height, 1e-9)
        assertEquals(6, config.maxFramesPerSecond)
        assertTrue(config.secureScreen)
    }

    @Test
    fun `falls back to defaults for missing or unknown values`() {
        assertEquals(ScannerConfiguration(), ScannerConfiguration.fromWire(null))
        val config = ScannerConfiguration.fromWire(
            mapOf("resolution" to "huge", "regionOfInterest" to null, "maxFramesPerSecond" to 99),
        )
        assertEquals(CameraResolution.HIGH, config.resolution)
        assertNull(config.regionOfInterest)
        assertEquals(30, config.maxFramesPerSecond, "capped at 30")
    }

    @Test
    fun `clamps the region of interest to the image`() {
        val config = ScannerConfiguration.fromWire(mapOf("regionOfInterest" to listOf(-0.1, 0.5, 1.5, 0.7)))
        assertEquals(NormalizedBox(0.0, 0.5, 1.0, 0.5), config.regionOfInterest)
    }

    @Test
    fun `decodes boxes with integers and rejects malformed ones`() {
        assertEquals(NormalizedBox(0.0, 0.0, 1.0, 1.0), NormalizedBox.fromWire(listOf(0, 0, 1, 1)))
        assertNull(NormalizedBox.fromWire(listOf(0.1, 0.2, 0.3)))
        assertNull(NormalizedBox.fromWire(listOf(0.1, "x", 0.3, 0.4)))
        assertNull(NormalizedBox.fromWire("box"))
        assertEquals(listOf(0.1, 0.2, 0.3, 0.4), NormalizedBox(0.1, 0.2, 0.3, 0.4).toWire())
    }

    @Test
    fun `encodes lines and frames as the protocol describes`() {
        val line = RecognizedLine("4242", NormalizedBox(0.1, 0.2, 0.3, 0.04), 0.9)
        assertEquals(
            mapOf("text" to "4242", "box" to listOf(0.1, 0.2, 0.3, 0.04), "confidence" to 0.9),
            line.toWire(),
        )
        assertFalse("confidence" in RecognizedLine("x", NormalizedBox.FULL, null).toWire())

        val frame = frameWire(listOf(line), 1080, 1920, 1500, 42)
        assertEquals(listOf(line.toWire()), frame["lines"])
        assertEquals(1080, frame["imageWidth"])
        assertEquals(1920, frame["imageHeight"])
        assertEquals(1500L, frame["timestampMs"])
        assertEquals(42L, frame["recognitionMs"])
        assertFalse("recognitionMs" in frameWire(emptyList(), 1, 1, 0, null))
    }

    @Test
    fun `maps the permission state to wire names`() {
        fun status(granted: Boolean, requested: Boolean, rationale: Boolean) =
            PermissionStatus.resolve(granted, requested, rationale).wire

        assertEquals("granted", status(granted = true, requested = true, rationale = false))
        assertEquals("notDetermined", status(granted = false, requested = false, rationale = false))
        assertEquals("denied", status(granted = false, requested = true, rationale = true))
        assertEquals("permanentlyDenied", status(granted = false, requested = true, rationale = false))
        assertEquals("denied", status(granted = false, requested = false, rationale = true), "asked by someone else")
        assertTrue(PermissionStatus.NOT_DETERMINED.canRequest)
        assertTrue(PermissionStatus.DENIED.canRequest)
        assertFalse(PermissionStatus.PERMANENTLY_DENIED.canRequest)
    }

    @Test
    fun `builds the events`() {
        assertEquals(mapOf("type" to "resumed"), ScannerEvents.resumed())
        assertEquals(
            mapOf("type" to "interrupted", "reason" to "background"),
            ScannerEvents.interrupted(InterruptionReason.BACKGROUND),
        )
        assertEquals(
            mapOf("type" to "error", "code" to "cameraUnavailable", "message" to "gone"),
            ScannerEvents.error(ScannerErrorCode.CAMERA_UNAVAILABLE, "gone"),
        )
        assertEquals("frame", ScannerEvents.frame(frameWire(emptyList(), 1, 1, 0, null))["type"])
    }

    @Test
    fun `uses the protocol's error code names`() {
        assertEquals(
            listOf(
                "permissionDenied", "permissionRestricted", "cameraUnavailable", "unsupported",
                "notStarted", "invalidImage", "recognitionFailed", "unknown",
            ),
            ScannerErrorCode.entries.map { it.wire },
        )
    }
}
