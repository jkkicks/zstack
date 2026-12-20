#!/usr/bin/env bash
# Pull the skills repo and link every skill into each agent's user skills folder.
# Safe to run any time; the scheduler runs it every 15 minutes.
#
#   scripts/sync.sh [--no-pull] [--quiet]
#
# Links:   ~/.claude/skills/<name>  -> <repo>/skills/<name>   (Claude Code)
#          ~/.agents/skills/<name>  -> <repo>/skills/<name>   (Codex and other agents)
# Never touches a folder it did not create. Removes only its own links whose skill
# was deleted from the repo or excluded on this machine.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
SRC="$REPO/skills"
CONFIG="$HOME/.config/agent-skills"
STATE="$HOME/.local/state/agent-skills"
LOG="$STATE/sync.log"
TARGETS=("$HOME/.claude/skills" "$HOME/.agents/skills")

PULL=1 QUIET=0
for arg in "$@"; do
  case "$arg" in
    --no-pull) PULL=0 ;;
    --quiet) QUIET=1 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

mkdir -p "$STATE" "$CONFIG"
# Remember where the repo was last time, so links into an old clone location count as ours.
PREV_SRC=""
if [ -f "$CONFIG/repo" ]; then
  prev="$(head -n 1 "$CONFIG/repo")"
  [ -n "$prev" ] && [ "$prev" != "$REPO" ] && PREV_SRC="$prev/skills"
fi
printf '%s\n' "$REPO" > "$CONFIG/repo"

log() {
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG"
  [ "$QUIET" = 1 ] || echo "$*"
}

# One run at a time (mkdir is atomic everywhere, unlike flock on macOS).
LOCK="$STATE/sync.lock"
if ! mkdir "$LOCK" 2>/dev/null; then
  if [ -n "$(find "$LOCK" -maxdepth 0 -mmin +10 2>/dev/null)" ]; then
    rm -rf "$LOCK"; mkdir "$LOCK"
  else
    exit 0
  fi
fi
trap 'rm -rf "$LOCK"' EXIT

# ---- pull (and push commits made on this machine) -----------------------------
if [ "$PULL" = 1 ] && git -C "$REPO" rev-parse --abbrev-ref '@{u}' >/dev/null 2>&1; then
  export GIT_TERMINAL_PROMPT=0
  if git -C "$REPO" fetch --quiet 2>>"$LOG"; then
    behind=$(git -C "$REPO" rev-list --count 'HEAD..@{u}')
    ahead=$(git -C "$REPO" rev-list --count '@{u}..HEAD')
    if [ "$behind" -gt 0 ] && [ "$ahead" -eq 0 ]; then
      if git -C "$REPO" merge --ff-only --quiet '@{u}' 2>>"$LOG"; then
        log "pulled $behind commit(s)"
      else
        log "WARN: could not fast-forward (local edits conflict with incoming changes)"
      fi
    elif [ "$behind" -gt 0 ]; then
      if git -C "$REPO" rebase --autostash --quiet '@{u}' >>"$LOG" 2>&1; then
        log "rebased $ahead local commit(s) onto $behind incoming"
      else
        git -C "$REPO" rebase --abort >/dev/null 2>&1
        log "WARN: local and remote commits conflict; resolve by hand in $REPO"
      fi
    fi
    ahead=$(git -C "$REPO" rev-list --count '@{u}..HEAD')
    behind=$(git -C "$REPO" rev-list --count 'HEAD..@{u}')
    if [ "$ahead" -gt 0 ] && [ "$behind" -eq 0 ]; then
      if git -C "$REPO" push --quiet 2>>"$LOG"; then
        log "pushed $ahead commit(s)"
      else
        log "WARN: push failed"
      fi
    fi
  else
    log "WARN: fetch failed (offline?)"
  fi
fi

# ---- link ---------------------------------------------------------------------
excluded() {
  [ -f "$CONFIG/exclude" ] && grep -qxF "$1" <(sed 's/#.*//; s/[[:space:]]*$//' "$CONFIG/exclude")
}

for target in "${TARGETS[@]}"; do
  mkdir -p "$target"

  # Remove our links whose skill is gone, excluded here, or in the repo's old location.
  for link in "$target"/*; do
    [ -L "$link" ] || continue
    dest="$(readlink "$link")"
    old=0
    case "$dest" in
      "$SRC"/*) ;;
      *) [ -n "$PREV_SRC" ] && case "$dest" in "$PREV_SRC"/*) old=1 ;; esac
         [ "$old" = 1 ] || continue ;;
    esac
    name="$(basename "$link")"
    if [ "$old" = 1 ] || [ ! -f "$dest/SKILL.md" ] || excluded "$name"; then
      rm "$link" && log "unlinked $name from $target"
    fi
  done

  for dir in "$SRC"/*/; do
    dir="${dir%/}"; name="$(basename "$dir")"
    [ -f "$dir/SKILL.md" ] || continue
    excluded "$name" && continue
    link="$target/$name"
    if [ -L "$link" ]; then
      [ "$(readlink "$link")" = "$dir" ] && continue
      if [ -e "$link" ]; then
        log "WARN: $link links somewhere else; leaving it alone"; continue
      fi
      rm "$link"  # dangling link
    elif [ -e "$link" ]; then
      log "WARN: $link is a real folder (installed another way?); leaving it alone"; continue
    fi
    ln -s "$dir" "$link" && log "linked $name into $target"
  done
done

# Keep the log short.
if [ "$(wc -l < "$LOG")" -gt 500 ]; then
  tail -n 200 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
fi
exit 0
