#!/usr/bin/env bash
# Run Claude Code, or any other command, in the container of the project you are in.
#   claude-terminal.sh                      start Claude Code
#   claude-terminal.sh claude --continue    Claude Code with arguments
#   claude-terminal.sh bash                 shell, or any other command
#   claude-terminal.sh build                build the image (done automatically the first time)
#   claude-terminal.sh update               rebuild with the newest Claude Code and base image
# The project is the nearest folder, from here upwards, with claude-docker/Dockerfile in it.
# Commands start in the project folder. The container is removed when the command ends.
set -euo pipefail
die() { echo "claude-terminal: $*" >&2; exit 1; }

here=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd -P)
repo=$(pwd -P)
until [ -f "$repo/claude-docker/Dockerfile" ]; do
  [ "$repo" != / ] || die "no claude-docker/Dockerfile in this folder or above it"
  repo=$(dirname "$repo")
done
# These scripts run on the host, so they must stay out of reach of every container.
case "$here/" in "${repo%/}"/*) die "refusing to mount $repo: it contains these scripts";; esac

name=$(basename "$repo" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g')
[ -n "$name" ] || die "cannot make an image name from $repo"
image=$name-claude
volume=$image-config   # login and settings

build() {
  docker build -t "$image" --build-arg HOST_UID="$(id -u)" --build-arg HOST_GID="$(id -g)" "$@" "$repo/claude-docker"
}

case ${1:-} in
  build)  build; exit;;
  update) build --pull --build-arg CLAUDE_REFRESH="$(date +%s)"; exit;;
esac
# Build messages go to stderr: the editor extension reads stdout.
[ -n "$(docker images -q "$image")" ] || build >&2
[ $# -gt 0 ] || set -- claude

# The Dockerfile sets CLAUDE_CONFIG_DIR to <home of its user>/.claude
config=$(docker image inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$image" | sed -n 's/^CLAUDE_CONFIG_DIR=//p')
[ -n "$config" ] || die "the Dockerfile does not set CLAUDE_CONFIG_DIR"

args=(--rm -i --init --cap-drop=ALL --security-opt=no-new-privileges)
if [ -t 0 ] && [ -t 1 ]; then args+=(-t -e "TERM=${TERM:-xterm-256color}" -e "COLORTERM=${COLORTERM:-}"); fi

# Same path as on the host, so paths in logs and links work in both places.
args+=(-v "$repo:$repo" -w "$repo")
args+=(-v "$volume:$config")
args+=(-v /etc/localtime:/etc/localtime:ro)

# Chat history and memory of this project only, shared with the host so the panel can list them.
history=projects/${repo//[^a-zA-Z0-9]/-}
mkdir -p "$HOME/.claude/$history"
args+=(-v "$HOME/.claude/$history:$config/$history")

# Set by the editor extension.
for v in $(compgen -e); do
  case $v in
    CLAUDE_CODE_ENTRYPOINT|CLAUDE_AGENT_SDK_*|CLAUDE_CODE_SDK_*|CLAUDE_CODE_HOST_*|CLAUDE_CODE_EMIT_*|CLAUDE_CODE_ENABLE_*|\
    CLAUDE_CODE_DESKTOP_*|CLAUDE_CODE_QUESTION_*|CLAUDE_CODE_STARTUP_*|MCP_CONNECTION_*|DISABLE_TELEMETRY) args+=(-e "$v");;
  esac
done

# Claude must not be able to change its own image.
args+=(-v "$repo/claude-docker:$repo/claude-docker:ro")

# Commits work inside; push from the host, no SSH keys are mounted.
# Hooks and git config are read-only because git on the host would execute what they contain.
if [ -f "$HOME/.gitconfig" ]; then args+=(-v "$HOME/.gitconfig:$(dirname "$config")/.gitconfig:ro"); fi
if [ -d "$repo/.git" ]; then
  mkdir -p "$repo/.git/hooks"
  args+=(-v "$repo/.git/hooks:$repo/.git/hooks:ro" -v "$repo/.git/config:$repo/.git/config:ro")
fi

exec docker run "${args[@]}" "$image" "$@"
