// Copyright 2026 Link Dupont
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.


import AppKit
import SwiftUI
import SwiftTerm

enum Theme {
    static let defaultBackgroundIntensity = 0.4
    // Xcode Dark and Light ANSI colors from Tecolot's Xcode profiles.
    private static let darkANSI: [UInt32] = [
        0x414453, 0xFF8170, 0x78C2B3, 0xD9C97C, 0x4EB0CC, 0xFF7AB2, 0xB281EB, 0xDFDFE0,
        0x7F8C98, 0xFF8170, 0xACF2E4, 0xFFA14F, 0x6BDFFF, 0xFF7AB2, 0xDABAFF, 0xDFDFE0
    ]
    private static let lightANSI: [UInt32] = [
        0xB4D8FD, 0xD12F1B, 0x3E8087, 0x78492A, 0x0F68A0, 0xAD3DA4, 0x804FB8, 0x262626,
        0x8A99A6, 0xD12F1B, 0x23575C, 0x78492A, 0x0B4F79, 0xAD3DA4, 0x4B21B0, 0x262626
    ]
    static let defaultPrimaryTint = SwiftUI.Color(.sRGB, red: 52.0 / 255, green: 120.0 / 255,
                                                  blue: 246.0 / 255, opacity: 1)
    static let tintOptions: [SwiftUI.Color] = [
        "FF6B5B", "F5B82E", "34C759", "18B7A0", "3478F6", "AF52DE"
    ].map { color(hex: $0, default: defaultPrimaryTint) }
    static let backgroundTintOptions = tintOptions.map { tint -> SwiftUI.Color in
        let rgb = NSColor(tint).usingColorSpace(.deviceRGB) ?? .systemTeal
        return SwiftUI.Color(nsColor: NSColor(calibratedHue: rgb.hueComponent,
                                              saturation: rgb.saturationComponent * 0.55,
                                              brightness: rgb.brightnessComponent * 0.65, alpha: 1))
    }
    static let defaultSecondaryTint = Color.secondary

    struct Colors {
        let foreground: NSColor
        let background: NSColor
        let caret: NSColor
        let selectionBackground: NSColor
        let ansi: [NSColor]
    }

    static func colors(for appearance: Appearance, primaryTint: SwiftUI.Color = defaultPrimaryTint,
                       secondaryTint: SwiftUI.Color = defaultSecondaryTint,
                       primarySaturation: Double = 1,
                       backgroundIntensity: Double = defaultBackgroundIntensity,
                       tintsBackground: Bool = false,
                       systemIsDark: Bool? = nil) -> Colors {
        let isDark: Bool
        if let s = systemIsDark { isDark = s }
        else { isDark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }
        let useDark: Bool
        switch appearance {
        case .system: useDark = isDark
        case .light: useDark = false
        case .dark: useDark = true
        }

        let primary = saturated(primaryTint, by: primarySaturation)
        let secondary = NSColor(secondaryTint).usingColorSpace(.deviceRGB) ?? .systemTeal
        let base = useDark ? NSColor.black : .white
        let textBase = useDark ? NSColor.white : .black
        var backgroundStrength = CGFloat(min(1, max(0, backgroundIntensity))) * (useDark ? 0.48 : 0.20)
        let background: NSColor
        if tintsBackground {
            var tinted = base.blended(withFraction: backgroundStrength, of: secondary) ?? base
            while contrast(textBase, against: tinted) < 7 && backgroundStrength > 0 {
                backgroundStrength *= 0.9
                tinted = base.blended(withFraction: backgroundStrength, of: secondary) ?? base
            }
            background = tinted
        } else {
            let systemAppearance = NSAppearance(named: useDark ? .darkAqua : .aqua) ?? NSApp.effectiveAppearance
            var resolved = NSColor.windowBackgroundColor
            systemAppearance.performAsCurrentDrawingAppearance {
                resolved = NSColor.windowBackgroundColor.usingColorSpace(.deviceRGB) ?? .windowBackgroundColor
            }
            background = resolved
        }
        let secondaryText = textBase.blended(withFraction: 0.04, of: secondary) ?? textBase
        let foreground = secondaryText.blended(withFraction: 0.02, of: primary) ?? secondaryText
        let caret = contrast(primary, against: background) >= 4.5 ? primary : foreground

        func readable(_ color: NSColor) -> NSColor {
            var result = color
            for _ in 0..<40 where contrast(result, against: background) < 4.5 {
                result = result.blended(withFraction: 0.12, of: textBase) ?? result
            }
            return result
        }

        let ansi = (useDark ? darkANSI : lightANSI).enumerated().map { index, hex -> NSColor in
            let anchor = NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                                 green: CGFloat((hex >> 8) & 0xFF) / 255,
                                 blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
            if [0, 7, 8, 15].contains(index) { return anchor }

            // Shift hues without blending away the Xcode palette's brightness and saturation.
            let warm = [1, 2, 3, 9, 10, 11].contains(index)
            let amount = (warm ? 0.15 : 0.4) * primary.saturationComponent
            if amount == 0 { return anchor }
            let hue = anchor.hueComponent
            let delta = (primary.hueComponent - hue + 1.5).truncatingRemainder(dividingBy: 1) - 0.5
            let shifted = NSColor(calibratedHue: (hue + delta * amount + 1).truncatingRemainder(dividingBy: 1),
                                  saturation: anchor.saturationComponent,
                                  brightness: anchor.brightnessComponent, alpha: 1)
            return readable(shifted)
        }

        return Colors(foreground: foreground, background: background, caret: caret,
                      selectionBackground: primary.withAlphaComponent(useDark ? 0.48 : 0.32), ansi: ansi)
    }

