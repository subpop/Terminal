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


import SwiftUI
import AppKit

struct SettingsView: View {
    let updater: SoftwareUpdater
    @State private var destination: SettingsDestination? = .general

    var body: some View {
        NavigationSplitView {
            List(selection: $destination) {
                ForEach(SettingsDestination.allCases) { destination in
                    destination.label.tag(destination)
                }
            }
            .navigationTitle("Settings")
            .frame(minWidth: 170)
        } detail: {
            switch destination ?? .general {
            case .general:
                GeneralContent(updater: updater)
            case .shell:
                ShellSettingsContent()
            case .terminal:
                TerminalSettingsContent()
            }
        }
        .frame(minWidth: 700, minHeight: 440)
    }
}

#Preview {
    SettingsView(updater: SoftwareUpdater())
        .environment(TerminalSettings())
}

private enum SettingsDestination: CaseIterable, Hashable, Identifiable {
    case general, shell, terminal

    var id: Self { self }

    var label: Label<Text, Image> {
        switch self {
        case .general: Label("General", systemImage: "gearshape")
        case .shell: Label("Shell", systemImage: "terminal")
        case .terminal: Label("Terminal", systemImage: "desktopcomputer")
        }
    }
}

// MARK: - Shell Settings
private struct ShellSettingsContent: View {
    @Environment(TerminalSettings.self) var settings

