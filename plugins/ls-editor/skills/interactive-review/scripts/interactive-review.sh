#!/usr/bin/env bash

set -euo pipefail

source "$(dirname "$0")/../../editor/lib/editor.sh"

function print_help() {
  echo "Usage: interactive-review.sh <mode> [<arguments>] [--directory <path>] [--name <name>]"
  echo
  echo "Opens Hunk in a background herdr tab named <name> and prints the repository"
  echo "holding the review, which in diff mode is a temporary one. Returns right after"
  echo "starting Hunk; it doesn't wait for a decision. Must run inside herdr, from"
  echo "Claude Code. Only the session that opened a review can reload it."
  echo
  echo "If a review of the same repository is already open, reloads it in place,"
  echo "keeping the user's comments. If a review of another repository is open,"
  echo "refuses rather than closing it."
  echo
  echo "A mode with no changes to review prints an error and exits 1 without opening"
  echo "a review. If Hunk doesn't register within about 10 seconds, closes the tab and"
  echo "exits 1."
  echo
  echo "Modes:"
  echo
  echo "  working                 Review unstaged changes, including untracked files."
  echo "  staged                  Review staged changes only."
  echo "  commit <sha>            Review a single commit's diff (its parent to itself)."
  echo "  diff <before> <after>   Review one path against another. Both are files, or"
  echo "                          both are directories, and neither needs to be in a"
  echo "                          repository."
  echo
  echo "Options:"
  echo
  echo "  --directory <path>  Repository to review. Required by every mode but 'diff'."
  echo "  --name <name>       Label of the review tab. Defaults to 'review'."
  echo "  --help              Show this help message and exit."
}

# Refuse to open Hunk on nothing, which is almost always the wrong mode. Each check mirrors what
# Hunk shows in that mode, not whether the repository is dirty.
function require_changes_to_review() {
  case "$1" in
  working)
    if ! git diff --quiet || [[ -n "$(git ls-files --others --exclude-standard)" ]]; then
      return 0
    fi
    ;;
  staged | diff) if ! git diff --cached --quiet; then return 0; fi ;;
  commit)
    # A root commit has no parent, so compare it with the empty tree.
    local base
    base="$(git rev-parse --verify --quiet "$2^" || git hash-object -t tree /dev/null)"
    if ! git diff --quiet "$base" "$2"; then return 0; fi
    ;;
  esac

  echo "Error: The '$1' mode has no changes to review. Double check the mode is correct." >&2
  exit 1
}

# Copy one revision's content into the ephemeral repository. Handles both individual files and
# directories.
function copy_revision() {
  local source="$1" scratch
  scratch="$(mktemp -d)"

  if [[ -d "$source" ]]; then
    cp -R "$source/." "$scratch"
  else
    cp "$source" "$scratch/$(basename "$source")"
  fi

  find "$scratch" -name .git -prune -exec rm -rf {} +
  cp -R "$scratch/." .
}

# Stage two paths as the before and after of the ephemeral repository for this workspace and tab
# name, and move into it. While a review is open the repository is updated in place, so the review
# reloads rather than starting over.
function prepare_diff() {
  local before after repository amend=(--amend)

  before="$(realpath "$1")"
  after="$(realpath "$2")"
  repository="$(realpath "${TMPDIR:-/tmp}")/agent-toolkit/review-$(editor_workspace)-$name"

  [[ -n "$(review_tab)" ]] || rm -rf "$repository"
  mkdir -p "$repository"
  cd "$repository"

  if [[ ! -d .git ]]; then
    git init --quiet .
    amend=()

    # Marks the repository as ephemeral, so approving the review records nothing.
    git config --local review.ephemeral true
  fi

  # These files are reviewed precisely because they are outside version control, so the global
  # ignore list — .env, *.local.md, tmp/ — must not decide what the user gets to see. Hence --force.
  find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
  copy_revision "$before"
  git add --all --force

  git commit --quiet --allow-empty ${amend[@]+"${amend[@]}"} --message before

  find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
  copy_revision "$after"
  git add --all --force
}

# The tab of this workspace's review named $name, if its Hunk is still running.
function review_tab() {
  local pid

  pid="$(cat "$state/pid" 2>/dev/null)" || return 0
  hunk session list --json | jq --exit-status --argjson pid "$pid" 'any(.sessions[]; .pid == $pid)' >/dev/null &&
    cat "$state/tab" || true
}

# Record the process ID Hunk registered with, or fail when this tab's Hunk hasn't registered yet.
function record_hunk_pid() {
  local group pid

  group="$(cat "$state/pid" 2>/dev/null)" || return 1
  [[ -n "$group" ]] || return 1

  for pid in $(hunk session list --json | jq '.sessions[].pid'); do
    if [[ "$(ps -o pgid= -p "$pid" | tr -d ' ')" == "$group" ]]; then
      echo "$pid" >"$state/pid"
      return 0
    fi
  done

  return 1
}

directory=""
name="review"
positionals=()

while [[ $# -gt 0 ]]; do
  case "$1" in
  --help)
    print_help
    exit 0
    ;;
  --directory)
    directory="$2"
    shift 2
    ;;
  --name)
    name="$2"
    shift 2
    ;;
  -*)
    echo "Error: The option $1 is invalid." >&2
    echo >&2
    print_help >&2
    exit 1
    ;;
  *)
    positionals+=("$1")
    shift
    ;;
  esac
