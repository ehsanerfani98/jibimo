package com.tadbirsoft.poolamo

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Telephony
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject

/// پل رویداد زنده به لایه فلاتر (وقتی برنامه در حال اجرا است)
object SmsLiveBus {
    @Volatile
    var listener: (() -> Unit)? = null
}

/// ذخیره پیامک‌های دریافتی در صف تا پردازش در فلاتر
object SmsStore {
    private const val PREFS = "poolamo_sms_monitor"
    private const val KEY_ENABLED = "sms_monitor_enabled"
    private const val KEY_PENDING = "pending_sms"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun setMonitoringEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_ENABLED, enabled).apply()
    }

    fun isMonitoringEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_ENABLED, false)

    @Synchronized
    fun enqueue(context: Context, sender: String, body: String, receivedAt: Long) {
        val p = prefs(context)
        val array = try {
            JSONArray(p.getString(KEY_PENDING, "[]") ?: "[]")
        } catch (_: Exception) {
            JSONArray()
        }
        val obj = JSONObject()
        obj.put("sender", sender)
        obj.put("body", body)
        obj.put("receivedAt", receivedAt)
        array.put(obj)
        while (array.length() > 20) {
            array.remove(0)
        }
        p.edit().putString(KEY_PENDING, array.toString()).apply()
    }

    @Synchronized
    fun consumePending(context: Context): List<Map<String, String>> {
        val p = prefs(context)
        val raw = p.getString(KEY_PENDING, "[]") ?: "[]"
        p.edit().putString(KEY_PENDING, "[]").apply()
        val out = mutableListOf<Map<String, String>>()
        try {
            val array = JSONArray(raw)
            for (i in 0 until array.length()) {
                val o = array.optJSONObject(i) ?: continue
                out.add(
                    mapOf(
                        "sender" to o.optString("sender", ""),
                        "body" to o.optString("body", ""),
                        "date" to o.optLong("receivedAt", 0L).toString()
                    )
                )
            }
        } catch (_: Exception) {
        }
        return out
    }
}

/// گیرنده پیامک‌های ورودی — برنامه را در پس‌زمینه باخبر می‌کند
class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        if (!SmsStore.isMonitoringEnabled(context)) return

        val messages = try {
            Telephony.Sms.Intents.getMessagesFromIntent(intent)
        } catch (_: Exception) {
            null
        } ?: return
        if (messages.isEmpty()) return

        // ادغام بخش‌های یک پیامک چندبخشی بر اساس فرستنده
        val grouped = LinkedHashMap<String, StringBuilder>()
        for (msg in messages) {
            val sender = msg.originatingAddress ?: msg.displayOriginatingAddress ?: ""
            val part = msg.messageBody ?: ""
            grouped.getOrPut(sender) { StringBuilder() }.append(part)
        }

        val now = System.currentTimeMillis()
        for ((sender, sb) in grouped) {
            val body = sb.toString()
            if (body.isBlank()) continue
            SmsStore.enqueue(context, sender, body, now)
            SmsNotifications.show(context, sender, body)
        }
        // به فلاتر خبر بده تا صف را مصرف و پاپ‌آپ را نمایش دهد
        SmsLiveBus.listener?.invoke()
    }
}

/// نمایش اعلان پیامک جدید (برای وقتی که برنامه بسته است؛ با لمس، برنامه باز می‌شود)
object SmsNotifications {
    private const val CHANNEL_ID = "poolamo_sms"

    fun show(context: Context, sender: String, body: String) {
        if (Build.VERSION.SDK_INT >= 33 &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "پیامک‌های بانکی و قبوض",
                NotificationManager.IMPORTANCE_HIGH
            )
            channel.description = "اعلان دریافت پیامک بانکی یا قبض برای ثبت تراکنش"
            nm.createNotificationChannel(channel)
        }
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0)
        val pendingIntent = PendingIntent.getActivity(context, 9021, intent, pendingFlags)
        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("پیامک جدید از $sender")
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
        nm.notify((System.currentTimeMillis() % 100000).toInt(), builder.build())
    }
}
