#!/usr/bin/env bash
set -euo pipefail

install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://us-central1-apt.pkg.dev/doc/repo-signing-key.gpg \
  | gpg --dearmor --yes -o /etc/apt/keyrings/antigravity-repo-key.gpg

echo "deb [signed-by=/etc/apt/keyrings/antigravity-repo-key.gpg] https://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev/ antigravity-debian main" \
  > /etc/apt/sources.list.d/antigravity.list

apt-get update
apt-get install -y --no-install-recommends antigravity
rm -rf /var/lib/apt/lists/*
