#!/usr/bin/env bash
# Build-time verification of the Track 3 VM image (mirrors bwg-lab-setup/setup/verify.sh --track 3).
set -euo pipefail

export PATH="/opt/bwg-venv/bin:/usr/local/bin:${PATH}"
PY="/opt/bwg-venv/bin/python"

check_cmd() {
  local name="$1"
  command -v "${name}" >/dev/null 2>&1 || { echo "MISSING command: ${name}" >&2; exit 1; }
  echo "OK cmd: ${name} -> $(command -v "${name}")"
}

check_pkg() {
  local pkg="$1" expected="$2"
  local actual
  actual="$("${PY}" -c "import importlib.metadata as m; print(m.version('${pkg}'))")"
  if [ "${actual}" != "${expected}" ]; then
    echo "DRIFT pkg ${pkg}: expected ${expected}, got ${actual}" >&2
    exit 1
  fi
  echo "OK pkg: ${pkg}==${actual}"
}

check_cmd google-chrome
check_cmd antigravity
check_cmd gcloud
check_cmd node
check_cmd gh
check_cmd uv
check_cmd ffmpeg
check_cmd agents-cli

PY_VER="$("${PY}" -c 'import platform; print(platform.python_version())')"
case "${PY_VER}" in
  3.14.*) echo "OK python: ${PY_VER}" ;;
  *) echo "DRIFT python: expected 3.14.x, got ${PY_VER}" >&2; exit 1 ;;
esac

NODE_VER="$(node -v | tr -d v)"
case "${NODE_VER}" in
  24.*) echo "OK node: ${NODE_VER}" ;;
  *) echo "DRIFT node: expected 24.x, got ${NODE_VER}" >&2; exit 1 ;;
esac

check_pkg google-adk 2.2.0
check_pkg google-agents-cli 1.3.1
check_pkg google-genai 2.16.0

test -f /opt/bwg-starter/build-with-gemini/.agents/mcp_config.json
test -f /opt/bwg-starter/build-with-gemini/.agents/skills/publish-to-github/publish.sh
echo "OK starter-kit: pinned files present"
echo "ALL IMAGE CHECKS PASSED"
