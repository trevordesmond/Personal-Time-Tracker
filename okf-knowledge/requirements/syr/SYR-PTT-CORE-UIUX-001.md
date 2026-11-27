---
document_type: requirement
id: SYR-PTT-CORE-UIUX-001
layer: SYR
product: PTT
feature: CORE
type: UIUX
number: "001"
title: "Gate 1b UI State Contract for Dual-Surface Synchronization, Keyboard Capture & Notification States"
status: approved
priority: High
owner: "UI/UX Lead"
upstream:
  - CAP-PTT-CORE-UIUX-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-USE-001
  - NFR-PTT-CORE-ACC-001
linked_adrs:
  - ADR-002
linked_questions:
  - Q-SRQ-001
  - Q-SRQ-005
  - Q-UIUX-001
parameters:
  surface_modes:
    - "MENU_BAR_QUICK_CAPTURE"
    - "DESKTOP_WORKSPACE"
  quick_capture_tabs:
    - "QUICK_LOG"
    - "LIVE_TIMER"
    - "FAST_CHALLENGE"
  notification_states:
    - "DISABLED_SILENT"
    - "SCHEDULED_DAILY_LOG"
    - "SCHEDULED_WEEKLY_REFLECTION"
acceptance_criteria:
  - id: SYR-PTT-CORE-UIUX-001-AC01
    statement: "Mutations committed in MENU_BAR_QUICK_CAPTURE (work log saved, live timer started/stopped, or fast challenge logged) immediately propagate to DESKTOP_WORKSPACE views backed by the same vault without requiring manual window refresh or application restart."
  - id: SYR-PTT-CORE-UIUX-001-AC02
    statement: "MENU_BAR_QUICK_CAPTURE opens with keyboard focus placed in the summary input field and allows tabbing sequentially through primary category, duration/timer toggle, optional goal tags, and keyboard submit (Command+Return or Return) plus Escape dismissal."
  - id: SYR-PTT-CORE-UIUX-001-AC03
    statement: "When a Live Focus Timer is in RUNNING or SLEEP_IDLE_RECOVERY_PENDING state, the menu-bar indicator displays an explicit active or attention-needed badge so forgotten timers are immediately visible across macOS spaces."
  - id: SYR-PTT-CORE-UIUX-001-AC04
    statement: "Notification scheduling defaults to DISABLED_SILENT; enabling SCHEDULED_DAILY_LOG or SCHEDULED_WEEKLY_REFLECTION fires local macOS notifications strictly at user-chosen days/times and suppresses duplicate alerts if the user has already logged an entry or completed the weekly reflection for that window."
---

# SYR-PTT-CORE-UIUX-001: Gate 1b UI State Contract for Dual-Surface Synchronization, Keyboard Capture & Notification States

## Statement

The desktop presentation layer shall synchronize live vault state instantaneously between the menu-bar / global-shortcut quick-capture surface and the full desktop workspace, enforce keyboard-first focus and submission order, surface active/idle-pending timer badges in the macOS menu bar, and govern local habit notifications via explicit silent-by-default scheduling states.

## Gate 1b (UI/UX Readiness) Contract

Approved by `UI/UX Lead` so engineering agents never invent intrusive reminder cadence, mouse-only capture dialogs, or desynchronized dual-window states.

## Traceability Links

- **Upstream Capability:** [[CAP-PTT-CORE-UIUX-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-USE-001]], [[NFR-PTT-CORE-ACC-001]]
- **Governing ADRs:** [[ADR-002-target-stack-swiftui-and-multi-stack-isolation|ADR-002]]
- **Approved Clarifications:** [[clarification-ledger#Q-SRQ-001]], [[clarification-ledger#Q-SRQ-005]], [[clarification-ledger#Q-UIUX-001]]
