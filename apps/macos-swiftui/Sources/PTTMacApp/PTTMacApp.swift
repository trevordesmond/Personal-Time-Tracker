import AppKit
import PTTCore
import SwiftUI

@main
public struct PersonalTimeTrackerMacApp: App {
    @State private var viewModel: AppViewModel

    public init() {
        let envVault = ProcessInfo.processInfo.environment["PTT_VAULT_DIR"]
        let vaultURL = envVault.map { URL(fileURLWithPath: $0) } ?? PTTContainer.defaultMacOSVaultURL()
        let container = try! PTTContainer(vaultURL: vaultURL)
        _viewModel = State(initialValue: AppViewModel(container: container))
    }

    public var body: some Scene {
        WindowGroup("Personal Time Tracker", id: "desktop-workspace") {
            DesktopWorkspaceView(vm: viewModel)
        }
        .commands {
            CommandMenu("Quick Capture") {
                Button("Switch to Overview") { viewModel.selectedSection = .overview }
                    .keyboardShortcut("1", modifiers: [.command])
                Button("Switch to Time & Categories") { viewModel.selectedSection = .timeLedger }
                    .keyboardShortcut("2", modifiers: [.command])
                Button("Switch to Goals & Cycles") { viewModel.selectedSection = .goals }
                    .keyboardShortcut("3", modifiers: [.command])
                Button("Switch to Challenges & Feedback") { viewModel.selectedSection = .challengesAndFeedback }
                    .keyboardShortcut("4", modifiers: [.command])
                Button("Switch to Reviews & Export") { viewModel.selectedSection = .reviewsAndExport }
                    .keyboardShortcut("5", modifiers: [.command])
                Button("Import Goals from File...") {
                    viewModel.selectedSection = .goals
                    GoalImportSheet.presentFilePickerAndStage(into: viewModel)
                }
                .keyboardShortcut("i", modifiers: [.command, .shift])
                Button("Preview Curated Export...") {
                    viewModel.selectedSection = .reviewsAndExport
                    viewModel.openSideBySideExportPreview()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
            }
        }

        MenuBarExtra {
            MenuBarQuickCaptureView(vm: viewModel)
        } label: {
            Label(viewModel.menuBarTitleText, systemImage: viewModel.menuBarSystemImage)
        }
        .menuBarExtraStyle(.window)
    }
}
