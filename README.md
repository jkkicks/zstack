# zstack

My agent skills, synced to every machine I code on. One git repo is the source
of truth; every machine pulls it every 15 minutes and links each skill into the
folders Claude Code, Codex, and T3 Code read from. Add or change a skill here,
push, and it shows up everywhere.

## Skills

| Skill | Say | What it does |
| --- | --- | --- |
| `grill-me` | "grill me" | Interviews you in rounds until a plan has no unstated assumptions. |
| `council` | "council" | Reviews with three models from different providers until they agree. |
| `full-send` | "full send" | Takes a change all the way to a merged PR, unattended. |
| `full-stop` | "full stop" | Same as `full-send`, but stops when the PR is ready for you to merge. |
| `taste-skill` | "taste skill", "use taste" | Designs or redesigns a site or web app so it doesn't look AI-made. Needs Node 22+ and Chrome or Edge. |
| `babysit-pr` | "babysit" | Watches a PR through CI and review bots, fixing real findings. |
| `file-pr` | "file a PR" | Files a short PR that leads with the problem. |
| `leaving-pr-comments` | (automatic) | Formats comments an agent posts on your behalf. |
| `my-skills` | "make this a skill" | Creates or edits a skill in this repo and pushes it. |
| `install-zstack` | "set up zstack on my VPS" | Installs or repairs zstack on this or another machine (T3 linked machine or SSH). |

`full-send` and `full-stop` use `file-pr`, `babysit-pr`, and
`leaving-pr-comments`. See [UPSTREAM.md](UPSTREAM.md) for where each one came
from.

## Set up a machine

**With an agent.** On a machine that already has zstack, say "set up zstack on
<machine>" and `install-zstack` does it over SSH or a T3 Code linked machine.
On a fresh machine with no skills yet, give any agent this:

> Set up zstack on this machine: follow https://raw.githubusercontent.com/jkkicks/zstack/main/INSTALL.md

[INSTALL.md](INSTALL.md) checks prerequisites, clones, installs, verifies, and
reports back.

**By hand.** Needs `git`, and `gh` (authenticated) for the PR skills.

**macOS / Linux**

```sh
git clone https://github.com/jkkicks/zstack ~/Dev/zstack
~/Dev/zstack/scripts/install.sh
```

**Windows** (PowerShell, no admin needed)

```powershell
git clone https://github.com/jkkicks/zstack $HOME\Documents\Dev\zstack
powershell -ExecutionPolicy Bypass -File $HOME\Documents\Dev\zstack\scripts\install.ps1
```

Clone anywhere you like; the scripts find the repo from their own location.
The installer links every skill now and schedules a sync (launchd on macOS,
cron on Linux, Task Scheduler on Windows) at login and every 15 minutes.
Undo with `install.sh --uninstall` or `install.ps1 -Uninstall`.

## How it works

These install as **user-level** skills: they load in every session on the
machine, whatever project you're in, and never touch any project's own files.

```
~/.claude/skills/<name>  ──> REPO/skills/<name>/   Claude Code (and T3 Code's Claude sessions)
~/.agents/skills/<name>  ──> REPO/skills/<name>/   Codex (and T3 Code's Codex sessions)
```

Each skill is a symlink on macOS and Linux and a directory junction on
Windows, so the harnesses read straight from the repo.

Project-level skills work as usual alongside these: a codebase can commit its
own skills in `<project>/.claude/skills/` or `<project>/.agents/skills/`, and
they load only in that project. Skills that only make sense in one codebase
belong there, not here. Give them names that don't clash with the ones in this
repo. This repo keeps its skills in `skills/`, not `.claude/skills/`, so
working inside it doesn't load them twice.

Each sync run:

1. Fetches. Fast-forwards if behind, rebases local commits if both sides moved
   (aborting cleanly on a conflict), and pushes commits made on this machine.
2. Links every `skills/*/SKILL.md` folder that is not linked yet.
3. Removes links it made for skills that were deleted or excluded.

It never touches a folder or link it did not create, so skills installed other
ways (`npx skills`, plugins, the Claude app) keep working alongside these.

Run it by hand any time: `scripts/sync.sh` or `scripts\sync.ps1`.
Log: `~/.local/state/agent-skills/sync.log`.

## Add or change a skill

Ask any agent on any machine: "make this a skill" or "update my grill-me
skill". The `my-skills` skill writes it here, links it, commits, and pushes.

By hand:

```sh
mkdir skills/my-new-skill    # then write skills/my-new-skill/SKILL.md
scripts/sync.sh --no-pull    # link it on this machine now
git add -A && git commit -m "Add my-new-skill" && git push
```

Uncommitted edits stay local. Committed ones are pushed by the next sync even
if you forget to push. Already-open agent sessions may need a restart to see a
brand-new skill; edits to an existing skill apply on its next use.

## Keep a skill off one machine

List skill names, one per line, in `~/.config/agent-skills/exclude` on that
machine (`%USERPROFILE%\.config\agent-skills\exclude` on Windows). The next
sync removes their links there.

## Troubleshooting

- **A skill doesn't show up:** run sync by hand and read its output. A `WARN`
  that a folder "is not ours" means something else already installed a skill
  with that name; remove it and sync again.
- **Sync stopped pulling:** check the log for `could not fast-forward` or
  `conflict`, then `git status` in the repo and resolve by hand.
- **Private repo on a headless Linux box:** cron can't reach a desktop keyring.
  Clone over SSH with a key that has no passphrase, or store a token with
  `git config credential.helper store`.
