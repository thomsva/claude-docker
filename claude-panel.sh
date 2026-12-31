#!/usr/bin/env bash
# For the VSCodium user setting claudeCode.claudeProcessWrapper (absolute path).
# The extension passes the path of its own Claude Code first, then the arguments.
# Projects listed in projects.txt run in their container. All others run on the host, NOT isolated.
set -euo pipefail
here=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd -P)
cwd=$(pwd -P)

# The list is read on fd 3: stdin belongs to the extension.
while read -r line <&3 || [ -n "$line" ]; do
  case $line in ''|'#'*) continue;; esac
  project=$(cd "${line/#\~\//$HOME/}" 2>/dev/null && pwd -P) || continue   # not on this computer
  case "$cwd/" in
    "$project"/*)
      [ -f "$project/claude-docker/Dockerfile" ] || { echo "claude-panel: no claude-docker/Dockerfile in $project" >&2; exit 1; }
      cd "$project"; shift; exec 3<&-
      exec "$here/claude-terminal.sh" claude "$@";;
  esac
done 3< "$here/projects.txt"

die "$cwd is not in a project listed in $here/projects.txt, so Claude was not started"
