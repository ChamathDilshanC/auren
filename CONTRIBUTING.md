# Contributing to AUREN

Thanks for working on AUREN. The binding policy is [AGENTS.md](AGENTS.md) (agents and
humans alike); this guide is the practical walkthrough. The sole listed maintainer is
[@ChamathDilshanC](https://github.com/ChamathDilshanC) ([CONTRIBUTORS.md](CONTRIBUTORS.md)).

## 1. Prerequisites

| Tool | Version | Used by |
|---|---|---|
| Git | ≥ 2.40 | everything (submodules) |
| Node.js | ≥ 20 for the storefront and docs check; ≥ 22 for the admin (`@supabase/supabase-js`); developed on 24 | storefront, admin, docs check |
| pnpm | ≥ 10 | storefront, admin |
| Python | ≥ 3.12 (developed on 3.13) | API |
| uv | ≥ 0.5 | API |
| Supabase CLI | ≥ 2 | local database (optional) |
| Docker | recent | local Supabase stack (optional) |
| GitHub CLI `gh` | ≥ 2.40 | PRs and merges |

## 2. Local setup

```bash
git clone --recurse-submodules https://github.com/ChamathDilshanC/auren.git
cd auren
# already cloned without submodules?
git submodule update --init --recursive
```

Per-module setup and run commands live in each module README (API, storefront, admin).

## 3. Repository conventions

- Parent repo: docs, governance, `supabase/`. Submodules: application code.
- Never commit submodule contents into the parent; bump pointers on a parent branch.
- Conventions per language: [docs/CODING_STANDARDS.md](docs/CODING_STANDARDS.md).

## 4. Branches and task classification

Every change uses a dedicated branch from an up-to-date `main` in **each** affected repo:

```bash
git fetch origin && git switch main && git pull --ff-only origin main
git switch -c feat/<short-kebab-name>
```

Prefixes: `feat fix docs refactor perf test chore security ci build hotfix`
([AGENTS.md §6–§7](AGENTS.md#6-automatic-task-analysis-and-classification)). Never commit to `main`.

## 5. Coding standards

Language-native file headers (`@file`, `@description`, `@author ChamathDilshanC`,
`@created`, `@lastModified`), TSDoc/JSDoc or Google-style docstrings for public APIs,
comments that explain *why*. See [AGENTS.md §10](AGENTS.md#10-source-documentation-standards-mandatory).

## 6. Commit messages

```text
<type>(<scope>): <imperative summary>
```

Examples: `feat(lookbook): add hold-to-zoom lens`, `fix(api): reject expired tokens`.
Stage explicit paths only (never `git add .`/`-A`); run `git diff --check` and review
`git diff --cached` first. No `Co-authored-by` or generated-by trailers.

## 7. Testing

Run the module gates before pushing (see [docs/QUALITY_GATES.md](docs/QUALITY_GATES.md)):

- API: `uv run ruff check . && uv run ruff format --check . && uv run mypy && uv run pytest`
- Next.js apps: `pnpm lint && pnpm typecheck && pnpm test && pnpm build`
- Parent: `node scripts/check-docs.mjs`

Add tests for changed behaviour; bug fixes get a regression test when practical.

## 8. Documentation maintenance

Docs ship in the same PR as the code they describe. Review the root README and the
affected module README every time; update PRD statuses, architecture diagrams, API spec,
schema docs and `CHANGELOG.md` as the change requires ([AGENTS.md §17](AGENTS.md#17-mandatory-documentation-synchronisation)).
If `AGENTS.md` changes, review `CLAUDE.md` too.

## 9. Pull requests

```bash
git push -u origin <branch>
gh pr create --base main --head <branch> --title "<title>" --body-file <file>
```

The PR body uses the sections in [AGENTS.md §19](AGENTS.md#19-pull-requests) (Summary,
Changes, Architecture Impact, Documentation Updates, Testing and Validation, Security
and Performance, Breaking Changes, Deployment and Migration Notes, Review Checklist).

## 10. Review and merge

Merge only after CI passes and required reviews are satisfied, with a merge commit and
**without deleting the branch**:

```bash
gh pr checks <n>
gh pr merge <n> --merge --delete-branch=false
git switch main && git pull --ff-only origin main
```

Cross-repository order: `auren-api` → `auren-storefront`/`auren-admin` → parent pointer bump.

## 11. Branch preservation

Task branches are never deleted — locally or on GitHub. No force-push, no history rewrite.

## 12. Issues

Open issues in the repository that owns the code (storefront, admin, API) or in `auren`
for docs, schema and cross-cutting topics. Include steps to reproduce, expected vs actual
behaviour, browser/OS and screenshots for UI bugs. Never paste credentials or tokens.

## 13. Changelog and versioning

Record user-visible and operational changes under `## [Unreleased]` in
[CHANGELOG.md](CHANGELOG.md) using Added / Changed / Fixed / Improved / Security /
Deprecated / Removed. Don't invent versions or release dates.

Versions follow [Semantic Versioning](https://semver.org): a breaking change raises the first
number, a new feature the second, a fix the third. The four repositories are released together
under one number, so `v1.0.0` here points at `v1.0.0` of every module. A release needs the
maintainer's explicit request:

1. Set the version in each module: `package.json` in the storefront and admin;
   `pyproject.toml`, `app/__init__.py` and `uv.lock` (`uv lock`) in the API.
2. In the parent, move the `[Unreleased]` entries under `## [x.y.z] - YYYY-MM-DD`, update the
   version in [docs/API_SPEC.md](docs/API_SPEC.md) and bump the submodule pointers.
3. After the PRs are merged, tag `main` in each repository, modules first, and publish:

```bash
git tag -a vX.Y.Z -m "AUREN X.Y.Z" && git push origin vX.Y.Z
gh release create vX.Y.Z --verify-tag --latest --title "vX.Y.Z" --notes-file <file>
```

Never move or delete a published tag; release a new version instead.

## 14. Security and sensitive data

- Never commit `.env` files, keys or tokens; only `.env.example` with placeholders.
- The Supabase service-role key belongs only to the API server environment.
- Report security issues privately to the maintainer via GitHub rather than in a public
  issue. A formal vulnerability disclosure policy does not exist yet.

## Related documents

[AGENTS.md](AGENTS.md) · [CLAUDE.md](CLAUDE.md) · [docs/README.md](docs/README.md) ·
[docs/PRD.md](docs/PRD.md) · [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) ·
[docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md)
