#!/bin/sh
set -eu
root=$(CDPATH= cd "$(dirname "$0")" && pwd)
exec "$root/启动游戏.command" -- --eye-purchase-playtest
