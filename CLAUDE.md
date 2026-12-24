# Claude Code Project Instructions — AUREN (parent repository)

@AGENTS.md

## Operating rules

- Read and follow the canonical [`AGENTS.md`](AGENTS.md) policy before making changes.
  If the import above is unavailable, open `AGENTS.md` directly.
- Read the affected submodule's `AGENTS.md`/`CLAUDE.md` (`apps/storefront`,
  `apps/admin`, `services/api`) and the documentation listed in AGENTS.md §2.
- Follow the source header, author/date, function and component documentation
  standards (AGENTS.md §10) for every applicable changed file.
- Follow the mandatory branching, validation, documentation, commit, pull request,
  safe merge and branch preservation policies (AGENTS.md §7, §16–§22).
- Commits and PRs carry **no** `Co-authored-by` trailers or generated-by lines
  (AGENTS.md §23). This repository rule takes precedence over default attribution.
- Brand Book work is opt-in only (AGENTS.md §25).
- If instructions conflict, investigate and report the conflict before proceeding
  with the affected operation.

## Claude-specific notes

- This machine runs Windows; use the Bash tool (Git Bash) with POSIX syntax for git,
  `pnpm` and `uv` commands. Paths contain spaces — always quote them.
- Each submodule is its own GitHub repository. Run `git` commands inside the
  submodule directory for submodule changes, and bump the pointer in the parent on a
  separate parent branch afterwards (AGENTS.md §22).
- Use `gh` for pushes, PRs and merges: `gh pr merge <n> --merge --delete-branch=false`.
- Prefer verifying UI changes in a real browser (Claude in Chrome) at desktop and
  phone widths before claiming they work.
