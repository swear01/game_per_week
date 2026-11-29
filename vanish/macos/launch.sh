#!/bin/sh
set -eu

game_dir=$1
godot_bin=$(realpath "$2")
shift 2
# Engine switches that load a different project or skip its extensions defeat the guard.
for arg do
    case "$arg" in
        --|++) break ;;
        --recovery-mode|--main-pack|--path|--project-manager|-p|--editor|-e)
            echo "Cannot use $arg with the Vanish playtest launcher." >&2
            exit 1 ;;
    esac
done
app=${godot_bin%/Contents/MacOS/*}
if [ "$app" = "$godot_bin" ] || [ ! -d "$app" ]; then
    echo "Background launch needs a Godot macOS app bundle." >&2
    exit 1
fi
if ! xcode-select -p >/dev/null 2>&1; then
    echo "Vanish background launch requires the Xcode Command Line Tools." >&2
    exit 1
fi
support=$(CDPATH= cd "$(dirname "$0")" && pwd)
stage=$(mktemp -d "${TMPDIR:-/tmp}/vanish-play.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
trap 'exit 1' HUP INT TERM
mkdir "$stage/build" "$stage/game"
# Keep generated binaries and the extension registry out of the source project.
rsync -a --exclude='/.godot' "$game_dir/" "$stage/game/"
mkdir "$stage/game/macos_launch"
printf '%s\n' "$game_dir" > "$stage/source-project"
cd "$stage/build"
"$godot_bin" --headless --dump-gdextension-interface >/dev/null
xcrun clang -dynamiclib -fobjc-arc -framework AppKit -I . \
    "$support/background_launch.m" -o "$stage/game/macos_launch/background_launch.dylib"
cp "$support/background_launch.gdextension" "$stage/game/macos_launch/"
"$godot_bin" --headless --path "$stage/game" --import >/dev/null
# Godot can continue after a missing extension. Prove this copy loads before opening a GUI.
"$godot_bin" --headless --path "$stage/game" --quit > "$stage/preflight.log"
if ! grep -Fxq 'Vanish background launch guard loaded' "$stage/preflight.log"; then
    echo "Vanish launch guard failed verification." >&2
    exit 1
fi

# The waiter owns the snapshot until the game exits, even if its terminal closes.
# open inherits these dispositions. Ordinary launch failures still run the EXIT cleanup.
trap '' HUP INT TERM
/usr/bin/open -g -n -W -a "$app" --args --path "$stage/game" "$@"
