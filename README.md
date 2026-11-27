# Personal Time Tracker (`PTT`)

**Personal Time Tracker (`PTT`)** is a private, local-first macOS desktop application designed to help engineers and staff understand where their working time goes, accumulate concrete evidence toward evolving annual and personal growth goals, surface unplanned/non-goal work, capture technical/educational/communication challenges, record peer and management feedback, and synthesize weekly, monthly, quarterly, and year-end alignment summaries.

## Dual Purpose of This Repository

1. **Product Delivery (`main`):** Active specification, architecture, implementation, and verification of the `PTT` macOS desktop application.
2. **AI-PIPELINE Multi-Role Lifecycle Reference:** Tagged lifecycle checkpoints enabling Product Owners, Architects, UI/UX Leads, Agent Supervisors, SDETs, and Release Authorities to walk through or rehearse spec-driven gates from known baselines.

## Canonical Knowledge Vault (`okf-knowledge/`)

All product requirements, architecture decisions, nomenclature governance, and clarification ledgers live in [okf-knowledge/README.md](okf-knowledge/README.md):

- [Vault Overview & Traceability Matrix](okf-knowledge/README.md)
- [Controlled Nomenclature Registry (`PTT`)](okf-knowledge/governance/nomenclature-registry.yml)
- [Clarification & Decision Ledger (`OPEN` / `PROVISIONAL` / `APPROVED`)](okf-knowledge/governance/clarification-ledger.md)
- [ADR-001: Markdown & Nomenclature v2 Canonical Knowledge Format](okf-knowledge/adr/ADR-001-markdown-canonical-knowledge-format.md)
- [Business Requirements (`BRQ`)](okf-knowledge/requirements/brq/)
- [Stakeholder Requirements (`SRQ`)](okf-knowledge/requirements/srq/)

## Demo Lifecycle Checkpoints

Use annotated `demo/*` tags to launch a clean demo branch or Git worktree at a specific AI-SDLC stage without disturbing `main`:

| Tag | Lifecycle Stage | Gate State |
|---|---|---|
| `demo/stage-01-brq-baseline` | Round 1 Provisional Business Requirements (`BRQ`) + 6 Open `Q-BUS-*` Clarifications | Pre-Gate 1 (Fail-Closed Hold) |
| `demo/stage-02-brq-approved` | Gate 1 Approved Business Requirements (`BRQ`) + 14 Approved Clarifications (`Q-DOM-*`, `Q-BUS-*`) | Gate 1 Passed (Ready for `SRQ` & Architecture) |
| `demo/stage-03-srq-baseline` | Round 2 Stakeholder Requirements (`9 SRQ`s wired to `10 BRQ`s) + 6 Multi-Role Open Clarifications (`Product Owner`, `UI/UX Lead`, `Architect`) | Multi-Role Hold (`SRQ` / Gate 1b / Architecture) |

```bash
# Spin up an isolated branch from the Round 1 BRQ demo checkpoint:
git switch -c demo-session demo/stage-01-brq-baseline
```
