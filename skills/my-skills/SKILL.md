---
name: my-skills
description: Create, edit, import, or remove one of the user's personal agent skills. Use when the user says "make this a skill", "new skill", "add a skill", "update my X skill", or wants to change how one of their skills behaves.
---

# My Skills

The user's personal skills live in one git repo that syncs to every machine
they use (Windows, macOS, Linux; Claude Code, Codex, T3 Code). Each skill
folder is linked into `~/.claude/skills/` and `~/.agents/skills/`, so editing a
skill means editing the repo.

## Find the repo

Read `~/.config/agent-skills/repo` (on Windows: `%USERPROFILE%\.config\agent-skills\repo`).
It holds the repo's absolute path. Read the repo's `AGENTS.md` before writing a
skill: it has the authoring rules.

If the skill belongs to one codebase only, it does not go here. Put it in that
project's `.claude/skills/` or `.agents/skills/` instead, and say so.

## Create or edit

1. Write `skills/<name>/SKILL.md` (lowercase-hyphenated name matching the
   folder). Keep the description a short trigger: the phrases that should fire
   it, not a summary of the body.
2. Link it on this machine right away: run `scripts/sync.sh --no-pull` (macOS,
   Linux) or `scripts\sync.ps1 -NoPull` (Windows) from the repo.
3. Commit with a message that says why, then `git push`. If the push fails, the
   background sync pushes committed work on its next run (every 15 minutes), so
   commit even when offline.
4. Tell the user the skill name, its trigger phrases, and that other machines
   pick it up within 15 minutes. A harness session that was already open may
   need a restart to see a new skill.

## Import someone else's skill

1. Copy the upstream skill folder in unmodified and commit it alone
   (`Import <name> from <owner>/<repo>@<sha>`), so later diffs show exactly
   what the user changed.
2. Add a row to `UPSTREAM.md` with the source and commit.
3. Then make the user's changes in a second commit.

Check the upstream license allows copying, and copy any skills it depends on.

## Remove or rename

Delete or `git mv` the folder, commit, push, and run sync. Sync removes the
links it made for skills that no longer exist, on every machine.

## Machine-specific opt-out

To keep a skill off one machine without deleting it, add its name on its own
line to `~/.config/agent-skills/exclude` on that machine and run sync.
