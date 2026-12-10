import Foundation

/// Linear interpolation of a series at an arbitrary time, matching web
/// liveline's `interpolateAtTime`. Used to read the scrub value at the
/// crosshair. Points must be ascending in `time`.
public enum Interpolate {
    /// Returns the interpolated value at `time`, or `nil` if the series is empty.
    /// Times outside the series clamp to the nearest endpoint value.
    public static func atTime(_ points: [LivelinePoint], time: Double) -> Double? {
        guard !points.isEmpty else { return nil }
        if time <= points[0].time { return points[0].value }
        let lastIndex = points.count - 1
        if time >= points[lastIndex].time { return points[lastIndex].value }

        var lo = 0
        var hi = lastIndex
        while hi - lo > 1 {
            let mid = (lo + hi) >> 1
            if points[mid].time <= time { lo = mid } else { hi = mid }
        }

        let p1 = points[lo]
        let p2 = points[hi]
        let dt = p2.time - p1.time
        if dt == 0 { return p1.value }
        let t = (time - p1.time) / dt
        return p1.value + (p2.value - p1.value) * t
    }

    /// Index of the sample whose `time` is closest to `time` (ties go to the
    /// earlier sample), or `nil` if the series is empty. Used to snap the scrub
    /// crosshair to a real data point for `onScrub`. Points must be ascending.
    public static func nearestIndex(_ points: [LivelinePoint], time: Double) -> Int? {
        guard !points.isEmpty else { return nil }
        let lastIndex = points.count - 1
        if time <= points[0].time { return 0 }
        if time >= points[lastIndex].time { return lastIndex }
        var lo = 0
        var hi = lastIndex
        while hi - lo > 1 {
            let mid = (lo + hi) >> 1
            if points[mid].time <= time { lo = mid } else { hi = mid }
        }
        return (time - points[lo].time) <= (points[hi].time - time) ? lo : hi
    }
}
