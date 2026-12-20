#!/bin/sh
# Exercise the Settings switch without changing the system timer.
#   dir=$(mktemp -d)
#   ln -s "$PWD/tests/fake-systemctl.sh" "$dir/systemctl"
#   echo enabled > "$dir/state"
#   PATH="$dir:$PATH" bazzite-updater
# Use "masked" to hide the switch or touch "$dir/refuse" to simulate denied access.

set -eu
dir=$(dirname "$0")
case "$*" in
    "is-enabled -- "*.timer)
        cat "$dir/state"
        grep -qx enabled "$dir/state"
        ;;
    "enable --now -- "*.timer|"disable --now -- "*.timer)
        test ! -e "$dir/refuse" || exit 1
        echo "${1}d" > "$dir/state"
        ;;
    *) exit 1 ;;
esac
