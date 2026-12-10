import XCTest

@testable import LivelineKit

final class MorphTests: XCTestCase {
    // Fine old line (a zigzag every 1 s) and a coarse new one (a ramp every 4 s).
    let fine = (0...8).map { LivelinePoint(time: Double($0), value: $0 % 2 == 0 ? 0 : 10) }
    let coarse = [0.0, 4, 8].map { LivelinePoint(time: $0, value: $0) }

    func value(_ line: [LivelinePoint], at t: Double) -> Double { Interpolate.atTime(line, time: t) ?? .nan }

    func testStartsAsTheOldLineIncludingItsDetail() {
        let line = Morph.blend(from: fine, to: coarse, progress: 0, lo: 0, hi: 8, falloff: 1)
        for p in fine { XCTAssertEqual(value(line, at: p.time), p.value, accuracy: 1e-9) }
    }

    func testEndsAsTheNewLine() {
        let line = Morph.blend(from: fine, to: coarse, progress: 1, lo: 0, hi: 8, falloff: 1)
        XCTAssertEqual(line, coarse)
    }

    func testHalfwayIsTheMidpointAtEverySample() {
        let line = Morph.blend(from: fine, to: coarse, progress: 0.5, lo: 0, hi: 8, falloff: 1)
        for t in stride(from: 0.0, through: 8, by: 1) {
            XCTAssertEqual(value(line, at: t), (value(fine, at: t) + value(coarse, at: t)) / 2, accuracy: 1e-9)
        }
    }

    func testDeviationFadesOutBeyondTheOldSpanInsteadOfStepping() {
        // Zooming out: the old series covers only the last part of the new one.
        let old = [LivelinePoint(time: 6, value: 20), LivelinePoint(time: 8, value: 20)]
        let wide = (0...8).map { LivelinePoint(time: Double($0), value: 0) }
        let line = Morph.blend(from: old, to: wide, progress: 0, lo: 0, hi: 8, falloff: 1)
        XCTAssertEqual(value(line, at: 6), 20, accuracy: 1e-9)
        XCTAssertEqual(value(line, at: 5), 20 * exp(-1), accuracy: 1e-9)
        XCTAssertEqual(value(line, at: 0), 20 * exp(-6), accuracy: 1e-9)
    }

    func testIgnoresOldPointsOutsideTheWindow() {
        let line = Morph.blend(from: fine, to: coarse, progress: 0.3, lo: 2, hi: 6, falloff: 1)
        let extra = Set(line.map(\.time)).subtracting(coarse.map(\.time))
        XCTAssertEqual(extra, [2, 3, 5, 6])
    }

    func testEaseIsCosine() {
        XCTAssertEqual(Morph.ease(0), 0)
        XCTAssertEqual(Morph.ease(0.5), 0.5, accuracy: 1e-12)
        XCTAssertEqual(Morph.ease(1), 1)
        XCTAssertEqual(Morph.ease(2), 1)
    }
}
