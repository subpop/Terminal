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
import Foundation
import SwiftTerm

enum Theme {
    struct Palette {
        let foreground: String
        let background: String
        let cursor: String
        let selection: String
        let ansi: [String]
    }

    struct Definition: Identifiable {
        let id: String
        let name: LocalizedStringResource
        let light: Palette
        let dark: Palette
    }

    struct Colors {
        let foreground: NSColor
        let background: NSColor
        let caret: NSColor
        let selectionBackground: NSColor
        let ansi: [NSColor]
    }

    private static let systemLight = Palette(
        foreground: "1D1D1F", background: "FFFFFF", cursor: "0066CC", selection: "A9CEFF",
        ansi: ["1D1D1F", "B42318", "18794E", "855D00", "0066CC", "8E4A9E", "007C83", "F2F2F7",
               "6E6E73", "D12F26", "18794E", "855D00", "005EB8", "8E4A9E", "007A80", "FFFFFF"]
    )
    private static let systemDark = Palette(
        foreground: "F5F5F7", background: "1C1C1E", cursor: "64A8FF", selection: "315B8F",
        ansi: ["6E6E73", "FF6961", "30D158", "FFD60A", "64A8FF", "BF7AF0", "5AC8FA", "F5F5F7",
               "98989D", "FF8177", "54DA76", "FFE14D", "80B9FF", "D09BFA", "78D5FF", "FFFFFF"]
    )
    private static let graphiteLight = Palette(
        foreground: "252525", background: "F7F7F7", cursor: "3F617D", selection: "BBCAD6",
        ansi: ["252525", "9E3B36", "42745A", "80632E", "3F617D", "765477", "397476", "E8E8E8",
               "707070", "B64E48", "42745A", "80632E", "3F617D", "765477", "397476", "FFFFFF"]
    )
    private static let graphiteDark = Palette(
        foreground: "E6E6E6", background: "242629", cursor: "88A9C2", selection: "42515E",
        ansi: ["73777C", "D47C76", "83AD91", "C4A96B", "88A9C2", "B18DB2", "79AEB0", "D5D5D5",
               "92969B", "E09089", "96BDA3", "D2B77B", "9DB9CE", "C19DC3", "8ABFC1", "FFFFFF"]
    )
    private static let xcodeLight = Palette(
        foreground: "262626", background: "FFFFFF", cursor: "0F68A0", selection: "9CC7F2",
        ansi: ["B4D8FD", "D12F1B", "3E8087", "78492A", "0F68A0", "AD3DA4", "804FB8", "262626",
               "8A99A6", "D12F1B", "23575C", "78492A", "0B4F79", "AD3DA4", "4B21B0", "262626"]
    )
    private static let xcodeDark = Palette(
        foreground: "DFDFE0", background: "202127", cursor: "6BDFFF", selection: "315372",
        ansi: ["414453", "FF8170", "78C2B3", "D9C97C", "4EB0CC", "FF7AB2", "B281EB", "DFDFE0",
               "7F8C98", "FF8170", "ACF2E4", "FFA14F", "6BDFFF", "FF7AB2", "DABAFF", "DFDFE0"]
    )

    static let builtIns: [Definition] = [
        Definition(id: "system", name: "System", light: systemLight, dark: systemDark),
        Definition(id: "graphite", name: "Graphite", light: graphiteLight, dark: graphiteDark),
        Definition(id: "xcode", name: "Xcode", light: xcodeLight, dark: xcodeDark)
    ]

    static func colors(for appearance: Appearance, theme: Definition,
                       systemIsDark: Bool? = nil) -> Colors {
        let isDark: Bool
        switch appearance {
        case .system:
            isDark = systemIsDark
                ?? (NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua)
        case .light:
            isDark = false
        case .dark:
            isDark = true
        }
        let palette = isDark ? theme.dark : theme.light
        let ansi = palette.ansi.map(color(hex:))
        return Colors(foreground: color(hex: palette.foreground),
                      background: color(hex: palette.background),
                      caret: color(hex: palette.cursor),
                      selectionBackground: color(hex: palette.selection).withAlphaComponent(isDark ? 0.48 : 0.32),
                      ansi: ansi)
    }

    static func terminalColors(_ ansi: [NSColor]) -> [SwiftTerm.Color] {
        ansi.map { color in
            let rgb = color.usingColorSpace(.deviceRGB) ?? color
            return SwiftTerm.Color(red8: UInt16((rgb.redComponent * 255).rounded()),
                                   green8: UInt16((rgb.greenComponent * 255).rounded()),
                                   blue8: UInt16((rgb.blueComponent * 255).rounded()))
        }
    }

    static func hex(_ color: NSColor) -> String {
        let rgb = color.usingColorSpace(.deviceRGB) ?? color
        func channel(_ value: CGFloat) -> Int { min(255, max(0, Int((value * 255).rounded()))) }
        let value = (channel(rgb.redComponent) << 16)
            | (channel(rgb.greenComponent) << 8)
            | channel(rgb.blueComponent)
        let digits = String(value, radix: 16, uppercase: true)
        return String(repeating: "0", count: 6 - digits.count) + digits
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

    private static func color(hex: String) -> NSColor {
        let value = UInt32(hex, radix: 16) ?? 0
        return NSColor(srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
                       green: CGFloat((value >> 8) & 0xFF) / 255,
                       blue: CGFloat(value & 0xFF) / 255, alpha: 1)
    }

}
