import PTTCore
import SwiftUI

public struct MenuBarQuickCaptureView: View {
    @Bindable var vm: AppViewModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isSummaryFocused: Bool
    @State private var showOptionalGoalPicker: Bool = false

    public init(vm: AppViewModel) {
        self.vm = vm
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerBar

            if vm.timerState.state == "SLEEP_IDLE_RECOVERY_PENDING" {
                idleRecoveryBanner
            } else if vm.timerState.state == "RUNNING" {
                runningTimerBanner
            }

            Picker("Capture Mode", selection: $vm.quickCaptureTab) {
                ForEach(QuickCaptureTab.allCases) { tab in
                    Text(tab.label).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Quick capture mode")

            switch vm.quickCaptureTab {
            case .quickLog:
                quickLogForm
            case .liveTimer:
                liveTimerForm
            case .fastChallenge:
                fastChallengeForm
            }

            if let err = vm.lastErrorMessage {
                Label(err, systemImage: "xmark.octagon.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .accessibilityLabel("Validation error: \(err)")
            } else if let msg = vm.lastBannerMessage {
                Label(msg, systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Status: \(msg)")
            }

            Divider()

            HStack {
                Button {
                    openWindow(id: "desktop-workspace")
                    NSApp.activate(ignoringOtherApps: true)
                } label: {
                    Label("Open Workspace", systemImage: "macwindow")
                }
                .accessibilityLabel("Open full Personal Time Tracker desktop workspace")

                Spacer()

                Button("Close") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Close quick capture popover")
            }
        }
        .padding(14)
        .frame(width: 390)
        .onAppear {
            isSummaryFocused = true
        }
    }

    private var headerBar: some View {
        HStack {
            Label("Personal Time Tracker", systemImage: vm.menuBarSystemImage)
                .font(.headline)
            Spacer()
            Text(vm.menuBarBadgeToken)
                .font(.caption2.monospaced().weight(.semibold))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.quaternary, in: Capsule())
                .accessibilityLabel("Timer status badge \(vm.menuBarBadgeToken)")
        }
    }

    private var idleRecoveryBanner: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(
                "Idle / Sleep Detected (\(vm.timerState.detected_idle_seconds / 60)m idle) on '\(vm.timerState.title ?? "Timer")'",
                systemImage: "exclamationmark.triangle.fill"
            )
            .font(.caption.weight(.semibold))

            HStack(spacing: 8) {
                Button("Trim Idle") {
                    try? vm.resolveTimerIdle(action: "TRIM_IDLE")
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("Trim idle time and save active minutes")

                Button("Keep All") {
                    try? vm.resolveTimerIdle(action: "KEEP_ALL")
                }
                .accessibilityLabel("Keep all elapsed time including idle period")

                Button("Discard", role: .destructive) {
                    try? vm.resolveTimerIdle(action: "DISCARD")
                }
                .accessibilityLabel("Discard timer session without saving")
            }
            .controlSize(.small)
        }
        .padding(8)
        .background(.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
    }

    private var runningTimerBanner: some View {
        HStack {
            Label("Running: \(vm.timerState.title ?? "Session")", systemImage: "record.circle")
                .font(.caption.weight(.semibold))
            Spacer()
            Button("Stop & Save") {
                try? vm.stopLiveTimer()
            }
            .controlSize(.small)
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("Stop running timer and save work entry")
        }
        .padding(8)
        .background(.green.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
    }

    // Constrained to <= 3 mandatory fields and <= 4 tab stops (NFR-PTT-CORE-USE-001-AC01)
    private var quickLogForm: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("What did you work on or accomplish?", text: $vm.quickTitle)
                .textFieldStyle(.roundedBorder)
                .focused($isSummaryFocused)
                .accessibilityLabel("Work summary title")

            HStack(spacing: 10) {
                Picker("Category", selection: $vm.quickCategoryID) {
                    ForEach(vm.activeCategories) { cat in
                        Text(cat.name).tag(cat.id)
                    }
                }
                .accessibilityLabel("Primary time category")

                Picker("Effort", selection: $vm.quickDurationMinutes) {
                    Text("15m").tag(15)
                    Text("30m").tag(30)
                    Text("45m").tag(45)
                    Text("1h").tag(60)
                    Text("1.5h").tag(90)
                    Text("2h").tag(120)
                    Text("3h").tag(180)
                    Text("4h").tag(240)
                }
                .frame(width: 110)
                .accessibilityLabel("Effort duration")
            }

            HStack {
                Button {
                    do {
                        try vm.submitQuickLog()
                    } catch {
                        vm.lastErrorMessage = error.localizedDescription
                    }
                } label: {
                    Label("Save Quick Log (⌘↩)", systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return, modifiers: [.command])
                .accessibilityLabel("Save quick log entry")
            }

            DisclosureGroup("Optional: Link to Goals (\(vm.quickSelectedGoalIDs.count) selected)", isExpanded: $showOptionalGoalPicker) {
                optionalGoalChecklist
            }
            .font(.caption)
        }
    }

    private var liveTimerForm: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Focus session topic...", text: $vm.quickTitle)
                .textFieldStyle(.roundedBorder)
                .focused($isSummaryFocused)
                .accessibilityLabel("Live focus timer title")

            Picker("Primary Category", selection: $vm.quickCategoryID) {
                ForEach(vm.activeCategories) { cat in
                    Text(cat.name).tag(cat.id)
                }
            }
            .accessibilityLabel("Timer primary category")

            Button {
                do {
                    try vm.startLiveTimerFromQuickCapture()
                } catch {
                    vm.lastErrorMessage = error.localizedDescription
                }
            } label: {
                Label(
                    vm.timerState.state == "RUNNING" ? "Switch Timer (Auto-Saves Current)" : "Start Live Focus Timer",
                    systemImage: "play.fill"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.return, modifiers: [.command])
            .accessibilityLabel("Start or switch live focus timer")
        }
    }

    private var fastChallengeForm: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("What blocker, outage, or knowledge gap hit?", text: $vm.quickTitle)
                .textFieldStyle(.roundedBorder)
                .focused($isSummaryFocused)
                .accessibilityLabel("Challenge or knowledge gap summary")

            HStack(spacing: 10) {
                Picker("Dimension", selection: $vm.quickChallengeDimension) {
                    Text("Technical").tag("technical")
                    Text("Educational / Gap").tag("educational")
                    Text("Communication").tag("communication")
                    Text("Custom").tag("custom")
                }
                .accessibilityLabel("Challenge dimension")

                TextField("Blocked mins (opt)", text: $vm.quickChallengeBlockedMinutes)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 130)
                    .accessibilityLabel("Optional blocked minutes")
            }

            Button {
                do {
                    try vm.submitFastChallenge()
                } catch {
                    vm.lastErrorMessage = error.localizedDescription
                }
            } label: {
                Label("Log Challenge (⌘↩)", systemImage: "flag.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.return, modifiers: [.command])
            .accessibilityLabel("Save fast challenge")
        }
    }

    private var optionalGoalChecklist: some View {
        VStack(alignment: .leading, spacing: 4) {
            if vm.goals.isEmpty {
                Text("No active goals in current cycle yet.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(vm.goals.filter { $0.health_status != "retired" }) { goal in
                    Toggle(
                        isOn: Binding(
                            get: { vm.quickSelectedGoalIDs.contains(goal.id) },
                            set: { checked in
                                if checked {
                                    vm.quickSelectedGoalIDs.insert(goal.id)
                                } else {
                                    vm.quickSelectedGoalIDs.remove(goal.id)
                                }
                            }
                        )
                    ) {
                        Text("\(goal.title) [\(goal.goal_kind == "assigned" ? "Assigned" : "Growth")]")
                            .lineLimit(1)
                    }
                    .toggleStyle(.checkbox)
                }
            }
        }
        .padding(.top, 4)
    }
}
