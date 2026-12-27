package com.draco.memlog

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import kotlin.math.max
import kotlin.math.pow

/** A logged dose in milligrams. */
data class Dose(val timeMs: Long, val dosage: Double, val isAlkalineUrine: Boolean)

/** Blood level over time. Keep in step with `lib/src/util/blood_level_curve.dart`. */
class BloodLevelCurve(doses: List<Dose>, halfLife: Double, alkalineFactor: Double) {
    private val doses = doses.sortedBy { it.timeMs }
    private val baseHalfLifeMs = halfLife * MS_PER_HOUR
    private val alkalineHalfLifeMs =
        if (alkalineFactor >= 100) Double.POSITIVE_INFINITY
        else baseHalfLifeMs / ((100 - alkalineFactor) / 100)

    val isEmpty get() = doses.isEmpty()

    /** Blood level in milligrams at [timeMs]. */
    fun levelAt(timeMs: Long): Double =
        doses.takeWhile { it.timeMs <= timeMs }.sumOf { dose ->
            val halfLifeMs = if (dose.isAlkalineUrine) alkalineHalfLifeMs else baseHalfLifeMs
            dose.dosage * remaining((timeMs - dose.timeMs).toDouble(), halfLifeMs)
        }

    /**
     * Draws the entire history up to [nowMs] in white, to be tinted by the view showing it.
     */
    fun draw(width: Int, height: Int, strokeWidth: Float, nowMs: Long): Bitmap {
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        if (isEmpty) return bitmap

        val endMs = max(nowMs, doses.last().timeMs).toDouble()
        val spanMs = max((endMs - doses.first().timeMs) * 1.02, 24 * MS_PER_HOUR)
        val startMs = endMs - spanMs

        // Walk the history once, sampling the decay between doses.
        val times = ArrayList<Double>()
        val levels = ArrayList<Double>()
        var base = 0.0
        var alkaline = 0.0
        var timeMs = startMs
        val stepMs = spanMs / width * 2

        fun advance(toMs: Double) {
            base *= remaining(toMs - timeMs, baseHalfLifeMs)
            alkaline *= remaining(toMs - timeMs, alkalineHalfLifeMs)
            timeMs = toMs
            times.add(timeMs)
            levels.add(base + alkaline)
        }

        fun advanceSampled(toMs: Double) {
            while (timeMs + stepMs < toMs) advance(timeMs + stepMs)
            advance(toMs)
        }

        advance(startMs)
        for (dose in doses) {
            advanceSampled(dose.timeMs.toDouble())
            if (dose.isAlkalineUrine) alkaline += dose.dosage else base += dose.dosage
            advance(timeMs)
        }
        advanceSampled(endMs)

        val top = levels.max().takeIf { it > 0 } ?: 1.0
        val plotHeight = height - strokeWidth
        val line = Path()
        for (i in times.indices) {
            val x = ((times[i] - startMs) / spanMs * width).toFloat()
            val y = (strokeWidth / 2 + (1 - levels[i] / top) * plotHeight).toFloat()
            if (i == 0) line.moveTo(x, y) else line.lineTo(x, y)
        }
        val area = Path(line).apply {
            lineTo(width.toFloat(), height.toFloat())
            lineTo(0f, height.toFloat())
            close()
        }

        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.WHITE }
        val canvas = Canvas(bitmap)
        paint.alpha = 40
        canvas.drawPath(area, paint)
        paint.alpha = 255
        paint.style = Paint.Style.STROKE
        paint.strokeJoin = Paint.Join.ROUND
        paint.strokeWidth = strokeWidth
        canvas.drawPath(line, paint)
        return bitmap
    }

    private companion object {
        const val MS_PER_HOUR = 60 * 60 * 1000.0

        fun remaining(elapsedMs: Double, halfLifeMs: Double): Double = when {
            elapsedMs <= 0 -> 1.0
            halfLifeMs <= 0 -> 0.0
            else -> 0.5.pow(elapsedMs / halfLifeMs)
        }
    }
}
