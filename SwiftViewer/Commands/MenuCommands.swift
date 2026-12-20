//
//  MenuCommands.swift
//  SwiftViewer
//
//  Created by Claude on 2025/08/22.
//

import SwiftUI

// MARK: - Menu Commands

/// The app's menu bar.
///
/// The app has one viewer window and one `ContentViewModel`, created by the composition
/// root, so the commands receive it directly instead of looking it up through focused
/// values: the menus work whichever view (or window) has focus.
///
/// Mutually exclusive options are menu toggles bound to one selection (see
/// `MenuSelection`), which gives native checkmarks and, unlike `Picker` options,
/// documented support for a keyboard shortcut on each item.
struct MenuCommands: Commands {
    let viewModel: ContentViewModel

    var body: some Commands {
        // MARK: - File Menu
        CommandGroup(replacing: .newItem) {
            Button("Open Folder...") {
                viewModel.requestOpenFolder()
            }
            .keyboardShortcut("o", modifiers: .command)

            Divider()
        }

        // MARK: - View Menu
        CommandGroup(after: .toolbar) {
            Button("Toggle Fullscreen") {
                viewModel.toggleFullScreen()
            }
            .keyboardShortcut("f", modifiers: .command)

            Divider()

            Toggle("Repeat Slideshow", isOn: repeatBinding)
                .keyboardShortcut("r", modifiers: .command)

            Divider()

            Menu("Display Mode") {
                option(DisplayMode.fit.displayName, .fit, in: displayModeBinding)
                    .keyboardShortcut("1", modifiers: .command)
                option(DisplayMode.fill.displayName, .fill, in: displayModeBinding)
                    .keyboardShortcut("2", modifiers: .command)
            }

            Divider()
        }

        // MARK: - Window Menu
        CommandGroup(after: .windowArrangement) {
            Section("Position") {
                option(WindowPosition.alwaysOnTop.displayName, .alwaysOnTop, in: windowPositionBinding)
                    .keyboardShortcut("t", modifiers: [.command, .control])
                option(WindowPosition.alwaysOnBottom.displayName, .alwaysOnBottom, in: windowPositionBinding)
                    .keyboardShortcut("b", modifiers: [.command, .control])
                option("Normal Position", .normal, in: windowPositionBinding)
            }
        }

        // MARK: - Sort Menu
        CommandMenu("Sort") {
            Section("By Name") {
                sortOption("Name (A-Z)", .name(ascending: true), key: "1")
                sortOption("Name (Z-A)", .name(ascending: false), key: "1", shift: true)
            }

            Divider()

            Section("By Date") {
                sortOption("Date (Oldest First)", .date(ascending: true), key: "2")
                sortOption("Date (Newest First)", .date(ascending: false), key: "2", shift: true)
            }

            Divider()

            Section("By Size") {
                sortOption("Size (Smallest First)", .size(ascending: true), key: "3")
                sortOption("Size (Largest First)", .size(ascending: false), key: "3", shift: true)
            }

            Divider()

            sortOption("Random", .random, key: "r")
        }
    }
}

// MARK: - Bindings

private extension MenuCommands {
    var repeatBinding: Binding<Bool> {
        Binding(
            get: { viewModel.isRepeatEnabled },
            set: { viewModel.isRepeatEnabled = $0 }
        )
    }

    var displayModeBinding: Binding<DisplayMode> {
        Binding(
            get: { viewModel.currentDisplayMode },
            set: { mode in
                withAnimation(.fromSettings(.transition)) {
                    viewModel.updateDisplayMode(mode)
                }
            }
        )
    }

    var windowPositionBinding: Binding<WindowPosition> {
        Binding(
            get: { viewModel.currentWindowPosition },
            set: { viewModel.updateWindowPosition($0) }
        )
    }

    var sortBinding: Binding<SortType> {
        Binding(
            get: { viewModel.currentSortType },
            set: { viewModel.updateSortType($0) }
        )
    }

    func option<Value: Equatable>(_ title: String, _ value: Value, in selection: Binding<Value>) -> some View {
        Toggle(title, isOn: MenuSelection.isSelected(value, in: selection))
    }

    func sortOption(_ title: String, _ sortType: SortType, key: KeyEquivalent, shift: Bool = false) -> some View {
        let modifiers: EventModifiers = shift ? [.command, .option, .shift] : [.command, .option]
        return option(title, sortType, in: sortBinding)
            .keyboardShortcut(key, modifiers: modifiers)
    }
}

// MARK: - Selection

/// Turns one option of a single-choice selection into a checkmark toggle.
enum MenuSelection {
    /// On while `value` is selected. Choosing the item selects `value`; choosing it
    /// again keeps it selected, as a radio-style menu does.
    @MainActor
    static func isSelected<Value: Equatable>(_ value: Value, in selection: Binding<Value>) -> Binding<Bool> {
        Binding(
            get: { selection.wrappedValue == value },
            set: { _ in selection.wrappedValue = value }
        )
    }
}
