#!/usr/bin/env bash

set -euo pipefail

# When the agent ends its turn while a background command runs, exits 2 with a question: does it need
# the command's result? Asks about each command once per turn.

input="$(cat)"
asked_file="${TMPDIR:-/tmp}/agent-toolkit/check-background-commands/$(jq --raw-output '.session_id' <<<"$input")"

# This is false the first time the agent tries to stop in a turn.
if [[ "$(jq '.stop_hook_active' <<<"$input")" != "true" ]]; then
  rm -f "$asked_file"
fi
mkdir -p "$(dirname "$asked_file")"
touch "$asked_file"

# Each line is "<task ID>: <command>".
tasks="$(jq --raw-output --rawfile asked "$asked_file" '
  ($asked | split("\n")) as $asked
  | .background_tasks[]?
  | select(.type == "shell" and (.id | IN($asked[]) | not))
  | "\(.id): \(.command | gsub("\n"; " "))"
' <<<"$input")"

[[ -n "$tasks" ]] || exit 0
cut -d ':' -f 1 <<<"$tasks" >>"$asked_file"

cat >&2 <<MESSAGE
These background commands are still running:

$tasks

Ending your turn tells the user you're done and calls them over. Decide whether you need each command's result to finish your work.

If you need a result, such as from tests or a build, keep waiting inside this turn. The user's hook asks for this, so it overrides the Bash tool's advice not to sleep or poll. Run this in the foreground with a 600000 millisecond timeout, using the output file path you were given when the command started:

end=\$((SECONDS + 540)); while ((SECONDS < end)) && lsof '<output file>' >/dev/null; do sleep 5; done

Run it again for as long as the command is still running. Once it finishes, read the output and carry on with your work.

If you don't need a result, such as from a server, or if a command is waiting for the user to do something, end your turn now. The user reads your last message first, so restate anything they need to know or do, along with any status footer. Don't mention this check.
MESSAGE
exit 2
