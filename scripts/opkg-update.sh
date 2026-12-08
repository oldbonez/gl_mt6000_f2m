#!/bin/sh
#
# script to reinstall packages after firmware
#
set -euo pipefail

PKG_LIST="${1:-}"

if [ -z "$PKG_LIST" ]; then
    echo "Usage: $0 <package-list-file>" >&2
    exit 1
fi

if [ ! -f "$PKG_LIST" ]; then
    echo "Error: package list file not found: $PKG_LIST" >&2
    exit 1
fi

opkg update

while IFS= read -r pkg; do
    # Trim leading/trailing whitespace
    pkg=$(printf '%s' "$pkg" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')

    # Skip empty lines and comments
    [ -z "$pkg" ] && continue
    case "$pkg" in
        \#*) continue ;;
    esac

    # Allow only package names consisting of:
    # letters, digits, dot, underscore, dash
    case "$pkg" in
        *[!A-Za-z0-9._-]*)
            echo "Skipping invalid package name: $pkg" >&2
            continue
            ;;
    esac

    echo "Installing: $pkg"
    opkg install "$pkg"
done < "$PKG_LIST"
