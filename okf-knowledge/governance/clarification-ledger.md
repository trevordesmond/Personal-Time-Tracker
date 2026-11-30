---
document_type: clarification_ledger
status: active
last_updated: "2026-11-30"
authority: "AI-First-Development-CI-CD-Pipeline-Proposal-v2.md"
---

# Clarification & Decision Ledger (`OPEN` / `PROVISIONAL` / `APPROVED`)

> **Gate Policy (Fail-Closed):** Any requirement (`BRQ`, `SRQ`, `CAP`, `SYR`, `NFR`) or task packet (`TASK-####`) linked to a clarification item in `open` or `provisional` state is flagged by the Readiness Gate. Agents **must not** invent business rules to resolve open questions without stakeholder approval.

## State Definitions

| State | Meaning | Pipeline Gate Impact |
|---|---|---|
| `open` | Unanswered question; requires stakeholder/architect input | **HARD BLOCK** at Gate 1 (Readiness) & Gate 2 (Task Handoff) |
| `provisional` | Working assumption used to scaffold structure/interfaces | **WARNING / GATE HOLD** until accountable RBAC owner promotes to `approved` |
| `approved` | Accountable owner has signed off | **PASS** — unblocks downstream requirement elaboration and task packets |

---

## Active Clarification Items

```yaml
clarifications:
- id: Q-DOM-001
  category: Business & Domain Scope
  status: approved
  owner: Product Owner
  linked_artifacts:
  - ADR-001
  - BRQ-PTT-CORE-BUS-001
  - BRQ-PTT-REPORT-BUS-001
  - BRQ-PTT-REPORT-BUS-002
  question: What are the official Nomenclature v2 product identity and feature domain
    codes for this macOS desktop application?
  answer: Product name is Personal Time Tracker with short code PTT. Feature domain
    codes are CORE, GOALS, TIMELOG, CHAL, FDBK, and REPORT.
  why_it_matters: Required by Nomenclature v2 to mint immutable BRQ/SRQ/CAP/SYR/NFR
    identifiers.
- id: Q-DOM-002
  category: Governance & Vault Layout
  status: approved
  owner: Product Owner
  linked_artifacts:
  - ADR-001
  question: How should requirements and governance artifacts be structured in the repository?
  answer: Mirror the AI-PIPELINE okf-knowledge/ vault structure (governance registry,
    clarification ledger, ADRs, and layered requirements directories).
  why_it_matters: Ensures full compatibility with OKF navigation and deterministic
    pipeline gate validation.
- id: Q-DOM-003
  category: Ownership, Privacy & Feedback Scope
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-CORE-POL-001
  - BRQ-PTT-FDBK-BUS-001
  question: Who owns the recorded data, and how does peer or manager input enter the
    tool?
  answer: Strictly a private, individual-owned, local-first tool by default (user curates
    what summaries are exported/shared), with dedicated capacity for the user to manually
    record feedback received from peers or management.
  why_it_matters: Protects psychological safety so users honestly record knowledge gaps,
    challenges, and non-goal work while still capturing external performance evidence.
- id: Q-DOM-004
  category: Goal Lifecycle
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-GOALS-BUS-001
  - BRQ-PTT-GOALS-BUS-002
  question: Are annual goals static across the year or can they evolve?
  answer: Dynamic goal lifecycle — supports assigned annual baseline goals, mid-year
    evolution (reprioritization, additions, retirements, scope shifts), and self-directed
    personal/learning growth goals.
  why_it_matters: Real-world priorities shift mid-year; freezing goals in January causes
    year-end goal alignment distortion.
- id: Q-DOM-005
  category: Time & Evidence Capture Philosophy
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-CORE-BUS-001
  - BRQ-PTT-CORE-RISK-001
  - BRQ-PTT-TIMELOG-BUS-001
  question: Should time and work capture enforce strict timesheet accounting or low-friction
    evidence logging?
  answer: Low-friction and educational by default (meaningful work evidence + approximate
    effort blocks), while allowing users to opt into greater granularity based on personal
    preference.
  why_it_matters: Balances daily habit sustainability against power users who want detailed
    time slicing.
- id: Q-DOM-006
  category: Challenge Tracking Value
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-CHAL-BUS-001
  question: Should logged challenges (technical outages, knowledge gaps, communication
    friction) serve retrospective review context, proactive follow-up, or both?
  answer: Both — provide retrospective context for goal trade-offs during reviews AND
    drive proactive action (surfacing recurring systemic blockers and turning knowledge
    gaps into personal growth actions).
  why_it_matters: Shapes whether challenges are passive notes or first-class trackable
    items with trends and follow-through.
- id: Q-DOM-007
  category: Target User Persona
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-CORE-BUS-001
  - BRQ-PTT-TIMELOG-BUS-001
  question: Who is the primary target user group for Personal Time Tracker?
  answer: Primarily software engineers and technical staff, while keeping taxonomy and
    workflows general/customizable enough for any staff role.
  why_it_matters: Guides default category examples (e.g., technical, project, meetings,
    social, server outages) without locking out non-engineering users.
- id: Q-BUS-001
  category: Goal & Time Attribution Rules
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-GOALS-BUS-002
  - BRQ-PTT-TIMELOG-BUS-001
  question: Can a single logged work item contribute evidence/time to multiple goals
    simultaneously (e.g., advancing a delivery goal while also fulfilling a personal
    learning goal), and if so, how should effort totals avoid double-counting in summaries?
  answer: Each logged work item is recorded against exactly one primary category so
    category and total time accounting never double-counts effort, while its evidence
    can link to zero, one, or multiple goals simultaneously.
  why_it_matters: Guarantees 100%-consistent time totals across categories while allowing
    a single deliverable to evidence both formal delivery goals and personal growth
    goals.
- id: Q-BUS-002
  category: Non-Goal Work Classification
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-GOALS-BUS-002
  - BRQ-PTT-REPORT-BUS-001
  question: Should work outside assigned goals simply be 'unlinked to any goal', or
    should PTT distinguish types of non-goal work (e.g., Keep-the-Lights-On / Operational,
    Ad-Hoc Interruptions, Mentoring / Citizenship, Administrative Overhead)?
  answer: Yes — categorize unplanned/non-goal work with optional sub-types (unlinked
    by default for low friction, with tags such as Operational/KTLO, Mentoring/Citizenship,
    Ad-Hoc Interruption, and Admin, plus user-customizable unplanned buckets).
  why_it_matters: Distinguishes high-value unplanned contributions (mentoring, incident
    recovery) from preventable distractions during 1:1s and year-end reviews.
- id: Q-BUS-003
  category: Challenge Impact Quantification
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-CHAL-BUS-001
  - BRQ-PTT-REPORT-BUS-001
  - BRQ-PTT-REPORT-BUS-002
  question: Should logged challenges optionally quantify impact (such as blocked/lost
    time duration, recurrence count, and severity) in addition to qualitative context,
    so summaries can report total capacity lost to technical, educational, or communication
    headwinds?
  answer: Yes — challenges capture qualitative narrative by default and optionally
    record blocked/lost duration, severity, and recurrence tracking.
  why_it_matters: Enables periodic and year-end summaries to quantify capacity lost
    to technical outages, knowledge gaps, or communication bottlenecks.
- id: Q-BUS-004
  category: Review Cycle & Fiscal Calendar Boundaries
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-GOALS-BUS-001
  - BRQ-PTT-REPORT-BUS-001
  - BRQ-PTT-REPORT-BUS-002
  question: Must 'annual' and 'quarterly' reporting horizons support configurable fiscal
    or performance-cycle start dates (e.g., April-March) and multi-year history comparison,
    or assume standard calendar quarters/years?
  answer: Yes — support a configurable performance/review-year start month (defaulting
    to Jan-Dec) along with multi-year history retention and cycle-over-cycle comparison.
  why_it_matters: Many organizations run non-calendar performance cycles; aligning
    quarters and year-end windows ensures review summaries match actual appraisal periods.
- id: Q-BUS-005
  category: Curated Sharing & Redaction Policy
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-CORE-POL-001
  - BRQ-PTT-CHAL-BUS-001
  - BRQ-PTT-FDBK-BUS-001
  - BRQ-PTT-REPORT-BUS-002
  question: When generating shareable summaries for a manager or year-end review, should
    users be able to mark specific notes, challenges (e.g., sensitive communication
    friction or personal knowledge gaps), or feedback entries as 'Private / Exclude
    from Export' while preserving aggregate time totals?
  answer: Yes — support a 'Private / Exclude from Export' flag on entries, notes,
    challenges, and feedback so private narrative details are redacted from exported
    summaries while aggregate time and category totals remain intact.
  why_it_matters: Reinforces psychological safety so users can keep candid personal
    reflections in the same vault used to generate polished manager-ready reports.
- id: Q-BUS-006
  category: Educational Coaching Mechanism
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-CORE-BUS-001
  - BRQ-PTT-CORE-POL-001
  - BRQ-PTT-CORE-RISK-001
  - BRQ-PTT-REPORT-BUS-001
  - BRQ-PTT-REPORT-BUS-002
  question: At a business level, what form should the 'educational' guidance take —
    purely objective visual analytics of time/goal drift, structured periodic self-reflection
    prompts (e.g., weekly review questions), or optional local AI-assisted summarization/coaching?
  answer: All three in v1 — objective visual drift analytics, structured periodic
    reflection prompts, and optional local LLM summarization/coaching governed by
    strict local-first privacy controls.
  why_it_matters: Defines the full pedagogical model of PTT and introduces an explicit
    architectural boundary for optional on-device/local LLM integration in v1.
- id: Q-BUS-007
  category: End-User Category Customization
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-GOALS-BUS-002
  - BRQ-PTT-TIMELOG-BUS-001
  - SRQ-PTT-TIMELOG-USER-001
  - SRQ-PTT-GOALS-USER-001
  question: Can end users customize work categories and buckets beyond the shipped
    defaults?
  answer: Yes — ship sensible engineering-friendly and staff-general defaults (Meetings,
    Project-Specific, Technical, Social/Community, and unplanned sub-types), while
    allowing end users to create, rename, and organize custom category buckets.
  why_it_matters: Ensures PTT adapts naturally to diverse engineering specialties
    and non-engineering staff roles without rigid taxonomy lock-in.
- id: Q-SRQ-001
  category: macOS Interaction Surface
  status: approved
  owner: Product Owner
  linked_artifacts:
  - SRQ-PTT-CORE-UIUX-001
  - SRQ-PTT-CORE-ACC-001
  question: How should users interact with Personal Time Tracker on macOS during the
    workday?
  answer: Dual macOS surface — a lightweight Menu Bar / global hotkey quick-capture
    popover for fast in-the-flow logging plus a full Desktop Window for goal management,
    analytics, reflections, and review generation.
  why_it_matters: Minimizes context switching during deep work while providing rich
    screen real estate for periodic reviews and goal alignment.
- id: Q-SRQ-002
  category: Work Evidence Artifact Types
  status: approved
  owner: Product Owner
  linked_artifacts:
  - SRQ-PTT-TIMELOG-USER-001
  - SRQ-PTT-FDBK-USER-001
  question: What types of evidence artifacts can users attach to logged work items
    and feedback records?
  answer: Markdown notes, external URLs/links (e.g., PRs, tickets, design docs), and
    optional local file/screenshot references.
  why_it_matters: Ensures logged accomplishments carry verifiable links and artifacts
    for year-end reviews rather than bare text labels.
- id: Q-SRQ-003
  category: User-Selectable Capture Modes
  status: approved
  owner: Product Owner
  linked_artifacts:
  - SRQ-PTT-TIMELOG-USER-001
  question: Which logging modes should be available to support low friction by default
    alongside optional granularity?
  answer: Three mixable modes — Quick Log (summary + rough effort block), Detailed
    Entry (explicit time range, sub-tags, artifacts), and an optional Live Focus Timer.
  why_it_matters: Translates configurable granularity into concrete user workflows
    without forcing any user into a single rigid tracking style.
- id: Q-SRQ-004
  category: Summary Export & Data Portability Formats
  status: approved
  owner: Product Owner
  linked_artifacts:
  - SRQ-PTT-CORE-DATA-001
  - SRQ-PTT-REPORT-USER-001
  question: Which export and backup formats are required for sharing reviews and preserving
    personal data?
  answer: Markdown and direct clipboard copy (for review portals and 1:1 docs), formatted
    PDF/HTML summary reports, and open JSON/CSV full-vault data backups.
  why_it_matters: Covers immediate day-to-day sharing, formal appraisal documents,
    and long-term local data portability.
- id: Q-SRQ-005
  category: Habit & Reflection Nudges
  status: approved
  owner: Product Owner
  linked_artifacts:
  - SRQ-PTT-CORE-UIUX-001
  question: How should optional habit reminders or reflection nudges behave on macOS?
  answer: Opt-in, user-scheduled gentle macOS notifications (such as an end-of-day
    quick-log reminder or Friday weekly reflection check-in) that remain completely
    silent when disabled.
  why_it_matters: Supports habit building without interrupting deep focus or feeling
    intrusive.
- id: Q-SRQ-006
  category: Goal Progress & Health Signals
  status: approved
  owner: Product Owner
  linked_artifacts:
  - SRQ-PTT-GOALS-USER-001
  question: How do users track qualitative goal trajectory beyond accumulated hours
    and evidence count?
  answer: User-assessed goal health/status indicators (On Track, At Risk, Blocked,
    Completed, Retired) plus optional milestones alongside linked evidence.
  why_it_matters: High effort logged against a goal does not automatically mean the
    goal is healthy; explicit status signals surface blocked or at-risk goals early.
- id: Q-SRQ-007
  category: Attachment Storage Semantics
  status: approved
  owner: Product Owner
  linked_artifacts:
  - ADR-003
  - SRQ-PTT-CORE-DATA-001
  - SRQ-PTT-TIMELOG-USER-001
  - CAP-PTT-CORE-DATA-001
  question: When a user attaches a local file or screenshot as work/feedback evidence,
    should PTT copy the file into an app-managed local vault directory (self-contained
    backups, immune to ~/Downloads cleanup) or store macOS file bookmarks/paths only?
  answer: Copy attached files and screenshots into an app-managed local vault attachments
    directory so multi-year archives and vault backups remain self-contained and never
    break if source files move or are deleted.
  why_it_matters: Guarantees multi-year attachment durability and portable single-vault
    backups across machines and alternative stack implementations.
- id: Q-UIUX-001
  category: Live Timer Idle & Overlap UX
  status: approved
  owner: UI/UX Lead
  linked_artifacts:
  - SRQ-PTT-TIMELOG-USER-001
  - CAP-PTT-TIMELOG-SVC-001
  question: When using the optional Live Focus Timer, how should PTT handle forgotten/runaway
    timers (e.g., Mac sleep, idle away-from-keyboard, or overnight elapsed time) and
    starting a new timer while another is active?
  answer: Enforce at most one active timer at a time (starting a new timer automatically
    stops and saves the running timer) and present a recovery prompt after Mac sleep
    or extended idle ('Keep all time', 'Trim idle time', or 'Discard').
  why_it_matters: Prevents runaway overnight or lunch timers from corrupting category
    and goal effort analytics (Gate 1b).
- id: Q-UIUX-002
  category: Redaction Preview & Aggregate Reconciliation UX
  status: approved
  owner: UI/UX Lead
  linked_artifacts:
  - SRQ-PTT-CORE-SEC-001
  - SRQ-PTT-CORE-DATA-001
  - SRQ-PTT-REPORT-USER-001
  - CAP-PTT-REPORT-DATA-001
  question: Before exporting or copying a summary, how should the UI preview redacted
    ('Private / Exclude from Export') items and display aggregate hours when some
    supporting entries under a category or goal are redacted?
  answer: Provide a side-by-side 'Full Vault vs. Redacted Export' preview before export/copy,
    preserve full aggregate primary-category totals, and support an optional anonymized
    'Private / Unlisted Work (Xh)' reconciliation line item.
  why_it_matters: Gives users complete visual assurance over redacted exports while
    explaining any delta between visible line items and category/period totals (Gate
    1b).
- id: Q-ARC-001
  category: macOS Application Stack & Shell Architecture
  status: approved
  owner: Architect
  linked_artifacts:
  - ADR-002
  - ARC-PTT-CORE-001
  question: Which macOS application technology stack should PTT adopt for the dual
    Menu-Bar + Desktop Window architecture (e.g., native Swift/SwiftUI with Swift
    Charts vs. Tauri v2 Rust + TypeScript/React vs. Electron)?
  answer: "Adopt Native Swift & SwiftUI (MenuBarExtra, Swift Charts, native PDF/hotkey integration, Swift Testing / XCTest) as Primary Target Implementation #1 under apps/macos-swiftui/, while keeping all canonical requirements stack-agnostic."
  why_it_matters: Delivers first-class macOS ergonomics for v1 while preserving clean
    separation between the OKF control plane and stack-specific code.
- id: Q-ARC-002
  category: Local Persistence & Vault Schema Strategy
  status: approved
  owner: Architect
  linked_artifacts:
  - ADR-003
  - ARC-PTT-CORE-001
  - CAP-PTT-CORE-DATA-001
  question: Should local persistence center on an embedded SQLite database (with deterministic
    Markdown/JSON/CSV import-export) or a file-per-entry Markdown vault with a derived
    SQLite query index?
  answer: Center on an embedded SQLite database in WAL mode with strict relational
    integrity, paired with an app-managed attachments folder and deterministic, schema-versioned
    JSON/CSV/Markdown import-export.
  why_it_matters: Ensures transactional integrity for single-category/multi-goal math
    and defines a stack-portable SQLite + JSON vault format usable by any implementation.
- id: Q-ARC-003
  category: Local LLM Provider Integration Boundary
  status: approved
  owner: Architect
  linked_artifacts:
  - ADR-004
  - ARC-PTT-CORE-001
  - CAP-PTT-CORE-INT-001
  question: Which local LLM runtime interface(s) should v1 support under the strict
    local-only privacy boundary (e.g., localhost Ollama / OpenAI-compatible loopback
    API, Apple on-device Foundation Models, or a pluggable provider abstraction with
    graceful offline no-AI mode)?
  answer: "Define a pluggable LocalCoachingProvider interface defaulting to deterministic offline no-AI mode, with local-only adapters for localhost Ollama (strictly 127.0.0.1 / ::1 loopback) and Apple on-device Foundation Models (macOS 26+)."
  why_it_matters: Guarantees zero external cloud egress while supporting both open-weights
    local models via Ollama and zero-setup Apple Silicon on-device inference.
- id: Q-ARC-004
  category: Multi-Stack Reimplementability & Control-Plane Isolation
  status: approved
  owner: Architect
  linked_artifacts:
  - ADR-002
  - ADR-005
  - ARC-PTT-CORE-001
  question: How should the architecture preserve the ability for multiple engineers/agents
    to implement the same PTT requirements across different core technology stacks
    (e.g., Swift/SwiftUI vs. Electron/React vs. Tauri/Rust) with verifiable behavioral
    parity?
  answer: Enforce strict stack-agnosticism across all BRQ/SRQ/CAP/SYR/NFR specifications,
    isolate each implementation under apps/<stack-name>/, standardize the portable
    vault/export JSON & SQLite contracts, and verify every stack against okf-knowledge/sdet-contract/sdet-requirements-manifest.json
    plus a common headless CLI contract.
  why_it_matters: Enables both future stack migrations and multi-team AI-PIPELINE demos
    where competing stacks are proven equivalent against one canonical specification.
- id: Q-BUS-008
  category: Multi-Source Goal Import, Milestone Extraction & Duplicate Evolution
  status: approved
  owner: Product Owner
  linked_artifacts:
  - BRQ-PTT-GOALS-BUS-001
  - SRQ-PTT-GOALS-USER-001
  - CAP-PTT-GOALS-SVC-001
  - SYR-PTT-GOALS-INT-001
  - SYR-PTT-GOALS-UIUX-001
  question: How should PTT handle importing organizational team goal sheets and individual
    SMART goal documents, mapping quarterly deliverables vs. success metrics, and
    re-importing or merging overlapping goals?
  answer: Map Q1-Q4 deliverables into structured goal milestones ([Q1]..[Q4] with
    fiscal quarter target dates) while formatting SMART attributes, FROM/TO baselines,
    measurable KPIs, and evidence expectations in the goal description; on duplicate
    or overlapping goals in the target cycle, support per-goal Skip, Create New, or
    Revise/Merge into an existing goal (recording an immutable GoalRevision snapshot
    and preserving linked work evidence).
  why_it_matters: Eliminates repetitive manual re-entry from corporate goal spreadsheets
    and personal SMART documents while preserving auditable goal revision history.
- id: Q-SRQ-008
  category: Supported External Goal Formats & Fiscal Period Detection
  status: approved
  owner: Product Owner
  linked_artifacts:
  - SRQ-PTT-GOALS-USER-001
  - CAP-PTT-GOALS-SVC-001
  - SYR-PTT-GOALS-INT-001
  - SYR-PTT-GOALS-UIUX-001
  question: Which external goal file formats should Goal Import support, and should
    fiscal cycle metadata (such as 'FY27 (September 2026 - August 2027)' or FY sheet
    labels) auto-suggest the target performance cycle?
  answer: Support local Excel workbooks (.xlsx including multi-row headers and pillar
    section rows), structured SMART Markdown (.md), CSV (.csv), and JSON (.json) files,
    and automatically detect fiscal cycle start month/year metadata to suggest selecting
    or creating the matching Performance Cycle during import preview.
  why_it_matters: Supports both broad team-level Excel sheets and individual Markdown/CSV
    goal documents across non-calendar fiscal cycles (e.g., Sep-Aug).
- id: Q-UIUX-003
  category: Interactive Goal Import Staging & Customization UX
  status: approved
  owner: UI/UX Lead
  linked_artifacts:
  - SRQ-PTT-GOALS-USER-001
  - CAP-PTT-GOALS-SVC-001
  - CAP-PTT-CORE-UIUX-001
  - SYR-PTT-GOALS-UIUX-001
  question: Because team-wide goal spreadsheets often list 10+ departmental goals
    of which an individual adopts and tailors only a subset, how should the import
    UX present parsed goals before saving?
  answer: Present a two-step Staging & Customization Preview modal allowing users
    to select/deselect candidate rows, confirm or create the suggested fiscal cycle,
    choose duplicate resolution (Create New, Revise Existing, or Skip), and edit title,
    goal kind (Assigned vs. Personal Growth), priority, description, and extracted
    quarterly milestones prior to transactional vault commit.
  why_it_matters: Prevents unwanted departmental goals from cluttering an individual's
    vault and lets users tailor generic team goals to their personal role before saving
    (Gate 1b).
- id: Q-ARC-005
  category: Local Zero-Dependency Goal Importer & Headless CLI Contract
  status: approved
  owner: Architect
  linked_artifacts:
  - CAP-PTT-GOALS-SVC-001
  - SYR-PTT-CORE-INT-001
  - SYR-PTT-GOALS-INT-001
  question: How should multi-format goal parsing (.xlsx OOXML, .md, .csv, .json) be
    architected to preserve the zero-third-party-SDK local privacy posture and cross-stack
    SDET verifiability?
  answer: Parse .xlsx OOXML archives, SMART Markdown, CSV, and JSON purely locally
    using standard system libraries with zero external network or third-party SDK
    dependencies, and expose deterministic two-phase headless CLI commands ('goal
    import-preview' and 'goal import-apply') on ptt-cli for stack-agnostic black-box
    SDET verification.
  why_it_matters: Preserves NFR-PTT-CORE-PRIV-001 binary purity and ADR-005 multi-stack
    testability.
```
