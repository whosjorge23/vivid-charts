#if os(iOS) && canImport(SwiftUI)
import SwiftUI

/// Override individual colors or supply a completely different theme to any chart/card.
public struct VividChartTheme {
    public var card: Color
    public var sheet: Color
    public var tile: Color
    public var accent: Color
    public var highlight: Color
    public var gradientEnd: Color
    public var grid: Color
    public var secondaryText: Color
    public var track: Color
    public var goal: Color
    public var tooltipBackground: Color
    public var cornerRadius: CGFloat

    public init(card: Color, sheet: Color, tile: Color, accent: Color, highlight: Color,
                gradientEnd: Color, grid: Color, secondaryText: Color, track: Color,
                goal: Color, tooltipBackground: Color, cornerRadius: CGFloat = 24) {
        self.card = card; self.sheet = sheet; self.tile = tile; self.accent = accent
        self.highlight = highlight; self.gradientEnd = gradientEnd; self.grid = grid
        self.secondaryText = secondaryText; self.track = track; self.goal = goal
        self.tooltipBackground = tooltipBackground; self.cornerRadius = cornerRadius
    }

    /// The Vivid Apps palette. Light mode uses darker ink for small text.
    public static func standard(for scheme: ColorScheme) -> Self {
        if scheme == .dark {
            return Self(card: rgb(0x1C1C1E), sheet: rgb(0x101012), tile: rgb(0x232326),
                        accent: rgb(0x20BDA5), highlight: rgb(0x32D9B9), gradientEnd: rgb(0x07574D),
                        grid: .white.opacity(0.09), secondaryText: rgb(0xA0A0A6),
                        track: .white.opacity(0.045), goal: rgb(0xB8F4E9), tooltipBackground: rgb(0x164C43))
        }
        return Self(card: rgb(0xF3F5F5), sheet: .white, tile: rgb(0xE8EDEC),
                    accent: rgb(0x008F7A), highlight: rgb(0x006E60), gradientEnd: rgb(0x07574D),
                    grid: .black.opacity(0.09), secondaryText: rgb(0x60676A),
                    track: .black.opacity(0.045), goal: rgb(0x07574D), tooltipBackground: rgb(0xD5EDE7))
    }

    /// Invert the luminance scale on light surfaces so higher values stand out.
    public func activityColors(for scheme: ColorScheme) -> [Color] {
        if scheme == .dark { return [grid, gradientEnd, accent, highlight] }
        return [grid, accent.opacity(0.35), accent, gradientEnd]
    }

    private static func rgb(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255)
    }
}

public struct VividChartStyle {
    public var lineWidth: CGFloat
    public var barCornerRadius: CGFloat
    public var barWidthRatio: CGFloat
    public var showGrid: Bool
    public var showTooltip: Bool
    public var showBarTracks: Bool
    public var haptics: Bool
    public var animated: Bool
    public var showAreaFill: Bool
    public var smoothLine: Bool
    public var showLegend: Bool
    public var ringWidthRatio: CGFloat
    public var ringMaxDiameter: CGFloat
    public var cellSpacingRatio: CGFloat
    public var cellCornerRatio: CGFloat

    public init(lineWidth: CGFloat = 3, barCornerRadius: CGFloat = 7, barWidthRatio: CGFloat = 0.68,
                showGrid: Bool = true, showTooltip: Bool = true, showBarTracks: Bool = true,
                haptics: Bool = true, animated: Bool = true,
                showAreaFill: Bool = true, smoothLine: Bool = true, showLegend: Bool = true,
                ringWidthRatio: CGFloat = 0.13, ringMaxDiameter: CGFloat = 220,
                cellSpacingRatio: CGFloat = 0.22, cellCornerRatio: CGFloat = 0.22) {
        self.showAreaFill = showAreaFill
        self.smoothLine = smoothLine
        self.showLegend = showLegend
        self.ringWidthRatio = ringWidthRatio
        self.ringMaxDiameter = ringMaxDiameter
        self.cellSpacingRatio = cellSpacingRatio
        self.cellCornerRatio = cellCornerRatio
        self.lineWidth = max(0.5, lineWidth); self.barCornerRadius = max(0, barCornerRadius)
        self.barWidthRatio = min(1, max(0.1, barWidthRatio)); self.showGrid = showGrid
        self.showTooltip = showTooltip; self.showBarTracks = showBarTracks
        self.haptics = haptics; self.animated = animated
    }
}

public struct VividChartPeriodSelector: View {
    @Environment(\.vividChartLabels) private var copy
    @Binding private var selection: VividChartPeriod
    public init(selection: Binding<VividChartPeriod>) { _selection = selection }
    public var body: some View {
        Picker(copy.timeRange, selection: $selection) {
            ForEach(VividChartPeriod.allCases) { period in Text(copy.period(period)).tag(period) }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel(copy.chartTimeRange)
    }
}
#endif
