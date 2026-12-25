package jibimo.shetabito.ir

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// Activity اصلی — ثبت کانال خواندن و پایش پیامک و پشتیبانی از اثر انگشت (FragmentActivity)
class MainActivity : FlutterFragmentActivity() {
    private val channelName = "jibimo.shetabito.ir/sms"
    private var smsChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        smsChannel = channel

        // وقتی پیامک جدیدی در پس‌زمینه برسد، فلاتر را باخبر کن
        SmsLiveBus.listener = {
            runOnUiThread {
                smsChannel?.invokeMethod("onSms", null)
            }
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasPermission" -> result.success(hasSmsPermission())
                "requestPermission" -> requestSmsPermission(result)
                "readInbox" -> {
                    val days = (call.argument<Int>("days") ?: 10)
                    if (!hasSmsPermission()) {
                        result.success(emptyList<Map<String, String>>())
                        return@setMethodCallHandler
                    }
                    result.success(readInbox(days))
                }
                "setMonitoring" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    SmsStore.setMonitoringEnabled(this, enabled)
                    result.success(true)
                }
                "consumePendingSms" -> result.success(SmsStore.consumePending(this))
                "openUrl" -> {
                    val url = call.argument<String>("url") ?: ""
                    result.success(openExternalUrl(url))
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        SmsLiveBus.listener = null
        smsChannel = null
        super.onDestroy()
    }

    /// باز کردن لینک در مرورگر یا برنامه مربوطه (مثل تلگرام)
    private fun openExternalUrl(url: String): Boolean {
        if (url.isBlank()) return false
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun hasSmsPermission(): Boolean =
        ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.READ_SMS
        ) == PackageManager.PERMISSION_GRANTED &&
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.RECEIVE_SMS
            ) == PackageManager.PERMISSION_GRANTED

    private fun requestSmsPermission(result: MethodChannel.Result) {
        if (hasSmsPermission()) {
            result.success(true)
            return
        }
        val permissions = mutableListOf(
            Manifest.permission.READ_SMS,
            Manifest.permission.RECEIVE_SMS
        )
        if (Build.VERSION.SDK_INT >= 33) {
            permissions.add(Manifest.permission.POST_NOTIFICATIONS)
        }
        ActivityCompat.requestPermissions(
            this,
            permissions.toTypedArray(),
            SMS_REQUEST_CODE
        )
        pendingResult = result
    }

    private var pendingResult: MethodChannel.Result? = null

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == SMS_REQUEST_CODE) {
            pendingResult?.success(hasSmsPermission())
            pendingResult = null
        }
    }

    /// خواندن پیامک‌های N روز گذشته از صندوق — معادل ReadSMSFromInbox در نسخه اصلی
    private fun readInbox(days: Int): List<Map<String, String>> {
        val out = mutableListOf<Map<String, String>>()
        val since = System.currentTimeMillis() - days * 24L * 60L * 60L * 1000L
        val uri: Uri = Uri.parse("content://sms/inbox")
        val projection = arrayOf("address", "body", "date")
        try {
            contentResolver.query(
                uri,
                projection,
                "date >= ?",
                arrayOf(since.toString()),
                "date DESC"
            )?.use { cursor ->
                val addressIdx = cursor.getColumnIndexOrThrow("address")
                val bodyIdx = cursor.getColumnIndexOrThrow("body")
                val dateIdx = cursor.getColumnIndexOrThrow("date")
                while (cursor.moveToNext()) {
                    val address = cursor.getString(addressIdx) ?: ""
                    val body = cursor.getString(bodyIdx) ?: ""
                    val dateMs = cursor.getLong(dateIdx).toString()
                    if (body.isBlank()) continue
                    out.add(mapOf("address" to address, "body" to body, "date" to dateMs))
                }
            }
        } catch (_: Exception) {
        }
        return out
    }

    companion object {
        private const val SMS_REQUEST_CODE = 9021
    }
}
