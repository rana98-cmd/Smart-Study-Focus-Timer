package com.example.focus_timer_app

import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Two small bridges between Flutter and Android:
 *
 * 1. smart_study/focus_guard: tells Flutter when the student leaves the app
 *    for another app (Home, Recents, gestures, or an app opened from a
 *    notification). Locking the screen or a phone call is not counted.
 * 2. smart_study/silent_mode: turns Do Not Disturb (alarms only) on for a focus
 *    session and gives the phone its sound back afterwards.
 * 3. smart_study/live_updates: starts or stops CampusListenerService, which
 *    rings new campus updates while the app is closed or the phone is locked.
 */
class MainActivity : FlutterActivity() {

    private var focusGuardChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        focusGuardChannel = MethodChannel(messenger, FOCUS_GUARD_CHANNEL)

        // Live updates: keeps new-post notifications coming when the app is closed
        MethodChannel(messenger, LIVE_UPDATES_CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "start" -> {
                        CampusListenerService.start(applicationContext)
                        result.success(true)
                    }
                    "stop" -> {
                        CampusListenerService.stop(applicationContext)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("live_updates", e.message, null)
            }
        }

        MethodChannel(messenger, SILENT_MODE_CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "hasAccess" -> result.success(hasDndAccess())
                    "openSettings" -> {
                        openDndSettings()
                        result.success(null)
                    }
                    "enable" -> result.success(enableSilentMode())
                    "disable" -> {
                        disableSilentMode()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("silent_mode", e.message, null)
            }
        }
    }

    // ---------------- Focus Guard ----------------

    // Ek dafa bahar jaane ki khabar sirf ek dafa jaye
    private var leaveReported = false

    override fun onResume() {
        super.onResume()
        leaveReported = false // app wapas samne: agli dafa phir se ginna hai
    }

    // Home button ya Recents: student ne khud app chhodi
    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        reportLeftApp()
    }

    // Har doosra raasta (gesture, notification se Facebook, side bar waghera):
    // hamari screen chhup gayi, phone on hai, lock nahi, aur call nahi chal
    // rahi. Matlab student khud kisi aur app mein chala gaya.
    // Screen band karna (power button) ya call is mein nahi ginta.
    override fun onStop() {
        super.onStop()
        if (!isFinishing && !isChangingConfigurations &&
            isScreenOnAndUnlocked() && !isInCall()
        ) {
            reportLeftApp()
        }
    }

    private fun reportLeftApp() {
        if (leaveReported) return
        leaveReported = true
        focusGuardChannel?.invokeMethod("userLeftApp", null)
    }

    private fun isScreenOnAndUnlocked(): Boolean {
        val power = getSystemService(Context.POWER_SERVICE) as PowerManager
        val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        return power.isInteractive && !keyguard.isKeyguardLocked
    }

    private fun isInCall(): Boolean {
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val mode = audio.mode
        return mode == AudioManager.MODE_IN_CALL ||
            mode == AudioManager.MODE_RINGTONE ||
            mode == AudioManager.MODE_IN_COMMUNICATION
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        focusGuardChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    // ---------------- Silent Mode ----------------

    private val notificationManager: NotificationManager
        get() = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private val prefs
        get() = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    private fun hasDndAccess(): Boolean = notificationManager.isNotificationPolicyAccessGranted

    private fun openDndSettings() {
        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(intent)
        } catch (e: ActivityNotFoundException) {
            startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    /** Returns true when notifications are muted. */
    private fun enableSilentMode(): Boolean {
        if (!hasDndAccess()) return false
        val nm = notificationManager
        if (prefs.getBoolean(KEY_TURNED_ON_BY_APP, false)) {
            // Already ours (e.g. a second session right after the first one)
            nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALARMS)
            return true
        }
        val current = nm.currentInterruptionFilter
        val dndAlreadyOn = current != NotificationManager.INTERRUPTION_FILTER_ALL &&
            current != NotificationManager.INTERRUPTION_FILTER_UNKNOWN
        if (dndAlreadyOn) {
            // The student had Do Not Disturb on already: leave it exactly as it is.
            return true
        }
        prefs.edit().putBoolean(KEY_TURNED_ON_BY_APP, true).apply()
        nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALARMS)
        return true
    }

    /** Gives the sound back, but only if Smart Study was the one that muted it. */
    private fun disableSilentMode() {
        if (!prefs.getBoolean(KEY_TURNED_ON_BY_APP, false)) return
        if (hasDndAccess()) {
            notificationManager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALL)
        }
        prefs.edit().remove(KEY_TURNED_ON_BY_APP).apply()
    }

    companion object {
        private const val FOCUS_GUARD_CHANNEL = "smart_study/focus_guard"
        private const val SILENT_MODE_CHANNEL = "smart_study/silent_mode"
        private const val LIVE_UPDATES_CHANNEL = "smart_study/live_updates"
        private const val PREFS_NAME = "smart_study_silent_mode"
        private const val KEY_TURNED_ON_BY_APP = "turned_on_by_app"
    }
}
