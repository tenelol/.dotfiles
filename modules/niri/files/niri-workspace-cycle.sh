# Alt+U/I: the previous or next workspace of the focused monitor, looping
# around the ones with windows, like OmniWM's niri layout (infiniteLoop in
# modules/omniwm/files/settings.toml). With no other such workspace, niri's own
# step, which reaches the empty workspace at the end.

direction="$1" # up or down

target="$(niri msg -j workspaces | jq -r --arg direction "$direction" '
  (first(.[] | select(.is_focused))) as $current
  | [.[] | select(.output == $current.output and (.active_window_id != null or .is_focused)) | .idx]
  | sort as $idxs
  | if ($idxs | length) < 2 then empty
    elif $direction == "down" then (first($idxs[] | select(. > $current.idx)) // $idxs[0])
    else (last($idxs[] | select(. < $current.idx)) // $idxs[-1])
    end
')"

if [ -n "$target" ]; then
  niri msg action focus-workspace "$target"
else
  niri msg action "focus-workspace-$direction"
fi