done

editor_require_workspace

if [[ -z "${CLAUDE_CODE_SESSION_ID:-}" ]]; then
  echo "Error: This command can only be run by Claude Code." >&2
  exit 1
fi

# Match the tab label run-command.sh gives the review.
name=$(printf '%s' "$name" | tr '[:upper:] _' '[:lower:]-')

# The session, tab, Hunk subcommand, directory and Hunk process ID of this workspace's review named
# $name.
state="${TMPDIR:-/tmp}/agent-toolkit/hunk-verdict/reviews/$(editor_workspace)-$name"

mode="${positionals[0]:-}"

if [[ -z "$mode" ]]; then
  echo "Error: A mode is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

if [[ "$mode" != "diff" ]]; then
  if [[ -z "$directory" ]]; then
    echo "Error: The --directory flag is required." >&2
    echo >&2
    print_help >&2
    exit 1
  fi

  cd "$directory"
fi

case "$mode" in
working | staged)
  if [[ "${#positionals[@]}" -gt 1 ]]; then
    echo "Error: The $mode mode does not take a sha." >&2
    echo >&2
    print_help >&2
    exit 1
  fi
  ;;
commit)
  if [[ "${#positionals[@]}" -ne 2 ]]; then
    echo "Error: The commit mode requires a single sha." >&2
    echo >&2
    print_help >&2
    exit 1
  fi
  if ! git rev-parse --verify --quiet "${positionals[1]}^{commit}" >/dev/null 2>&1; then
    echo "Error: The sha ${positionals[1]} is not a valid commit." >&2
    exit 1
  fi
  ;;
diff)
  if [[ "${#positionals[@]}" -ne 3 ]]; then
    echo "Error: The diff mode requires a before path and an after path." >&2
    echo >&2
    print_help >&2
    exit 1
  fi

  for path in "${positionals[1]}" "${positionals[2]}"; do
    if [[ ! -e "$path" ]]; then
      echo "Error: The path $path does not exist." >&2
      exit 1
    fi
  done

  [[ -d "${positionals[1]}" ]] && before_is_directory=true || before_is_directory=false
  [[ -d "${positionals[2]}" ]] && after_is_directory=true || after_is_directory=false

  if [[ "$before_is_directory" != "$after_is_directory" ]]; then
    echo "Error: The before and after paths must both be files or both be directories." >&2
    exit 1
  fi
  ;;
*)
  echo "Error: The mode $mode is invalid." >&2
  echo >&2
  print_help >&2
  exit 1
  ;;
esac

# The arguments Hunk reviews each mode with.
case "$mode" in
working)
  require_changes_to_review working
  hunk_arguments=(diff --watch)
  ;;
staged)
  require_changes_to_review staged
  hunk_arguments=(diff --staged --watch)
  ;;
commit)
  require_changes_to_review commit "${positionals[1]}"
  hunk_arguments=(show --watch "${positionals[1]}")
  ;;
diff)
  prepare_diff "${positionals[1]}" "${positionals[2]}"
  require_changes_to_review diff
  hunk_arguments=(diff --staged --watch)
  ;;
esac

tab="$(review_tab)"

# When a review is already open, reload it with these changes rather than opening another.
if [[ -n "$tab" ]]; then
  if [[ "$(cat "$state/session")" != "$CLAUDE_CODE_SESSION_ID" ]]; then
    echo "Error: Another session's review named $name is open in this workspace. Pick another --name." >&2
    exit 1
  fi

  open_directory="$(cat "$state/directory")"

  if [[ "$open_directory" != "$(pwd -P)" ]]; then
    echo "Error: A review of $open_directory is already open in this workspace. Close it first." >&2
    exit 1
  fi

  # The hunk-verdict hook records an approval only for a review launched as `hunk diff`, so a reload
  # must keep the subcommand the review was launched with.
  if [[ "$(cat "$state/subcommand")" != "${hunk_arguments[0]}" ]]; then
    echo "Error: The open review can't switch between commit mode and the other modes. Close it first." >&2
    exit 1
  fi

  # Reload the open review in place, which keeps the user's comments.
  hunk session reload --repo "$PWD" -- "${hunk_arguments[@]}" >/dev/null
# Otherwise, open Hunk in a new review tab.
else
  rm -rf "$state"
  mkdir -p "$state"
  echo "$CLAUDE_CODE_SESSION_ID" >"$state/session"
  echo "${hunk_arguments[0]}" >"$state/subcommand"
  pwd -P >"$state/directory"

  # The tab's shell evaluates this string, so every word is quoted for it.
  printf -v command 'echo $$ > %q; exec %s' "$state/pid" "$(printf '%q ' hunk "${hunk_arguments[@]}")"

  "$(dirname "$0")/../../editor/scripts/run-command.sh" \
    --command "$command" --name "$name" --background >"$state/tab"

  # Wait for this tab's Hunk to register.
  attempts=0
  until record_hunk_pid; do
    if ((++attempts == 20)); then
      editor_close_tab "$(cat "$state/tab")" 2>/dev/null || true
      echo "Error: Hunk didn't register in time in the $name tab." >&2
      exit 1
    fi
    sleep 0.5
  done
fi

# Print the repository holding the review, which in diff mode is the temporary one.
pwd
