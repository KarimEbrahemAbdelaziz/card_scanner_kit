package dev.cardscannerplus.android

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat

/**
 * The camera permission in protocol terms, and the system prompt.
 *
 * Main thread only. Prompting needs an [activity]; without one the current
 * status is returned.
 */
class CameraPermission(private val context: Context) {
    private val preferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
    private val pending = mutableListOf<(PermissionStatus) -> Unit>()

    /** The activity that shows the prompt and answers the rationale question. */
    var activity: Activity? = null

    /** The current status, without prompting. */
    fun current(): PermissionStatus = PermissionStatus.resolve(
        granted = isGranted(),
        requestedBefore = preferences.getBoolean(KEY_REQUESTED, false),
        showRationale = activity?.let {
            ActivityCompat.shouldShowRequestPermissionRationale(it, Manifest.permission.CAMERA)
        } ?: false,
    )

    /** Prompts when the system still allows it, then reports the status. */
    fun request(callback: (PermissionStatus) -> Unit) {
        val status = current()
        val activity = activity
        if (!status.canRequest || activity == null) {
            callback(status)
            return
        }
        pending += callback
        if (pending.size > 1) return // A prompt is already showing.
        preferences.edit().putBoolean(KEY_REQUESTED, true).apply()
        ActivityCompat.requestPermissions(activity, arrayOf(Manifest.permission.CAMERA), REQUEST_CODE)
    }

    /** Handles the prompt's result. Returns whether it was this plugin's request. */
    fun onRequestPermissionsResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST_CODE) return false
        answerPending()
        return true
    }

    /** Answers callers waiting for a prompt that can no longer finish, for example after the activity went away. */
    fun answerPending() {
        if (pending.isEmpty()) return
        val status = current()
        val callbacks = pending.toList()
        pending.clear()
        callbacks.forEach { it(status) }
    }

    /** The error `start` reports without permission, or null when granted. */
    fun startError(): ScannerException? =
        if (isGranted()) null else ScannerException(ScannerErrorCode.PERMISSION_DENIED, "Camera permission is not granted")

    private fun isGranted(): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED

    private companion object {
        const val PREFERENCES = "dev.cardscannerplus.android"
        const val KEY_REQUESTED = "cameraPermissionRequested"

        /** Arbitrary, but unlikely to collide with the host app's codes. */
        const val REQUEST_CODE = 0x4353 // "CS"
    }
}
