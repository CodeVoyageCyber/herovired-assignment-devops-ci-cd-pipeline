#!/usr/bin/env bash
set -euo pipefail

: "${DEPLOY_HOST:?DEPLOY_HOST is required}"
: "${DEPLOY_USER:?DEPLOY_USER is required}"
: "${DEPLOY_PATH:?DEPLOY_PATH is required}"
: "${DEPLOY_KEY:?DEPLOY_KEY is required}"
: "${DEPLOY_KNOWN_HOSTS:?DEPLOY_KNOWN_HOSTS is required}"

key_file="$(mktemp)"
known_hosts_file="$(mktemp)"
cleanup() {
    rm -f "$key_file" "$known_hosts_file"
}
trap cleanup EXIT

printf '%s\n' "$DEPLOY_KEY" > "$key_file"
chmod 600 "$key_file"
printf '%s\n' "$DEPLOY_KNOWN_HOSTS" > "$known_hosts_file"

export RSYNC_RSH="ssh -i $key_file -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$known_hosts_file"
rsync -az --delete \
    --exclude='.git/' --exclude='.env' --exclude='.venv/' \
    --exclude='venv/' --exclude='__pycache__/' --exclude='.pytest_cache/' \
    ./ "$DEPLOY_USER@$DEPLOY_HOST:$DEPLOY_PATH/"

ssh -i "$key_file" -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes \
    -o "UserKnownHostsFile=$known_hosts_file" "$DEPLOY_USER@$DEPLOY_HOST" \
    "cd '$DEPLOY_PATH' && python3 -m venv .venv && .venv/bin/pip install -r requirements.txt && sudo systemctl restart flask-practice"
