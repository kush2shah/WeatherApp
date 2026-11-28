//
//  LayoutMetrics.swift
//  WeatherApp
//

import SwiftUI

/// Spacing and sizing derived from the space the window actually has, rather
/// than from the device model. Lets the same views tighten up on short screens
/// (iPhone Duo outer display, mini/SE-class phones) and breathe on tall ones
/// (Pro / Pro Max), and adapt when the window resizes (folding, iPhone Mirroring).
struct LayoutMetrics: Equatable, Sendable {
    /// Safe-area-constrained size of the window's content.
    var size: CGSize

    /// Safe-area height below which the layout is considered "short".
    /// A Pro-class iPhone has roughly 780pt of safe height in portrait; a 5.4"
    /// display has roughly 730pt. Landscape on any iPhone is also short.
    static let shortHeightThreshold: CGFloat = 760

    /// Fallback used before the first measurement (Pro-class portrait).
    static let standard = LayoutMetrics(size: CGSize(width: 402, height: 780))

    var isShort: Bool { size.height < Self.shortHeightThreshold }

    /// Vertical gap between major sections of a scrolling screen.
    var sectionSpacing: CGFloat { isShort ? 16 : 24 }

    /// Vertical padding inside hero/large cards.
    var heroVerticalPadding: CGFloat { isShort ? 18 : 30 }

    /// Multiplier for hero-sized glyphs (big temperature, big condition icon).
    var heroScale: CGFloat { isShort ? 0.8 : 1 }
}

extension EnvironmentValues {
    @Entry var layoutMetrics: LayoutMetrics = .standard
}

extension View {
    /// Measures this view's size and publishes it to descendants as `layoutMetrics`.
    /// Apply once near the root of each window.
    func measuringLayoutMetrics() -> some View {
        modifier(LayoutMetricsReader())
    }
}

private struct LayoutMetricsReader: ViewModifier {
    @State private var metrics: LayoutMetrics = .standard

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { newSize in
                metrics = LayoutMetrics(size: newSize)
            }
            .environment(\.layoutMetrics, metrics)
    }
}
