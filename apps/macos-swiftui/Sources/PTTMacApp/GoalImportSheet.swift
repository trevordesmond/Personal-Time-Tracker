import AppKit
import PTTCore
import SwiftUI
import UniformTypeIdentifiers

public struct GoalImportSheet: View {
    @Bindable var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var newMilestoneTitle: String = ""
    @State private var newMilestoneQuarter: Int = 1

    public init(vm: AppViewModel) {
        self.vm = vm
    }

    @MainActor
    public static func presentFilePickerAndStage(into vm: AppViewModel) {
        let panel = NSOpenPanel()
        panel.title = "Select Team Spreadsheet (.xlsx/.csv) or Personal SMART Goals (.md/.json)"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false

        var allowed: [UTType] = [.commaSeparatedText, .json, .plainText]
        if let xlsxType = UTType(filenameExtension: "xlsx") {
            allowed.insert(xlsxType, at: 0)
        }
        if let mdType = UTType(filenameExtension: "md") {
            allowed.insert(mdType, at: 1)
        }
        panel.allowedContentTypes = allowed

        if panel.runModal() == .OK, let url = panel.url {
            do {
                try vm.stageGoalImport(from: url)
            } catch {
                vm.lastErrorMessage = error.localizedDescription
            }
        }
    }

    private var selectedCount: Int {
        vm.importCandidates.filter(\.selected).count
    }

