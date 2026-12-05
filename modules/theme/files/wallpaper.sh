# Show or set the Linux desktop's wallpaper. The images live in
# ~/Pictures/Wallpapers, as on macOS, and the apps that follow the wallpaper are
# recolored from it (docs/wallpaper-theming.md).
#
#   wallpaper              print the current image
#   wallpaper NAME|PATH    set it; NAME is a file in ~/Pictures/Wallpapers,
#                          with or without its extension

dir="$HOME/Pictures/Wallpapers"
# Read by apply-theme-wallpaper when the session starts.
state="${XDG_STATE_HOME:-$HOME/.local/state}/wallpaper"

if [ $# -eq 0 ]; then
  if [ ! -e "$state" ]; then
    echo "No wallpaper set yet; pick one from $dir." >&2
    exit 1
  fi
  readlink -f "$state"
  exit 0
fi
if [ $# -ne 1 ]; then
  echo "usage: wallpaper [NAME|PATH]" >&2
  exit 2
fi

if [ -f "$1" ]; then
  image="$1"
elif [ -f "$dir/$1" ]; then
  image="$dir/$1"
else
  shopt -s nullglob
  matches=("$dir/$1".*)
  if [ ${#matches[@]} -ne 1 ]; then
    echo "No single image named $1 in $dir. These are there:" >&2
    for path in "$dir"/*; do
      echo "  $(basename "$path")" >&2
    done
    exit 1
  fi
  image="${matches[0]}"
fi

image="$(realpath "$image")"
mkdir -p "$(dirname "$state")"
ln -sfn "$image" "$state"
"$HOME/.local/bin/apply-theme-wallpaper" fade
# Installed where the colors follow the wallpaper (modules/ghostty).
if command -v ghostty-wallpaper-theme >/dev/null; then
  ghostty-wallpaper-theme "$image"
fi
