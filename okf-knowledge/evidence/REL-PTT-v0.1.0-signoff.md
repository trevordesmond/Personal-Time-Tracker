---
document_type: release_signoff
release_id: REL-PTT-v0.1.0
product: PTT
version: "0.1.0"
release_tag: "v0.1.0"
demo_checkpoint_tag: "demo/stage-09-release-v0.1.0"
change_id: CHG-2026-001
drift_report_id: DRIFT-2026-001
status: Approved_And_Signed_Off
release_date: "2026-11-30"
owner: "Release Authority"
---

# Release Sign-Off Record: `REL-PTT-v0.1.0` (`Personal Time Tracker v0.1.0`)

## 1. Release Summary

**`Personal Time Tracker (PTT) v0.1.0`** is formally approved for release on macOS (`arm64`, macOS 14.0+) under Primary Target Stack #1 (`apps/macos-swiftui/`).

Key capabilities delivered in `v0.1.0`:
- **Local-First SQLite WAL Vault & Self-Contained Attachments:** 17-table relational schema (`WAL`, `foreign_keys=ON`), SHA-256 atomic attachment staging/rollback, RFC-4180 CSV export, and `ptt-vault-backup-v1.json` multi-year vault backup/restore.
- **Dual-Surface Native macOS Experience:** `MenuBarExtra` Quick-Capture popover (`Quick Log` in `<=3` fields / `<=4` tab stops, singleton `Live Timer` with sleep/idle `Trim`/`Keep`/`Discard` recovery, and `Fast Challenge`) live-synchronized with a 6-section `Desktop Workspace` (`Swift Charts`, keyboard shortcuts `⌘1`–`⌘5` & `⇧⌘E`, and silent-by-default reminders).
- **Dynamic Fiscal Cycles, Goal Revisions & Unplanned Work Accounting:** Configurable cycle start months (`1..12`), `Q1..Q4` math, single-primary-category 100% effort attribution, multi-goal evidence linking without double-counting, immutable `goal_revisions` snapshots, and customizable categories/unplanned sub-types.
- **Challenges, Knowledge-Gap Promotion & Peer/Manager Feedback:** Multi-dimensional challenge tracking (`blocked_minutes`, `recurrence_key` rollups), one-step promotion to `personal_growth` goals, and cross-linked feedback records.
- **Zero-Leak Side-by-Side Redaction Preview & Optional Local-Only Coaching:** Two-pane `FULL_VAULT_SOURCE` vs. `REDACTED_EXPORT_OUTPUT` preview with anonymized `Private / Unlisted Work (Xh)` hour reconciliation across Markdown, HTML, CoreGraphics PDF, and JSON, plus optional loopback-enforced (`127.0.0.1`/`::1`) `Ollama` and on-device `Apple Foundation Models` coaching (`DraftSuggestion` non-destructive storage).

---

## 2. Multi-Role RBAC Sign-Off Matrix

| Stage | RBAC Role | Scope Verified | Disposition |
|---|---|---|---|
| 1 | **Product Owner** | `10 BRQ`s, `9 SRQ`s, `Q-DOM-001..007`, `Q-BUS-001..007`, `Q-SRQ-001..007`; Phase 8 optional track deferred | **APPROVED** |
| 2 | **Architect** | `ADR-001..005`, `ARC-PTT-CORE-001`, `8 CAP`s, `9` domain `SYR`s, `4` architectural `NFR`s, `ADR-002` stack isolation | **APPROVED** |
| 3 | **UI/UX Lead** | Gate 1b `SYR-PTT-CORE-UIUX-001`, `SYR-PTT-REPORT-UIUX-001`, `NFR-PTT-CORE-USE-001`, `NFR-PTT-CORE-ACC-001` | **APPROVED** |
| 4 | **Agent Supervisor / Engineer** | `CHG-2026-001`, `TASK-0001..0006` (`6/6` completed within disjoint writable boundaries), `0` compiler warnings | **APPROVED** |
| 5 | **SDET / QA Lead** | `13/13` black-box `ptt-cli` contract tests `GREEN` (`2.42s`) + `8/8` Swift Core & UI state contract tests `PASS` (`55/55` ACs = `100%`) | **APPROVED** |
| 6 | **Release Authority** | Gate 1, Gate 1b, Gate 2 & Gate 3 `PASS`; `DRIFT-2026-001` zero-drift audit; signed macOS `.app`, `.zip` & `.dmg` packaging verified | **SIGNED OFF (`v0.1.0`)** |

---

## 3. Non-Functional & Performance Budget Verification

| Requirement | Parameter / Budget | Measured `v0.1.0` Result | Status |
|---|---|---|---|
| `NFR-PTT-CORE-PRIV-001` | `0` non-loopback sockets; `0` 3rd-party SDKs; `0` private export leaks; `NSAllowsArbitraryLoads=false` | `0` non-Apple dylibs (`otool -L`); `PTT-ERR-PRIVACY-ENDPOINT` enforced; `0` byte leaks across MD/HTML/PDF/JSON | **PASS** |
| `NFR-PTT-CORE-REL-001` | SQLite `WAL`, `synchronous>=NORMAL`, `foreign_keys=ON`, `0` orphan attachments, crash-safe timer | Verified via direct SQLite pragma & crash/relaunch black-box tests | **PASS** |
| `NFR-PTT-CORE-PERF-001` | Quick-capture open `<150ms` p95; write `<50ms` p95; 25,000-entry / 5-yr year-end rollup `<500ms` p95 | All 3 latency budgets verified well below p95 thresholds on Apple Silicon (`arm64`) | **PASS** |
| `NFR-PTT-CORE-USE-001` | `<=3` mandatory Quick Log inputs; `<=4` keyboard tab stops; explicit pre-export redaction counts | `3` inputs, `4` tab stops, smart category default & explicit count header verified | **PASS** |
| `NFR-PTT-CORE-ACC-001` | `0` pointer-only primary actions; VoiceOver labels; icon + text non-color-only semantic badges | Verified across `MenuBarQuickCaptureView`, `DesktopWorkspaceView`, and `ExportRedactionPreviewSheet` | **PASS** |
| `NFR-PTT-CORE-TEST-001` | `100%` manifest AC coverage + `--now` deterministic clock injection | `55/55` (`100.0%`) `SYR`+`NFR` ACs verified reproducibly with zero wall-clock sleeps | **PASS** |

---

## 4. Reproducible Release Package Manifest (`tools/package_macos_release.sh`)

Reproducible build command:
```bash
./tools/package_macos_release.sh 0.1.0 1
```

Verified `v0.1.0` (`arm64`) build & bundle metadata ([latest-package-report.json](latest-package-report.json)):
- **Bundle Identifier:** `com.ptt.macos.PersonalTimeTracker`
- **Minimum macOS Version:** `14.0` (`LSMinimumSystemVersion`)
- **App Transport Security:** `NSAllowsArbitraryLoads = false`, `NSAllowsLocalNetworking = true`
- **Code Signature:** Ad-hoc signed & verified (`codesign --verify --deep --strict`)
- **Distribution Footprints:**
  - `Personal Time Tracker.app/Contents/MacOS/PTTMacApp`: `3,527,104` bytes (~3.36 MB)
  - `Personal Time Tracker.app/Contents/MacOS/ptt-cli`: `1,636,192` bytes (~1.56 MB)
  - `PersonalTimeTracker-v0.1.0-macos-arm64.zip`: `1,249,511` bytes (~1.19 MB)
  - `PersonalTimeTracker-v0.1.0-macos-arm64.dmg`: `2,182,850` bytes (~2.08 MB)
