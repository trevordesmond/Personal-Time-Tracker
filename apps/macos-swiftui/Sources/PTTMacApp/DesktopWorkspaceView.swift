import AppKit
import Charts
import PTTCore
import SwiftUI

public struct DesktopWorkspaceView: View {
    @Bindable var vm: AppViewModel

    public init(vm: AppViewModel) {
        self.vm = vm
    }

    public var body: some View {
        NavigationSplitView {
            List(WorkspaceSection.allCases, selection: $vm.selectedSection) { section in
                Label(section.rawValue, systemImage: section.systemImage)
                    .tag(section)
                    .accessibilityLabel("\(section.rawValue) workspace section")
            }
            .navigationSplitViewColumnWidth(min: 210, ideal: 235)
        } detail: {
            VStack(spacing: 0) {
                topStatusHeader
                Divider()
                Group {
                    switch vm.selectedSection {
                    case .overview:
                        OverviewWorkspaceSection(vm: vm)
                    case .timeLedger:
                        TimeAndCategoriesSection(vm: vm)
                    case .goals:
                        GoalsAndCyclesSection(vm: vm)
                    case .challengesAndFeedback:
                        ChallengesAndFeedbackSection(vm: vm)
                    case .reviewsAndExport:
                        ReviewsAnalyticsAndExportSection(vm: vm)
                    case .privacyAndSettings:
                        PrivacyAndVaultSettingsSection(vm: vm)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $vm.isShowingExportPreviewSheet) {
            ExportRedactionPreviewSheet(vm: vm)
        }
        .sheet(isPresented: $vm.isShowingGoalImportSheet) {
            GoalImportSheet(vm: vm)
        }
        .frame(minWidth: 980, minHeight: 660)
    }

    private var topStatusHeader: some View {
        HStack(spacing: 14) {
            Picker("Active Performance Cycle", selection: Binding(
                get: { vm.selectedCycleID },
                set: { newID in
                    vm.selectedCycleID = newID
                    vm.reloadAll()
                }
            )) {
                ForEach(vm.cycles) { cyc in
                    Text("\(cyc.label) (\(cyc.start_date) → \(cyc.end_date))").tag(cyc.id)
                }
            }
            .frame(maxWidth: 380)
            .accessibilityLabel("Active performance cycle selector")

            Spacer()

            if vm.timerState.state == "RUNNING" {
                HStack(spacing: 8) {
                    Label("Timer Active: \(vm.timerState.title ?? "Session")", systemImage: "timer.circle.fill")
                        .font(.callout.weight(.semibold))
                    Button("Stop & Save") {
                        try? vm.stopLiveTimer()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.green.opacity(0.15), in: Capsule())
            } else if vm.timerState.state == "SLEEP_IDLE_RECOVERY_PENDING" {
                HStack(spacing: 8) {
                    Label("Idle Recovery Needed (\(vm.timerState.detected_idle_seconds / 60)m)", systemImage: "exclamationmark.triangle.fill")
                        .font(.callout.weight(.semibold))
                    Button("Trim Idle") { try? vm.resolveTimerIdle(action: "TRIM_IDLE") }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    Button("Keep All") { try? vm.resolveTimerIdle(action: "KEEP_ALL") }
                        .controlSize(.small)
                    Button("Discard", role: .destructive) { try? vm.resolveTimerIdle(action: "DISCARD") }
                        .controlSize(.small)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.orange.opacity(0.18), in: Capsule())
            }

            if let banner = vm.lastBannerMessage {
                Text(banner)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

// MARK: - 1. Overview Section

private struct OverviewWorkspaceSection: View {
    @Bindable var vm: AppViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Personal Time & Goal Evidence Overview")
                    .font(.title2.weight(.bold))

                if let summary = vm.fullVaultSummary {
                    HStack(spacing: 14) {
                        MetricCard(
                            title: "Period Effort (\(summary.horizon.capitalized))",
                            value: "\(ReportAndExportService.formatHoursCompact(minutes: summary.total_logged_minutes))h",
                            subtitle: "\(summary.total_logged_minutes) minutes logged",
                            systemImage: "clock.fill"
                        )
                        MetricCard(
                            title: "Goal-Aligned Effort",
                            value: "\(summary.goal_aligned_minutes)m",
                            subtitle: "Linked to >=1 goal",
                            systemImage: "target"
                        )
                        MetricCard(
                            title: "Unplanned / Non-Goal",
                            value: "\(summary.unplanned_minutes)m",
                            subtitle: "Outside formal goals",
                            systemImage: "arrow.triangle.branch"
                        )
                        MetricCard(
                            title: "Challenge Headwinds",
                            value: "\(summary.total_blocked_minutes)m",
                            subtitle: "\(summary.challenges.count) logged challenge(s)",
                            systemImage: "bolt.trianglebadge.exclamationmark"
                        )
                    }

                    if !summary.category_totals.isEmpty {
                        GroupBox("Primary Category Time Distribution") {
                            Chart(summary.category_totals) { item in
                                BarMark(
                                    x: .value("Minutes", item.minutes),
                                    y: .value("Category", item.category_name)
                                )
                                .annotation(position: .trailing) {
                                    Text("\(item.minutes)m (\(String(format: "%.0f", item.share_pct))%)")
                                        .font(.caption2.monospacedDigit())
                                }
                            }
                            .frame(height: 180)
                            .padding(8)
                            .accessibilityLabel("Bar chart of logged minutes by primary category")
                        }
                    }
                }

                GroupBox("Recent Work Evidence (\(vm.workEntries.count) total in vault)") {
                    if vm.workEntries.isEmpty {
                        Text("No work entries logged yet. Use the Menu Bar quick capture or Time & Categories tab to record your first item.")
                            .foregroundStyle(.secondary)
                            .padding(8)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(vm.workEntries.suffix(8).reversed()) { entry in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("[\(entry.occurred_date)] \(entry.title)")
                                            .font(.callout.weight(.semibold))
                                        Text("Mode: \(entry.capture_mode) • Goals linked: \(entry.goal_ids.count) • Attachments: \(entry.attachments.count)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if entry.exclude_from_export {
                                        Label("PRIVATE", systemImage: "eye.slash")
                                            .font(.caption2.weight(.bold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(.quaternary, in: Capsule())
                                    }
                                    Text("\(entry.duration_minutes)m")
                                        .font(.callout.monospacedDigit().weight(.semibold))
                                }
                                Divider()
                            }
                        }
                        .padding(6)
                    }
                }
            }
            .padding(20)
        }
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title2.monospacedDigit().weight(.bold))
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 2. Time & Custom Categories Section

private struct TimeAndCategoriesSection: View {
    @Bindable var vm: AppViewModel
    @State private var entryTitle: String = ""
    @State private var entryNotes: String = ""
    @State private var entryCategoryID: String = "cat_technical"
    @State private var entryDuration: Int = 60
    @State private var entryDate: String = PTTDateCodec.todayYMD(from: Date())
    @State private var entryURLString: String = ""
    @State private var selectedGoals: Set<String> = []
    @State private var selectedUnplannedID: String = ""
    @State private var attachmentPaths: [String] = []
    @State private var excludeFromExport: Bool = false

    @State private var newCategoryName: String = ""
    @State private var newUnplannedName: String = ""

    var body: some View {
        HSplitView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Log Detailed Work Evidence")
                        .font(.headline)

                    TextField("Title / Deliverable Summary", text: $entryTitle)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityLabel("Detailed work entry title")

                    HStack {
                        Picker("Primary Category", selection: $entryCategoryID) {
                            ForEach(vm.activeCategories) { cat in
                                Text(cat.name).tag(cat.id)
                            }
                        }
                        Stepper("Duration: \(entryDuration)m", value: $entryDuration, in: 5...1440, step: 15)
                        TextField("YYYY-MM-DD", text: $entryDate)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 120)
                    }

                    TextField("Markdown Notes / Outcome Evidence", text: $entryNotes, axis: .vertical)
                        .lineLimit(3...6)
                        .textFieldStyle(.roundedBorder)

                    TextField("External URL (PR, Issue, Design Doc — optional)", text: $entryURLString)
                        .textFieldStyle(.roundedBorder)

                    GroupBox("Link to Goals (Multi-Goal Allowed Without Inflating Hours)") {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(vm.goals.filter { $0.health_status != "retired" }) { g in
                                Toggle(g.title, isOn: Binding(
                                    get: { selectedGoals.contains(g.id) },
                                    set: { on in
                                        if on {
                                            selectedGoals.insert(g.id)
                                            selectedUnplannedID = ""
                                        } else {
                                            selectedGoals.remove(g.id)
                                        }
                                    }
                                ))
                                .toggleStyle(.checkbox)
                            }
                            if selectedGoals.isEmpty {
                                Picker("Unplanned Work Sub-Type (Optional)", selection: $selectedUnplannedID) {
                                    Text("Unclassified / None").tag("")
                                    ForEach(vm.activeUnplannedSubtypes) { sub in
                                        Text(sub.name).tag(sub.id)
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    HStack {
                        Button("Attach File / Screenshot...") {
                            let panel = NSOpenPanel()
                            panel.allowsMultipleSelection = true
                            panel.canChooseDirectories = false
                            if panel.runModal() == .OK {
                                attachmentPaths.append(contentsOf: panel.urls.map(\.path))
                            }
                        }
                        Text("\(attachmentPaths.count) file(s) staged")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Toggle("Private / Exclude from Export", isOn: $excludeFromExport)
                            .toggleStyle(.checkbox)
                    }

                    Button {
                        do {
                            let urls = entryURLString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? []
                                : [entryURLString.trimmingCharacters(in: .whitespacesAndNewlines)]
                            _ = try vm.container.workLedger.logWork(
                                title: entryTitle,
                                captureMode: "detailed_entry",
                                primaryCategoryID: entryCategoryID,
                                unplannedSubtypeID: selectedUnplannedID.isEmpty ? nil : selectedUnplannedID,
                                durationMinutes: entryDuration,
                                occurredDate: entryDate,
                                goalIDs: Array(selectedGoals),
                                notesMD: entryNotes,
                                externalURLs: urls,
                                attachmentPaths: attachmentPaths,
                                excludeFromExport: excludeFromExport
                            )
                            entryTitle = ""
                            entryNotes = ""
                            entryURLString = ""
                            attachmentPaths.removeAll()
                            excludeFromExport = false
                            vm.reloadAll()
                        } catch {
                            vm.lastErrorMessage = error.localizedDescription
                        }
                    } label: {
                        Label("Save Work Evidence Entry", systemImage: "checkmark.circle.fill")
                    }
                    .buttonStyle(.borderedProminent)

                    Divider()

                    Text("Customize Categories & Unplanned Buckets")
                        .font(.headline)

                    HStack {
                        TextField("New Primary Category...", text: $newCategoryName)
                            .textFieldStyle(.roundedBorder)
                        Button("Add Category") {
                            if let _ = try? vm.container.workLedger.createCategory(name: newCategoryName) {
                                newCategoryName = ""
                                vm.reloadAll()
                            }
                        }
                    }

                    HStack {
                        TextField("New Unplanned Sub-Type...", text: $newUnplannedName)
                            .textFieldStyle(.roundedBorder)
                        Button("Add Unplanned Bucket") {
                            if let _ = try? vm.container.goals.createUnplannedSubtype(name: newUnplannedName) {
                                newUnplannedName = ""
                                vm.reloadAll()
                            }
                        }
                    }

                    ForEach(vm.allCategories) { cat in
                        HStack {
                            Text(cat.name)
                            if cat.is_default {
                                Text("DEFAULT").font(.caption2.monospaced()).foregroundStyle(.secondary)
                            }
                            if cat.is_archived {
                                Text("ARCHIVED").font(.caption2.monospaced()).foregroundStyle(.orange)
                            }
                            Spacer()
                            if !cat.is_archived && !cat.is_default {
                                Button("Archive") {
                                    _ = try? vm.container.workLedger.archiveCategory(id: cat.id)
                                    vm.reloadAll()
                                }
                                .controlSize(.small)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .frame(minWidth: 430)

            List(vm.workEntries.reversed()) { item in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("[\(item.occurred_date)] \(item.title)")
                            .font(.callout.weight(.semibold))
                        Spacer()
                        if item.exclude_from_export {
                            Label("PRIVATE", systemImage: "eye.slash.fill")
                                .font(.caption2.weight(.bold))
                        }
                        Text("\(item.duration_minutes)m")
                            .font(.callout.monospacedDigit())
                    }
                    if !item.notes_md.isEmpty {
                        Text(item.notes_md)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text("Goals: \(item.goal_ids.count) • Attachments: \(item.attachments.count) • Mode: \(item.capture_mode)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            .frame(minWidth: 380)
        }
        .onAppear {
            if let first = vm.activeCategories.first?.id, !vm.activeCategories.contains(where: { $0.id == entryCategoryID }) {
                entryCategoryID = first
            }
        }
    }
}

// MARK: - 3. Goals & Fiscal Cycles Section

private struct GoalsAndCyclesSection: View {
    @Bindable var vm: AppViewModel
    @State private var cycleLabel: String = ""
    @State private var cycleStartYear: Int = 2026
    @State private var cycleStartMonth: Int = 1

    @State private var goalTitle: String = ""
    @State private var goalDescription: String = ""
    @State private var goalKind: String = "assigned"
    @State private var newMilestoneTextByGoal: [String: String] = [:]
    @State private var revisionChangeSummaryByGoal: [String: String] = [:]
    @State private var revisionStatusByGoal: [String: String] = [:]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Import & Tailor External Goals")
                            .font(.headline)
                        Text("Load a team .xlsx spreadsheet, personal SMART .md document, .csv, or .json to select, customize, and merge goals & Q1–Q4 milestones.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        GoalImportSheet.presentFilePickerAndStage(into: vm)
                    } label: {
                        Label("Import Goals (.xlsx / .md / .csv)...", systemImage: "square.and.arrow.down.on.square")
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("Import and customize goals from Excel, Markdown, CSV, or JSON file")
                }
                .padding(12)
                .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))

                GroupBox("Configure Annual / Fiscal Performance Cycle") {
                    HStack(spacing: 10) {
                        TextField("Cycle Label (e.g. FY2026-Apr)", text: $cycleLabel)
                            .textFieldStyle(.roundedBorder)
                        Stepper("Year: \(cycleStartYear)", value: $cycleStartYear, in: 2020...2040)
                        Picker("Start Month", selection: $cycleStartMonth) {
                            ForEach(1...12, id: \.self) { m in
                                Text("Month \(m)").tag(m)
                            }
                        }
                        .frame(width: 140)
                        Button("Create / Activate Cycle") {
                            guard !cycleLabel.isEmpty else { return }
                            if let created = try? vm.container.goals.upsertCycle(
                                label: cycleLabel,
                                startYear: cycleStartYear,
                                startMonth: cycleStartMonth,
                                isActive: true
                            ) {
                                vm.selectedCycleID = created.id
                                cycleLabel = ""
                                vm.reloadAll()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(6)
                }

                GroupBox("Add Assigned or Personal Growth Goal") {
                    HStack(spacing: 10) {
                        TextField("Goal Title", text: $goalTitle)
                            .textFieldStyle(.roundedBorder)
                        TextField("Outcome / Description", text: $goalDescription)
                            .textFieldStyle(.roundedBorder)
                        Picker("Type", selection: $goalKind) {
                            Text("Assigned Annual Goal").tag("assigned")
                            Text("Personal Growth Goal").tag("personal_growth")
                        }
                        .frame(width: 210)
                        Button("Add Goal") {
                            guard !vm.selectedCycleID.isEmpty else { return }
                            if let _ = try? vm.container.goals.createGoal(
                                cycleID: vm.selectedCycleID,
                                title: goalTitle,
                                description: goalDescription,
                                goalKind: goalKind
                            ) {
                                goalTitle = ""
                                goalDescription = ""
                                vm.reloadAll()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(6)
                }

                ForEach(vm.goals) { goal in
                    GroupBox {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                GoalHealthBadge(status: goal.health_status)
                                Text(goal.title)
                                    .font(.headline)
                                Text(goal.goal_kind == "assigned" ? "ASSIGNED" : "PERSONAL GROWTH")
                                    .font(.caption2.monospaced().weight(.semibold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(.quaternary, in: Capsule())
                                Spacer()
                                Text("Revisions: \(goal.revisions.count)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            if !goal.description.isEmpty {
                                Text(goal.description)
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                            }

                            ForEach(goal.milestones) { ms in
                                Toggle(ms.title, isOn: Binding(
                                    get: { ms.is_completed },
                                    set: { val in
                                        _ = try? vm.container.goals.toggleMilestone(milestoneID: ms.id, isCompleted: val)
                                        vm.reloadAll()
                                    }
                                ))
                                .toggleStyle(.checkbox)
                            }

                            HStack {
                                TextField("Add milestone...", text: Binding(
                                    get: { newMilestoneTextByGoal[goal.id] ?? "" },
                                    set: { newMilestoneTextByGoal[goal.id] = $0 }
                                ))
                                .textFieldStyle(.roundedBorder)
                                Button("Add Milestone") {
                                    let txt = newMilestoneTextByGoal[goal.id] ?? ""
                                    if let _ = try? vm.container.goals.addMilestone(goalID: goal.id, title: txt) {
                                        newMilestoneTextByGoal[goal.id] = ""
                                        vm.reloadAll()
                                    }
                                }
                            }

                            HStack {
                                Picker("Update Health", selection: Binding(
                                    get: { revisionStatusByGoal[goal.id] ?? goal.health_status },
                                    set: { revisionStatusByGoal[goal.id] = $0 }
                                )) {
                                    Text("On Track").tag("on_track")
                                    Text("At Risk").tag("at_risk")
                                    Text("Blocked").tag("blocked")
                                    Text("Completed").tag("completed")
                                    Text("Retired").tag("retired")
                                }
                                .frame(width: 190)

                                TextField("Mid-year revision reason (audited)...", text: Binding(
                                    get: { revisionChangeSummaryByGoal[goal.id] ?? "" },
                                    set: { revisionChangeSummaryByGoal[goal.id] = $0 }
                                ))
                                .textFieldStyle(.roundedBorder)

                                Button("Record Revision") {
                                    let reason = revisionChangeSummaryByGoal[goal.id] ?? ""
                                    let st = revisionStatusByGoal[goal.id] ?? goal.health_status
                                    if let _ = try? vm.container.goals.reviseGoal(
                                        id: goal.id,
                                        healthStatus: st,
                                        changeSummary: reason
                                    ) {
                                        revisionChangeSummaryByGoal[goal.id] = ""
                                        vm.reloadAll()
                                    }
                                }
                            }
                        }
                        .padding(6)
                    }
                }
            }
            .padding(18)
        }
    }
}

private struct GoalHealthBadge: View {
    let status: String

    var body: some View {
        let tokens = AppViewModel.goalHealthBadgeTokens(for: status)
        Label(tokens.label, systemImage: tokens.icon)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(.quaternary, in: Capsule())
            .accessibilityLabel(tokens.accessibilityLabel)
    }
}

// MARK: - 4. Challenges & Manual Feedback Section

private struct ChallengesAndFeedbackSection: View {
    @Bindable var vm: AppViewModel
    @State private var chalTitle: String = ""
    @State private var chalDimension: String = "technical"
    @State private var chalBlockedMins: String = ""
    @State private var chalRecurrenceKey: String = ""
    @State private var chalNotes: String = ""
    @State private var chalPrivate: Bool = false

    @State private var fbSourceName: String = ""
    @State private var fbSourceRole: String = "peer"
    @State private var fbNotes: String = ""
    @State private var fbLinkedGoalID: String = ""
    @State private var fbPrivate: Bool = false

    var body: some View {
        HSplitView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Challenges, Outages & Knowledge Gaps")
                        .font(.headline)

                    TextField("Challenge or Knowledge Gap Title", text: $chalTitle)
                        .textFieldStyle(.roundedBorder)

                    HStack {
                        Picker("Dimension", selection: $chalDimension) {
                            Text("Technical / Outage").tag("technical")
                            Text("Educational / Knowledge Gap").tag("educational")
                            Text("Communication").tag("communication")
                            Text("Custom").tag("custom")
                        }
                        TextField("Blocked mins (opt)", text: $chalBlockedMins)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 130)
                    }

                    TextField("Recurrence Key (optional, e.g. staging-db-down)", text: $chalRecurrenceKey)
                        .textFieldStyle(.roundedBorder)
                    TextField("Context / Notes", text: $chalNotes, axis: .vertical)
                        .lineLimit(2...4)
                        .textFieldStyle(.roundedBorder)
                    Toggle("Private / Exclude from Export", isOn: $chalPrivate)
                        .toggleStyle(.checkbox)

                    Button("Log Challenge") {
                        let today = PTTDateCodec.todayYMD(from: Date())
                        if let _ = try? vm.container.challenges.logChallenge(
                            title: chalTitle,
                            dimension: chalDimension,
                            occurredDate: today,
                            notesMD: chalNotes,
                            blockedMinutes: Int(chalBlockedMins),
                            recurrenceKey: chalRecurrenceKey.isEmpty ? nil : chalRecurrenceKey,
                            excludeFromExport: chalPrivate
                        ) {
                            chalTitle = ""
                            chalBlockedMins = ""
                            chalRecurrenceKey = ""
                            chalNotes = ""
                            chalPrivate = false
                            vm.reloadAll()
                        }
                    }
                    .buttonStyle(.borderedProminent)

                    Divider()

                    ForEach(vm.challenges.reversed()) { ch in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("[\(ch.dimension.uppercased())] \(ch.title)")
                                    .font(.callout.weight(.semibold))
                                Spacer()
                                if ch.exclude_from_export {
                                    Label("PRIVATE", systemImage: "eye.slash.fill").font(.caption2)
                                }
                                Button("Promote to Growth Goal") {
                                    guard !vm.selectedCycleID.isEmpty else { return }
                                    _ = try? vm.container.challenges.promoteToGoal(
                                        challengeID: ch.id,
                                        cycleID: vm.selectedCycleID
                                    )
                                    vm.reloadAll()
                                }
                                .controlSize(.small)
                                .accessibilityLabel("Promote challenge \(ch.title) to personal growth goal")
                            }
                            if let bm = ch.blocked_minutes {
                                Text("Blocked: \(bm)m • Date: \(ch.occurred_date)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(8)
                        .background(.quaternary.opacity(0.3), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
                .padding(16)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Manual Peer & Management Feedback")
                        .font(.headline)

                    HStack {
                        TextField("From (Peer / Manager Name)", text: $fbSourceName)
                            .textFieldStyle(.roundedBorder)
                        Picker("Role", selection: $fbSourceRole) {
                            Text("Peer").tag("peer")
                            Text("Manager").tag("manager")
                            Text("Stakeholder").tag("stakeholder")
                            Text("Other").tag("self_other")
                        }
                        .frame(width: 150)
                    }

                    Picker("Link to Goal (Optional)", selection: $fbLinkedGoalID) {
                        Text("None").tag("")
                        ForEach(vm.goals) { g in
                            Text(g.title).tag(g.id)
                        }
                    }

                    TextField("Feedback / Recognition / Coaching Notes", text: $fbNotes, axis: .vertical)
                        .lineLimit(3...6)
                        .textFieldStyle(.roundedBorder)

                    Toggle("Private Coaching Note (Exclude from Export)", isOn: $fbPrivate)
                        .toggleStyle(.checkbox)

                    Button("Save Feedback Entry") {
                        let today = PTTDateCodec.todayYMD(from: Date())
                        let links = fbLinkedGoalID.isEmpty ? [] : [FeedbackLinkSpec(target_type: "goal", target_id: fbLinkedGoalID)]
                        if let _ = try? vm.container.feedback.logFeedback(
                            sourceName: fbSourceName,
                            sourceRole: fbSourceRole,
                            receivedDate: today,
                            notesMD: fbNotes,
                            links: links,
                            excludeFromExport: fbPrivate
                        ) {
                            fbSourceName = ""
                            fbNotes = ""
                            fbPrivate = false
                            vm.reloadAll()
                        }
                    }
                    .buttonStyle(.borderedProminent)

                    Divider()

                    ForEach(vm.feedbackEntries.reversed()) { fb in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("\(fb.source_name) (\(fb.source_role.capitalized)) — \(fb.received_date)")
                                    .font(.callout.weight(.semibold))
                                Spacer()
                                if fb.exclude_from_export {
                                    Label("PRIVATE", systemImage: "eye.slash.fill").font(.caption2)
                                }
                            }
                            Text(fb.notes_md)
                                .font(.caption)
                        }
                        .padding(8)
                        .background(.quaternary.opacity(0.3), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
                .padding(16)
            }
        }
    }
}

// MARK: - 5. Reviews, Analytics, Reflections, Local AI Drafts & Export Preview

private struct ReviewsAnalyticsAndExportSection: View {
    @Bindable var vm: AppViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    Picker("Review Horizon", selection: Binding(
                        get: { vm.reviewHorizon },
                        set: { h in
                            vm.reviewHorizon = h
                            vm.refreshReviewSummaries()
                        }
                    )) {
                        Text("Weekly").tag("weekly")
                        Text("Monthly").tag("monthly")
                        Text("Quarterly").tag("quarterly")
                        Text("Year-End Alignment").tag("year_end")
                    }
                    .frame(width: 240)

                    if vm.reviewHorizon == "quarterly" {
                        Picker("Fiscal Quarter", selection: Binding(
                            get: { vm.reviewQuarter },
                            set: { q in
                                vm.reviewQuarter = q
                                vm.refreshReviewSummaries()
                            }
                        )) {
                            Text("Q1").tag(1)
                            Text("Q2").tag(2)
                            Text("Q3").tag(3)
                            Text("Q4").tag(4)
                        }
                        .frame(width: 130)
                    } else if vm.reviewHorizon == "weekly" || vm.reviewHorizon == "monthly" {
                        TextField("Start YYYY-MM-DD", text: $vm.reviewPeriodStart)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 135)
                        TextField("End YYYY-MM-DD", text: $vm.reviewPeriodEnd)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 135)
                        Button("Apply Dates") {
                            vm.refreshReviewSummaries()
                        }
                    }

                    Spacer()

                    Button {
                        vm.openSideBySideExportPreview()
                    } label: {
                        Label("Preview & Export Curated Summary...", systemImage: "eye.square.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("Open side-by-side Full Vault versus Redacted Export preview")
                }

                if let summary = vm.fullVaultSummary {
                    GroupBox("Goal-Aligned vs. Unplanned Effort & Primary Categories (\(summary.period_start) → \(summary.period_end))") {
                        HStack(spacing: 20) {
                            Chart {
                                BarMark(x: .value("Type", "Goal-Aligned"), y: .value("Minutes", summary.goal_aligned_minutes))
                                BarMark(x: .value("Type", "Unplanned"), y: .value("Minutes", summary.unplanned_minutes))
                            }
                            .frame(height: 180)
                            .accessibilityLabel("Chart comparing goal-aligned minutes and unplanned minutes")

                            Chart(summary.category_totals) { cat in
                                BarMark(x: .value("Minutes", cat.minutes), y: .value("Category", cat.category_name))
                            }
                            .frame(height: 180)
                            .accessibilityLabel("Chart of minutes across primary categories")
                        }
                        .padding(8)
                    }
                }

                // Deterministic Structured Reflection Check-In (SYR-PTT-REPORT-UIUX-001-AC02)
                GroupBox("Structured Self-Reflection Check-In (Works 100% Offline)") {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(vm.reflectionPairs.indices, id: \.self) { idx in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(vm.reflectionPairs[idx].prompt)
                                    .font(.callout.weight(.semibold))
                                TextField("Your reflection...", text: $vm.reflectionPairs[idx].response, axis: .vertical)
                                    .lineLimit(2...4)
                                    .textFieldStyle(.roundedBorder)
                            }
                        }
                        Button("Save Reflection Check-In") {
                            try? vm.saveReflectionCheckIn()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(8)
                }

                // Optional Local-Only AI Coaching Draft Panel (SYR-PTT-REPORT-UIUX-001-AC03)
                GroupBox {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("Optional Local AI Synthesis & Coaching", systemImage: "cpu")
                                .font(.headline)
                            Spacer()
                            Label(vm.aiDraftBadgeState.rawValue, systemImage: "tag.fill")
                                .font(.caption2.monospaced().weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(.quaternary, in: Capsule())
                                .accessibilityLabel("AI draft status badge \(vm.aiDraftBadgeState.rawValue)")
                        }

                        if vm.coachingConfig.mode == "disabled" {
                            Text("Local AI coaching is currently disabled (deterministic mode). Enable localhost Ollama or Apple On-Device Models in Privacy & Vault settings if desired.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            HStack(spacing: 10) {
                                Button("Generate Redacted Review Draft") {
                                    try? vm.generateLocalCoachingDraft(audienceScope: "redacted_export")
                                }
                                Button("Generate Personal Self-Coaching Insight") {
                                    try? vm.generateLocalCoachingDraft(audienceScope: "personal_coaching")
                                }
                                if vm.activeDraftRecord != nil {
                                    Button("Discard Draft", role: .destructive) {
                                        vm.discardActiveDraft()
                                    }
                                    .accessibilityLabel("Discard generated local AI draft")
                                }
                            }
                        }

                        if let draft = vm.activeDraftRecord {
                            Text("Provider: \(draft.provider_id) • Model: \(draft.model_name) • Scope: \(draft.audience_scope)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            TextEditor(text: Binding(
                                get: { vm.editableDraftMarkdown },
                                set: { vm.markDraftEditedAndAccepted($0) }
                            ))
                            .font(.system(.body, design: .monospaced))
                            .frame(minHeight: 120)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(.separator, lineWidth: 1))
                        }
                    }
                    .padding(8)
                }
            }
            .padding(18)
        }
    }
}

// MARK: - 6. Privacy, Vault Portability & Notification Settings

private struct PrivacyAndVaultSettingsSection: View {
    @Bindable var vm: AppViewModel
    @State private var selectedCoachingMode: String = "disabled"
    @State private var ollamaEndpoint: String = "http://127.0.0.1:11434"
    @State private var ollamaModelName: String = "llama3.2"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                GroupBox("Transparent Local Vault Boundary (Zero Cloud Telemetry)") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("SQLite Vault Path: \(vm.container.storage.dbURL.path)")
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                        Text("Managed Attachments Dir: \(vm.container.storage.attachmentsURL.path)")
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)

                        HStack(spacing: 12) {
                            Button("Reveal Vault in Finder") {
                                NSWorkspace.shared.selectFile(vm.container.storage.dbURL.path, inFileViewerRootedAtPath: vm.container.vaultURL.path)
                            }
                            Button("Export Full Vault JSON Backup...") {
                                let panel = NSOpenPanel()
                                panel.canChooseDirectories = true
                                panel.canChooseFiles = false
                                panel.canCreateDirectories = true
                                if panel.runModal() == .OK, let dir = panel.url {
                                    if let res = try? vm.container.storage.exportBackup(to: dir) {
                                        vm.lastBannerMessage = "Backed up vault (\(res.attachments_copied) attachment(s)) to \(res.backup_json_path)"
                                    }
                                }
                            }
                            Button("Export CSV Tables...") {
                                let panel = NSOpenPanel()
                                panel.canChooseDirectories = true
                                panel.canChooseFiles = false
                                panel.canCreateDirectories = true
                                if panel.runModal() == .OK, let dir = panel.url {
                                    if let _ = try? vm.container.storage.exportCSV(to: dir) {
                                        vm.lastBannerMessage = "Exported UTF-8 CSV tables to \(dir.path)"
                                    }
                                }
                            }
                        }
                    }
                    .padding(8)
                }

                GroupBox("Opt-In Habit & Reflection Reminders (Silent by Default)") {
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("Reminder Mode", selection: Binding(
                            get: { vm.notificationSettings.mode },
                            set: { mode in
                                var next = vm.notificationSettings
                                next.mode = mode
                                try? vm.updateNotificationSettings(next)
                            }
                        )) {
                            ForEach(NotificationScheduleMode.allCases) { m in
                                Text(m.displayTitle).tag(m)
                            }
                        }
                        .frame(maxWidth: 420)

                        if vm.notificationSettings.mode != .disabledSilent {
                            Stepper(
                                "Scheduled Hour (24h): \(vm.notificationSettings.reminderHour):00",
                                value: Binding(
                                    get: { vm.notificationSettings.reminderHour },
                                    set: { hr in
                                        var next = vm.notificationSettings
                                        next.reminderHour = hr
                                        try? vm.updateNotificationSettings(next)
                                    }
                                ),
                                in: 6...22
                            )
                        }
                    }
                    .padding(8)
                }

                GroupBox("Local-Only AI Coaching Runtime (Loopback / On-Device Enforced)") {
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("Provider Mode", selection: $selectedCoachingMode) {
                            Text("Disabled (Deterministic Offline Only)").tag("disabled")
                            Text("Ollama Loopback (127.0.0.1 / ::1 Only)").tag("ollama_loopback")
                            Text("Apple On-Device Foundation Models").tag("apple_foundation_models")
                        }
                        .frame(maxWidth: 460)

                        if selectedCoachingMode == "ollama_loopback" {
                            TextField("Loopback Endpoint (strictly 127.0.0.1 or ::1)", text: $ollamaEndpoint)
                                .textFieldStyle(.roundedBorder)
                            TextField("Model Name", text: $ollamaModelName)
                                .textFieldStyle(.roundedBorder)
                        }

                        Button("Save Local AI Configuration") {
                            do {
                                try vm.updateCoachingConfiguration(
                                    mode: selectedCoachingMode,
                                    endpoint: selectedCoachingMode == "ollama_loopback" ? ollamaEndpoint : nil,
                                    modelName: selectedCoachingMode == "ollama_loopback" ? ollamaModelName : nil
                                )
                            } catch {
                                vm.lastErrorMessage = error.localizedDescription
                            }
                        }
                        .buttonStyle(.borderedProminent)

                        if let err = vm.lastErrorMessage {
                            Label(err, systemImage: "xmark.octagon.fill")
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                    .padding(8)
                }
            }
            .padding(18)
        }
        .onAppear {
            selectedCoachingMode = vm.coachingConfig.mode
            if let ep = vm.coachingConfig.endpoint { ollamaEndpoint = ep }
            if let mn = vm.coachingConfig.model_name { ollamaModelName = mn }
        }
    }
}
