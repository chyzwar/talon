#!/usr/bin/env bash
# Slice 353a (proposed rule R-HO1): the implicit default host of a name has one place, `Host.with_default_host` (cli/lib/Host.roc), so that a later native artifact host can find and change it.
# No string literal of cli/ outside cli/lib/Host.roc has the text `github:`. Help texts and messages that list the prefixes take them from the `Host` table.
# Comments are not read. A record field (`github: Bool.False`) is not a string.
# Usage: scripts/check-default-host.sh [root]   (default: the root of the repo). Exit 1 and one line `<file>:<line>: <text>` for each string.
set -u
cd "${1:-$(dirname "$0")/..}" || exit 2
found=$(find cli -name '*.roc' ! -path cli/lib/Host.roc -print0 | sort -z | xargs -0 awk '
    /^[ \t]*#/ { next }
    /^[ \t]*\\\\/ { if (index($0, "github:")) print FILENAME ":" FNR ": " $0; next }
    {
        rest = $0
        while (match(rest, /"([^"\\]|\\.)*"/)) {
            if (index(substr(rest, RSTART, RLENGTH), "github:")) { print FILENAME ":" FNR ": " $0; break }
            rest = substr(rest, RSTART + RLENGTH)
        }
    }')
[ -z "$found" ] && exit 0
printf '%s\n' "$found"
echo "^^^ the text github: is in a string only in cli/lib/Host.roc: use Host.with_default_host or the Host table"
exit 1
