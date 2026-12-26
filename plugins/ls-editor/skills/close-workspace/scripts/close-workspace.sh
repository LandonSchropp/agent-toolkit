#!/usr/bin/env bash

set -euo pipefail

# Closes the calling pane's herdr workspace, removing its worktree first when it owns one.

source "$(dirname "$0")/../../editor/lib/editor.sh"

editor_require_workspace
editor_close_workspace
