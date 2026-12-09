# Hide niri-quake-terminal when focus leaves it, as OmniWM's quake terminal
# does. Started once from config.kdl; closing is safe because the tmux session
# inside keeps the shell.

app_id="com.mitchellh.ghostty.quake"

niri msg -j event-stream | jq --unbuffered -c 'select(.WindowFocusChanged)' | while read -r _; do
  id="$(niri msg -j windows | jq -r --arg id "$app_id" 'first(.[] | select(.app_id == $id and (.is_focused | not))) | .id')" || continue
  if [ -n "$id" ]; then
    niri msg action close-window --id "$id"
  fi
done
