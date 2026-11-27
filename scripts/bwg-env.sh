# Build with Gemini Track 3 — Global Environment
# Note: Do NOT export VIRTUAL_ENV here; /opt/bwg-venv is root-owned and exporting
# VIRTUAL_ENV causes conflicts with `uv run` project venvs for user `abc`.
export BWG_VENV="/opt/bwg-venv"
export PLAYWRIGHT_BROWSERS_PATH="/opt/ms-playwright"
export UV_PYTHON_INSTALL_DIR="/opt/uv-python"
export PATH="/opt/bwg-venv/bin:/usr/local/bin:${PATH}"
