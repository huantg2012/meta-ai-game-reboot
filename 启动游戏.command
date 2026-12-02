#!/bin/sh
set -eu

root=$(CDPATH= cd "$(dirname "$0")" && pwd)
project="$root/game"
godot_app="/Applications/Godot.app"

if [ ! -f "$project/project.godot" ]; then
    printf '%s\n' '请把启动脚本放在《Model or Die》的项目根目录。' >&2
    exit 1
fi

if [ ! -d "$godot_app" ]; then
    godot_app="Godot"
fi

exec /usr/bin/open -n -a "$godot_app" --args --path "$project" "$@"
