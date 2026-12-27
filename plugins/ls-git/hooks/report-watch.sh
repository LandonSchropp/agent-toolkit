#!/usr/bin/env bash

set -euo pipefail

# Tells herdr whether this session is watching pull requests between turns, as the workspace's
# `watching` token: through `herdr-pull-request-status watch`, or a `/steward` or `/ship` watch.

input=$(cat)

[[ -n "${HERDR_WORKSPACE_ID:-}" ]] || exit 0

watching=$(jq --raw-output '
  any(.background_tasks[]?; .command // "" | contains("herdr-pull-request-status watch"))
  or any(.session_crons[]?; .prompt | startswith("/steward --tend"))
' <<<"$input")

if [[ "$watching" == "true" ]]; then
  token=(--token watching=1)
else
  token=(--clear-token watching)
fi

herdr workspace report-metadata "$HERDR_WORKSPACE_ID" --source ls-git "${token[@]}" >/dev/null || true
