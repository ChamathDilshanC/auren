# AUREN documentation

This folder holds the product, architecture, design and engineering documentation of
the AUREN platform. The canonical engineering policy is the root [AGENTS.md](../AGENTS.md).

## Recommended reading order

1. [AGENTS.md](../AGENTS.md) — engineering governance (canonical) and [CLAUDE.md](../CLAUDE.md) — Claude Code entry point
2. [Root README](../README.md) — overview and setup
3. [PRD.md](PRD.md) — requirements (FR/NFR IDs), acceptance criteria, roadmap
4. [ARCHITECTURE.md](ARCHITECTURE.md) — containers, data flows, boundaries
5. [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) — tokens, motion, components (UI tasks)
6. [CONTRIBUTING.md](../CONTRIBUTING.md) — workflow, branches, commits, PRs
7. [CODING_STANDARDS.md](CODING_STANDARDS.md) — stack-specific conventions
8. [QUALITY_GATES.md](QUALITY_GATES.md) — checks, CI, thresholds, manual checklist

## Required documents

| Document | Purpose |
|---|---|
| [PRD.md](PRD.md) | What we build and why |
| [ARCHITECTURE.md](ARCHITECTURE.md) | How it is built |
| [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) | How it looks and moves |
| [AGENTS.md](../AGENTS.md) / [CLAUDE.md](../CLAUDE.md) | How we work |
| [CONTRIBUTING.md](../CONTRIBUTING.md) / [CONTRIBUTORS.md](../CONTRIBUTORS.md) | Contribution process and maintainer roster |
| [CHANGELOG.md](../CHANGELOG.md) | Notable changes |

## Engineering documents

| Document | Purpose |
|---|---|
| [CODING_STANDARDS.md](CODING_STANDARDS.md) | Language and framework conventions |
| [QUALITY_GATES.md](QUALITY_GATES.md) | Validation commands and merge conditions |

## Architectural decision records

| ADR | Decision |
|---|---|
| [0001](ADR/0001-parent-repo-with-submodules.md) | Parent repository with submodules |
| [0002](ADR/0002-api-as-the-single-writer.md) | API as the single writer |
| [0003](ADR/0003-imperative-lookbook-engine.md) | Imperative lookbook engine inside a React shell |
| [0004](ADR/0004-suiss-ui-for-admin.md) | suiss/ui (Base UI) for the admin panel |

## Module documentation

Each submodule repository has its own `README.md`, `AGENTS.md` and `CLAUDE.md`:
`apps/storefront` (auren-storefront), `apps/admin` (auren-admin), `services/api`
(auren-api). Links to them are added here once the submodules are registered.

## Evidence legend

| Label | Meaning |
|---|---|
| **Implemented** | Present in the repository |
| **Verified** | Confirmed by an executed check |
| **Proposed** | Recommended, not implemented |
| **Assumption** | Reasonable but unconfirmed |
| **Open Question** | Needs a decision |

A Brand Book is not part of this documentation set; it is created only on explicit
request ([AGENTS.md §25](../AGENTS.md#25-brand-book--explicit-opt-in-only)).
