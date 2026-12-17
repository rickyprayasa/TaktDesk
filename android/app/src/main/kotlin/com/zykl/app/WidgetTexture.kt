package com.zykl.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import java.io.File

/**
 * The edition's chassis texture (wood grain, brushed steel, carbon...) behind the widgets. Launchers cannot run the
 * app's Flutter painters, so the app draws the surface once per edition and mode into a PNG (widget_theme_sync.dart,
 * "updateWidgetTexture") and every widget crops its own size out of it at the same scale.
 */
object WidgetTexture {
    const val KEY_PATH = "theme_texture_path"
    const val KEY_PX_PER_DP = "theme_texture_px_per_dp"

    private var cachedPath: String? = null
    private var cached: Bitmap? = null

    fun save(context: Context, path: String, pxPerDp: Float) {
        context.getSharedPreferences(TaktAppWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE).edit()
            .putString(KEY_PATH, path)
            .putFloat(KEY_PX_PER_DP, pxPerDp)
            .apply()
    }

    @Synchronized
    private fun source(path: String): Bitmap? {
        if (path == cachedPath && cached != null) return cached
        val bmp = try { BitmapFactory.decodeFile(path) } catch (_: Throwable) { null } ?: return null
        cached = bmp
        cachedPath = path
        return bmp
    }

    /** Puts the texture on [imageId] for this widget's current size, or hides it (plain chassis colour) if none. */
    fun apply(context: Context, manager: AppWidgetManager, appWidgetId: Int, views: RemoteViews, imageId: Int) {
        val bitmap = forWidget(context, manager, appWidgetId)
        if (bitmap == null) {
            views.setViewVisibility(imageId, View.GONE)
        } else {
            views.setImageViewBitmap(imageId, bitmap)
            views.setViewVisibility(imageId, View.VISIBLE)
        }
    }

    private fun forWidget(context: Context, manager: AppWidgetManager, appWidgetId: Int): Bitmap? {
        val prefs = context.getSharedPreferences(TaktAppWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
        val path = prefs.getString(KEY_PATH, null) ?: return null
        if (!File(path).exists()) return null
        val src = source(path) ?: return null
        val pxPerDp = prefs.getFloat(KEY_PX_PER_DP, 2.5f)

        // Widget size in dp: portrait uses min width x max height, landscape max width x min height.
        val o = manager.getAppWidgetOptions(appWidgetId)
        val portrait = context.resources.configuration.orientation != Configuration.ORIENTATION_LANDSCAPE
        val wDp = o.getInt(if (portrait) AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH else AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)
        val hDp = o.getInt(if (portrait) AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT else AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
        if (wDp <= 0 || hDp <= 0) return null

        // Crop the widget's size from the middle at the texture's own scale (same grain size on every widget);
        // a widget bigger than the texture takes all of it and the ImageView stretches it a little.
        val cw = (wDp * pxPerDp).toInt().coerceIn(1, src.width)
        val ch = (hDp * pxPerDp).toInt().coerceIn(1, src.height)
        val crop = Bitmap.createBitmap(src, (src.width - cw) / 2, (src.height - ch) / 2, cw, ch)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) return crop // the layout clips to the launcher's corners

        // Android 11 and older: round the corners ourselves (20dp, as widget_corner_radius).
        val out = Bitmap.createBitmap(cw, ch, Bitmap.Config.ARGB_8888)
        val r = 20f * pxPerDp
        Canvas(out).drawRoundRect(RectF(0f, 0f, cw.toFloat(), ch.toFloat()), r, r,
            Paint(Paint.ANTI_ALIAS_FLAG).apply { shader = BitmapShader(crop, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP) })
        return out
    }
}
