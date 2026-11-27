# OKF: Personal Time Tracker (`PTT`) — Canonical Product & Engineering Knowledge Vault

Welcome to the **Obsidian Knowledge Framework (OKF)** vault for **Personal Time Tracker (`PTT`)**, a private, local-first macOS desktop application designed to help engineers and staff understand where their time goes, build evidence linked to evolving annual goals, surface unplanned work, track challenges/knowledge gaps, record peer/manager feedback, and generate weekly, monthly, quarterly, and year-end alignment summaries.

Per [ADR-001](adr/ADR-001-markdown-canonical-knowledge-format.md), **Markdown with structured YAML frontmatter is the single canonical source of truth**, governed under **Requirements Nomenclature v2** (`<PREFIX>-<PRODUCT>-<FEATURE>-<TYPE>-<NUMBER>`).

---

## Vault Map

### Governance & Architecture Decisions
- [Controlled Nomenclature Registry](governance/nomenclature-registry.yml) — Approved product code (`PTT`), feature codes (`CORE`, `GOALS`, `TIMELOG`, `CHAL`, `FDBK`, `REPORT`), requirement layer rules, and RBAC roles.
- [Clarification & Decision Ledger](governance/clarification-ledger.md) — Stateful registry of `approved` founding decisions (`Q-DOM-001`–`Q-DOM-007`) and `open` Round 1 business refinement questions (`Q-BUS-001`–`Q-BUS-006`).
- [ADR-001: Adopt Markdown & Nomenclature v2 as Canonical Knowledge Format](adr/ADR-001-markdown-canonical-knowledge-format.md)

---

## Round 1: Business Requirements (`BRQ`) Baseline

All Round 1 Business Requirements are currently in `provisional` status pending review and resolution of open `Q-BUS-*` refinement questions in the [Clarification Ledger](governance/clarification-ledger.md).

| Requirement ID | Feature | Type | Title | Priority | Open Clarifications |
|---|---|---|---|---|---|
| [BRQ-PTT-CORE-BUS-001](requirements/brq/BRQ-PTT-CORE-BUS-001.md) | `CORE` | `BUS` | Educational Personal Time Awareness & Sustainable Work Recording | Critical | `Q-BUS-006` |
| [BRQ-PTT-CORE-POL-001](requirements/brq/BRQ-PTT-CORE-POL-001.md) | `CORE` | `POL` | Individual Data Ownership & Non-Surveillance Privacy Governance | Critical | `Q-BUS-005` |
| [BRQ-PTT-CORE-RISK-001](requirements/brq/BRQ-PTT-CORE-RISK-001.md) | `CORE` | `RISK` | Mitigation of Tracking Abandonment & Performance Recency Bias | High | `Q-BUS-006` |
| [BRQ-PTT-GOALS-BUS-001](requirements/brq/BRQ-PTT-GOALS-BUS-001.md) | `GOALS` | `BUS` | Dynamic Annual & Personal Growth Goal Lifecycle | Critical | `Q-BUS-004` |
| [BRQ-PTT-GOALS-BUS-002](requirements/brq/BRQ-PTT-GOALS-BUS-002.md) | `GOALS` | `BUS` | Continuous Goal-Evidence Accumulation & Unplanned Work Visibility | Critical | `Q-BUS-001`, `Q-BUS-002` |
| [BRQ-PTT-TIMELOG-BUS-001](requirements/brq/BRQ-PTT-TIMELOG-BUS-001.md) | `TIMELOG` | `BUS` | Categorized Time Allocation & Role-Adaptable Capture Granularity | Critical | `Q-BUS-001` |
| [BRQ-PTT-CHAL-BUS-001](requirements/brq/BRQ-PTT-CHAL-BUS-001.md) | `CHAL` | `BUS` | Multi-Dimensional Challenge & Knowledge-Gap Capture for Context and Growth | High | `Q-BUS-003`, `Q-BUS-005` |
| [BRQ-PTT-FDBK-BUS-001](requirements/brq/BRQ-PTT-FDBK-BUS-001.md) | `FDBK` | `BUS` | Manual Peer & Management Feedback Evidence Capture | Medium | `Q-BUS-005` |
| [BRQ-PTT-REPORT-BUS-001](requirements/brq/BRQ-PTT-REPORT-BUS-001.md) | `REPORT` | `BUS` | Periodic Time-Allocation & Evidence Summaries (Weekly, Monthly, Quarterly) | Critical | `Q-BUS-002`, `Q-BUS-003`, `Q-BUS-004`, `Q-BUS-006` |
| [BRQ-PTT-REPORT-BUS-002](requirements/brq/BRQ-PTT-REPORT-BUS-002.md) | `REPORT` | `BUS` | Year-End Goal Alignment & Holistic Performance Evidence Synthesis | Critical | `Q-BUS-003`, `Q-BUS-004`, `Q-BUS-005` |

---

## Upcoming Lifecycle Layers

- **Stakeholder Requirements (`requirements/srq/`):** Pending Round 1 `BRQ` sign-off (`USER`, `DATA`, `UIUX`, `ACC`).
- **Capability Requirements (`requirements/cap/`):** Pending `SRQ` elaboration (`SVC`, `DATA`, `UIUX`).
- **System Requirements (`requirements/syr/`):** Detailed functional, data, state, and macOS UI contracts (`FUNC`, `DATA`, `STATE`, `VAL`, `UIUX`).
- **Non-Functional Requirements (`requirements/nfr/`):** Privacy, local reliability, usability, backup/portability, and performance constraints (`PRIV`, `REL`, `USE`, `PERF`).
