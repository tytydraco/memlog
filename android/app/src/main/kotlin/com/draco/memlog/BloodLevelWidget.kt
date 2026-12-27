package com.draco.memlog

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.widget.RemoteViews
import kotlin.math.max
import kotlin.math.roundToInt

/** Home screen widget with the current blood level and a chart of its history. */
class BloodLevelWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) update(context, manager, id)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        newOptions: Bundle,
    ) = update(context, manager, id)

    companion object {
        /** Horizontal and vertical space around the chart, as in the layout. */
        private const val PADDING_DP = 32
        private const val HEADER_DP = 72

        /** Redraws every placed widget. */
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, BloodLevelWidget::class.java))
            for (id in ids) update(context, manager, id)
        }

        private fun update(context: Context, manager: AppWidgetManager, id: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_blood_level)
            views.setOnClickPendingIntent(
                android.R.id.background,
                PendingIntent.getActivity(
                    context,
                    0,
                    Intent(context, MainActivity::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )

            val curve = WidgetData.load(context)?.toCurve()
            if (curve == null || curve.isEmpty) {
                views.setTextViewText(
                    R.id.widget_level,
                    context.getString(R.string.widget_no_entries),
                )
                views.setImageViewBitmap(R.id.widget_chart, null)
            } else {
                // The size of the widget in portrait.
                val options = manager.getAppWidgetOptions(id)
                val widthDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
                val heightDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
                val density = context.resources.displayMetrics.density
                val nowMs = System.currentTimeMillis()

                views.setTextViewText(R.id.widget_level, "${curve.levelAt(nowMs).roundToInt()}mg")
                views.setImageViewBitmap(
                    R.id.widget_chart,
                    curve.draw(
                        width = (max(widthDp - PADDING_DP, 80) * density).roundToInt(),
                        height = (max(heightDp - HEADER_DP, 40) * density).roundToInt(),
                        strokeWidth = 1.5f * density,
                        nowMs = nowMs,
                    ),
                )
            }

            manager.updateAppWidget(id, views)
        }
    }
}
