# zstack: agent skills repo

This repo is the source of truth for the user's personal agent skills. Every
folder in `skills/` that has a `SKILL.md` is linked into `~/.claude/skills/`
and `~/.agents/skills/` on every machine by `scripts/sync.sh` (macOS, Linux)
or `scripts/sync.ps1` (Windows), which runs every 15 minutes.

## Writing a skill

- One folder per skill: `skills/<name>/SKILL.md`. The `name` in frontmatter
  matches the folder, lowercase with hyphens.
- The `description` is a trigger, not a summary. It loads into every session
  on every machine, so keep it to one or two sentences carrying the phrases
  that should fire the skill. The body loads only when it fires.
- Skills must work in both Claude Code and Codex. When a skill uses a
  harness-specific tool (T3 Code's `delegate_task`, Claude Code's `Agent`),
  give the fallback for the other harness.
- Scripts in a skill must run on Windows, macOS, and Linux. Prefer Python or a
  `.sh` plus `.ps1` pair; avoid Unix-only modules like `fcntl` without a
  fallback.
- Optional: `agents/openai.yaml` sets Codex's display name and default prompt.
- Never put secrets, tokens, hostnames, or private details in a skill. The repo
  may be public. Personal settings belong in the user's global `CLAUDE.md` or
  `AGENTS.md`.

## Changing upstream skills

Skills copied from other repos are listed in `UPSTREAM.md`. Import upstream
files unmodified in their own commit, then make changes in a separate commit,
so `git log -p` shows what was changed and why.

## Changing the sync scripts

`sync.sh` and `sync.ps1` do the same job and must stay in step. They must never
delete or replace a folder or link they did not create. Test changes with
`--no-pull` / `-NoPull` before committing.
