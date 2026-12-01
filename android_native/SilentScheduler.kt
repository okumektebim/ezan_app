package com.example.ezan_app // applicationId / paket adınızla aynı olmalı

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/**
 * Vakit pencerelerinde telefonu sessize alır, pencere bitince eski haline döndürür.
 * Pencereler SharedPreferences'ta saklanır; telefon yeniden başlayınca BootReceiver
 * alarmları tekrar kurar.
 */
object SilentScheduler {
    private const val PREFS = "ezan_silent"
    private const val KEY_WINDOWS = "windows"
    private const val KEY_ACTIVE = "active"
    private const val KEY_PREV_FILTER = "prev_filter"
    private const val KEY_PREV_RINGER = "prev_ringer"
    const val ACTION_ON = "ezan.SILENT_ON"
    const val ACTION_OFF = "ezan.SILENT_OFF"

    fun hasPolicyAccess(ctx: Context): Boolean {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return nm.isNotificationPolicyAccessGranted
    }

    fun save(ctx: Context, windows: List<Pair<Long, Long>>) {
        val arr = JSONArray()
        windows.forEach { arr.put(JSONObject().put("s", it.first).put("e", it.second)) }
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString(KEY_WINDOWS, arr.toString()).apply()
    }

    private fun load(ctx: Context): List<Pair<Long, Long>> {
        val raw = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_WINDOWS, "[]") ?: "[]"
        val arr = JSONArray(raw)
        return (0 until arr.length()).map {
            val o = arr.getJSONObject(it)
            Pair(o.getLong("s"), o.getLong("e"))
        }
    }

    private fun pending(ctx: Context, code: Int, action: String): PendingIntent {
        val i = Intent(ctx, SilentReceiver::class.java).setAction(action)
        return PendingIntent.getBroadcast(
            ctx, code, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun setAlarm(ctx: Context, at: Long, pi: PendingIntent) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        if (exact) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
    }

    fun scheduleAll(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val windows = load(ctx)
        // Eski alarmları temizle (en fazla 300 pencere varsayımı)
        for (i in 0 until 300) {
            am.cancel(pending(ctx, i * 2, ACTION_ON))
            am.cancel(pending(ctx, i * 2 + 1, ACTION_OFF))
        }
        val now = System.currentTimeMillis()
        windows.take(300).forEachIndexed { i, w ->
            if (w.second <= now) return@forEachIndexed
            if (w.first > now) setAlarm(ctx, w.first, pending(ctx, i * 2, ACTION_ON))
            else apply(ctx, true) // pencerenin ortasındayız
            setAlarm(ctx, w.second, pending(ctx, i * 2 + 1, ACTION_OFF))
        }
    }

    /** on=true: sessize al, on=false: eski haline döndür. */
    fun apply(ctx: Context, on: Boolean) {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val audio = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val active = prefs.getBoolean(KEY_ACTIVE, false)

        if (on) {
            if (active) return // üst üste binen pencerede eski durumu ezme
            if (nm.isNotificationPolicyAccessGranted) {
                prefs.edit().putBoolean(KEY_ACTIVE, true)
                    .putInt(KEY_PREV_FILTER, nm.currentInterruptionFilter)
                    .putInt(KEY_PREV_RINGER, -1).apply()
                // Alarmlar çalmaya devam eder, arama/bildirim sessiz olur.
                nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALARMS)
            } else {
                // İzin yoksa en azından titreşim moduna al.
                prefs.edit().putBoolean(KEY_ACTIVE, true)
                    .putInt(KEY_PREV_FILTER, -1)
                    .putInt(KEY_PREV_RINGER, audio.ringerMode).apply()
                try { audio.ringerMode = AudioManager.RINGER_MODE_VIBRATE } catch (_: SecurityException) {}
            }
        } else {
            if (!active) return
            val prevFilter = prefs.getInt(KEY_PREV_FILTER, -1)
            val prevRinger = prefs.getInt(KEY_PREV_RINGER, -1)
            if (prevFilter != -1 && nm.isNotificationPolicyAccessGranted) {
                nm.setInterruptionFilter(prevFilter)
            }
            if (prevRinger != -1) {
                try { audio.ringerMode = prevRinger } catch (_: SecurityException) {}
            }
            prefs.edit().putBoolean(KEY_ACTIVE, false).apply()
        }
    }
}

class SilentReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        when (intent.action) {
            SilentScheduler.ACTION_ON -> SilentScheduler.apply(ctx, true)
            SilentScheduler.ACTION_OFF -> SilentScheduler.apply(ctx, false)
        }
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) SilentScheduler.scheduleAll(ctx)
    }
}
