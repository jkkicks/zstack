#!/usr/bin/env bash
# One-time setup on macOS or Linux: link the skills now and sync every 15 minutes.
#
#   git clone <this repo> ~/Dev/skills && ~/Dev/skills/scripts/install.sh
#   scripts/install.sh --uninstall    # stop syncing and remove the links
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
SYNC="$REPO/scripts/sync.sh"
LABEL="dev.agent-skills.sync"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
CRON_TAG="# agent-skills-sync"
chmod +x "$SYNC" "$REPO"/skills/*/scripts/* 2>/dev/null || true

if [ "${1:-}" = "--uninstall" ]; then
  if [ "$(uname)" = Darwin ]; then
    launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
    rm -f "$PLIST"
  else
    { crontab -l 2>/dev/null || true; } | { grep -vF "$CRON_TAG" || true; } | crontab - || true
  fi
  for target in "$HOME/.claude/skills" "$HOME/.agents/skills"; do
    for link in "$target"/*; do
      [ -L "$link" ] || continue
      case "$(readlink "$link")" in "$REPO/skills/"*) rm "$link"; echo "removed $link" ;; esac
    done
  done
  echo "Uninstalled. The repo at $REPO is untouched."
  exit 0
fi

"$SYNC"

if [ "$(uname)" = Darwin ]; then
  mkdir -p "$(dirname "$PLIST")"
  cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array><string>/bin/bash</string><string>$SYNC</string><string>--quiet</string></array>
  <key>EnvironmentVariables</key>
  <dict><key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string></dict>
  <key>RunAtLoad</key><true/>
  <key>StartInterval</key><integer>900</integer>
</dict>
</plist>
EOF
  launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$PLIST"
  echo "Scheduled with launchd ($PLIST): at login and every 15 minutes."
else
  command -v crontab >/dev/null || { echo "crontab not found: install cron, or run $SYNC from a systemd timer." >&2; exit 1; }
  line="*/15 * * * * /bin/bash '$SYNC' --quiet $CRON_TAG"
  boot="@reboot sleep 60 && /bin/bash '$SYNC' --quiet $CRON_TAG"
  existing="$(crontab -l 2>/dev/null | grep -vF "$CRON_TAG" || true)"
  { [ -n "$existing" ] && printf '%s\n' "$existing"; printf '%s\n%s\n' "$line" "$boot"; } | crontab -
  echo "Scheduled with cron: at boot and every 15 minutes."
fi
echo "Log: ~/.local/state/agent-skills/sync.log"
