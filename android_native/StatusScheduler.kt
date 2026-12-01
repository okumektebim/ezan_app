package com.example.ezan_app // applicationId / paket adınızla aynı olmalı

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.widget.RemoteViews
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Üst bildirim çubuğundaki sabit "tüm vakitler" satırı ve ana ekran widget'ı.
 * Dart, önümüzdeki günlerin vakitlerini JSON olarak verir (SharedPreferences'ta saklanır).
 * Her vakitte ve gece yarısı bir alarm çalışır, ekranlar uygulama kapalıyken de yenilenir.
 */
object StatusScheduler {
    private const val PREFS = "ezan_status"
    private const val KEY_DATA = "data"
    private const val CHANNEL = "status_times"
    private const val NOTIF_ID = 7001
    const val ACTION_TICK = "ezan.STATUS_TICK"
    private const val HIGHLIGHT = 0xFFC28A2C.toInt()      // bildirimde sıradaki vakit
    private const val HIGHLIGHT_WIDGET = 0xFFF2C14E.toInt() // widget'ta sıradaki vakit

    private class View(
        val dateText: String,
        val names: List<String>,
        val times: List<String>,
        val highlight: Int,
        val nextText: String,
        val nextAt: Long,
    )

    fun save(ctx: Context, json: String) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY_DATA, json).apply()
    }

    fun refresh(ctx: Context) {
        val raw = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY_DATA, null)
        val data = try { if (raw == null) null else JSONObject(raw) } catch (_: Exception) { null }
        if (data == null) {
            cancelNotification(ctx)
            return
        }
        val view = compute(data, System.currentTimeMillis())
        updateWidgets(ctx, data, view)
        if (view != null && data.optBoolean("on", true)) postNotification(ctx, data, view)
        else cancelNotification(ctx)
        scheduleNext(ctx, view?.nextAt)
    }

    // ---------- Hesap ----------
    private fun compute(data: JSONObject, now: Long): View? {
        val days = data.getJSONArray("days")
        val cal = Calendar.getInstance()
        val ymd = cal.get(Calendar.YEAR) * 10000 + (cal.get(Calendar.MONTH) + 1) * 100 +
            cal.get(Calendar.DAY_OF_MONTH)
        var today = -1
        for (i in 0 until days.length()) if (days.getJSONObject(i).getInt("ymd") == ymd) { today = i; break }
        if (today < 0) return null

        val namesJson = data.getJSONArray("names")
        val friday = data.optString("friday", "")
        val fmt = SimpleDateFormat("HH:mm", Locale.US)
        fun nameOf(day: JSONObject, k: Int): String =
            if (k == 2 && day.optBoolean("fri") && friday.isNotEmpty()) friday else namesJson.getString(k)

        val d0 = days.getJSONObject(today)
        val t0 = d0.getJSONArray("t")
        val names = (0 until 6).map { nameOf(d0, it) }
        val times = (0 until 6).map { fmt.format(Date(t0.getLong(it))) }

        var nextDay = -1; var nextK = -1; var nextAt = 0L
        loop@ for (i in today until days.length()) {
            val t = days.getJSONObject(i).getJSONArray("t")
            for (k in 0 until 6) if (t.getLong(k) > now) { nextDay = i; nextK = k; nextAt = t.getLong(k); break@loop }
        }
        val hl = if (nextDay == today) nextK else -1
        val nextText = if (nextDay >= 0) {
            val nd = days.getJSONObject(nextDay)
            data.optString("next") + ": " + nameOf(nd, nextK) + " " + fmt.format(Date(nextAt))
        } else data.optString("openApp")
        return View(d0.optString("date"), names, times, hl, nextText, nextAt)
    }

    private fun fill(rv: RemoteViews, v: View, highlightColor: Int?) {
        val ids = intArrayOf(R.id.n0, R.id.n1, R.id.n2, R.id.n3, R.id.n4, R.id.n5)
        val tids = intArrayOf(R.id.t0, R.id.t1, R.id.t2, R.id.t3, R.id.t4, R.id.t5)
        for (k in 0 until 6) {
            rv.setTextViewText(ids[k], v.names[k])
            rv.setTextViewText(tids[k], v.times[k])
            if (k == v.highlight && highlightColor != null) {
                rv.setTextColor(ids[k], highlightColor)
                rv.setTextColor(tids[k], highlightColor)
            }
        }
    }

    private fun openApp(ctx: Context): PendingIntent {
        val i = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)
            ?: Intent(ctx, MainActivity::class.java)
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        return PendingIntent.getActivity(ctx, 7002, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    // ---------- Widget ----------
    private fun updateWidgets(ctx: Context, data: JSONObject, v: View?) {
        val mgr = AppWidgetManager.getInstance(ctx)
        val ids = mgr.getAppWidgetIds(ComponentName(ctx, PrayerWidget::class.java))
        if (ids.isEmpty()) return
        val rv = RemoteViews(ctx.packageName, R.layout.widget_times)
        if (v != null) {
            fill(rv, v, HIGHLIGHT_WIDGET)
            rv.setTextViewText(R.id.date, v.dateText)
            rv.setTextViewText(R.id.next, v.nextText)
        } else {
            rv.setTextViewText(R.id.next, data.optString("openApp"))
        }
        rv.setOnClickPendingIntent(R.id.root, openApp(ctx))
        mgr.updateAppWidget(ids, rv)
    }

    fun pinWidget(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val mgr = AppWidgetManager.getInstance(ctx)
        if (!mgr.isRequestPinAppWidgetSupported) return false
        return mgr.requestPinAppWidget(ComponentName(ctx, PrayerWidget::class.java), null, null)
    }

    // ---------- Sabit bildirim ----------
    private fun cancelNotification(ctx: Context) {
        (ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(NOTIF_ID)
    }

    @Suppress("DEPRECATION")
    private fun postNotification(ctx: Context, data: JSONObject, v: View) {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && !nm.areNotificationsEnabled()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(CHANNEL, "ۋاقىت جەدۋىلى", NotificationManager.IMPORTANCE_LOW)
            ch.setShowBadge(false)
            ch.setSound(null, null)
            nm.createNotificationChannel(ch)
        }
        val collapsed = RemoteViews(ctx.packageName, R.layout.notif_collapsed)
        fill(collapsed, v, HIGHLIGHT)
        val big = RemoteViews(ctx.packageName, R.layout.notif_big)
        fill(big, v, HIGHLIGHT)
        big.setTextViewText(R.id.next, v.nextText)

        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(ctx, CHANNEL)
        else Notification.Builder(ctx).setPriority(Notification.PRIORITY_LOW)
        b.setSmallIcon(R.drawable.ic_stat_mosque)
            .setContentTitle(v.nextText)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setCategory(Notification.CATEGORY_STATUS)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(openApp(ctx))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            b.setStyle(Notification.DecoratedCustomViewStyle())
                .setCustomContentView(collapsed)
                .setCustomBigContentView(big)
            nm.notify(NOTIF_ID, b.build())
        } else {
            b.setContent(collapsed)
            val n = b.build()
            n.bigContentView = big
            nm.notify(NOTIF_ID, n)
        }
    }

    // ---------- Alarm ----------
    private fun scheduleNext(ctx: Context, nextPrayerAt: Long?) {
        val now = System.currentTimeMillis()
        val midnight = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 2); set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        var at = if (nextPrayerAt != null) minOf(nextPrayerAt + 1000, midnight) else midnight
        if (at <= now + 1000) at = now + 1000
        val i = Intent(ctx, StatusReceiver::class.java).setAction(ACTION_TICK)
        val pi = PendingIntent.getBroadcast(ctx, 9001, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        if (exact) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
    }
}

/** Vakit/gece yarısı alarmı, telefon açılışı, saat veya saat dilimi değişimi. */
class StatusReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        StatusScheduler.refresh(ctx)
    }
}

class PrayerWidget : AppWidgetProvider() {
    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) {
        StatusScheduler.refresh(ctx)
    }

    override fun onEnabled(ctx: Context) {
        StatusScheduler.refresh(ctx)
    }
}
