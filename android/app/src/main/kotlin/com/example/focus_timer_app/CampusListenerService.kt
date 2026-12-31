package com.example.focus_timer_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.DocumentChange
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.ListenerRegistration
import com.google.firebase.firestore.Query

/**
 * Live updates like WhatsApp: keeps listening to the "notifications" collection
 * when Smart Study is closed or the phone is locked, and rings the alarm
 * notification the moment a teacher posts. Android shows a small permanent
 * "Smart Study is on" notification while this runs.
 *
 * It is started by the app after login (so Firestore is already set up in this
 * process) and stopped on logout.
 */
class CampusListenerService : Service() {

    private var registration: ListenerRegistration? = null
    private var firstSnapshot = true

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        createChannels()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    ONGOING_ID,
                    ongoingNotification(),
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_REMOTE_MESSAGING,
                )
            } else {
                startForeground(ONGOING_ID, ongoingNotification())
            }
        } catch (e: Exception) {
            stopSelf()
            return START_NOT_STICKY
        }

        // Only when the app itself started it, and only for a logged-in user
        if (intent == null || FirebaseAuth.getInstance().currentUser == null) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        startListening()
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        registration?.remove()
        registration = null
        super.onDestroy()
    }

    private fun startListening() {
        if (registration != null) return
        firstSnapshot = true
        registration = FirebaseFirestore.getInstance()
            .collection("notifications")
            .orderBy("createdAt", Query.Direction.DESCENDING)
            .limit(20)
            .addSnapshotListener { snapshot, error ->
                if (error != null || snapshot == null) return@addSnapshotListener
                // The first result is what was already there: no alarm for old posts
                if (firstSnapshot) {
                    firstSnapshot = false
                    return@addSnapshotListener
                }
                val myUid = FirebaseAuth.getInstance().currentUser?.uid
                for (change in snapshot.documentChanges) {
                    if (change.type != DocumentChange.Type.ADDED) continue
                    val doc = change.document
                    if (doc.metadata.hasPendingWrites()) continue
                    if (doc.getString("createdBy") == myUid) continue
                    val createdAt = doc.getTimestamp("createdAt")?.toDate()?.time ?: continue
                    if (System.currentTimeMillis() - createdAt > FIVE_MINUTES) continue
                    showAlert(
                        doc.id,
                        doc.getString("title") ?: "Smart Study",
                        doc.getString("body") ?: "",
                    )
                }
            }
    }

    /** Same channel, id and tag as the app's own notification, so it rings only once. */
    private fun showAlert(tag: String, title: String, body: String) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val notification = builder(ALERT_CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setColor(BRAND)
            .setCategory(Notification.CATEGORY_ALARM)
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(openAppIntent())
            .build()
        nm.notify(tag, 0, notification)
    }

    private fun ongoingNotification(): Notification =
        builder(ONGOING_CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setContentTitle("Smart Study is on")
            .setContentText("Class updates arrive the moment a teacher posts.")
            .setColor(BRAND)
            .setOngoing(true)
            .setContentIntent(openAppIntent())
            .build()

    @Suppress("DEPRECATION")
    private fun builder(channel: String): Notification.Builder =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, channel)
        } else {
            Notification.Builder(this)
        }

    private fun openAppIntent(): PendingIntent {
        val intent = (packageManager.getLaunchIntentForPackage(packageName)
            ?: Intent(this, MainActivity::class.java))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        return PendingIntent.getActivity(
            this,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun createChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        // The app usually creates this one first (with the alarm tone); this is a backup
        if (nm.getNotificationChannel(ALERT_CHANNEL) == null) {
            val alerts = NotificationChannel(ALERT_CHANNEL, "Campus alerts", NotificationManager.IMPORTANCE_HIGH)
            alerts.description = "New assignments, announcements, exams and class changes"
            alerts.enableVibration(true)
            alerts.setSound(
                Settings.System.DEFAULT_ALARM_ALERT_URI,
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            nm.createNotificationChannel(alerts)
        }

        if (nm.getNotificationChannel(ONGOING_CHANNEL) == null) {
            val ongoing = NotificationChannel(ONGOING_CHANNEL, "Live updates", NotificationManager.IMPORTANCE_LOW)
            ongoing.description = "Keeps Smart Study ready for new class updates"
            ongoing.setShowBadge(false)
            nm.createNotificationChannel(ongoing)
        }
    }

    companion object {
        private const val ALERT_CHANNEL = "campus_alarm"
        private const val ONGOING_CHANNEL = "smart_study_live"
        private const val ONGOING_ID = 7100
        private const val FIVE_MINUTES = 5 * 60 * 1000L
        private val BRAND = 0xFF4F46E5.toInt()

        fun start(context: Context) {
            val intent = Intent(context, CampusListenerService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, CampusListenerService::class.java))
        }
    }
}
