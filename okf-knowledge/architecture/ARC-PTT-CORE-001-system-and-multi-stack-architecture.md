---
document_type: architecture_view
id: ARC-PTT-CORE-001
title: "Personal Time Tracker System Context, Container Topology, Domain Model & Multi-Stack Boundary"
status: Approved
owner: "Architect"
linked_adrs:
  - ADR-001
  - ADR-002
  - ADR-003
  - ADR-004
  - ADR-005
linked_requirements:
  - CAP-PTT-CORE-UIUX-001
  - CAP-PTT-CORE-DATA-001
  - CAP-PTT-CORE-INT-001
  - CAP-PTT-TIMELOG-SVC-001
  - CAP-PTT-GOALS-SVC-001
  - CAP-PTT-CHAL-SVC-001
  - CAP-PTT-FDBK-SVC-001
  - CAP-PTT-REPORT-DATA-001
---

# ARC-PTT-CORE-001: System Context, Container Topology, Domain Model & Multi-Stack Boundary

## 1. Control-Plane vs. Pluggable Stack Topology (C4 Context & Multi-Stack View)

Per [ADR-002](../adr/ADR-002-target-stack-swiftui-and-multi-stack-isolation.md) and [ADR-005](../adr/ADR-005-implementation-agnostic-sdet-contract-and-headless-cli.md), the **OKF Control Plane** and **SDET Contract Verifier** sit strictly above stack-specific application implementations:

```mermaid
flowchart TB
    subgraph ControlPlane["OKF Canonical Control Plane (okf-knowledge/ & tools/)"]
        Reqs["Layered Specs\nBRQ -> SRQ -> CAP -> SYR / NFR"]
        Ledger["Clarification Ledger\n(OPEN / PROVISIONAL / APPROVED)"]
        GateRunner["tools/pipeline_gate_runner.py\n(Nomenclature, Symmetry, Stack-Leak Lint)"]
        Manifest["sdet-requirements-manifest.json\n(Stack-Agnostic Verification Contract)"]
        Reqs --> GateRunner
        Ledger --> GateRunner
        GateRunner --> Manifest
    end

    subgraph SDET["Independent Black-Box SDET Suite (tests/sdet-contract/)"]
        Verifier["Contract Test Runner\n(Verifies AC-## via ptt-cli, SQLite & Exports)"]
    end

    subgraph Implementations["Swappable macOS Stack Implementations (apps/*)"]
        SwiftApp["Target #1: apps/macos-swiftui/\n(Native Swift + SwiftUI + Swift Charts)"]
        AltApp["Optional Demo Stack: apps/macos-electron/ or apps/macos-tauri/\n(Alternative Stack Implementing Identical Contract)"]
    end

    subgraph LocalTrustBoundary["User's Local macOS Machine (Zero Cloud Egress)"]
        Vault[("Local Vault Directory\nptt-vault.sqlite (WAL) + attachments/")]
        LocalLLM["Optional Local LLM Runtime\nOllama (127.0.0.1) or Apple Foundation Models"]
        Exports["User-Curated Exports\n(Redacted Markdown / PDF / HTML / JSON / CSV)"]
    end

    Manifest --> Verifier
    Verifier -->|Black-Box CLI & Vault Checks| SwiftApp
    Verifier -.->|Identical Parity Checks| AltApp
    SwiftApp <--> Vault
    AltApp <-.-> Vault
    SwiftApp <-->|Loopback / On-Device Only| LocalLLM
    SwiftApp -->|Side-by-Side Redaction Preview| Exports
```

---

## 2. Internal Container & Module Architecture (Per Application Implementation)

Every `apps/<stack>/` implementation organizes its internal containers around six clean boundaries mapping 1-to-1 with the `CAP` layer:

