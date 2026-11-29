#!/bin/sh
set -eu
vanish_dir=$(CDPATH= cd "$(dirname "$0")" && pwd)
game_dir="$vanish_dir/game"
godot_bin=$(command -v godot || printf '%s\n' /Applications/Godot.app/Contents/MacOS/Godot)
if [ "$(uname -s)" = Darwin ]; then
    exec /bin/sh "$vanish_dir/macos/launch.sh" "$game_dir" "$godot_bin" "$@"
fi
exec "$godot_bin" --path "$game_dir" "$@"
