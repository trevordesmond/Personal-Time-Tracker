---
document_type: requirement
id: NFR-PTT-CORE-ACC-001
layer: NFR
product: PTT
feature: CORE
type: ACC
number: "001"
title: "Keyboard-Only Operability, Screen-Reader Label Completeness & Appearance Contrast"
status: approved
priority: High
owner: "UI/UX Lead"
upstream: []
downstream: []
constrains:
  - CAP-PTT-CORE-UIUX-001
  - SYR-PTT-CORE-UIUX-001
  - SYR-PTT-GOALS-UIUX-001
  - SYR-PTT-REPORT-UIUX-001
linked_adrs:
  - ADR-002
linked_questions:
  - Q-DOM-007
  - Q-SRQ-001
parameters:
  min_wcag_text_contrast_ratio: 4.5
  pointer_only_primary_actions_allowed: 0
acceptance_criteria:
  - id: NFR-PTT-CORE-ACC-001-AC01
    statement: "Zero primary actions across quick capture, goal management, challenge/feedback logging, reflection prompts, and export preview require mouse/trackpad pointer interaction (0 pointer-only primary actions)."
  - id: NFR-PTT-CORE-ACC-001-AC02
    statement: "All interactive controls expose non-empty accessibility labels/roles to macOS VoiceOver, goal health and AI draft badges pair color with explicit text/icon tokens, and text elements maintain >= 4.5:1 contrast across Light, Dark, and Increased-Contrast system appearances."
---

# NFR-PTT-CORE-ACC-001: Keyboard-Only Operability, Screen-Reader Label Completeness & Appearance Contrast

## Statement

`PTT` shall maintain zero pointer-only primary workflows, expose complete macOS VoiceOver labels and non-color-only semantic tokens on all status/redaction/AI badges, and meet a `>= 4.5:1` text contrast budget across Light, Dark, and High-Contrast system modes.

## Traceability Links

- **Constrains:** [[CAP-PTT-CORE-UIUX-001]], [[SYR-PTT-CORE-UIUX-001]], [[SYR-PTT-REPORT-UIUX-001]]
- **Governing ADRs:** [[ADR-002-target-stack-swiftui-and-multi-stack-isolation|ADR-002]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-007]], [[clarification-ledger#Q-SRQ-001]]
