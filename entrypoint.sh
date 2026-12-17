#!/bin/sh
set -e

# 1. DNS fix for Kata microVM
printf "nameserver 8.8.8.8\nnameserver 1.1.1.1\n" > /etc/resolv.conf

# 2. Allow Git to operate on mounted host folders
git config --system --add safe.directory "*"

# 4. PREVENT PERMISSION LOCKS: Tell Git to keep .git/objects and refs group/world-writable
git config --system core.sharedRepository all

# 3. Apply Git URL rewrite system-wide
if [ -n "$GITHUB_TOKEN" ]; then
    echo "[entrypoint] GITHUB_TOKEN detected. Setting up HTTPS rewrite in /etc/gitconfig..."
    git config --system url."https://x-access-token:${GITHUB_TOKEN}@github.com/".insteadOf "git@github.com:"
    git config --system --add url."https://x-access-token:${GITHUB_TOKEN}@github.com/".insteadOf "https://github.com/"
    git config --system --add url."https://x-access-token:${GITHUB_TOKEN}@github.com/".insteadOf "ssh://git@github.com/"
    echo "[entrypoint] Git rewrite configured successfully."
else
    echo "[entrypoint] GITHUB_TOKEN not set. Running in local-only mode; GitHub HTTPS rewrite skipped."
fi

# 5. Install/refresh OpenCode token-saving tools (ponytail, caveman, rtk)
ENTRYPOINT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if [ -x "$ENTRYPOINT_DIR/setup-opencode-tools.sh" ]; then
    HOME=/home/node XDG_CONFIG_HOME=/home/node/.config \
        "$ENTRYPOINT_DIR/setup-opencode-tools.sh" || \
        echo "[entrypoint] OpenCode tool setup failed; continuing without it." >&2
fi

# 6. Fix ownership of bind-mounted data left by earlier root runs.
mkdir -p /home/node/.cache
chown -R node:node /home/node/.config /home/node/.local /home/node/.claude /home/node/.cache

# 7. Drop root so edits on mounted host directories stay host-user-owned.
export HOME=/home/node
exec setpriv --reuid="$(id -u node)" --regid="$(id -g node)" --init-groups -- "$@"
