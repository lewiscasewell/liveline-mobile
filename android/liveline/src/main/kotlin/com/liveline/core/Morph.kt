package com.liveline.core

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.max

/**
 * Shape morph between two data sets, used when `setData` replaces the series
 * (e.g. switching 1D → 1W). Without it the line's detail snaps in one frame;
 * with it the drawn line is the new series plus the old series' deviation from
 * it, faded by `progress`. iOS parity: `Morph.swift`.
 */
object Morph {
    /**
     * The line to draw at [progress] (0 = the old line, 1 = the new line). Old
     * points outside [lo]..[hi] are skipped; beyond the old series' span its
     * deviation fades out over about [falloff] seconds, so there is no step.
     */
    fun blend(
        from: List<LivelinePoint>, to: List<LivelinePoint>, progress: Double,
        lo: Double, hi: Double, falloff: Double,
    ): List<LivelinePoint> {
        if (progress >= 1 || from.size < 2 || to.size < 2) return to
        val keep = 1 - max(0.0, progress)
        val fromStart = from.first().time
        val fromEnd = from.last().time

        val times = ArrayList<Double>(to.size + from.size)
        fun push(t: Double) { if (times.isEmpty() || abs(times.last() - t) >= 1e-9) times.add(t) }
        var i = 0
        var j = 0
        while (i < to.size || j < from.size) {
            if (j < from.size && (from[j].time < lo || from[j].time > hi)) { j++; continue }
            if (j >= from.size || (i < to.size && to[i].time <= from[j].time)) { push(to[i].time); i++ }
            else { push(from[j].time); j++ }
        }

        val edgeStart = from.first().value - (Interpolate.atTime(to, fromStart) ?: from.first().value)
        val edgeEnd = from.last().value - (Interpolate.atTime(to, fromEnd) ?: from.last().value)
        val decay = max(falloff, 1e-9)

        return times.mapNotNull { t ->
            val next = Interpolate.atTime(to, t) ?: return@mapNotNull null
            val deviation = when {
                t < fromStart -> edgeStart * exp(-(fromStart - t) / decay)
                t > fromEnd -> edgeEnd * exp(-(t - fromEnd) / decay)
                else -> (Interpolate.atTime(from, t) ?: next) - next
            }
            LivelinePoint(time = t, value = next + deviation * keep)
        }
    }

    /** Cosine ease, matching the window transition. */
    fun ease(t: Double): Double = (1 - cos(t.coerceIn(0.0, 1.0) * PI)) / 2
}
