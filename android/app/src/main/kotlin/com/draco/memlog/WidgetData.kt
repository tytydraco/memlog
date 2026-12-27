package com.draco.memlog

import android.content.Context
import org.json.JSONArray

/**
 * Copy of the app's log and settings, so the widget can draw without starting Flutter.
 * Settings use the units of the Dart code: hours and percent.
 */
data class WidgetData(
    val entriesJson: String,
    val halfLife: Double,
    val alkalineFactor: Double,
) {
    fun save(context: Context) {
        preferences(context).edit()
            .putString("entries", entriesJson)
            .putString("half_life", halfLife.toString())
            .putString("alkaline_factor", alkalineFactor.toString())
            .apply()
    }

    fun toCurve(): BloodLevelCurve {
        val json = JSONArray(entriesJson)
        val doses = List(json.length()) { index ->
            val entry = json.getJSONObject(index)
            Dose(
                timeMs = entry.getLong("millisecondsSinceEpoch"),
                dosage = entry.getDouble("dosage"),
                isAlkalineUrine = entry.getBoolean("isAlkalineUrine"),
            )
        }
        return BloodLevelCurve(doses, halfLife, alkalineFactor)
    }

    companion object {
        private fun preferences(context: Context) =
            context.getSharedPreferences("widget", Context.MODE_PRIVATE)

        /** Returns the last saved data, or null if the app has not shared any yet. */
        fun load(context: Context): WidgetData? {
            val preferences = preferences(context)
            return WidgetData(
                entriesJson = preferences.getString("entries", null) ?: return null,
                halfLife = preferences.getString("half_life", null)?.toDouble() ?: return null,
                alkalineFactor =
                    preferences.getString("alkaline_factor", null)?.toDouble() ?: return null,
            )
        }
    }
}
