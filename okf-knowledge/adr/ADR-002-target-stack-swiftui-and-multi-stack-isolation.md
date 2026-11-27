---
document_type: adr
adr_id: ADR-002
title: "Select Native Swift & SwiftUI as Primary macOS Stack with Multi-Stack Control-Plane Isolation"
date: "2026-11-27"
status: Accepted
owner: "Architect"
linked_questions:
  - Q-ARC-001
  - Q-ARC-004
  - Q-SRQ-001
linked_requirements:
  - CAP-PTT-CORE-UIUX-001
---

# ADR-002: Select Native Swift & SwiftUI as Primary macOS Stack with Multi-Stack Control-Plane Isolation

## Metadata

- **ADR ID:** ADR-002
- **Title:** Select Native Swift & SwiftUI as Primary macOS Stack with Multi-Stack Control-Plane Isolation
- **Date:** 27 November 2026
- **Status:** Accepted
- **Owner:** Architect

## Context

`Personal Time Tracker (PTT)` targets macOS with a dual-surface UX (`SRQ-PTT-CORE-UIUX-001`): a lightweight Menu Bar / global hotkey quick-capture popover alongside a full Desktop Window workspace featuring rich visual charts, PDF/HTML/Markdown exports, VoiceOver accessibility, and optional local LLM integration.

Beyond delivering the tool itself, this repository serves as an **AI-PIPELINE multi-role reference project** where different engineers or coding agents may implement—or reimplement—the exact same approved requirements using alternative technology stacks (such as Electron + TypeScript/React or Tauri v2 + Rust) and prove behavioral equivalence.

## Options Considered

1. **Native Swift & SwiftUI (`MenuBarExtra`, `Swift Charts`, `AppKit` bridges, `Swift Testing`)**
   - *Pros:* Zero runtime bundle bloat, native macOS Menu Bar & global hotkey ergonomics, first-class VoiceOver/Appearance integration, native PDF rendering, direct access to Apple Foundation Models on macOS 26+, and Swift toolchain pre-installed on macOS developer machines.
   - *Cons:* macOS/Apple-ecosystem specific.
2. **Electron + TypeScript / React**
   - *Pros:* Familiar web UI stack, broad npm ecosystem, cross-OS portability if ever needed.
   - *Cons:* Large Chromium memory/disk footprint for an always-running Menu Bar utility.
3. **Tauri v2 (Rust + TypeScript / React)**
   - *Pros:* Smaller footprint than Electron via macOS `WKWebView`; strong Rust backend safety.
   - *Cons:* Requires Rust/Cargo toolchain installation and dual-language bridge maintenance.

## Decision

1. **Primary Implementation Stack (`apps/macos-swiftui/`):** Adopt **Native Swift & SwiftUI** as Primary Target Stack #1, isolated strictly inside `apps/macos-swiftui/`.
2. **Strict Control-Plane Stack Isolation (`Q-ARC-004`):** Canonical requirements (`BRQ`, `SRQ`, `CAP`, `SYR`, `NFR`) in `okf-knowledge/requirements/` **must remain 100% stack-agnostic**. Framework-specific identifiers (`SwiftUI`, `MenuBarExtra`, `Electron`, `React`, `Tauri`) are prohibited in requirement statements and acceptance criteria; `tools/pipeline_gate_runner.py` enforces this deterministically.
3. **Multi-Stack Coexistence Convention:** Alternative stack implementations (for future migrations or side-by-side AI-PIPELINE demos) shall live in sibling directories under `apps/<stack-id>/` (e.g., `apps/macos-electron/`, `apps/macos-tauri/`), governed by their own stack ADR while targeting the identical `CAP`/`SYR`/`NFR` and SDET contract.

## Consequences

- **Positive:** Users get a lightweight, truly native macOS desktop + Menu Bar app in `apps/macos-swiftui/`.
- **Positive:** Multiple teams or agents can build competing stack implementations in parallel from the same `okf-knowledge/` vault without rewriting a single requirement or SDET test.
