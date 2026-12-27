# Claude Code + Python for this project. Built and started by the scripts in the shared claude-docker repository.
FROM debian:trixie-slim

SHELL ["/bin/bash", "-euo", "pipefail", "-c"]
ENV LANG=C.UTF-8

# Add the tools of the project here.
RUN apt-get update && apt-get install -y --no-install-recommends \
      python3 python3-venv \
      ca-certificates curl gnupg git less jq procps ripgrep file xz-utils unzip \
    && rm -rf /var/lib/apt/lists/*

# Same user id as on the host, so files in the repository keep the right owner.
ARG HOST_UID=1000
ARG HOST_GID=1000
RUN groupadd -o -g "$HOST_GID" dev && useradd -o -m -s /bin/bash -u "$HOST_UID" -g "$HOST_GID" dev \
    && mkdir -p /home/dev/.claude/projects && chown -R dev:dev /home/dev

# Claude Code last, so that "claude-terminal.sh update" only rebuilds from here.
ARG CLAUDE_REFRESH=0
RUN echo "refresh ${CLAUDE_REFRESH}" \
    && mkdir -p /etc/apt/keyrings \
    && curl -fsSL -o /etc/apt/keyrings/claude-code.asc https://downloads.claude.ai/keys/claude-code.asc \
    && gpg --show-keys --with-colons /etc/apt/keyrings/claude-code.asc | grep -q '^fpr:*31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE:' \
    && echo "deb [signed-by=/etc/apt/keyrings/claude-code.asc] https://downloads.claude.ai/claude-code/apt/latest latest main" > /etc/apt/sources.list.d/claude-code.list \
    && apt-get update && apt-get install -y --no-install-recommends claude-code \
    && rm -rf /var/lib/apt/lists/* /root/.gnupg

# claude-terminal.sh reads CLAUDE_CONFIG_DIR: it must be <home of the user>/.claude
ENV CLAUDE_CONFIG_DIR=/home/dev/.claude \
    DISABLE_AUTOUPDATER=1

USER dev
CMD ["claude"]
