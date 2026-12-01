package com.example.ezan_app // applicationId / paket adınızla aynı olmalı

import android.app.Activity
import android.content.Intent
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val pickCode = 4711
    private var pendingPick: MethodChannel.Result? = null
    private var preview: Ringtone? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // ---- Sessiz mod ----
        MethodChannel(messenger, "ezan/silent").setMethodCallHandler { call, result ->
            when (call.method) {
                "hasAccess" -> result.success(SilentScheduler.hasPolicyAccess(this))
                "openAccessSettings" -> {
                    startActivity(
                        Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                    result.success(null)
                }
                "schedule" -> {
                    val windows = call.argument<List<Map<String, Any>>>("windows") ?: emptyList()
                    SilentScheduler.save(this, windows.map {
                        Pair((it["s"] as Number).toLong(), (it["e"] as Number).toLong())
                    })
                    SilentScheduler.scheduleAll(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // ---- Sabit bildirim satırı ve widget ----
        MethodChannel(messenger, "ezan/status").setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    val json = call.arguments as? String
                    if (json != null) {
                        StatusScheduler.save(this, json)
                        StatusScheduler.refresh(this)
                    }
                    result.success(null)
                }
                "pinWidget" -> result.success(try { StatusScheduler.pinWidget(this) } catch (e: Exception) { false })
                else -> result.notImplemented()
            }
        }

        // ---- Bildirim sesi ----
        MethodChannel(messenger, "ezan/sound").setMethodCallHandler { call, result ->
            when (call.method) {
                "pick" -> {
                    if (pendingPick != null) { result.success(null); return@setMethodCallHandler }
                    pendingPick = result
                    val current = call.argument<String>("current")
                    val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                        putExtra(
                            RingtoneManager.EXTRA_RINGTONE_TYPE,
                            RingtoneManager.TYPE_NOTIFICATION or RingtoneManager.TYPE_ALARM or
                                RingtoneManager.TYPE_RINGTONE
                        )
                        putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                        putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
                        if (!current.isNullOrEmpty()) {
                            putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(current))
                        }
                    }
                    startActivityForResult(intent, pickCode)
                }
                // Gömülü sesler: res/raw içindeki "ezan_" ile başlayan dosyalar
                "listRaw" -> result.success(listRaw())
                "preview" -> {
                    stopPreview()
                    val type = call.argument<String>("type") ?: "default"
                    val value = call.argument<String>("value") ?: ""
                    val uri: Uri = when (type) {
                        "raw" -> Uri.parse("android.resource://$packageName/raw/$value")
                        "uri" -> Uri.parse(value)
                        else -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                    }
                    preview = RingtoneManager.getRingtone(this, uri)?.also { it.play() }
                    result.success(null)
                }
                "stop" -> { stopPreview(); result.success(null) }
                else -> result.notImplemented()
            }
        }
    }

    private fun listRaw(): List<String> = try {
        Class.forName("$packageName.R\$raw").fields
            .map { it.name }
            .filter { it.startsWith("ezan_") }
            .sorted()
    } catch (e: Exception) {
        emptyList()
    }

    private fun stopPreview() {
        preview?.stop()
        preview = null
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == pickCode) {
            val cb = pendingPick
            pendingPick = null
            if (resultCode == Activity.RESULT_OK && data != null) {
                val uri: Uri? = data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
                if (uri != null) {
                    val title = try {
                        RingtoneManager.getRingtone(this, uri).getTitle(this)
                    } catch (e: Exception) { "" }
                    cb?.success(mapOf("uri" to uri.toString(), "title" to title))
                    return
                }
            }
            cb?.success(null)
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        stopPreview()
        super.onDestroy()
    }
}
