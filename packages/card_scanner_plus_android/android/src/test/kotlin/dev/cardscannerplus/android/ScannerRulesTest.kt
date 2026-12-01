package dev.cardscannerplus.android

import androidx.camera.core.CameraState
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertTrue

internal class ScannerRulesTest {
    @Test
    fun `turns every EXIF orientation upright`() {
        val expected = mapOf(
            1 to ExifTransform(0, false),
            2 to ExifTransform(0, true),
            3 to ExifTransform(180, false),
            4 to ExifTransform(180, true),
            5 to ExifTransform(90, true),
            6 to ExifTransform(90, false),
            7 to ExifTransform(270, true),
            8 to ExifTransform(270, false),
        )
        for ((orientation, transform) in expected) {
            assertEquals(transform, ExifTransform.of(orientation), "orientation $orientation")
        }
        assertEquals(ExifTransform.IDENTITY, ExifTransform.of(0), "undefined reads as upright")
        assertEquals(ExifTransform.IDENTITY, ExifTransform.of(42))
    }

    @Test
    fun `reports the upright size of rotated photos`() {
        assertEquals(4032 to 3024, ExifTransform.of(1).uprightSize(4032, 3024))
        assertEquals(3024 to 4032, ExifTransform.of(6).uprightSize(4032, 3024))
        assertEquals(3024 to 4032, ExifTransform.of(5).uprightSize(4032, 3024))
        assertEquals(4032 to 3024, ExifTransform.of(3).uprightSize(4032, 3024))
    }

    @Test
    fun `limits the frame rate by frame timestamps`() {
        val limiter = FrameRateLimiter(10)
        val ms = 1_000_000L
        assertTrue(limiter.tryAcquire(0))
        assertFalse(limiter.tryAcquire(33 * ms))
        assertFalse(limiter.tryAcquire(99 * ms))
        assertTrue(limiter.tryAcquire(100 * ms))
        assertFalse(limiter.tryAcquire(150 * ms))
        assertTrue(limiter.tryAcquire(260 * ms))
    }

    @Test
    fun `caps the frame rate between 1 and 30`() {
        val fast = FrameRateLimiter(1000)
        assertTrue(fast.tryAcquire(0))
        assertFalse(fast.tryAcquire(30_000_000), "33 ms apart at most 30 fps")
        val slow = FrameRateLimiter(0)
        assertTrue(slow.tryAcquire(0))
        assertFalse(slow.tryAcquire(999_000_000))
        assertTrue(slow.tryAcquire(1_000_000_000))
    }

    @Test
    fun `treats recoverable camera errors as interruptions`() {
        assertEquals(
            CameraErrorReaction.Interrupt(InterruptionReason.CAMERA_IN_USE),
            CameraErrorReaction.of(CameraState.ERROR_CAMERA_IN_USE),
        )
        assertEquals(
            CameraErrorReaction.Interrupt(InterruptionReason.CAMERA_IN_USE),
            CameraErrorReaction.of(CameraState.ERROR_MAX_CAMERAS_IN_USE),
        )
        assertEquals(
            CameraErrorReaction.Interrupt(InterruptionReason.UNKNOWN),
            CameraErrorReaction.of(CameraState.ERROR_OTHER_RECOVERABLE_ERROR),
        )
    }

    @Test
    fun `treats critical camera errors as fatal`() {
        for (code in listOf(
            CameraState.ERROR_CAMERA_DISABLED,
            CameraState.ERROR_CAMERA_FATAL_ERROR,
            CameraState.ERROR_STREAM_CONFIG,
            CameraState.ERROR_DO_NOT_DISTURB_MODE_ENABLED,
            999,
        )) {
            assertIs<CameraErrorReaction.Fail>(CameraErrorReaction.of(code), "code $code")
        }
    }

    // Close-focus zoom. Distances: a card spans 80% of the short side at
    // 107 mm × focal length ÷ sensor short side.

    @Test
    fun `does not zoom when the lens focuses close enough`() {
        // 6.9 mm lens on a 9.8 × 7.4 mm sensor: the card fills the frame at
        // about 134 mm, beyond a 100 mm (10 diopter) minimum focus distance.
        assertEquals(1f, CloseFocusZoom.ratio(10f, true, 6.9f, 9.8f, 7.4f, maxZoomRatio = 8f))
    }

    @Test
    fun `zooms in when the card would be too close to focus`() {
        // 6.3 mm lens, 9.6 × 7.2 mm sensor (16:9 crop: 5.4 mm short side): the
        // card fills the frame at about 125 mm, but focus starts at 200 mm.
        val ratio = CloseFocusZoom.ratio(5f, true, 6.3f, 9.6f, 7.2f, maxZoomRatio = 8f)
        assertEquals(200.0 / (107.0 * 6.3 / 5.4), ratio.toDouble(), 1e-3)
    }

    @Test
    fun `caps the zoom at 3 and at the camera's maximum`() {
        assertEquals(3f, CloseFocusZoom.ratio(1f, true, 6.3f, 9.6f, 7.2f, maxZoomRatio = 8f))
        assertEquals(2f, CloseFocusZoom.ratio(1f, true, 6.3f, 9.6f, 7.2f, maxZoomRatio = 2f))
    }

    @Test
    fun `never zooms for fixed-focus or uncalibrated lenses`() {
        assertEquals(1f, CloseFocusZoom.ratio(0f, true, 6.3f, 9.6f, 7.2f, maxZoomRatio = 8f))
        assertEquals(1f, CloseFocusZoom.ratio(5f, false, 6.3f, 9.6f, 7.2f, maxZoomRatio = 8f))
        assertEquals(1f, CloseFocusZoom.ratio(5f, true, 0f, 9.6f, 7.2f, maxZoomRatio = 8f))
    }

    @Test
    fun `uses the short side the output keeps`() {
        // A 4:3 output keeps the sensor's full 7.2 mm short side: the wider
        // view means the card fills it closer to the lens (94 mm instead of
        // 125 mm), so it needs more zoom than the 16:9 crop.
        val wide = CloseFocusZoom.ratio(5f, true, 6.3f, 9.6f, 7.2f, maxZoomRatio = 8f)
        val tall = CloseFocusZoom.ratio(5f, true, 6.3f, 9.6f, 7.2f, maxZoomRatio = 8f, outputAspect = 4.0 / 3.0)
        assertEquals(200.0 / (107.0 * 6.3 / 7.2), tall.toDouble(), 1e-3)
        assertTrue(tall > wide)
    }
}
