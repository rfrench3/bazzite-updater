#!/usr/bin/env bash

set -euo pipefail

BASEDIR=$(cd "$(dirname "$0")" && pwd)

while IFS= read -r line || [[ -n "$line" ]]; do
    echo "$line"
    sleep 0.05
done < "$BASEDIR/uupd-success.txt"