    static func saturated(_ tint: SwiftUI.Color, by amount: Double) -> NSColor {
        let rgb = NSColor(tint).usingColorSpace(.deviceRGB) ?? .systemBlue
        return NSColor(calibratedHue: rgb.hueComponent,
                       saturation: rgb.saturationComponent * CGFloat(min(1, max(0, amount))),
                       brightness: rgb.brightnessComponent, alpha: 1)
    }

    static func terminalColors(_ ansi: [NSColor]) -> [SwiftTerm.Color] {
        ansi.map { color in
            let rgb = color.usingColorSpace(.deviceRGB) ?? color
            return SwiftTerm.Color(red8: UInt16((rgb.redComponent * 255).rounded()),
                                   green8: UInt16((rgb.greenComponent * 255).rounded()),
                                   blue8: UInt16((rgb.blueComponent * 255).rounded()))
        }
    }

    static func hex(_ tint: SwiftUI.Color) -> String {
        let rgb = NSColor(tint).usingColorSpace(.deviceRGB) ?? .systemBlue
        func channel(_ value: CGFloat) -> Int { min(255, max(0, Int((value * 255).rounded()))) }
        let value = (channel(rgb.redComponent) << 16)
            | (channel(rgb.greenComponent) << 8)
            | channel(rgb.blueComponent)
        let digits = String(value, radix: 16, uppercase: true)
        return String(repeating: "0", count: 6 - digits.count) + digits
    }

    static func color(hex: String?, default fallback: SwiftUI.Color) -> SwiftUI.Color {
        guard let hex, hex.count == 6, let value = UInt32(hex, radix: 16) else { return fallback }
        return SwiftUI.Color(.sRGB, red: Double((value >> 16) & 0xFF) / 255,
                             green: Double((value >> 8) & 0xFF) / 255,
                             blue: Double(value & 0xFF) / 255, opacity: 1)
    }

    static func contrast(_ first: NSColor, against second: NSColor) -> CGFloat {
        func luminance(_ color: NSColor) -> CGFloat {
            let rgb = color.usingColorSpace(.deviceRGB) ?? color
            func linear(_ value: CGFloat) -> CGFloat {
                value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(rgb.redComponent) + 0.7152 * linear(rgb.greenComponent)
                + 0.0722 * linear(rgb.blueComponent)
        }
        let a = luminance(first)
        let b = luminance(second)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }
}
