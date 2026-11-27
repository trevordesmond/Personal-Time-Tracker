import AppKit
import PTTCore
import SwiftUI
import UniformTypeIdentifiers

public struct ExportRedactionPreviewSheet: View {
    @Bindable var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedExportFormat: String = "markdown"
    @State private var exportStatusText: String?

    public init(vm: AppViewModel) {
        self.vm = vm
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pre-Export Redaction & Reconciliation Preview")
                        .font(.title3.weight(.bold))
                    if let red = vm.redactedExportSummary {
                        Text(
                            "Included Public Entries: \(red.included_entry_count) • Excluded Private Entries: \(red.redacted_entry_count) • Reconciled Total: \(red.total_logged_minutes)m (\(ReportAndExportService.formatHoursCompact(minutes: red.total_logged_minutes))h)"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(
                            "Included entries \(red.included_entry_count), redacted entries \(red.redacted_entry_count), reconciled total \(red.total_logged_minutes) minutes"
                        )
                    }
                }
                Spacer()
                Toggle(
                    "Include 'Private / Unlisted Work (Xh)' line",
                    isOn: Binding(
                        get: { vm.includeUnlistedReconciliationLine },
                        set: { val in
                            vm.includeUnlistedReconciliationLine = val
                            vm.refreshReviewSummaries()
                        }
                    )
                )
                .toggleStyle(.checkbox)
                .accessibilityLabel("Include anonymized Private or Unlisted Work reconciliation line item")
            }

            Divider()

            // Two-Pane Side-by-Side Comparison: FULL_VAULT_SOURCE vs REDACTED_EXPORT_OUTPUT (SYR-PTT-REPORT-UIUX-001-AC01)
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label("FULL_VAULT_SOURCE (Local Private View)", systemImage: "lock.doc.fill")
                            .font(.headline)
                        Spacer()
                        Text("NOT EXPORTED")
                            .font(.caption2.monospaced().weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.orange.opacity(0.2), in: Capsule())
                    }

                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
                            if let full = vm.fullVaultSummary {
                                ForEach(full.visible_entries) { entry in
                                    HStack(alignment: .top) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("[\(entry.occurred_date)] \(entry.title) (\(entry.duration_minutes)m)")
                                                .font(.callout.weight(.medium))
                                            if !entry.notes_md.isEmpty {
                                                Text(entry.notes_md)
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        Spacer()
                                        if entry.exclude_from_export {
                                            Label("PRIVATE • EXCLUDED", systemImage: "eye.slash.fill")
                                                .font(.caption2.weight(.bold))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 3)
                                                .background(.red.opacity(0.18), in: Capsule())
                                                .accessibilityLabel("Private item excluded from export")
                                        } else {
                                            Label("INCLUDED", systemImage: "checkmark.circle")
                                                .font(.caption2.weight(.semibold))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 3)
                                                .background(.green.opacity(0.18), in: Capsule())
                                                .accessibilityLabel("Public item included in export")
                                        }
                                    }
                                    .padding(8)
                                    .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 6))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(8)
                    .background(.background, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.separator, lineWidth: 1))
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label("REDACTED_EXPORT_OUTPUT (Exact Shareable Output)", systemImage: "doc.badge.checkmark")
                            .font(.headline)
                        Spacer()
                        Text("ZERO PRIVATE NARRATIVES")
                            .font(.caption2.monospaced().weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.green.opacity(0.2), in: Capsule())
                    }

                    ScrollView {
                        Text(vm.redactedExportPreviewMarkdown)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                    }
                    .background(.background, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.separator, lineWidth: 1))
                    .accessibilityLabel("Redacted export Markdown output preview")
                }
            }
            .frame(minHeight: 360)

            if let status = exportStatusText {
                Label(status, systemImage: "checkmark.seal.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            HStack(spacing: 12) {
                Button {
                    vm.copyRedactedMarkdownToClipboard()
                    exportStatusText = "Copied redacted Markdown to macOS Clipboard."
                } label: {
                    Label("Copy Redacted Markdown", systemImage: "doc.on.clipboard")
                }
                .accessibilityLabel("Copy redacted Markdown output to clipboard")

                Picker("Format", selection: $selectedExportFormat) {
                    Text("Markdown (.md)").tag("markdown")
                    Text("HTML (.html)").tag("html")
                    Text("PDF (.pdf)").tag("pdf")
                    Text("JSON (.json)").tag("json")
                }
                .frame(width: 210)
                .accessibilityLabel("Select export file format")

                Button {
                    saveRedactedExportViaPanel()
                } label: {
                    Label("Export File...", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("Save redacted report to disk")

                Spacer()

                Button("Done") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Close export preview")
            }
        }
        .padding(18)
        .frame(minWidth: 920, minHeight: 540)
    }

    private func saveRedactedExportViaPanel() {
        let ext: String
        switch selectedExportFormat {
        case "html": ext = "html"
        case "pdf": ext = "pdf"
        case "json": ext = "json"
        default: ext = "md"
        }

        let panel = NSSavePanel()
        panel.nameFieldStringValue = "ptt-\(vm.reviewHorizon)-summary.\(ext)"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let destURL = panel.url {
            do {
                let pStart: String? = (vm.reviewHorizon == "weekly" || vm.reviewHorizon == "monthly") ? vm.reviewPeriodStart : nil
                let pEnd: String? = (vm.reviewHorizon == "weekly" || vm.reviewHorizon == "monthly") ? vm.reviewPeriodEnd : nil
                let qParam: Int? = (vm.reviewHorizon == "quarterly") ? vm.reviewQuarter : nil
                let res = try vm.container.reports.exportReport(
                    cycleID: vm.selectedCycleID,
                    horizon: vm.reviewHorizon,
                    periodStart: pStart,
                    periodEnd: pEnd,
                    quarter: qParam,
                    viewMode: "redacted_export",
                    includeUnlistedReconciliationLine: vm.includeUnlistedReconciliationLine,
                    format: selectedExportFormat,
                    outputPath: destURL.path
                )
                exportStatusText = "Saved \(res.format.uppercased()) (\(res.byte_size) bytes) to \(res.output_path)"
            } catch {
                exportStatusText = "Export failed: \(error.localizedDescription)"
            }
        }
    }
}
