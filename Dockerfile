# syntax=docker/dockerfile:1.7
# Build with Gemini 2026 — Track 3 ("Antigravity in a VM")
# Base: Ubuntu + KDE Plasma + KasmVNC (open-source, no concurrent-user license limit)
FROM lscr.io/linuxserver/webtop:ubuntu-kde

ARG TRACK=3
ARG KIT_URL="https://github.com/cszhu/build-with-gemini"
ARG KIT_REF="cdd68490e7df168ba09678e484db94b36e624af9"
ARG PY_VERSION="3.14"

ENV DEBIAN_FRONTEND=noninteractive \
    BWG_TRACK="${TRACK}" \
    BWG_VENV="/opt/bwg-venv" \
    PLAYWRIGHT_BROWSERS_PATH="/opt/ms-playwright" \
    UV_INSTALL_DIR="/usr/local/bin" \
    UV_PYTHON_INSTALL_DIR="/opt/uv-python" \
    PATH="/opt/bwg-venv/bin:/usr/local/bin:${PATH}"

# 1. Core utilities + Google Cloud CLI + Node.js 24 + GitHub CLI + ffmpeg
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      curl wget gnupg ca-certificates apt-transport-https \
      git build-essential ffmpeg jq unzip lsb-release && \
    install -m 0755 -d /etc/apt/keyrings /usr/share/keyrings && \
    # Google Cloud CLI
    curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg \
      | gpg --dearmor --yes -o /usr/share/keyrings/cloud.google.gpg && \
    echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" \
      > /etc/apt/sources.list.d/google-cloud-sdk.list && \
    # GitHub CLI (gh)
    curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
      | dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg status=none && \
    chmod go+r /usr/share/keyrings/githubcli-archive-keyring.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
      > /etc/apt/sources.list.d/github-cli.list && \
    # Node.js 24.x
    curl -fsSL https://deb.nodesource.com/setup_24.x | bash - && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
      google-cloud-cli nodejs gh && \
    rm -rf /var/lib/apt/lists/*

# 2. Google Chrome Stable (amd64)
RUN wget -qO /tmp/google-chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb && \
    apt-get update && \
    apt-get install -y --no-install-recommends /tmp/google-chrome.deb && \
    rm -f /tmp/google-chrome.deb && \
    rm -rf /var/lib/apt/lists/*

# 3. Google Antigravity 2.0 (official Google APT repository)
COPY scripts/install-antigravity.sh /tmp/install-antigravity.sh
RUN chmod +x /tmp/install-antigravity.sh && \
    /tmp/install-antigravity.sh && \
    rm -f /tmp/install-antigravity.sh

# 4. uv + Python 3.14 + 120 pinned packages (bwg-lab-setup lockfile) + Playwright Chromium
COPY config/requirements-lock.txt /opt/bwg-requirements-lock.txt
RUN curl -LsSf https://astral.sh/uv/install.sh | env UV_INSTALL_DIR=/usr/local/bin sh && \
    /usr/local/bin/uv python install "${PY_VERSION}" && \
    /usr/local/bin/uv venv --seed --python "${PY_VERSION}" "${BWG_VENV}" && \
    VIRTUAL_ENV="${BWG_VENV}" /usr/local/bin/uv pip install --no-deps -r /opt/bwg-requirements-lock.txt && \
    "${BWG_VENV}/bin/playwright" install --with-deps chromium && \
    rm -rf /var/lib/apt/lists/* /root/.cache/uv && \
    chmod -R a+rX /opt/uv-python "${BWG_VENV}" "${PLAYWRIGHT_BROWSERS_PATH}"

# 5. Pre-fetch pinned Track 3 starter kit into /opt/bwg-starter (copied to /config/Desktop on first boot)
RUN mkdir -p /opt/bwg-starter/build-with-gemini && \
    git init -q /opt/bwg-starter/build-with-gemini && \
    git -C /opt/bwg-starter/build-with-gemini remote add origin "${KIT_URL}" && \
    GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=true \
      git -C /opt/bwg-starter/build-with-gemini fetch --depth 1 origin "${KIT_REF}" && \
    git -C /opt/bwg-starter/build-with-gemini checkout -q --detach FETCH_HEAD && \
    chmod -R a+rX /opt/bwg-starter

# 6. Global shell environment, KDE autostart, and first-boot workspace initializer
COPY scripts/bwg-env.sh /etc/profile.d/bwg-env.sh
COPY scripts/autostart-antigravity.desktop /opt/bwg-starter/autostart-antigravity.desktop
COPY scripts/99-bwg-init.sh /custom-cont-init.d/99-bwg-init.sh
COPY scripts/verify-image.sh /usr/local/bin/bwg-verify-image
RUN chmod 0644 /etc/profile.d/bwg-env.sh /opt/bwg-starter/autostart-antigravity.desktop && \
    chmod 0755 /custom-cont-init.d/99-bwg-init.sh /usr/local/bin/bwg-verify-image && \
    /usr/local/bin/bwg-verify-image

EXPOSE 3000 3001
