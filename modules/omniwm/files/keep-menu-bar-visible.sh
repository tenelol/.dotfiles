#!/usr/bin/env bash
set -euo pipefail

# OmniWM turns macOS menu bar auto-hide on whenever its full-width bar sits in
# the menu bar row, and has no setting against it. It writes the preference
# only when it starts or the bar layout changes, so turning auto-hide back off
# here holds until the next time (docs/window-managers.md).
[[ "$(/usr/bin/defaults read -g _HIHideMenuBar 2>/dev/null || echo 0)" == 1 ]] || exit 0

# System Events applies the change at once; `defaults write` alone waits for
# the next login.
/usr/bin/osascript -e 'tell application "System Events" to tell dock preferences to set autohide menu bar to false'
