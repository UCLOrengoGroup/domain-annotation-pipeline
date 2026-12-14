#!/bin/sh

set -eu

config="$(dirname "$0")/../conf/dependencies.config"
version="$(sed -n "s/^[[:space:]]*foldseek_version[[:space:]]*=[[:space:]]*['\"]\\([^'\"]*\\)['\"].*/\\1/p" "$config")"
if [ -z "$version" ] || [ "$(printf '%s\n' "$version" | wc -l | tr -d ' ')" != 1 ]; then
    echo "Expected exactly one foldseek_version in $config" >&2
    exit 1
fi
printf '%s\n' "$version"
