package com.zykl.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews

class TaktFocusStripWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    /** Resized on the home screen: re-crop the chassis texture to the new size. */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: android.os.Bundle
    ) {
        updateAppWidget(context, appWidgetManager, appWidgetId)
    }

    companion object {
        @JvmStatic
        fun updateAllWidgets(context: Context) {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val thisWidget = ComponentName(context, TaktFocusStripWidgetProvider::class.java)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(thisWidget)
            for (appWidgetId in appWidgetIds) {
                updateAppWidget(context, appWidgetManager, appWidgetId)
            }
        }

        @JvmStatic
        fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val prefs = context.getSharedPreferences(TaktAppWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
            val cycles = TaktAppWidgetProvider.cyclesToday(prefs)
            val target = prefs.getInt(TaktAppWidgetProvider.KEY_CYCLES_TARGET, 4)
            val status = TaktAppWidgetProvider.liveStatus(prefs)
            val remainingSeconds = prefs.getInt(TaktAppWidgetProvider.KEY_REMAINING_SECONDS, 0)

            val views = RemoteViews(context.packageName, R.layout.takt_appwidget_focus_strip_4x1)
            val theme = WidgetTheme.load(context)
            theme.apply(
                views, R.id.widget_root,
                textIds = intArrayOf(R.id.widget_status_text, R.id.widget_status_chrono),
                mutedIds = intArrayOf(R.id.theme_muted_1, R.id.widget_cycles_text),
            )
            theme.dressKeys(views, R.id.widget_action_btn)
            WidgetTexture.apply(context, appWidgetManager, appWidgetId, views, R.id.widget_texture)
            views.setImageViewResource(R.id.widget_lamp, theme.lamp(status))

            // Running: "FOCUS " + a Chronometer the launcher counts down itself (no per-second updates).
            val endElapsed = prefs.getLong(TaktAppWidgetProvider.KEY_END_ELAPSED, 0L)
            val running = (status == "FOCUS" || status == "BREAK")
            if (running && endElapsed > SystemClock.elapsedRealtime()) {
                views.setTextViewText(R.id.widget_status_text, "$status ")
                views.setChronometer(R.id.widget_status_chrono, endElapsed, null, true)
                views.setChronometerCountDown(R.id.widget_status_chrono, true)
                views.setViewVisibility(R.id.widget_status_chrono, View.VISIBLE)
            } else {
                views.setChronometer(R.id.widget_status_chrono, SystemClock.elapsedRealtime(), null, false)
                views.setViewVisibility(R.id.widget_status_chrono, View.GONE)
                val statusText = if (running) {
                    // No end time known (e.g. the app pushed the state): fall back to the static mm:ss.
                    String.format(java.util.Locale.ROOT, "%s %02d:%02d", status, remainingSeconds / 60, remainingSeconds % 60)
                } else {
                    "READY"
                }
                views.setTextViewText(R.id.widget_status_text, statusText)
            }
            views.setTextViewText(R.id.widget_cycles_text, "$cycles/$target")
            views.setTextViewText(R.id.widget_action_btn, theme.actionLabel(status))

            val lit = TaktAppWidgetProvider.litLeds(cycles, target)
            intArrayOf(R.id.led_1, R.id.led_2, R.id.led_3, R.id.led_4).forEachIndexed { i, id ->
                views.setImageViewResource(id, theme.cycleLed(lit > i))
            }

            // 1. Direct interactive action on [ START ➔ ] / [ ⏸ PAUSE ] button without opening app
            val toggleTimerIntent = Intent(context, WidgetActionReceiver::class.java).apply {
                action = WidgetActionReceiver.ACTION_TOGGLE_TIMER
            }
            val toggleTimerPendingIntent = PendingIntent.getBroadcast(
                context,
                201,
                toggleTimerIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_action_btn, toggleTimerPendingIntent)

            // 2. Tapping the widget body opens MainActivity
            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val appPendingIntent = PendingIntent.getActivity(
                context,
                101,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, appPendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