```mermaid
flowchart LR
    subgraph UISurfaces["macOS Presentation Surfaces (CAP-PTT-CORE-UIUX-001)"]
        MenuBar["Menu Bar Popover & Global Hotkey\n(Quick Log, Live Timer, Fast Challenge)"]
        MainWin["Desktop Workspace Window\n(Goals, Analytics, Reflections, Side-by-Side Export Preview)"]
        Notif["Opt-In Notification Scheduler\n(User-Scheduled Habit & Reflection Nudges)"]
    end

    subgraph DomainCore["Deterministic Domain Services & Headless CLI"]
        CLI["Headless Contract Adapter (ptt-cli)"]
        TimeSvc["Work & Timer Service\n(Single Category, Idle/Sleep Recovery)"]
        GoalSvc["Fiscal Cycle & Goal Engine\n(Revisions, Health, Multi-Goal Links, Unplanned Sub-Types)"]
        ChalFdbkSvc["Challenge & Feedback Service\n(Impact Metrics, Gap->Goal Promotion, Privacy Flags)"]
        ReportSvc["Aggregation & Redaction Engine\n(Weekly/Monthly/Quarterly/Year-End + Unlisted Work Math)"]
        CoachAdapter["LocalCoachingProvider Adapter\n(Disabled | Ollama 127.0.0.1 | Apple Foundation Models)"]
    end

    subgraph Storage["Local Vault Persistence (CAP-PTT-CORE-DATA-001)"]
        SQLite[("ptt-vault.sqlite\n(WAL + Foreign Keys)")]
        AttachDir[("attachments/\n(SHA-256 Managed Copies)")]
    end

    MenuBar --> TimeSvc
    MenuBar --> ChalFdbkSvc
    MainWin --> TimeSvc
    MainWin --> GoalSvc
    MainWin --> ChalFdbkSvc
    MainWin --> ReportSvc
    MainWin --> CoachAdapter
    CLI --> TimeSvc
    CLI --> GoalSvc
    CLI --> ChalFdbkSvc
    CLI --> ReportSvc
    TimeSvc --> SQLite
    TimeSvc --> AttachDir
    GoalSvc --> SQLite
    ChalFdbkSvc --> SQLite
    ChalFdbkSvc --> AttachDir
    ReportSvc --> SQLite
    CoachAdapter -->|Non-Destructive Drafts| SQLite
```

---

## 3. Canonical Domain Entity Model

```mermaid
erDiagram
    PERFORMANCE_CYCLE ||--o{ GOAL : contains
    GOAL ||--o{ GOAL_REVISION : tracks_history
    GOAL ||--o{ GOAL_MILESTONE : defines
    CATEGORY ||--o{ WORK_ENTRY : primary_category_for
    UNPLANNED_SUBTYPE ||--o{ WORK_ENTRY : classifies_non_goal
    WORK_ENTRY ||--o{ GOAL_EVIDENCE_LINK : evidences
    GOAL ||--o{ GOAL_EVIDENCE_LINK : supported_by
    WORK_ENTRY ||--o{ ATTACHMENT_REF : includes
    CHALLENGE ||--o{ GOAL : impacts_or_spawns
    CHALLENGE }o--o| WORK_ENTRY : encountered_during
    FEEDBACK_ENTRY }o--o{ GOAL : validates_or_coaches
    FEEDBACK_ENTRY ||--o{ ATTACHMENT_REF : includes
    REFLECTION_CHECKIN }o--|| PERFORMANCE_CYCLE : belongs_to
    AI_DRAFT_SUGGESTION }o--|| REFLECTION_CHECKIN : assists_non_destructively
```

### Key Architectural Invariants
1. **Zero Effort Double-Counting (`Q-BUS-001`):** `WORK_ENTRY.duration_minutes` belongs to exactly one `CATEGORY` (`primary_category_id NOT NULL`). Linking a `WORK_ENTRY` to $N$ goals via `GOAL_EVIDENCE_LINK` never multiplies total logged hours in category or period totals.
2. **Auditable Goal Evolution (`Q-DOM-004`):** Mid-cycle edits to a `GOAL` append an immutable `GOAL_REVISION` snapshot rather than overwriting prior goal definitions, preserving historical alignment context for year-end reviews.
3. **Self-Contained Attachments (`Q-SRQ-007`):** Adding a file or screenshot copies the artifact into `<vault>/attachments/<sha256>-<sanitized_name>` and records metadata in `ATTACHMENT_REF`.
4. **Redaction Reconciliation (`Q-BUS-005`, `Q-UIUX-002`):** Entries, challenges, and feedback carry `exclude_from_export BOOLEAN`. Redacted export views strip private narratives/titles while preserving true primary-category hour totals and optionally emitting an anonymized `Private / Unlisted Work (Xh)` reconciliation summary row.
5. **Loopback / On-Device AI Sandboxing (`ADR-004`):** `LocalCoachingProvider` rejects non-loopback network endpoints and writes generated text solely to `AI_DRAFT_SUGGESTION`, never mutating user-authored tables.
