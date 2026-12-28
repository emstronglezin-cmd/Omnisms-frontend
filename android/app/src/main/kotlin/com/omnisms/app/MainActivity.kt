package com.omnisms.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

/**
 * MainActivity OmniSMS.
 *
 * Correctif ciblé notifications silencieuses : sur Android 8+ (API 26+), le
 * son d'une notification dépend UNIQUEMENT du canal de notification. Sans
 * canal créé par l'app, les push FCM (message en arrière-plan) arrivent dans
 * le canal par défaut « Miscellaneous », souvent silencieux selon les
 * appareils. Ce canal reçoit l'identifiant attendu par le backend
 * (payload FCM android.notification.channel_id, défaut « omnisms_messages »,
 * surchargeable côté serveur via FCM_ANDROID_CHANNEL_ID).
 */
class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager ?: return

        val messages = NotificationChannel(
            "omnisms_messages",
            "Messages",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Nouveaux messages et conversations"
            setSound(
                Uri.parse(android.provider.Settings.System.DEFAULT_NOTIFICATION_URI.toString()),
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            enableVibration(true)
        }
        nm.createNotificationChannel(messages)
    }
}
