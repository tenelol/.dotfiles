# OmniWM's quake terminal on niri (Ctrl+Return): a floating Ghostty, placed by
# its window rule in config.kdl. Hiding closes the window; the tmux session
# inside keeps the shell for the next time.

app_id="com.mitchellh.ghostty.quake"
window="$(niri msg -j windows | jq -c --arg id "$app_id" 'first(.[] | select(.app_id == $id)) // empty')"

if [ -z "$window" ]; then
  exec ghostty --class="$app_id" -e tmux new-session -A -s quake
fi

id="$(jq -r .id <<<"$window")"
if [ "$(jq -r .is_focused <<<"$window")" = true ]; then
  niri msg action close-window --id "$id"
  exit 0
fi

# Bring it to the workspace in front of the user, as OmniWM does.
workspace="$(niri msg -j workspaces | jq -r 'first(.[] | select(.is_focused)) | .name // (.idx | tostring)')"
niri msg action move-window-to-workspace --window-id "$id" --focus false "$workspace"
niri msg action focus-window --id "$id"
