# OKF: Personal Time Tracker (`PTT`) — Canonical Product & Engineering Knowledge Vault

Welcome to the **Obsidian Knowledge Framework (OKF)** vault for **Personal Time Tracker (`PTT`)**, a private, local-first macOS desktop application designed to help engineers and staff understand where their time goes, build evidence linked to evolving annual goals, surface unplanned work, track challenges/knowledge gaps, record peer/manager feedback, and generate weekly, monthly, quarterly, and year-end alignment summaries.

Per [ADR-001](adr/ADR-001-markdown-canonical-knowledge-format.md), **Markdown with structured YAML frontmatter is the single canonical source of truth**, governed under **Requirements Nomenclature v2** (`<PREFIX>-<PRODUCT>-<FEATURE>-<TYPE>-<NUMBER>`).

---

## Vault Map

### Governance & Architecture Decisions
- [Controlled Nomenclature Registry](governance/nomenclature-registry.yml) — Approved product code (`PTT`), feature codes (`CORE`, `GOALS`, `TIMELOG`, `CHAL`, `FDBK`, `REPORT`), requirement layer rules, and RBAC roles.
- [Clarification & Decision Ledger](governance/clarification-ledger.md) — Stateful registry of 20 `approved` (`Q-DOM-*`, `Q-BUS-*`, `Q-SRQ-001..006`) and 6 `open` role-routed items (`Q-SRQ-007`, `Q-UIUX-001..002`, `Q-ARC-001..003`).
- [ADR-001: Adopt Markdown & Nomenclature v2 as Canonical Knowledge Format](adr/ADR-001-markdown-canonical-knowledge-format.md)

---

## Round 1: Business Requirements (`BRQ`) Baseline — `APPROVED` (Gate 1 Cleared)

All 10 Business Requirements have been refined and promoted to `approved` status with full bidirectional links to downstream `SRQ` records.

| Requirement ID | Feature | Type | Title | Priority | Status |
|---|---|---|---|---|---|
| [BRQ-PTT-CORE-BUS-001](requirements/brq/BRQ-PTT-CORE-BUS-001.md) | `CORE` | `BUS` | Educational Personal Time Awareness & Sustainable Work Recording | Critical | `approved` |
| [BRQ-PTT-CORE-POL-001](requirements/brq/BRQ-PTT-CORE-POL-001.md) | `CORE` | `POL` | Individual Data Ownership & Non-Surveillance Privacy Governance | Critical | `approved` |
| [BRQ-PTT-CORE-RISK-001](requirements/brq/BRQ-PTT-CORE-RISK-001.md) | `CORE` | `RISK` | Mitigation of Tracking Abandonment & Performance Recency Bias | High | `approved` |
| [BRQ-PTT-GOALS-BUS-001](requirements/brq/BRQ-PTT-GOALS-BUS-001.md) | `GOALS` | `BUS` | Dynamic Annual & Personal Growth Goal Lifecycle | Critical | `approved` |
| [BRQ-PTT-GOALS-BUS-002](requirements/brq/BRQ-PTT-GOALS-BUS-002.md) | `GOALS` | `BUS` | Continuous Goal-Evidence Accumulation & Unplanned Work Visibility | Critical | `approved` |
| [BRQ-PTT-TIMELOG-BUS-001](requirements/brq/BRQ-PTT-TIMELOG-BUS-001.md) | `TIMELOG` | `BUS` | Categorized Time Allocation & Role-Adaptable Capture Granularity | Critical | `approved` |
| [BRQ-PTT-CHAL-BUS-001](requirements/brq/BRQ-PTT-CHAL-BUS-001.md) | `CHAL` | `BUS` | Multi-Dimensional Challenge & Knowledge-Gap Capture for Context and Growth | High | `approved` |
| [BRQ-PTT-FDBK-BUS-001](requirements/brq/BRQ-PTT-FDBK-BUS-001.md) | `FDBK` | `BUS` | Manual Peer & Management Feedback Evidence Capture | Medium | `approved` |
| [BRQ-PTT-REPORT-BUS-001](requirements/brq/BRQ-PTT-REPORT-BUS-001.md) | `REPORT` | `BUS` | Periodic Time-Allocation & Evidence Summaries (Weekly, Monthly, Quarterly) | Critical | `approved` |
| [BRQ-PTT-REPORT-BUS-002](requirements/brq/BRQ-PTT-REPORT-BUS-002.md) | `REPORT` | `BUS` | Year-End Goal Alignment & Holistic Performance Evidence Synthesis | Critical | `approved` |

