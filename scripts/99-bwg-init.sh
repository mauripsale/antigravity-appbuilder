#!/usr/bin/env bash
# Runs at container startup (linuxserver/webtop custom-cont-init.d) as root.
# Initializes /config/Desktop/build-with-gemini, KDE autostart, and shell profile idempotently.
set -euo pipefail

USER_HOME="/config"
DESKTOP_DIR="${USER_HOME}/Desktop"
KIT_DEST="${DESKTOP_DIR}/build-with-gemini"
AUTOSTART_DIR="${USER_HOME}/.config/autostart"

mkdir -p "${DESKTOP_DIR}" "${AUTOSTART_DIR}"

# 1. Seed starter kit on first boot without ever overwriting student work
if [ ! -d "${KIT_DEST}" ]; then
  cp -a /opt/bwg-starter/build-with-gemini "${KIT_DEST}"
fi

# 2. Configure KDE autostart for Antigravity
if [ ! -f "${AUTOSTART_DIR}/autostart-antigravity.desktop" ]; then
  cp /opt/bwg-starter/autostart-antigravity.desktop "${AUTOSTART_DIR}/autostart-antigravity.desktop"
fi

# 3. Ensure interactive bash shells load the pinned Python 3.14 venv & tools
if ! grep -q '/etc/profile.d/bwg-env.sh' "${USER_HOME}/.bashrc" 2>/dev/null; then
  {
    echo ""
    echo "# Build with Gemini Track 3 environment"
    echo "[ -f /etc/profile.d/bwg-env.sh ] && source /etc/profile.d/bwg-env.sh"
  } >> "${USER_HOME}/.bashrc"
fi

chown -R abc:abc "${DESKTOP_DIR}" "${USER_HOME}/.config" "${USER_HOME}/.bashrc"

# 4. Register agents-cli lifecycle skills for user abc (non-fatal if offline)
su - abc -c 'source /etc/profile.d/bwg-env.sh && agents-cli setup' >/tmp/bwg-agents-cli-setup.log 2>&1 || true

# 5. Pre-configure gcloud default project/region safely (positional args, no shell interpolation)
if [ -n "${GCP_PROJECT_ID:-}" ]; then
  su - abc -c 'gcloud config set project "$1"' -- "${GCP_PROJECT_ID}" >/dev/null 2>&1 || true
fi
if [ -n "${GCP_REGION:-}" ]; then
  su - abc -c 'gcloud config set compute/region "$1"' -- "${GCP_REGION}" >/dev/null 2>&1 || true
fi