    private var selectedCandidateIndex: Int? {
        guard let selID = vm.selectedImportCandidateID else {
            return vm.importCandidates.indices.first
        }
        return vm.importCandidates.firstIndex(where: { $0.candidate_id == selID })
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection

            cycleSelectionBanner

            Divider()

            if vm.importCandidates.isEmpty {
                ContentUnavailableView(
                    "No Goal Candidates Staged",
                    systemImage: "doc.badge.plus",
                    description: Text("Choose an .xlsx spreadsheet, SMART .md document, .csv, or .json file to preview and customize candidate goals before importing.")
                )
                .frame(maxWidth: .infinity, minHeight: 380)
            } else {
                // Two-Pane Staging & Customization View: CANDIDATE_SELECTION_LIST & CANDIDATE_CUSTOMIZATION_EDITOR
                HSplitView {
                    candidateSelectionListPane
                        .frame(minWidth: 310, idealWidth: 340, maxWidth: 420)

                    candidateCustomizationEditorPane
                        .frame(minWidth: 500, maxWidth: .infinity)
                }
                .frame(minHeight: 430)
            }

            if let err = vm.lastErrorMessage {
                Label(err, systemImage: "xmark.octagon.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .accessibilityLabel("Import error: \(err)")
            }

            Divider()

            footerBar
        }
        .padding(16)
        .frame(minWidth: 920, minHeight: 620)
    }

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Goal Import Staging & Customization Preview")
                    .font(.title3.weight(.bold))
                if !vm.importSourceFileName.isEmpty {
                    Text("Source: \(vm.importSourceFileName) (\(vm.importSourceFormat.uppercased())) • Nothing is written to your vault until you click Commit.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Select a local goal document to inspect, filter, and tailor goals before saving.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button {
                Self.presentFilePickerAndStage(into: vm)
            } label: {
                Label("Choose Another File...", systemImage: "folder")
            }
            .accessibilityLabel("Choose another goal file to stage")
        }
    }

    @ViewBuilder
    private var cycleSelectionBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let sug = vm.importSuggestedCycle {
                HStack(spacing: 12) {
                    Image(systemName: "calendar.badge.clock")
                        .foregroundStyle(.blue)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Detected Fiscal Period: \(sug.label) (Start Month \(sug.start_month), Year \(sug.start_year))")
                            .font(.callout.weight(.semibold))
                        Text(
                            sug.matched_existing_cycle_id != nil
                                ? "Matches an existing Performance Cycle in your vault."
                                : "Enable below to create & activate this fiscal cycle automatically and align Q1–Q4 milestone due dates."
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if sug.matched_existing_cycle_id == nil {
                        Toggle(
                            "Create & Use Suggested Cycle",
                            isOn: Binding(
                                get: { vm.importUseSuggestedCycle },
                                set: { val in
                                    vm.importUseSuggestedCycle = val
                                    vm.recalculateImportStagingContext()
                                }
                            )
                        )
                        .toggleStyle(.checkbox)
                        .accessibilityLabel("Create and target suggested fiscal performance cycle")
                    }
                }

                if vm.importUseSuggestedCycle, vm.importSuggestedCycle != nil {
                    HStack(spacing: 10) {
                        TextField(
                            "Cycle Label",
                            text: Binding(
                                get: { vm.importSuggestedCycle?.label ?? "" },
                                set: { vm.importSuggestedCycle?.label = $0 }
                            )
                        )
                        .textFieldStyle(.roundedBorder)
                        .accessibilityLabel("Suggested fiscal cycle label")

                        Stepper(
                            "Start Year: \(vm.importSuggestedCycle?.start_year ?? 2026)",
                            value: Binding(
                                get: { vm.importSuggestedCycle?.start_year ?? 2026 },
                                set: {
                                    vm.importSuggestedCycle?.start_year = $0
                                    vm.recalculateImportStagingContext()
                                }
                            ),
                            in: 2020...2040
                        )

                        Picker(
                            "Start Month",
                            selection: Binding(
                                get: { vm.importSuggestedCycle?.start_month ?? 1 },
                                set: {
                                    vm.importSuggestedCycle?.start_month = $0
                                    vm.recalculateImportStagingContext()
                                }
                            )
                        ) {
                            ForEach(1...12, id: \.self) { m in
                                Text("Month \(m)").tag(m)
                            }
                        }
                        .frame(width: 155)
                        .accessibilityLabel("Suggested fiscal cycle start month")
                    }
                }
            }

            if !vm.importUseSuggestedCycle {
                HStack {
                    Picker(
                        "Target Performance Cycle",
                        selection: Binding(
                            get: { vm.importTargetCycleID },
                            set: { newID in
                                vm.importTargetCycleID = newID
                                vm.recalculateImportStagingContext()
                            }
                        )
                    ) {
                        ForEach(vm.cycles) { cyc in
                            Text("\(cyc.label) (\(cyc.start_date) → \(cyc.end_date))").tag(cyc.id)
                        }
                    }
                    .accessibilityLabel("Target performance cycle for imported goals")
                    Spacer()
                }
            }
        }
        .padding(10)
        .background(.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }

    private var candidateSelectionListPane: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("CANDIDATE_SELECTION_LIST (\(selectedCount)/\(vm.importCandidates.count))")
                    .font(.caption.monospaced().weight(.bold))
                Spacer()
                Button("All") { vm.setAllImportCandidatesSelected(true) }
                    .controlSize(.mini)
                    .accessibilityLabel("Select all candidate goals")
                Button("None") { vm.setAllImportCandidatesSelected(false) }
                    .controlSize(.mini)
                    .accessibilityLabel("Deselect all candidate goals")
            }

            List(selection: $vm.selectedImportCandidateID) {
                ForEach(vm.importCandidates.indices, id: \.self) { idx in
                    let cand = vm.importCandidates[idx]
                    HStack(alignment: .top, spacing: 8) {
                        Toggle(
                            "",
                            isOn: Binding(
                                get: { vm.importCandidates[idx].selected },
                                set: { vm.importCandidates[idx].selected = $0 }
                            )
                        )
                        .labelsHidden()
                        .toggleStyle(.checkbox)
                        .accessibilityLabel("Include goal \(cand.title) in import")

                        VStack(alignment: .leading, spacing: 3) {
                            Text(cand.title)
                                .font(.callout.weight(.semibold))
                                .lineLimit(2)

                            HStack(spacing: 6) {
                                if !cand.pillar.isEmpty {
                                    Text(cand.pillar)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Text("• \(cand.milestones.count) ms")
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                            }

                            if cand.matched_existing_goal_id != nil || cand.duplicate_action != "create_new" {
                                Label(
                                    cand.duplicate_action.uppercased(),
                                    systemImage: cand.duplicate_action == "revise_existing"
                                        ? "arrow.triangle.merge"
                                        : (cand.duplicate_action == "skip" ? "forward.end.fill" : "plus.circle")
                                )
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.orange.opacity(0.2), in: Capsule())
                                .accessibilityLabel("Duplicate handling mode \(cand.duplicate_action)")
                            }
                        }
                    }
                    .padding(.vertical, 3)
                    .tag(cand.candidate_id)
                }
            }
            .listStyle(.bordered)
        }
        .padding(.trailing, 8)
    }

    @ViewBuilder
    private var candidateCustomizationEditorPane: some View {
        if let idx = selectedCandidateIndex, vm.importCandidates.indices.contains(idx) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("CANDIDATE_CUSTOMIZATION_EDITOR")
                            .font(.caption.monospaced().weight(.bold))
                        Spacer()
                        Toggle("Include This Goal in Import", isOn: $vm.importCandidates[idx].selected)
                            .toggleStyle(.checkbox)
                    }

                    TextField("Goal Title", text: $vm.importCandidates[idx].title)
                        .textFieldStyle(.roundedBorder)
                        .font(.headline)
                        .accessibilityLabel("Customized goal title")

                    HStack(spacing: 12) {
                        Picker("Kind", selection: $vm.importCandidates[idx].goal_kind) {
                            Text("Assigned Annual Goal").tag("assigned")
                            Text("Personal Growth Goal").tag("personal_growth")
                        }
                        .frame(maxWidth: 240)
                        .accessibilityLabel("Goal kind")

                        Stepper(
                            "Priority: P\(vm.importCandidates[idx].priority)",
                            value: $vm.importCandidates[idx].priority,
                            in: 1...10
                        )
                        .accessibilityLabel("Goal priority")

                        Picker("Health", selection: $vm.importCandidates[idx].health_status) {
                            Text("On Track").tag("on_track")
                            Text("At Risk").tag("at_risk")
                            Text("Blocked").tag("blocked")
                            Text("Completed").tag("completed")
                        }
                        .frame(maxWidth: 180)
                        .accessibilityLabel("Initial goal health status")
                    }

                    GroupBox("Duplicate / Existing Goal Merge Behavior") {
                        VStack(alignment: .leading, spacing: 8) {
                            Picker("Action", selection: $vm.importCandidates[idx].duplicate_action) {
                                Text("Create as New Goal").tag("create_new")
                                Text("Revise / Merge into Existing Goal (Audited Snapshot)").tag("revise_existing")
                                Text("Skip This Candidate").tag("skip")
                            }
                            .accessibilityLabel("Duplicate resolution action")

                            if vm.importCandidates[idx].duplicate_action == "revise_existing" {
                                if vm.importTargetCycleGoals.isEmpty {
                                    Text("No existing goals in the selected cycle yet — switch action to 'Create as New Goal' or choose an existing cycle.")
                                        .font(.caption)
                                        .foregroundStyle(.orange)
                                } else {
                                    Picker(
                                        "Merge Into Existing Goal",
                                        selection: Binding(
                                            get: {
                                                vm.importCandidates[idx].matched_existing_goal_id
                                                    ?? vm.importTargetCycleGoals.first?.id
                                                    ?? ""
                                            },
                                            set: { vm.importCandidates[idx].matched_existing_goal_id = $0 }
                                        )
                                    ) {
                                        ForEach(vm.importTargetCycleGoals) { existing in
                                            Text(existing.title).tag(existing.id)
                                        }
                                    }
                                    .accessibilityLabel("Select existing cycle goal to revise and merge into")
                                }
                            }
                        }
                        .padding(6)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Description, SMART Attributes & Measurable KPIs (Markdown)")
                            .font(.caption.weight(.semibold))
                        TextEditor(text: $vm.importCandidates[idx].description)
                            .font(.system(.callout, design: .monospaced))
                            .frame(minHeight: 135)
                            .padding(4)
                            .background(.background, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(.separator, lineWidth: 1))
                            .accessibilityLabel("Goal description and measurable KPIs editor")
                    }

                    GroupBox("Quarterly Milestones (\(vm.importCandidates[idx].milestones.count))") {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(vm.importCandidates[idx].milestones) { ms in
                                if let msIdx = vm.importCandidates[idx].milestones.firstIndex(where: { $0.id == ms.id }) {
                                    HStack(spacing: 8) {
                                        TextField(
                                            "Milestone",
                                            text: $vm.importCandidates[idx].milestones[msIdx].title
                                        )
                                        .textFieldStyle(.roundedBorder)

                                        if let due = vm.importCandidates[idx].milestones[msIdx].target_date {
                                            Text("due \(due)")
                                                .font(.caption2.monospaced())
                                                .foregroundStyle(.secondary)
                                        }

                                        Button(role: .destructive) {
                                            vm.importCandidates[idx].milestones.remove(at: msIdx)
                                        } label: {
                                            Image(systemName: "trash")
                                        }
                                        .buttonStyle(.borderless)
                                        .accessibilityLabel("Remove staged milestone \(ms.title)")
                                    }
                                }
                            }

                            HStack(spacing: 8) {
                                Picker("Quarter", selection: $newMilestoneQuarter) {
                                    Text("Q1").tag(1)
                                    Text("Q2").tag(2)
                                    Text("Q3").tag(3)
                                    Text("Q4").tag(4)
                                }
                                .frame(width: 110)

                                TextField("Add custom milestone...", text: $newMilestoneTitle)
                                    .textFieldStyle(.roundedBorder)

                                Button("Add") {
                                    let trimmed = newMilestoneTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                                    guard !trimmed.isEmpty else { return }
                                    vm.importCandidates[idx].milestones.append(
                                        StagedGoalMilestone(
                                            quarter: newMilestoneQuarter,
                                            title: "[Q\(newMilestoneQuarter)] \(trimmed)",
                                            target_date: nil
                                        )
                                    )
                                    newMilestoneTitle = ""
                                    vm.recalculateImportStagingContext()
                                }
                                .accessibilityLabel("Add staged milestone")
                            }
                        }
                        .padding(6)
                    }
                }
                .padding(.leading, 10)
            }
        } else {
            Text("Select a goal candidate on the left to customize its fields and milestones.")
                .foregroundStyle(.secondary)
        }
    }

    private var footerBar: some View {
        HStack {
            Button("Cancel") {
                dismiss()
            }
            .keyboardShortcut(.cancelAction)
            .accessibilityLabel("Cancel goal import without saving")

            Spacer()

            Button {
                do {
                    _ = try vm.commitStagedGoalImport()
                } catch {
                    vm.lastErrorMessage = error.localizedDescription
                }
            } label: {
                Label("Commit Selected Goals (\(selectedCount))", systemImage: "tray.and.arrow.down.fill")
            }
            .buttonStyle(.borderedProminent)
            .disabled(selectedCount == 0)
            .keyboardShortcut(.return, modifiers: [.command])
            .accessibilityLabel("Commit \(selectedCount) selected goals to vault")
        }
    }
}
