---
document_type: clarification_ledger
status: active
last_updated: "2026-11-27"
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
  question: Can end users customize work categories and buckets beyond the shipped
    defaults?
  answer: Yes — ship sensible engineering-friendly and staff-general defaults (Meetings,
    Project-Specific, Technical, Social/Community, and unplanned sub-types), while
    allowing end users to create, rename, and organize custom category buckets.
  why_it_matters: Ensures PTT adapts naturally to diverse engineering specialties
    and non-engineering staff roles without rigid taxonomy lock-in.
```