---

## Round 2: Stakeholder Requirements (`SRQ`) Bridge

| Requirement ID | Feature | Type | Owner | Title | Status | Open Clarifications |
|---|---|---|---|---|---|---|
| [SRQ-PTT-CORE-UIUX-001](requirements/srq/SRQ-PTT-CORE-UIUX-001.md) | `CORE` | `UIUX` | UI/UX Lead | Dual-Surface macOS Experience (Menu-Bar Quick Capture & Full Workspace) with Gentle Nudges | `approved` | — |
| [SRQ-PTT-CORE-ACC-001](requirements/srq/SRQ-PTT-CORE-ACC-001.md) | `CORE` | `ACC` | UI/UX Lead | Keyboard-First Entry & Native macOS Accessibility Support | `approved` | — |
| [SRQ-PTT-CORE-SEC-001](requirements/srq/SRQ-PTT-CORE-SEC-001.md) | `CORE` | `SEC` | Product Owner | Transparent Local Trust Boundary & Pre-Export Redaction Assurance | `provisional` | `Q-UIUX-002` |
| [SRQ-PTT-CORE-DATA-001](requirements/srq/SRQ-PTT-CORE-DATA-001.md) | `CORE` | `DATA` | Product Owner | Multi-Format Curated Exports & Open Multi-Year Vault Portability | `provisional` | `Q-SRQ-007`, `Q-UIUX-002` |
| [SRQ-PTT-TIMELOG-USER-001](requirements/srq/SRQ-PTT-TIMELOG-USER-001.md) | `TIMELOG` | `USER` | Product Owner | Mixable Capture Modes, Rich Evidence Artifacts & Custom Category Management | `provisional` | `Q-SRQ-007`, `Q-UIUX-001` |
| [SRQ-PTT-GOALS-USER-001](requirements/srq/SRQ-PTT-GOALS-USER-001.md) | `GOALS` | `USER` | Product Owner | Performance-Cycle Goal Evolution, Health Status & Categorized Unplanned Work | `approved` | — |
| [SRQ-PTT-CHAL-USER-001](requirements/srq/SRQ-PTT-CHAL-USER-001.md) | `CHAL` | `USER` | Product Owner | Challenge & Knowledge-Gap Logging, Impact Metrics & Growth Action Conversion | `approved` | — |
| [SRQ-PTT-FDBK-USER-001](requirements/srq/SRQ-PTT-FDBK-USER-001.md) | `FDBK` | `USER` | Product Owner | Manual Peer & Manager Feedback Entry, Evidence Attachments & Goal Linking | `approved` | — |
| [SRQ-PTT-REPORT-USER-001](requirements/srq/SRQ-PTT-REPORT-USER-001.md) | `REPORT` | `USER` | Product Owner | Interactive Multi-Horizon Review Workspace, Reflection Prompts & Local AI Synthesis | `provisional` | `Q-UIUX-002` |

---

## Upcoming Lifecycle Layers

- **Architecture Decisions & Views (`adr/` & `architecture/`):** Pending resolution of `Q-ARC-001`–`Q-ARC-003` (`ADR-002` macOS Stack, `ADR-003` Local Vault Persistence, `ADR-004` Local LLM Boundary, `ARC-PTT-CORE-001` C4 Views).
- **Capability Requirements (`requirements/cap/`):** Pending Architecture elaboration (`SVC`, `DATA`, `UIUX`).
- **System Requirements (`requirements/syr/`):** Detailed functional, data, state, and macOS Gate 1b UI contracts (`FUNC`, `DATA`, `STATE`, `VAL`, `UIUX`).
- **Non-Functional Requirements (`requirements/nfr/`):** Privacy, local reliability, usability, backup/portability, and performance constraints (`PRIV`, `REL`, `USE`, `PERF`, `TEST`).
