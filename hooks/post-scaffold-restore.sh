#!/usr/bin/env bash
# Post-edit hook: restore NuGet packages after a .csproj file was edited.
#
# A restore also rewrites packages.lock.json, in every project that depends on
# the edited one and sometimes even when it fails. So the hook compares the lock
# files before and after, and tells Claude which ones changed. It says nothing
# when the restore worked and changed none.
#
#   CWM_RESTORE=off   disable the hook, for example where a package has to be
#                     reviewed before it is downloaded. Claude Code cannot turn
#                     off a single plugin hook, hence the switch.
#
# File path comes from $1, CLAUDE_EDITED_FILE, or the PostToolUse stdin JSON.
# With no path at all (manual use), restore runs unconditionally.

set -euo pipefail

[[ "${CWM_RESTORE:-on}" == "off" ]] && exit 0

# shellcheck source=hooks/format-lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/format-lib.sh"

FILE="${1:-${CLAUDE_EDITED_FILE:-}}"
if [[ -z "$FILE" ]] && [[ ! -t 0 ]]; then
    FILE=$(json_field "$(cat)" '.tool_input.file_path' file_path)
fi

# Windows backslash paths (C:\Users\... -> C:/Users/...)
FILE="${FILE//\\//}"

if [[ -n "$FILE" && "$FILE" != *.csproj ]]; then
    exit 0
fi

# Checksum and path of each lock file in the repository, sorted for comm.
# Prints nothing outside a git repository.
ROOT=$(git -C "$(dirname "${FILE:-./x}")" rev-parse --show-toplevel 2>/dev/null) || ROOT=""
lock_files() {
    [[ -z "$ROOT" ]] && return 0
    (
        cd "$ROOT" || exit 0
        git ls-files -z --cached --others --exclude-standard -- '*packages*.lock.json' |
            while IFS= read -r -d '' lock; do
                if [[ -f "$lock" ]]; then cksum "$lock"; fi
            done | LC_ALL=C sort -u
    )
}

# The folder of the session, as before; the edited project when that folder has
# nothing to restore.
TARGET=()
if [[ -n "$FILE" ]] && ! compgen -G '*.sln' >/dev/null && ! compgen -G '*.slnx' >/dev/null &&
    ! compgen -G '*.*proj' >/dev/null; then
    TARGET=("$FILE")
fi

BEFORE=$(lock_files)
STATUS=0
OUTPUT=$(dotnet restore ${TARGET[@]+"${TARGET[@]}"} --verbosity quiet 2>&1) || STATUS=$?
AFTER=$(lock_files)

# cksum prints "checksum size path"; keep the path, which may hold spaces
CHANGED=$(LC_ALL=C comm -13 <(printf '%s\n' "$BEFORE") <(printf '%s\n' "$AFTER") |
    sed -E 's/^[0-9]+ [0-9]+ /- /' | grep -v '^$') || true

NOTE=""
if [[ $STATUS -ne 0 ]]; then
    ERRORS=$(printf '%s\n' "$OUTPUT" | grep -i 'error' | LC_ALL=C sort -u | head -5 | cut -c1-400) || true
    NOTE="dotnet restore failed after the edit to ${FILE:-the project}."
    [[ -n "$ERRORS" ]] && NOTE+=$'\n'"$ERRORS"
    [[ -n "$CHANGED" ]] && NOTE+=$'\n'"It still changed these lock files, which may now be wrong. Fix the project and restore again, or put them back:"$'\n'"$CHANGED"
elif [[ -n "$CHANGED" ]]; then
    NOTE="dotnet restore ran after the edit to ${FILE:-the project} and changed these lock files. Commit each one with the edit, or put it back if that change was not meant:"$'\n'"$CHANGED"
fi
[[ -z "$NOTE" ]] && exit 0

# Claude does not see plain stdout from a PostToolUse hook, only this JSON.
NOTE=$(printf '%s' "$NOTE" | tr '\t\r' '  ' | LC_ALL=C tr -d '\000-\010\013-\037' |
    sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | awk 'NR > 1 { printf "\\n" } { printf "%s", $0 }')
printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$NOTE"
