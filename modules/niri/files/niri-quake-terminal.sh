# OmniWM's quake terminal on niri (Alt+Shift+Return): a floating Ghostty, placed by
# its window rule in config.kdl. Hiding closes the window; the tmux session
# inside keeps the shell for the next time, so closing asks nothing.

app_id="com.mitchellh.ghostty.quake"
read -r id focused < <(niri msg -j windows | jq -r --arg id "$app_id" 'first(.[] | select(.app_id == $id)) | "\(.id) \(.is_focused)"') || true

if [ -z "${id:-}" ]; then
  ghostty --class="$app_id" --confirm-close-surface=false -e tmux new-session -A -s quake &
  # niri does not warp the pointer to a newly opened window. Left outside it,
  # focus-follows-mouse hands focus to the window below at the next mouse
  # move, and niri-quake-autohide closes the quake terminal. focus-window
  # warps the pointer in (warp-mouse-to-focus).
  for _ in $(seq 50); do
    id="$(niri msg -j windows | jq -r --arg id "$app_id" 'first(.[] | select(.app_id == $id)) | .id')"
    if [ -n "$id" ]; then
      niri msg action focus-window --id "$id"
      break
    fi
    sleep 0.1
  done
  wait
  exit 0
fi

if [ "$focused" = true ]; then
  niri msg action close-window --id "$id"
  exit 0
fi

# Bring it to the workspace in front of the user, as OmniWM does.
workspace="$(niri msg -j workspaces | jq -r 'first(.[] | select(.is_focused)) | .idx')"
niri msg action move-window-to-workspace --window-id "$id" --focus false "$workspace"
niri msg action focus-window --id "$id"
