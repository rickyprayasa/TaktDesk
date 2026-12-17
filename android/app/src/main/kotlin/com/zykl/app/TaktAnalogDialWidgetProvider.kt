package com.zykl.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.widget.RemoteViews

class TaktAnalogDialWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    /** Resized on the home screen: redraw the dial at the new size. */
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
            val thisWidget = ComponentName(context, TaktAnalogDialWidgetProvider::class.java)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(thisWidget)
            for (appWidgetId in appWidgetIds) {
                updateAppWidget(context, appWidgetManager, appWidgetId)
            }
        }

        @JvmStatic
        fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val prefs = context.getSharedPreferences(TaktAppWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
            val isPro = prefs.getBoolean(TaktAppWidgetProvider.KEY_IS_PRO, false)
            val status = TaktAppWidgetProvider.liveStatus(prefs)
            val remainingSeconds = prefs.getInt(TaktAppWidgetProvider.KEY_REMAINING_SECONDS, 0).coerceAtLeast(0)
            val targetMinutes = prefs.getInt(TaktAppWidgetProvider.KEY_TARGET_MINUTES, 25).coerceAtLeast(1)

            val views = RemoteViews(context.packageName, R.layout.takt_appwidget_analog_dial_2x2)
            val theme = WidgetTheme.load(context)
            theme.apply(
                views, R.id.widget_root,
                textIds = intArrayOf(R.id.theme_text_1),
                mutedIds = intArrayOf(R.id.theme_muted_1),
            )
            theme.dressKeys(views, R.id.widget_status_text)
            WidgetTexture.apply(context, appWidgetManager, appWidgetId, views, R.id.widget_texture)
            views.setImageViewResource(R.id.widget_lamp, theme.lamp(status))
            val running = status == "FOCUS" || status == "BREAK"
            views.setTextViewText(R.id.theme_muted_1, if (running) status else "READY")

            // Crisp circular bitmap sized to the widget (it can be resized from 2x2 up)
            val dialBitmap = renderAnalogDial(
                status, remainingSeconds, targetMinutes, isPro, theme, dialSizePx(context, appWidgetManager, appWidgetId)
            )
            views.setImageViewBitmap(R.id.widget_dial_image, dialBitmap)

            views.setTextViewText(R.id.widget_status_text, theme.actionLabel(status))

            // 1. Direct interactive action: Tapping clock dial or status button toggles timer in background
            val toggleIntent = Intent(context, WidgetActionReceiver::class.java).apply {
                action = WidgetActionReceiver.ACTION_TOGGLE_TIMER
            }
            val togglePendingIntent = PendingIntent.getBroadcast(
                context,
                202,
                toggleIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_dial_image, togglePendingIntent)
            views.setOnClickPendingIntent(R.id.widget_status_text, togglePendingIntent)

            // 2. Tapping top header / root opens MainActivity to Chronometer dial
            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra("open_feature", "dial")
            }
            val launchPendingIntent = PendingIntent.getActivity(
                context,
                102,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_launch_zone, launchPendingIntent)
            views.setOnClickPendingIntent(R.id.widget_root, launchPendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        /** Bitmap edge in px for the widget's current size: the smaller side in dp × density, 240..640. */
        private fun dialSizePx(context: Context, manager: AppWidgetManager, appWidgetId: Int): Int {
            val options = manager.getAppWidgetOptions(appWidgetId)
            val maxW = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)
            val maxH = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
            val dp = if (maxW > 0 && maxH > 0) minOf(maxW, maxH) else 160
            return (dp * context.resources.displayMetrics.density).toInt().coerceIn(240, 640)
        }

        /** The dial is drawn on a 320-unit canvas scaled to [sizePx]; bezel, needle and readout follow [theme]. */
        @JvmStatic
        fun renderAnalogDial(
            status: String,
            remainingSeconds: Int,
            targetMinutes: Int,
            isPro: Boolean = true,
            theme: WidgetTheme = WidgetTheme.DEFAULT,
            sizePx: Int = 320
        ): Bitmap {
            val bitmap = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            canvas.scale(sizePx / 320f, sizePx / 320f)
            val size = 320
            val center = size / 2f
            val radius = size * 0.44f // room for the crown above and the shadow below

            // Paints
            val bezelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = if (theme.dark) Color.parseColor("#1C1E22") else theme.border
                style = Paint.Style.FILL
            }
            val bezelStrokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = if (theme.dark) Color.parseColor("#2A2C30") else theme.chassis
                style = Paint.Style.STROKE
                strokeWidth = 2.5f
            }
            val facePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#EDEAE2") // Braun warm bone
                style = Paint.Style.FILL
            }
            val tickMajorPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#14171A")
                strokeWidth = 2.8f
                style = Paint.Style.STROKE
                strokeCap = Paint.Cap.ROUND
            }
            val tickMinorPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#8E8E93")
                strokeWidth = 1.2f
                style = Paint.Style.STROKE
                strokeCap = Paint.Cap.ROUND
            }
            val brandTextPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#14171A")
                textSize = 15f
                typeface = Typeface.create(Typeface.MONOSPACE, Typeface.BOLD)
                textAlign = Paint.Align.CENTER
                letterSpacing = 0.08f
            }
            val subTextPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = if (status == "FOCUS") theme.needle else Color.parseColor("#73716B")
                textSize = 12f
                typeface = Typeface.create(Typeface.MONOSPACE, Typeface.BOLD)
                textAlign = Paint.Align.CENTER
                letterSpacing = 0.06f
            }
            val needlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = theme.needle // the edition's needle (signature amber by default)
                strokeWidth = 3.6f
                style = Paint.Style.STROKE
                strokeCap = Paint.Cap.ROUND
            }
            val centerBossPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#14171A")
                style = Paint.Style.FILL
            }
            val centerPipPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = theme.needle
                style = Paint.Style.FILL
            }

            // 1. Crown at 12 o'clock (as on the app's dial), then the bezel: a soft drop shadow, a ring lit from above.
            val crownW = 30f; val crownTop = center - radius - 10f
            val crownPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = android.graphics.LinearGradient(center - crownW / 2, 0f, center + crownW / 2, 0f,
                    intArrayOf(Color.parseColor("#2A2D33"), Color.parseColor("#8A8F98"), Color.parseColor("#2A2D33")), null,
                    android.graphics.Shader.TileMode.CLAMP)
            }
            canvas.drawRoundRect(center - crownW / 2, crownTop, center + crownW / 2, center - radius + 6f, 4f, 4f, crownPaint)
            val knurl = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.argb(70, 0, 0, 0); strokeWidth = 1.2f }
            var kx = center - crownW / 2 + 4f
            while (kx < center + crownW / 2 - 2f) { canvas.drawLine(kx, crownTop + 2f, kx, center - radius + 2f, knurl); kx += 4f }

            val shadowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.argb(if (theme.dark) 110 else 60, 0, 0, 0)
                maskFilter = android.graphics.BlurMaskFilter(8f, android.graphics.BlurMaskFilter.Blur.NORMAL)
            }
            canvas.drawCircle(center, center + 4f, radius, shadowPaint)
            bezelPaint.shader = android.graphics.LinearGradient(0f, center - radius, 0f, center + radius,
                if (theme.dark) intArrayOf(Color.parseColor("#4A4E56"), Color.parseColor("#1C1E22"), Color.parseColor("#0E0F12"))
                else intArrayOf(Color.parseColor("#FFFFFF"), Color.parseColor("#C9C5BB"), Color.parseColor("#8F8A80")),
                floatArrayOf(0f, 0.55f, 1f), android.graphics.Shader.TileMode.CLAMP)
            canvas.drawCircle(center, center, radius, bezelPaint)
            canvas.drawCircle(center, center, radius, bezelStrokePaint)

            // 2. Inner face, sunk into the bezel: a thin dark seat ring, then the warm bone face.
            val innerRadius = radius * 0.88f
            canvas.drawCircle(center, center, innerRadius + 2.5f, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.argb(if (theme.dark) 200 else 90, 0, 0, 0)
            })
            canvas.drawCircle(center, center, innerRadius, facePaint)

            // Elapsed share of the phase as a faint sweep under the ticks, in the needle colour.
            if (status == "FOCUS" || status == "BREAK") {
                val total = targetMinutes * 60
                val done = if (total > 0) (total - remainingSeconds).coerceIn(0, total).toFloat() / total else 0f
                val sweep = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = theme.needle; alpha = 46; style = Paint.Style.FILL
                }
                val r = innerRadius - 2f
                canvas.drawArc(center - r, center - r, center + r, center + r, -90f, done * 360f, true, sweep)
            }

            // 3. Draw 60 ticks
            for (i in 0 until 60) {
                val angleDeg = i * 6.0
                val angleRad = Math.toRadians(angleDeg)
                val isMajor = i % 5 == 0
                val tickLength = if (isMajor) innerRadius * 0.14f else innerRadius * 0.07f
                val p = if (isMajor) tickMajorPaint else tickMinorPaint

                val startX = (center + (innerRadius - tickLength) * Math.sin(angleRad)).toFloat()
                val startY = (center - (innerRadius - tickLength) * Math.cos(angleRad)).toFloat()
                val endX = (center + (innerRadius - 4f) * Math.sin(angleRad)).toFloat()
                val endY = (center - (innerRadius - 4f) * Math.cos(angleRad)).toFloat()
                canvas.drawLine(startX, startY, endX, endY, p)
            }

            // 4. Brand text: ZYKL
            canvas.drawText("ZYKL", center, center - innerRadius * 0.32f, brandTextPaint)

            // 5. Lower face telemetry (Digital readout or status)
            // Minutes left (rounded up): the dial widget is redrawn once a minute, not every second.
            val subText = if (status == "FOCUS" || status == "BREAK") {
                "${(remainingSeconds + 59) / 60} MIN"
            } else {
                "STANDBY"
            }
            canvas.drawText(subText, center, center + innerRadius * 0.40f, subTextPaint)

            // 6. Calculate needle angle
            val totalSecs = targetMinutes * 60
            val elapsedSecs = (totalSecs - remainingSeconds).coerceIn(0, totalSecs)
            val needleProgress = if (totalSecs > 0) elapsedSecs.toFloat() / totalSecs.toFloat() else 0f
            val needleAngleDeg = if (status == "STANDBY") 0.0 else (needleProgress * 360.0)
            val needleAngleRad = Math.toRadians(needleAngleDeg)

            // 7. Draw Amber Needle
            val needleLength = innerRadius * 0.78f
            val needleEndX = (center + needleLength * Math.sin(needleAngleRad)).toFloat()
            val needleEndY = (center - needleLength * Math.cos(needleAngleRad)).toFloat()
            val needleTailLength = innerRadius * 0.15f
            val needleTailX = (center - needleTailLength * Math.sin(needleAngleRad)).toFloat()
            val needleTailY = (center + needleTailLength * Math.cos(needleAngleRad)).toFloat()

            canvas.drawLine(needleTailX, needleTailY, needleEndX, needleEndY, needlePaint)

            // 8. Center boss & amber pip
            canvas.drawCircle(center, center, 8f, centerBossPaint)
            canvas.drawCircle(center, center, 3.2f, centerPipPaint)

            return bitmap
        }
    }
}
