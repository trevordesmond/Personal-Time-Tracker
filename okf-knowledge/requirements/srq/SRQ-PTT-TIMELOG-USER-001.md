---
document_type: requirement
id: SRQ-PTT-TIMELOG-USER-001
layer: SRQ
product: PTT
feature: TIMELOG
type: USER
number: "001"
title: "Mixable Capture Modes, Rich Evidence Artifacts & Custom Category Management"
status: provisional
priority: Critical
owner: "Product Owner"
upstream:
  - BRQ-PTT-TIMELOG-BUS-001
  - BRQ-PTT-CORE-RISK-001
downstream: []
constrained_by: []
linked_questions:
  - Q-BUS-001
  - Q-BUS-007
  - Q-SRQ-002
  - Q-SRQ-003
  - Q-SRQ-007
  - Q-UIUX-001
acceptance_criteria:
  - id: SRQ-PTT-TIMELOG-USER-001-AC01
    statement: "Users can seamlessly mix Quick Log entries (summary + approximate effort block), Detailed Entries (explicit time window, sub-tags, rich evidence), and Live Focus Timer sessions within the same day or week."
  - id: SRQ-PTT-TIMELOG-USER-001-AC02
    statement: "Every work entry records effort against exactly one primary category—chosen from shipped defaults (Meetings, Project-Specific, Technical, Social/Community) or user-created custom categories—and users can create, rename, reorder, or archive custom categories without losing historical attribution."
  - id: SRQ-PTT-TIMELOG-USER-001-AC03
    statement: "Users can enrich any work entry with Markdown notes, external URLs (e.g., pull requests, issue trackers, docs), and optional local file or screenshot evidence."
---

# SRQ-PTT-TIMELOG-USER-001: Mixable Capture Modes, Rich Evidence Artifacts & Custom Category Management

## Statement

`PTT` shall allow users to capture work across mixable Quick Log, Detailed Entry, and Live Focus Timer modes—attaching Markdown notes, URLs, and optional local files/screenshots against a single primary category selected from defaults or user-customized category buckets.

## Stakeholder Context

An engineer's week varies: some days call for a 15-second end-of-day Quick Log ("2h debugging staging deploy + PR link"), while deep architecture or debugging sessions benefit from a Live Focus Timer or Detailed Entry with screenshots and benchmark links. Supporting all three modes against a unified single-primary-category model keeps data clean without dictating how the user works.

## Unresolved Blockers (`OPEN`)

- **`Q-UIUX-001` (OPEN — Owner: `UI/UX Lead`):** Define idle/runaway timer detection, sleep recovery, and concurrent-timer handoff behavior.
- **`Q-SRQ-007` (OPEN — Owner: `Product Owner`):** Define vault-copied vs. path-referenced storage semantics for local file/screenshot attachments.

## Traceability Links

- **Upstream Business Requirements:** [[BRQ-PTT-TIMELOG-BUS-001]], [[BRQ-PTT-CORE-RISK-001]]
- **Approved Clarifications:** [[clarification-ledger#Q-BUS-001]], [[clarification-ledger#Q-BUS-007]], [[clarification-ledger#Q-SRQ-002]], [[clarification-ledger#Q-SRQ-003]]
- **Open Clarifications:** [[clarification-ledger#Q-SRQ-007]], [[clarification-ledger#Q-UIUX-001]]
