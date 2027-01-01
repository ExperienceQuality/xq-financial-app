// XQ brand theme for the app. Copied from xq-brand/platforms/ios/XQBrand.swift;
// keep the two in step, and change colours in xq-brand/tokens/tokens.json first.

import SwiftUI
import UIKit

/// Raw brand colours from the Linked rings logo set. Prefer `XQBrand.Semantic` in views.
enum XQBrand {
    static let indigo = Color(xqHex: 0x2B2D8C)
    static let indigoDeep = Color(xqHex: 0x1A1B5E)
    static let teal = Color(xqHex: 0x0E8C7E)
    static let tealBright = Color(xqHex: 0x3FD1BE)
    static let amber = Color(xqHex: 0xF2A33A)
    static let ink = Color(xqHex: 0x1A1B2E)
    static let red = Color(xqHex: 0xE5484D)
    static let violet = Color(xqHex: 0x7C5CFF)
    static let canvas = Color(xqHex: 0xF6F6FA)
    static let line = Color(xqHex: 0xE3E4EE)
    static let mist = Color(xqHex: 0xB8BAD6)
    static let slate = Color(xqHex: 0x4A4C6A)

    /// Light and dark aware colours. These follow the system appearance.
    enum Semantic {
        static let background = Color(xqLight: 0xF6F6FA, dark: 0x1A1B2E)
        static let surface = Color(xqLight: 0xFFFFFF, dark: 0x25273D)
        static let textPrimary = Color(xqLight: 0x1A1B2E, dark: 0xFFFFFF)
        static let textSecondary = Color(xqLight: 0x4A4C6A, dark: 0xB8BAD6)
        static let divider = Color(xqLight: 0xE3E4EE, dark: 0x34364F)
        static let accent = Color(xqLight: 0x2B2D8C, dark: 0x9C9EF0)
        static let accentPressed = Color(xqLight: 0x1A1B5E, dark: 0xB8BAD6)
        static let onAccent = Color(xqLight: 0xFFFFFF, dark: 0x1A1B2E)
        static let positive = Color(xqLight: 0x0B7368, dark: 0x3FD1BE)
        static let negative = Color(xqLight: 0xC62E33, dark: 0xFF6B6F)
        static let highlight = Color(xqLight: 0xF2A33A, dark: 0xF2A33A)
        static let chart: [Color] = [
            Color(xqLight: 0x2B2D8C, dark: 0x9C9EF0),
            Color(xqLight: 0x0E8C7E, dark: 0x3FD1BE),
            Color(xqLight: 0xF2A33A, dark: 0xF2A33A),
            Color(xqLight: 0x7C5CFF, dark: 0x7C5CFF),
        ]
    }

    enum Radius {
        static let small: CGFloat = 12
        static let medium: CGFloat = 14
        static let large: CGFloat = 20
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    /// Native apps use the system font. Space Grotesk is for the wordmark and marketing.
    /// If Space Grotesk is bundled and registered later, swap `display` to `.custom("SpaceGrotesk-Bold", ...)`.
    enum Typography {
        static let display = Font.system(.largeTitle, design: .default).weight(.bold)
        static let amount = Font.system(.title, design: .default).weight(.semibold).monospacedDigit()
        static let eyebrow = Font.caption.weight(.semibold)
    }
}

extension Color {
    init(xqHex hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }

    init(xqLight light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

extension View {
    /// Eyebrow label style from the brand: small, semibold, uppercase, wide tracking.
    func xqEyebrow() -> some View {
        font(XQBrand.Typography.eyebrow)
            .textCase(.uppercase)
            .tracking(1)
            .foregroundStyle(XQBrand.Semantic.textSecondary)
    }
}

/// App palette used by existing views. Now backed by the XQ brand's semantic tokens,
/// so it follows light and dark mode.
enum XQPalette {
    static let background = XQBrand.Semantic.background
    static let ink = XQBrand.Semantic.textPrimary
    static let muted = XQBrand.Semantic.textSecondary
    static let divider = XQBrand.Semantic.divider
    static let softFill = Color(xqLight: 0xE3E4EE, dark: 0x25273D)
    static let shadow = XQBrand.ink
    static let accent = XQBrand.Semantic.accent
    static let positive = XQBrand.Semantic.positive
    static let destructive = XQBrand.Semantic.negative
}
