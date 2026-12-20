# Installing zstack (runbook for agents)

You are setting up zstack, the user's personal agent skills, on a machine.
When you finish, every skill in `skills/` is linked into `~/.claude/skills/`
and `~/.agents/skills/`, and a scheduled job keeps them in sync with
https://github.com/jkkicks/zstack every 15 minutes.

Everything here is safe to re-run. If zstack is already installed, these steps
repair it.

Do every step on the **target machine**. If you are driving it remotely (SSH,
a T3 Code linked environment), run each command there, not on your own machine.

## 1. Detect the OS and shell

- Windows: use PowerShell (Windows PowerShell 5.1 is fine).
- macOS or Linux: use bash.

## 2. Check prerequisites

| Tool | Needed for | Check | Install if missing |
| --- | --- | --- | --- |
| `git` | everything | `git --version` | Windows: `winget install --id Git.Git -e`; macOS: `xcode-select --install` or `brew install git`; Ubuntu/Debian: `sudo apt-get install -y git` |
| `cron` | Linux sync schedule | `command -v crontab` | `sudo apt-get install -y cron` |
| `gh`, signed in | the PR skills | `gh auth status` | Windows: `winget install --id GitHub.cli -e`; macOS: `brew install gh`; Ubuntu: see https://github.com/cli/cli/blob/trunk/docs/install_linux.md |
| `python3` (`python` on Windows) | `babysit-pr`'s watcher | `python3 --version` | the OS package manager |

Only `git` (and `cron` on Linux) block the install. If `gh` or Python is
missing, or `gh` is not signed in, finish the install and list them in your
report. Never run `gh auth login` for the user or ask them to paste a token
into chat: tell them to run it themselves, or use the harness's secret prompt
if it has one. If installing a package needs a sudo password, ask the user.

## 3. Clone or update

Use this location unless the user names another one:

- macOS / Linux: `~/Dev/zstack`
- Windows: `$HOME\Documents\Dev\zstack`

If the folder already exists and is a clone of `jkkicks/zstack`, run
`git -C <folder> pull --ff-only` instead of cloning. If it exists and is
something else, stop and ask the user.

```sh
git clone https://github.com/jkkicks/zstack ~/Dev/zstack
```

```powershell
git clone https://github.com/jkkicks/zstack $HOME\Documents\Dev\zstack
```

If `~/.config/agent-skills/repo` exists and names a different folder, zstack
was installed from there before. Install from the new folder anyway (sync moves
the links over), and mention the old folder in your report so the user can
delete it.

## 4. Run the installer

```sh
~/Dev/zstack/scripts/install.sh
```

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File $HOME\Documents\Dev\zstack\scripts\install.ps1
```

It links the skills and schedules the sync (cron on Linux, launchd on macOS,
Task Scheduler on Windows). No admin rights are needed.

If its output has a `WARN: ... is not ours` line, a skill with that name was
already installed another way. Leave it alone and report it; the user decides
whether to delete it.

## 5. Verify

All of these must hold. Fix what you can, and report what you can't.

1. **Links.** Every folder in `<repo>/skills/` that has a `SKILL.md` appears in
   both `~/.claude/skills/` and `~/.agents/skills/`, linking back to the repo.
   - macOS / Linux: `ls -l ~/.claude/skills ~/.agents/skills`
   - Windows: `Get-ChildItem $HOME\.claude\skills, $HOME\.agents\skills | Where-Object LinkType | Select-Object Name, Target`
2. **Schedule.**
   - Linux: `crontab -l | grep agent-skills-sync` shows two lines.
   - macOS: `launchctl print gui/$(id -u)/dev.agent-skills.sync` succeeds.
   - Windows: `Start-ScheduledTask agent-skills-sync`, wait a few seconds,
     then `(Get-ScheduledTaskInfo agent-skills-sync).LastTaskResult` is `0`.
3. **Sync runs clean.** Run `scripts/sync.sh` (or `scripts\sync.ps1`) by hand:
   no `WARN` other than ones already reported. The log is
   `~/.local/state/agent-skills/sync.log`.
4. **Harness check (optional).** If `claude` or `codex` is installed, a new
   session lists the zstack skills. Already-open sessions need a restart.

## 6. Report

Tell the user, briefly:

- the machine, OS, and where the repo was cloned
- the skills that are now linked
- the sync schedule and that the verification passed (or what failed)
- anything left for them: `gh auth login`, missing Python, `WARN` conflicts,
  an old clone to delete

## Undo

`scripts/install.sh --uninstall` or `scripts\install.ps1 -Uninstall` removes
the schedule and the links. The clone itself is left in place.