    var body: some View {
        @Bindable var s = settings
        Form {
            Section {
                Picker("Run", selection: $s.shellRunMode) {
                    ForEach(ShellRunMode.allCases) { m in
                        Text(m.displayName).tag(m)
                    }
                }
                .pickerStyle(.menu)

                if settings.shellRunMode == .customCommand {
                    HStack {
                        Text("Command")
                        TextField("e.g. /bin/zsh -l", text: $s.customCommand)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(.body, design: .monospaced))
                    }
                } else {
                    Text("Uses \(TerminalSettings.defaultShell()) as login shell.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Shell")
            } footer: {
                Text("Takes effect for new panes.")
                    .font(.caption)
            }

            Section("When the shell exits") {
                Picker("", selection: $s.shellExitAction) {
                    ForEach(ShellExitAction.allCases) { a in
                        Text(a.displayName).tag(a)
                    }
                }
                .pickerStyle(.radioGroup)
                .labelsHidden()
            }

            Section {
                Toggle("Ask before closing window with running process", isOn: $s.askBeforeClosing)
            } header: {
                Text("Ask before closing")
            } footer: {
                Text("Shows a confirmation when a process is still running.")
                    .font(.caption)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }
}

// MARK: - General

private struct GeneralContent: View {
    @Environment(TerminalSettings.self) var settings
    let updater: SoftwareUpdater

    var body: some View {
        @Bindable var s = settings
        let fontSizeOptions = Set((6...32).map(Double.init) + [36, 40, 48, settings.fontSize]).sorted()
        Form {
            Section {
                HStack(spacing: 12) {
                    Spacer()
                    ForEach(Appearance.allCases) { appearance in
                        AppearanceOption(appearance: appearance,
                                         isSelected: settings.appearance == appearance) {
                            settings.appearance = appearance
                        }
                    }
                    Spacer()
                }
                .padding(.vertical, 4)
            } header: {
                Text("Appearance")
            } footer: {
                Text("Choose whether Terminal follows the system appearance or stays light or dark.")
            }

            Section {
                HStack(spacing: 12) {
                    Spacer()
                    ForEach(Theme.builtIns) { theme in
                        ThemeOption(theme: theme,
                                    isSelected: theme.id == settings.selectedThemeID) {
                            settings.selectedThemeID = theme.id
                        }
                    }
                    Spacer()
                }
                .padding(.vertical, 4)
            } header: {
                Text("Theme")
            } footer: {
                Text("Themes include separate light and dark palettes.")
            }

            Section("Text") {
                HStack {
                    Text("Font")
                    Spacer()

                    Picker("Font", selection: Binding(
                        get: {
                            MonospacedFontOption.available.first {
                                $0.fontName == settings.fontName
                            }?.fontName ?? settings.terminalFont.fontName
                        },
                        set: { settings.fontName = $0 }
                    )) {
                        ForEach(MonospacedFontOption.available) { font in
                            Text(font.familyName)
                                .font(.custom(font.fontName, size: 13, relativeTo: .body))
                                .tag(font.fontName)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()

                    Picker("Size", selection: $s.fontSize) {
                        ForEach(fontSizeOptions, id: \.self) { size in
                            Text("\(size, format: .number.precision(.fractionLength(0))) pt")
                                .tag(size)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                }
            }

            Section("Window and tabs") {
                Picker("Title", selection: $s.titleLabel) {
                    ForEach(TitleLabelContent.allCases.filter { $0 != .none }) { content in
                        Text(content.displayName).tag(content)
                    }
                }
                if settings.titleLabel == .custom {
                    TextField("Custom title", text: $s.titleCustomText)
                        .textFieldStyle(.roundedBorder)
                }
                Picker("Subtitle", selection: $s.subtitleLabel) {
                    ForEach(TitleLabelContent.allCases) { content in
                        Text(content.displayName).tag(content)
                    }
                }
                if settings.subtitleLabel == .custom {
                    TextField("Custom subtitle", text: $s.subtitleCustomText)
                        .textFieldStyle(.roundedBorder)
                }

                HStack {
                    Text("Default size")
                    Spacer()
                    HStack(spacing: 12) {
                        HStack(spacing: 4) {
                            Text("Columns")
                            TextField("", value: $s.defaultCols, format: .number)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 60)
                                .multilineTextAlignment(.trailing)
                        }
                        HStack(spacing: 4) {
                            Text("Rows")
                            TextField("", value: $s.defaultRows, format: .number)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 60)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }
                Text("Size applies to new windows. Native tab titles follow the window title.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Cursor") {
                Picker("Style", selection: $s.cursorStyle) {
                    ForEach(TerminalCursorStyle.allCases) { c in
                        Text(c.displayName).tag(c)
                    }
                }
                .pickerStyle(.menu)

                Toggle("Blink cursor", isOn: $s.cursorBlink)
            }

            Section("Updates") {
                Toggle(
                    "Automatically check for updates",
                    isOn: Binding(
                        get: { updater.automaticallyChecksForUpdates },
                        set: { updater.automaticallyChecksForUpdates = $0 }
                    )
                )
                Button("Check for Updates…") {
                    updater.checkForUpdates()
                }
                .disabled(!updater.canCheckForUpdates)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }
}

// MARK: - Theme

private struct ThemeOption: View {
    @Environment(\.colorScheme) private var colorScheme
    let theme: Theme.Definition
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ThemePaletteThumbnail(theme: theme, isDark: colorScheme == .dark)
                .frame(width: 132, height: 66)
                .clipShape(.rect(cornerRadius: 5))
                .padding(2)
                .overlay {
                    RoundedRectangle(cornerRadius: 7)
                        .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 3)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(theme.name))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct ThemePaletteThumbnail: View {
    let theme: Theme.Definition
    let isDark: Bool

    var body: some View {
        let colors = Theme.colors(for: isDark ? .dark : .light, theme: theme)
        VStack(spacing: 6) {
            HStack {
                Text(theme.name)
                    .font(.caption)
                    .monospaced()
                    .foregroundStyle(Color(nsColor: colors.foreground))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer()
            }
            ForEach(0..<2, id: \.self) { row in
                HStack(spacing: 5) {
                    ForEach(0..<8, id: \.self) { column in
                        Circle()
                            .fill(Color(nsColor: colors.ansi[row * 8 + column]))
                            .frame(width: 10, height: 10)
                    }
                }
            }
        }
        .padding(5)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: colors.background))
        .accessibilityHidden(true)
    }
}

private struct AppearanceOption: View {
    let appearance: Appearance
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                AppearanceThumbnail(appearance: appearance)
                    .clipShape(.rect(cornerRadius: 5))
                    .padding(2)
                    .overlay {
                        RoundedRectangle(cornerRadius: 7)
                            .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 3)
                    }

                Text(appearance.displayName)
                    .font(.callout)
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(appearance.displayName))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct AppearanceThumbnail: View {
    let appearance: Appearance
    private static let width: CGFloat = 112
    private static let height: CGFloat = 76

    var body: some View {
        switch appearance {
        case .system:
            HStack(spacing: 0) {
                MiniTerminalPreview(isDark: false)
                    .frame(width: Self.width, height: Self.height)
                    .frame(width: Self.width / 2, alignment: .leading)
                    .clipped()
                MiniTerminalPreview(isDark: true)
                    .frame(width: Self.width, height: Self.height)
                    .frame(width: Self.width / 2, alignment: .trailing)
                    .clipped()
            }
        case .light:
            MiniTerminalPreview(isDark: false)
                .frame(width: Self.width, height: Self.height)
        case .dark:
            MiniTerminalPreview(isDark: true)
                .frame(width: Self.width, height: Self.height)
        }
    }
}

private struct MiniTerminalPreview: View {
    let isDark: Bool
    @Environment(TerminalSettings.self) private var settings

    var body: some View {
        let colors = Theme.colors(for: isDark ? .dark : .light,
                                   theme: settings.selectedTheme)

        VStack(spacing: 0) {
            HStack(spacing: 3) {
                Circle().fill(.red).frame(width: 5, height: 5)
                Circle().fill(.yellow).frame(width: 5, height: 5)
                Circle().fill(.green).frame(width: 5, height: 5)
                Spacer()
                Text("Terminal")
                    .font(.caption2)
                    .foregroundStyle(isDark ? .white : .black)
                Spacer()
            }
            .padding(.horizontal, 6)
            .frame(height: 20)
            .background(Color(white: isDark ? 0.2 : 0.92))

            VStack(alignment: .leading, spacing: 0) {
                Text("~ % ls")
                    .foregroundStyle(Color(nsColor: colors.foreground))
                Text("Documents")
                    .foregroundStyle(Color(nsColor: colors.ansi[4]))
                Text("~ % ▌")
                    .foregroundStyle(Color(nsColor: colors.ansi[2]))
            }
            .font(.caption2.monospaced())
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(6)
            .background(Color(nsColor: colors.background))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Terminal Settings

private struct TerminalSettingsContent: View {
    @Environment(TerminalSettings.self) var settings

    var body: some View {
        @Bindable var s = settings
        Form {
            Section("Compatibility") {
                Picker("Declare terminal as", selection: $s.terminalType) {
                    ForEach(TerminalType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                Text("Sets TERM for new sessions.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Toggle("Enable OSC 8 hyperlinks", isOn: $s.enableOsc8Hyperlinks)
                Text("Allows clickable links from terminal programs. Disabling keeps text detection only.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Rendering") {
                Picker("Hardware acceleration", selection: $s.renderingMode) {
                    ForEach(TerminalRenderingMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.menu)
                Text("Automatic uses hardware acceleration when plugged in and switches to an energy-saving renderer on battery. Always and Never override automatic switching. Changes apply to open terminals.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Shell integration") {
                Toggle("Enable shell integration", isOn: $s.enableShellIntegration)
                Text("Sets TERM_PROGRAM and TERMINAL_SHELL_INTEGRATION for new sessions. Source the bundled zsh/bash scripts in your dotfiles for prompt marking.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Input") {
                Toggle("Delete sends Control-H", isOn: $s.deleteSendsControlH)
                Toggle("Use Option as Meta key", isOn: $s.optionAsMetaKey)
            }

            Section("Bell") {
                Picker("Bell", selection: $s.bell) {
                    ForEach(TerminalBell.allCases) { bell in
                        Text(bell.displayName).tag(bell)
                    }
                }
            }

            Section("Scrollback") {
                Stepper(value: $s.scrollbackLines, in: 500...100_000, step: 500) {
                    Text("Retain \(settings.scrollbackLines, format: .number) lines")
                }
                Text("Applies to new sessions.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }
}

private struct MonospacedFontOption: Identifiable {
    let familyName: String
    let fontName: String

    var id: String { fontName }

    static let available: [MonospacedFontOption] = {
        let fonts = NSFontManager.shared.availableFonts
            .compactMap { NSFont(name: $0, size: 12) }
            .filter(\.isFixedPitch)
        let families = Dictionary(grouping: fonts.compactMap { font -> (String, NSFont)? in
            guard let familyName = font.familyName else { return nil }
            return (familyName, font)
        }, by: \.0)

        return families.compactMap { familyName, entries in
            let familyFonts = entries.map(\.1)
            let font = familyFonts.first { font in
                let traits = font.fontDescriptor.symbolicTraits
                return !traits.contains(.bold) && !traits.contains(.italic)
            } ?? familyFonts.first
            guard let font else { return nil }
            return MonospacedFontOption(familyName: familyName, fontName: font.fontName)
        }
        .sorted { $0.familyName.localizedStandardCompare($1.familyName) == .orderedAscending }
    }()
}
