#!/bin/bash
# The states the first pass could not drive through a menu: the popovers behind Add Variable, and the element frames of the list.
set -u
app="$1"; out="$2"; here="$(cd "$(dirname "$0")" && pwd)"
st() { id="$1"; shift; "$here/mac-states.py" "$app" "$out" "$id" "$@" 2>&1 | grep -v "^/"; }
st E-04-ask-each-time --ax -- -SNAPSHOT_SCREEN editor -SNAPSHOT_POPOVER ask
st E-05-all-variables -- -SNAPSHOT_SCREEN editor -SNAPSHOT_POPOVER all
st R-01-list --ax -- -SNAPSHOT_SCREEN deleted -SNAPSHOT_DELETED 5
st R-05-empty --ax -- -SNAPSHOT_SCREEN deleted
