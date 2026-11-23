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


import Foundation
import SwiftUI
import Testing
import SwiftTerm
@testable import Terminal

@MainActor
struct WorkspaceStoreTests {
    @Test func dockIconVariantsAreDistinct() throws {
        let light = try #require(NSImage(named: "DockIconLight")?.tiffRepresentation)
        let dark = try #require(NSImage(named: "DockIconDark")?.tiffRepresentation)
        #expect(light != dark)
    }

    @Test func xcodeBase16PalettesAndGeneratedColors() throws {
        let expected: [(Appearance, [String])] = [
            (.dark, ["414453", "FF8170", "78C2B3", "D9C97C", "4EB0CC", "FF7AB2", "B281EB", "DFDFE0",
                     "7F8C98", "FF8170", "ACF2E4", "FFA14F", "6BDFFF", "FF7AB2", "DABAFF", "DFDFE0"]),
            (.light, ["B4D8FD", "D12F1B", "3E8087", "78492A", "0F68A0", "AD3DA4", "804FB8", "262626",
                      "8A99A6", "D12F1B", "23575C", "78492A", "0B4F79", "AD3DA4", "4B21B0", "262626"])
        ]
        for (appearance, hexValues) in expected {
            let colors = Theme.colors(for: appearance, primarySaturation: 0)
            #expect(colors.ansi.count == 16)
            #expect(Theme.terminalColors(colors.ansi).count == 16)
            #expect(Theme.contrast(colors.foreground, against: colors.background) >= 4.5)
            #expect(colors.ansi.map { Theme.hex(Color(nsColor: $0)) } == hexValues)

            let terminal = Terminal(delegate: PaletteDelegate(),
                                    options: TerminalOptions(ansi256PaletteStrategy: .base16Lab))
            terminal.backgroundColor = Theme.terminalColors([colors.background])[0]
            terminal.foregroundColor = Theme.terminalColors([colors.foreground])[0]
            let base16 = Theme.terminalColors(colors.ansi)
            terminal.installPalette(colors: base16)
            #expect(terminal.paletteColor(index: 0) == base16[0])
            #expect(terminal.paletteColor(index: 16) != nil)
            #expect(terminal.paletteColor(index: 231) != nil)
            #expect(terminal.paletteColor(index: 255) != nil)
            #expect(terminal.paletteColor(index: 256) == nil)
            #expect(terminal.paletteColor(index: 16) != terminal.paletteColor(index: 231))
            #expect(terminal.paletteColor(index: 232) != terminal.paletteColor(index: 255))
            #expect(terminal.paletteColor(index: 16) == (appearance == .dark
                ? terminal.backgroundColor : terminal.foregroundColor))
            #expect(terminal.paletteColor(index: 231) == (appearance == .dark
                ? terminal.foregroundColor : terminal.backgroundColor))

            let originalCubeColor = terminal.paletteColor(index: 21)
            let tinted = Theme.colors(for: appearance, primaryTint: .red)
            terminal.installPalette(colors: Theme.terminalColors(tinted.ansi))
            #expect(terminal.paletteColor(index: 21) != originalCubeColor)

            let originalGray = terminal.paletteColor(index: 232)
            let tintedBackground = Theme.colors(for: appearance, secondaryTint: .orange,
                                                backgroundIntensity: 1, tintsBackground: true)
            terminal.backgroundColor = Theme.terminalColors([tintedBackground.background])[0]
            #expect(terminal.paletteColor(index: 232) != originalGray)
        }
    }

    private final class PaletteDelegate: TerminalDelegate {
        func send(source: Terminal, data: ArraySlice<UInt8>) {}
    }

    @Test func tintsChangeDerivedANSIAndBackground() {
        let defaultColors = Theme.colors(for: .dark, tintsBackground: true)
        let alternate = Theme.colors(for: .dark, primaryTint: .purple, secondaryTint: .orange,
                                     tintsBackground: true)
        #expect(defaultColors.background != alternate.background)
        #expect(defaultColors.ansi[4] != alternate.ansi[4])
        #expect(Theme.colors(for: .light).background != defaultColors.background)
        let stored = Theme.hex(.init(.sRGB, red: 0.2, green: 0.4, blue: 0.6, opacity: 1))
        #expect(stored == "336699")
        #expect(Theme.hex(Theme.color(hex: stored, default: .black)) == stored)
    }

    @Test func defaultTintSwatchesUseTheVibrantPalette() {
        #expect(Theme.tintOptions.map { Theme.hex($0) } == [
            "FF6B5B", "F5B82E", "34C759", "18B7A0", "3478F6", "AF52DE"
        ])
        #expect(Theme.hex(Theme.defaultPrimaryTint) == "3478F6")
    }

    @Test func extremeTintsStillProduceReadableChromaticColors() {
        for appearance in [Appearance.light, .dark] {
            for (primary, secondary) in [(SwiftUI.Color.black, SwiftUI.Color.white),
                                         (.white, .black), (.red, .green)] {
                let colors = Theme.colors(for: appearance, primaryTint: primary, secondaryTint: secondary)
                for index in [1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14] {
                    #expect(Theme.contrast(colors.ansi[index], against: colors.background) >= 4.5,
                            "\(appearance) ANSI \(index)")
                }
            }
        }
    }

    @Test func tintSaturationPreservesHueAndChangesPalette() {
        let vivid = Theme.saturated(.red, by: 1).usingColorSpace(.deviceRGB)
        let muted = Theme.saturated(.red, by: 0.5).usingColorSpace(.deviceRGB)
        let neutral = Theme.saturated(.red, by: 0).usingColorSpace(.deviceRGB)
        #expect((vivid?.saturationComponent ?? 0) > (muted?.saturationComponent ?? 0))
        #expect((muted?.saturationComponent ?? 0) > (neutral?.saturationComponent ?? 0))
        #expect(abs((muted?.hueComponent ?? 0) - (vivid?.hueComponent ?? 0)) < 0.01)

        let vividPalette = Theme.colors(for: .dark, primaryTint: .red, secondaryTint: .blue)
        let mutedPalette = Theme.colors(for: .dark, primaryTint: .red, secondaryTint: .blue,
                                        primarySaturation: 0)
        #expect(vividPalette.ansi[4] != mutedPalette.ansi[4])
        #expect(vividPalette.background == mutedPalette.background)
        for index in [1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14] {
            #expect(Theme.contrast(mutedPalette.ansi[index], against: mutedPalette.background) >= 4.5)
        }
    }

    @Test func backgroundIntensityChangesSurfaceWithoutLosingContrast() {
        for appearance in [Appearance.light, .dark] {
            let neutral = Theme.colors(for: appearance, backgroundIntensity: 0, tintsBackground: true)
            let tinted = Theme.colors(for: appearance, backgroundIntensity: 1, tintsBackground: true)
            #expect(neutral.background != tinted.background)
            #expect(Theme.contrast(tinted.foreground, against: tinted.background) >= 4.5)
            for index in [1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14] {
                #expect(Theme.contrast(tinted.ansi[index], against: tinted.background) >= 4.5)
            }
        }

        let bright = Theme.colors(for: .dark, secondaryTint: .white, backgroundIntensity: 1,
                                  tintsBackground: true)
        #expect(Theme.contrast(bright.foreground, against: bright.background) >= 4.5)
        for index in [1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14] {
            #expect(Theme.contrast(bright.ansi[index], against: bright.background) >= 4.5)
        }
    }

    @Test func strongerTintsRemainVisibleAndReadableAtMaximumIntensity() throws {
        func colorDistance(_ first: NSColor, _ second: NSColor) throws -> CGFloat {
            let a = try #require(first.usingColorSpace(.deviceRGB))
            let b = try #require(second.usingColorSpace(.deviceRGB))
            return sqrt(pow(a.redComponent - b.redComponent, 2)
                        + pow(a.greenComponent - b.greenComponent, 2)
                        + pow(a.blueComponent - b.blueComponent, 2))
        }

        for appearance in [Appearance.light, .dark] {
            let base = appearance == .dark ? NSColor.black : .white
            let vibrant = Theme.colors(for: appearance, primaryTint: .purple, secondaryTint: .orange,
                                       primarySaturation: 1, backgroundIntensity: 1, tintsBackground: true)
            let neutralForeground = Theme.colors(for: appearance, primaryTint: .purple, secondaryTint: .orange,
                                                 primarySaturation: 0, backgroundIntensity: 1,
                                                 tintsBackground: true)
            let defaultIntensity = Theme.colors(for: appearance, secondaryTint: .orange,
                                                backgroundIntensity: Theme.defaultBackgroundIntensity,
                                                tintsBackground: true)

            #expect(vibrant.ansi[4] != neutralForeground.ansi[4])
            #expect(try colorDistance(vibrant.background, base) > colorDistance(defaultIntensity.background, base))
            #expect(Theme.contrast(vibrant.foreground, against: vibrant.background) >= 4.5)
            for index in [1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14] {
                #expect(Theme.contrast(vibrant.ansi[index], against: vibrant.background) >= 4.5)
            }
        }
    }

    @Test func systemBackgroundIsDefaultAndTintSettingsRemainAvailable() throws {
        for (appearance, name) in [(Appearance.light, NSAppearance.Name.aqua),
                                   (.dark, .darkAqua)] {
            let system = Theme.colors(for: appearance)
            let systemAppearance = try #require(NSAppearance(named: name))
            var expected = NSColor.windowBackgroundColor
            systemAppearance.performAsCurrentDrawingAppearance {
                expected = NSColor.windowBackgroundColor.usingColorSpace(.deviceRGB) ?? .windowBackgroundColor
            }
            #expect(Theme.hex(Color(nsColor: system.background)) == Theme.hex(Color(nsColor: expected)))

            let otherTint = Theme.colors(for: appearance, secondaryTint: .orange, backgroundIntensity: 1)
            #expect(system.background == otherTint.background)
            #expect(system.ansi == otherTint.ansi)

            let tinted = Theme.colors(for: appearance, secondaryTint: .orange,
                                      backgroundIntensity: 1, tintsBackground: true)
            #expect(tinted.background != system.background)
            #expect(Theme.contrast(system.foreground, against: system.background) >= 4.5)
            for index in [1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14] {
                #expect(Theme.contrast(system.ansi[index], against: system.background) >= 4.5)
            }
        }
    }

    @Test func foregroundTintShiftsANSIColorsWithoutBackgroundTint() {
        let original = Theme.colors(for: .dark, primaryTint: .blue, secondaryTint: .teal)
        let changedPrimary = Theme.colors(for: .dark, primaryTint: .pink, secondaryTint: .teal)
        let changedSecondary = Theme.colors(for: .dark, primaryTint: .blue, secondaryTint: .orange)
        for index in [1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14] {
            #expect(original.ansi[index] != changedPrimary.ansi[index])
            #expect(original.ansi[index] == changedSecondary.ansi[index])
        }
    }

    @Test func titleAndSubtitleChoicesUseFocusedPaneInformation() {
        let directory = "/Users/link/My Projects"
        #expect(TitleLabelContent.terminalTitle.text(title: "vim", directory: directory) == "vim")
        #expect(TitleLabelContent.folderName.text(title: "vim", directory: directory) == "My Projects")
        #expect(TitleLabelContent.fullPath.text(title: "vim", directory: directory) == directory)
        #expect(TitleLabelContent.processName.text(title: "shell", directory: directory, processName: "vim") == "vim")
        #expect(TitleLabelContent.processName.text(title: "shell", directory: directory) == "shell")
        #expect(TitleLabelContent.appName.text(title: "vim", directory: directory) == TitleLabelContent.applicationName)
        #expect(TitleLabelContent.custom.text(title: "vim", directory: directory, customText: "My terminal") == "My terminal")
        #expect(TitleLabelContent.custom.text(title: "vim", directory: directory) == nil)
        #expect(TitleLabelContent.none.text(title: "vim", directory: directory) == nil)
    }

    @Test func processNameFollowsFocusedPane() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        store.setProcessName("zsh", for: first)
        store.split(over: first, edge: .trailing)
        let second = try #require(store.focusedPaneID)
        #expect(store.processName == nil)
        store.setProcessName("vim", for: second)
        #expect(store.processName == "vim")
        store.focus(first)
        #expect(store.processName == "zsh")
    }

    @Test func focusMovesToNearestPaneInRequestedDirection() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        store.split(over: first, edge: .trailing)
        let second = try #require(store.focusedPaneID)
        store.split(over: second, edge: .bottom)
        let third = try #require(store.focusedPaneID)

        store.focus(first)
        #expect(store.adjacentPane(in: .leading) == nil)
        #expect(store.adjacentPane(in: .trailing) == second)
        #expect(store.adjacentPane(in: .top) == second)

        store.focus(second)
        #expect(store.adjacentPane(in: .bottom) == third)
        store.toggleMaximizedPane(second)
        #expect(store.focusAdjacentPane(in: .bottom) == third)
        #expect(store.focusedPaneID == third)
        #expect(store.maximizedPaneID == nil)
    }

    @Test func terminalTypesMatchChildEnvironment() {
        for type in TerminalType.allCases {
            let options = TerminalOptions(termName: type.rawValue)
            let environment = type.processEnvironment
            #expect(environment.contains("TERM=\(options.termName)"))
        }
        #expect(TerminalBell.visual.swiftTermStyle == .visual)
    }

    @Test func defaultWindowSizeFollowsColumnsAndRows() {
        let settings = TerminalSettings()
        let previousColumns = settings.defaultCols
        let previousRows = settings.defaultRows
        defer {
            settings.defaultCols = previousColumns
            settings.defaultRows = previousRows
        }

        settings.defaultCols = 80
        settings.defaultRows = 24
        let original = settings.defaultWindowSize
        settings.defaultCols = 120
        settings.defaultRows = 48
        let larger = settings.defaultWindowSize
        #expect(larger.width > original.width)
        #expect(larger.height > original.height)
    }

    @Test func currentDirectoryFollowsFocusedPane() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        #expect(store.currentDirectory == FileManager.default.homeDirectoryForCurrentUser.path)

        store.setCurrentDirectory("file://localhost/Users/link/My%20Projects", for: first)
        #expect(store.currentDirectory == "/Users/link/My Projects")

        store.split(over: first, edge: .trailing)
        let second = try #require(store.focusedPaneID)
        store.setCurrentDirectory("file://localhost/tmp", for: second)
        #expect(store.currentDirectory == "/tmp")

        store.focus(first)
        #expect(store.currentDirectory == "/Users/link/My Projects")
        store.setCurrentDirectory(nil, for: first)
        store.refreshCurrentDirectoryFromProcess("/tmp", for: first)
        #expect(store.currentDirectory == "/Users/link/My Projects")
    }

    @Test func localShellDirectoryUpdatesWithoutEscapeSequence() throws {
        let store = WorkspaceStore()
        let paneID = try #require(store.focusedPaneID)
        store.refreshCurrentDirectoryFromProcess("/tmp", for: paneID)
        #expect(store.currentDirectory == "/tmp")
        #expect(LocalTerminalNSView.processCurrentDirectory(for: getpid()) == FileManager.default.currentDirectoryPath)
    }

    @Test func sshStatusBelongsToItsPane() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        store.split(over: first, edge: .trailing)
        let second = try #require(store.focusedPaneID)

        store.setSSHSession(true, for: first)
        #expect(store.panes[first]?.isSSHSession == true)
        #expect(store.panes[second]?.isSSHSession == false)

        store.setSSHSession(false, for: first)
        #expect(store.panes[first]?.isSSHSession == false)
    }

    @Test func expandingPanePreservesSplitLayout() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        store.split(over: first, edge: .trailing)
        let second = try #require(store.focusedPaneID)
        store.setRatio(for: store.root.id, ratio: 0.35)
        let layout = store.root

        store.toggleMaximizedPane(first)
        #expect(store.maximizedPaneID == first)
        #expect(store.focusedPaneID == first)
        #expect(store.root == layout)

        store.toggleMaximizedPane(first)
        #expect(store.maximizedPaneID == nil)
        #expect(store.root == layout)
        #expect(store.panes[second] != nil)
    }

    @Test func splittingOrClosingAnExpandedPaneRestoresLayout() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        store.split(over: first, edge: .trailing)
        let second = try #require(store.focusedPaneID)

        store.toggleMaximizedPane(first)
        store.split(over: first, edge: .bottom)
        #expect(store.maximizedPaneID == nil)
        #expect(store.root.leafCount == 3)

        store.toggleMaximizedPane(second)
        store.close(paneID: second)
        #expect(store.maximizedPaneID == nil)
        #expect(store.root.leafCount == 2)
    }

    @Test func closingRunningPaneRequiresConfirmation() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        store.split(over: first, edge: .trailing)
        let second = try #require(store.focusedPaneID)

        store.requestClose(paneID: second, askBeforeClosing: true, hasRunningCommand: true)

        #expect(store.panePendingClose == second)
        #expect(store.panes[second] != nil)
        #expect(store.root.leafCount == 2)
    }

    @Test func completedPaneClosesWithoutConfirmation() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        store.split(over: first, edge: .bottom)
        let second = try #require(store.focusedPaneID)
        store.markCompleted(paneID: second)

        store.requestClose(paneID: second, askBeforeClosing: true, hasRunningCommand: true)

        #expect(store.panePendingClose == nil)
        #expect(store.panes[second] == nil)
        #expect(store.root.leafIDs == [first])
        #expect(store.focusedPaneID == first)
    }

    @Test func idleShellPaneClosesWithoutConfirmation() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        store.split(over: first, edge: .trailing)
        let second = try #require(store.focusedPaneID)

        store.requestClose(paneID: second, askBeforeClosing: true, hasRunningCommand: false)

        #expect(store.panePendingClose == nil)
        #expect(store.root.leafIDs == [first])
    }

    @Test func windowOnlyWarnsForActiveCommands() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        store.split(over: first, edge: .trailing)
        let second = try #require(store.focusedPaneID)

        #expect(!store.hasRunningProcess { _ in false })
        #expect(store.hasRunningProcess { $0 == second })
    }

    @Test func processCheckDistinguishesAnIdleProcessFromOneWithChildren() throws {
        let child = Process()
        child.executableURL = URL(fileURLWithPath: "/bin/sleep")
        child.arguments = ["30"]
        try child.run()
        defer {
            if child.isRunning { child.terminate() }
            child.waitUntilExit()
        }

        #expect(!LocalTerminalNSView.hasRunningCommand(shellPID: child.processIdentifier,
                                                       shellExecutable: "/bin/sleep"))
        let executable = try #require(Bundle.main.executableURL)
        #expect(LocalTerminalNSView.hasRunningCommand(shellPID: getpid(),
                                                      shellExecutable: executable.path))
    }

    @Test func dropZonesSelectEdgesAndCenter() {
        let bounds = CGRect(x: 0, y: 0, width: 100, height: 100)
        #expect(PaneDropTargetView.edge(at: CGPoint(x: 10, y: 50), in: bounds) == .leading)
        #expect(PaneDropTargetView.edge(at: CGPoint(x: 90, y: 50), in: bounds) == .trailing)
        #expect(PaneDropTargetView.edge(at: CGPoint(x: 50, y: 10), in: bounds) == .top)
        #expect(PaneDropTargetView.edge(at: CGPoint(x: 50, y: 90), in: bounds) == .bottom)
        #expect(PaneDropTargetView.edge(at: CGPoint(x: 50, y: 50), in: bounds) == .center)
        #expect(PaneDropTargetView.edge(at: CGPoint(x: 110, y: 50), in: bounds) == nil)
    }

    @Test func draggingBetweenPanesReordersWithoutLosingSessions() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        store.split(over: first, edge: .trailing)
        let second = try #require(store.focusedPaneID)

        store.handleDrop(draggedID: second, onto: first, edge: .leading)

        #expect(store.root.leafIDs == [second, first])
        #expect(store.panes.keys.contains(second))
        #expect(store.focusedPaneID == second)
    }

    @Test func draggingBetweenWindowsTransfersPane() throws {
        let source = WorkspaceStore()
        let destination = WorkspaceStore()
        let draggedID = try #require(source.focusedPaneID)
        let targetID = try #require(destination.focusedPaneID)
        WorkspaceRegistry.shared.register(source)
        WorkspaceRegistry.shared.register(destination)
        defer {
            WorkspaceRegistry.shared.unregister(windowID: source.windowID)
            WorkspaceRegistry.shared.unregister(windowID: destination.windowID)
        }

        WorkspaceRegistry.shared.movePane(paneID: draggedID, from: source.windowID,
                                          to: destination, targetID: targetID, edge: .bottom)

        #expect(source.panes[draggedID] == nil)
        #expect(destination.root.leafIDs == [targetID, draggedID])
        #expect(destination.focusedPaneID == draggedID)
        #expect(WorkspaceRegistry.shared.containsPane(draggedID))
    }

    @Test func workspaceTabsSelectReorderAndRemoveWorkspaces() throws {
        let tabs = WorkspaceTabs()
        let first = try #require(tabs.activeWorkspace)
        defer {
            for workspace in tabs.workspaces {
                WorkspaceRegistry.shared.unregister(windowID: workspace.windowID)
            }
        }

        let second = tabs.addWorkspace()
        let third = tabs.addWorkspace()
        tabs.selectWorkspace(first.windowID)
        tabs.moveWorkspace(third.windowID, before: first.windowID)

        #expect(tabs.workspaces.map(\.windowID) == [third.windowID, first.windowID, second.windowID])
        #expect(tabs.activeWorkspaceID == first.windowID)

        tabs.selectNextWorkspace()
        #expect(tabs.activeWorkspaceID == second.windowID)
        tabs.selectPreviousWorkspace()
        #expect(tabs.activeWorkspaceID == first.windowID)
        tabs.selectWorkspace(at: 2)
        #expect(tabs.activeWorkspaceID == second.windowID)
        tabs.selectWorkspace(at: 9)
        #expect(tabs.activeWorkspaceID == second.windowID)

        let removed = try #require(tabs.removeWorkspace(first.windowID))
        #expect(removed === first)
        #expect(tabs.activeWorkspaceID == second.windowID)
        #expect(tabs.workspaces.map(\.windowID) == [third.windowID, second.windowID])

        #expect(tabs.removeWorkspace(third.windowID) != nil)
        #expect(tabs.workspaces.count == 1)
        #expect(tabs.removeWorkspace(second.windowID) == nil)
    }

    @Test func invalidSplitDoesNotCreateAnOrphanPane() {
        let store = WorkspaceStore()
        store.split(over: UUID(), edge: .trailing)

        #expect(store.panes.count == 1)
        #expect(store.root.leafCount == 1)
    }

    @Test func splitInheritsCurrentDirectory() throws {
        let store = WorkspaceStore()
        let first = try #require(store.focusedPaneID)
        store.setCurrentDirectory("file://localhost/tmp", for: first)
        store.split(over: first, edge: .trailing)
        let second = try #require(store.focusedPaneID)
        #expect(store.panes[second]?.currentDirectory == "/tmp")
        #expect(store.currentDirectory == "/tmp")
    }

    @Test func newTabInheritsCurrentDirectory() throws {
        let tabs = WorkspaceTabs()
        let firstWorkspace = try #require(tabs.activeWorkspace)
        let firstPane = try #require(firstWorkspace.focusedPaneID)
        defer {
            for workspace in tabs.workspaces {
                WorkspaceRegistry.shared.unregister(windowID: workspace.windowID)
            }
        }
        firstWorkspace.setCurrentDirectory("file://localhost/tmp", for: firstPane)
        let secondWorkspace = tabs.addWorkspace()
        #expect(secondWorkspace.currentDirectory == "/tmp")
    }

    @Test func shellIntegrationEnvironmentAddsTerminalProgram() {
        let base = TerminalType.xterm256color.processEnvironment
        let env = ShellIntegration.environment(base: base, enableShellIntegration: true)
        #expect(env.contains("TERM_PROGRAM=Terminal"))
        #expect(env.contains("TERMINAL_SHELL_INTEGRATION=1"))
        #expect(env.contains("COLORTERM=truecolor"))
        #expect(env.contains(where: { $0.hasPrefix("TERM=") }))

        let disabled = ShellIntegration.environment(base: base, enableShellIntegration: false)
        #expect(!disabled.contains("TERMINAL_SHELL_INTEGRATION=1"))
        #expect(disabled.contains("TERM_PROGRAM=Terminal"))
    }

    @Test func shellIntegrationDoesNotOverrideExistingEnv() {
        let base = ["TERM=xterm-256color", "TERM_PROGRAM=Custom", "COLORTERM=truecolor"]
        let env = ShellIntegration.environment(base: base, enableShellIntegration: true)
        #expect(env.contains("TERM_PROGRAM=Custom"))
        #expect(!env.contains("TERM_PROGRAM=Terminal"))
        #expect(env.filter { $0.hasPrefix("TERM_PROGRAM=") }.count == 1)
    }

    @Test func shellIntegrationScriptsContainOscSequences() {
        #expect(ShellIntegration.zshScript.contains("133;A"))
        #expect(ShellIntegration.zshScript.contains("133;D"))
        #expect(ShellIntegration.bashScript.contains("133;C"))
        #expect(ShellIntegration.zshScript.contains("file://"))
    }
}
