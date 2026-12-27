#!/usr/bin/env bash

set -euo pipefail

# Tells herdr whether this session is watching pull requests between turns, as the workspace's
# `watching` token: through the `babysit` skill's monitor, or a `/steward` or `/ship` watch.

input=$(cat)

[[ -n "${HERDR_WORKSPACE_ID:-}" ]] || exit 0

watching=$(jq --raw-output '
  any(.background_tasks[]?; .type == "monitor" and .description == "Pull request status changes")
  or any(.session_crons[]?; .prompt | startswith("/steward --tend"))
' <<<"$input")

if [[ "$watching" == "true" ]]; then
  token=(--token watching=1)
else
  token=(--clear-token watching)
fi

herdr workspace report-metadata "$HERDR_WORKSPACE_ID" --source ls-git "${token[@]}" >/dev/null || true
