#!/bin/sh
# Delegate to the focus-safe launcher (background window on macOS).
dir="$(cd "$(dirname "$0")" && pwd)"
for l in Ascend.command Vanish.command; do
    [ -f "$dir/$l" ] && exec /bin/sh "$dir/$l" "$@"
done
echo "No focus-safe launcher found in $dir" >&2; exit 1
