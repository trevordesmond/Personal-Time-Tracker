---
document_type: requirement
id: SRQ-PTT-CORE-ACC-001
layer: SRQ
product: PTT
feature: CORE
type: ACC
number: "001"
title: "Keyboard-First Entry & Native macOS Accessibility Support"
status: approved
priority: High
owner: "UI/UX Lead"
upstream:
  - BRQ-PTT-CORE-BUS-001
  - BRQ-PTT-CORE-RISK-001
downstream:
  - CAP-PTT-CORE-UIUX-001
constrained_by: []
linked_questions:
  - Q-DOM-007
  - Q-SRQ-001
acceptance_criteria:
  - id: SRQ-PTT-CORE-ACC-001-AC01
    statement: "Core capture workflows—entering a summary, selecting a primary category, linking goals, setting effort duration, and saving—can be completed entirely via keyboard navigation without requiring pointer interaction."
  - id: SRQ-PTT-CORE-ACC-001-AC02
    statement: "Interactive controls, charts, status badges, and summary tables expose accessible labels, focus order, and non-color-only visual cues compatible with macOS VoiceOver and system Light/Dark/High-Contrast appearances."
---

# SRQ-PTT-CORE-ACC-001: Keyboard-First Entry & Native macOS Accessibility Support

## Statement

`PTT` shall support keyboard-complete capture and navigation workflows alongside macOS system appearance and assistive-technology conventions so that engineers and general staff can operate the tool rapidly and inclusively.

## Stakeholder Context

For keyboard-centric engineers as well as users relying on macOS accessibility features (VoiceOver, high contrast, reduced motion, scalable typography), mouse-only forms create unnecessary friction or barriers. Keyboard-first quick capture directly reinforces low-friction daily adoption.

## Traceability Links

- **Upstream Business Requirements:** [[BRQ-PTT-CORE-BUS-001]], [[BRQ-PTT-CORE-RISK-001]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-007]], [[clarification-ledger#Q-SRQ-001]]
