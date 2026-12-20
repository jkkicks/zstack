---
name: install-zstack
description: Install, update, or repair zstack (the user's synced personal skills) on this machine or another one. Use when the user says "install zstack", "set up zstack on <machine>", or a machine is missing their skills.
---

# Install zstack

The steps live in one place: `INSTALL.md` in the zstack repo. Find the repo
path in `~/.config/agent-skills/repo` (on Windows:
`%USERPROFILE%\.config\agent-skills\repo`) and read `INSTALL.md` there. If that
file is missing, read https://raw.githubusercontent.com/jkkicks/zstack/main/INSTALL.md.

## Pick the target

Ask which machine only if the user didn't say.

- **This machine:** follow `INSTALL.md` directly.
- **A T3 Code linked machine:** find it with `t3_environment_links` and do the
  work on that environment by passing its `environmentId` to the T3 tools. If
  it isn't linked yet, link it with `t3_environment_link`.
- **An SSH host:** run each command over `ssh <host>`. Check `ssh -o
  BatchMode=yes <host> true` first; if it fails, ask the user to fix SSH access
  rather than handling keys or passwords yourself.

Run every command on the target, never on the machine you're driving it from.
Detect the target's OS there; it may differ from yours.

## Rules

- Follow `INSTALL.md` exactly, including its verify and report steps.
- Never handle the user's GitHub token or sudo password in chat. Use the
  harness's secret prompt if it has one, or ask the user to run that step.
- If something conflicts (a folder that isn't a zstack clone, a `WARN ... not
  ours` skill), stop and ask rather than deleting it.
