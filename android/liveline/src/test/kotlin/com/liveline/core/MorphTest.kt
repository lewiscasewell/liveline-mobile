package com.liveline.core

import kotlin.math.exp
import kotlin.test.Test
import kotlin.test.assertEquals

class MorphTest {
    // Fine old line (a zigzag every 1 s) and a coarse new one (a ramp every 4 s).
    private val fine = (0..8).map { LivelinePoint(time = it.toDouble(), value = if (it % 2 == 0) 0.0 else 10.0) }
    private val coarse = listOf(0.0, 4.0, 8.0).map { LivelinePoint(time = it, value = it) }
    private fun at(line: List<LivelinePoint>, t: Double) = Interpolate.atTime(line, t) ?: Double.NaN

    @Test
    fun startsAsTheOldLineIncludingItsDetail() {
        val line = Morph.blend(fine, coarse, 0.0, 0.0, 8.0, 1.0)
        for (p in fine) assertEquals(p.value, at(line, p.time), 1e-9)
    }

    @Test
    fun endsAsTheNewLine() {
        assertEquals(coarse, Morph.blend(fine, coarse, 1.0, 0.0, 8.0, 1.0))
    }

    @Test
    fun halfwayIsTheMidpointAtEverySample() {
        val line = Morph.blend(fine, coarse, 0.5, 0.0, 8.0, 1.0)
        for (t in 0..8) assertEquals((at(fine, t.toDouble()) + at(coarse, t.toDouble())) / 2, at(line, t.toDouble()), 1e-9)
    }

    @Test
    fun deviationFadesOutBeyondTheOldSpanInsteadOfStepping() {
        val old = listOf(LivelinePoint(time = 6.0, value = 20.0), LivelinePoint(time = 8.0, value = 20.0))
        val wide = (0..8).map { LivelinePoint(time = it.toDouble(), value = 0.0) }
        val line = Morph.blend(old, wide, 0.0, 0.0, 8.0, 1.0)
        assertEquals(20.0, at(line, 6.0), 1e-9)
        assertEquals(20 * exp(-1.0), at(line, 5.0), 1e-9)
        assertEquals(20 * exp(-6.0), at(line, 0.0), 1e-9)
    }

    @Test
    fun ignoresOldPointsOutsideTheWindow() {
        val line = Morph.blend(fine, coarse, 0.3, 2.0, 6.0, 1.0)
        assertEquals(setOf(2.0, 3.0, 5.0, 6.0), line.map { it.time }.toSet() - coarse.map { it.time }.toSet())
    }

    @Test
    fun easeIsCosine() {
        assertEquals(0.0, Morph.ease(0.0))
        assertEquals(0.5, Morph.ease(0.5), 1e-12)
        assertEquals(1.0, Morph.ease(2.0))
    }
}
