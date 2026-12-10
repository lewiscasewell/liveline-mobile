import Foundation

/// The system font design used for chart text when no custom font family is set.
///
/// Maps onto `UIFontDescriptor.SystemDesign`, which is how Apple exposes SF Pro
/// Rounded, New York and SF Mono — they are designs of the system font rather
/// than named families, so ``LivelineView/fontFamily`` can't reach them.
/// Numeric chart labels always keep monospaced (tabular) digits.
///
/// - `default`: SF Pro.
/// - `rounded`: SF Pro Rounded.
/// - `monospaced`: SF Mono — the chart's long-standing default. Interval-bar and
///   legend chrome keep the regular system font in this design.
/// - `serif`: New York.
public enum FontDesign: String, Equatable, Hashable, Sendable, CaseIterable {
    case `default`
    case rounded
    case monospaced
    case serif
}
