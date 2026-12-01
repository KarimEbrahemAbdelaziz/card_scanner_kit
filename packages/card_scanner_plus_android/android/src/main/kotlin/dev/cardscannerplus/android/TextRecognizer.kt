package dev.cardscannerplus.android

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.os.SystemClock
import androidx.exifinterface.media.ExifInterface
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.io.ByteArrayInputStream
import java.io.Closeable

/**
 * ML Kit's Latin text recognizer with the bundled model, reporting lines in
 * the protocol's coordinates.
 *
 * [recognize] blocks: call it off the main thread, from one thread at a time.
 */
class TextRecognizer : Closeable {
    private val client = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)

    /**
     * Recognizes the text in [bitmap], an upright [crop] of an upright image of
     * [uprightWidth] × [uprightHeight] pixels. Boxes are normalized to that
     * whole image.
     *
     * ML Kit groups text into blocks of lines; each line becomes one entry,
     * as Vision reports them on iOS.
     */
    fun recognize(bitmap: Bitmap, crop: PixelRect, uprightWidth: Int, uprightHeight: Int): List<RecognizedLine> {
        val text = Tasks.await(client.process(InputImage.fromBitmap(bitmap, 0)))
        return text.textBlocks.flatMap { it.lines }.mapNotNull { line ->
            val bounds = line.boundingBox ?: return@mapNotNull null
            val value = line.text.trim()
            if (value.isEmpty()) return@mapNotNull null
            RecognizedLine(
                text = value,
                box = FrameGeometry.normalize(
                    PixelRect.fromEdges(bounds.left, bounds.top, bounds.right, bounds.bottom),
                    crop,
                    uprightWidth,
                    uprightHeight,
                ),
                // ML Kit reports 0 when it has no score.
                confidence = line.confidence.takeIf { it > 0f }?.toDouble(),
            )
        }
    }

    override fun close() = client.close()
}

/** Recognizes the text in a photo: JPEG, PNG, WebP or (Android 9+) HEIC. */
class StillImageRecognizer : Closeable {
    private val recognizer = TextRecognizer()

    /** Returns a frame for the upright photo. Blocks; call it off the main thread. */
    fun recognize(bytes: ByteArray): Map<String, Any> {
        val bitmap = decodeUpright(bytes)
        val started = SystemClock.elapsedRealtime()
        val lines = try {
            recognizer.recognize(bitmap, PixelRect(0, 0, bitmap.width, bitmap.height), bitmap.width, bitmap.height)
        } catch (error: Exception) {
            throw ScannerException(ScannerErrorCode.RECOGNITION_FAILED, error.message ?: "Text recognition failed")
        }
        return frameWire(lines, bitmap.width, bitmap.height, 0, SystemClock.elapsedRealtime() - started)
    }

    override fun close() = recognizer.close()

    companion object {
        /** Longer photos are downsampled: card text stays legible and memory stays bounded. */
        private const val MAX_LONG_SIDE = 3000

        /** Decodes [bytes] and applies the EXIF orientation. */
        fun decodeUpright(bytes: ByteArray): Bitmap {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) {
                throw ScannerException(ScannerErrorCode.INVALID_IMAGE, "The image could not be decoded")
            }
            var sample = 1
            while (maxOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= MAX_LONG_SIDE) sample *= 2
            val decoded = BitmapFactory.decodeByteArray(
                bytes,
                0,
                bytes.size,
                BitmapFactory.Options().apply { inSampleSize = sample },
            ) ?: throw ScannerException(ScannerErrorCode.INVALID_IMAGE, "The image could not be decoded")

            val transform = ExifTransform.of(orientation(bytes))
            if (transform == ExifTransform.IDENTITY) return decoded
            val matrix = Matrix().apply {
                postRotate(transform.rotationDegrees.toFloat())
                if (transform.mirrored) postScale(-1f, 1f)
            }
            return Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, matrix, true)
        }

        private fun orientation(bytes: ByteArray): Int = try {
            ExifInterface(ByteArrayInputStream(bytes))
                .getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
        } catch (_: Exception) {
            ExifInterface.ORIENTATION_NORMAL // No EXIF block, for example a PNG.
        }
    }
}
