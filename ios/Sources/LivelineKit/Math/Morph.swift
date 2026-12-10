import Foundation

/// Shape morph between two data sets, used when `setData` replaces the series
/// (e.g. switching 1D → 1W). Without it the line's detail snaps in one frame:
/// fifteen-minute wiggles become two-hour segments. With it, the drawn line is
/// the new series plus the old series' deviation from it, faded by `progress`,
/// so the texture eases from one resolution to the other.
public enum Morph {
    /// The line to draw at `progress` (0 = the old line, 1 = the new line).
    ///
    /// - Parameters:
    ///   - from: The previous series, ascending in time.
    ///   - to: The new visible series, ascending in time.
    ///   - progress: Eased 0…1.
    ///   - lo: Left edge of the visible window; older `from` points are skipped.
    ///   - hi: Right edge (usually `now`); newer `from` points are skipped.
    ///   - falloff: Outside the old series' span its deviation fades out over
    ///     about this many seconds, so a zoom-out never shows a step where the
    ///     old data ends.
    public static func blend(
        from: [LivelinePoint], to: [LivelinePoint], progress: Double,
        lo: Double, hi: Double, falloff: Double
    ) -> [LivelinePoint] {
        guard progress < 1, from.count >= 2, to.count >= 2,
            let fromStart = from.first?.time, let fromEnd = from.last?.time
        else { return to }
        let keep = 1 - max(0, progress)

        // Sample at both series' vertices, so the old peaks are there at the
        // start and the new ones at the end.
        var times = [Double]()
        times.reserveCapacity(to.count + from.count)
        var i = 0
        var j = 0
        func push(_ t: Double) {
            if let last = times.last, abs(last - t) < 1e-9 { return }
            times.append(t)
        }
        while i < to.count || j < from.count {
            if j < from.count, from[j].time < lo || from[j].time > hi {
                j += 1
                continue
            }
            if j >= from.count || (i < to.count && to[i].time <= from[j].time) {
                push(to[i].time)
                i += 1
            } else {
                push(from[j].time)
                j += 1
            }
        }

        let edgeStart = from[0].value - (Interpolate.atTime(to, time: fromStart) ?? from[0].value)
        let edgeEnd =
            from[from.count - 1].value - (Interpolate.atTime(to, time: fromEnd) ?? from[from.count - 1].value)
        let decay = max(falloff, 1e-9)

        var out = [LivelinePoint]()
        out.reserveCapacity(times.count)
        for t in times {
            guard let next = Interpolate.atTime(to, time: t) else { continue }
            let deviation: Double
            if t < fromStart {
                deviation = edgeStart * exp(-(fromStart - t) / decay)
            } else if t > fromEnd {
                deviation = edgeEnd * exp(-(t - fromEnd) / decay)
            } else {
                deviation = (Interpolate.atTime(from, time: t) ?? next) - next
            }
            out.append(LivelinePoint(time: t, value: next + deviation * keep))
        }
        return out
    }

    /// Cosine ease, matching the window transition.
    public static func ease(_ t: Double) -> Double {
        let c = min(max(t, 0), 1)
        return (1 - cos(c * .pi)) / 2
    }
}
