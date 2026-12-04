#!/usr/bin/env bash
# Baseline UFW hardening for Ubuntu/Debian VPS running Docker (Dify / n8n / Coolify).
# WARNING: Verify your SSH port before running to avoid locking yourself out!
# Usage: sudo SSH_PORT=22 ./ufw-hardening.sh

set -euo pipefail

SSH_PORT="${SSH_PORT:-22}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Please run as root (sudo)." >&2
  exit 1
fi

echo "[1/4] Ensuring UFW is installed..."
if ! command -v ufw >/dev/null 2>&1; then
  apt-get update -y && apt-get install -y ufw
fi

echo "[2/4] Allowing SSH (${SSH_PORT}/tcp) and Web (80/443) BEFORE enabling UFW..."
ufw default deny incoming
ufw default allow outgoing
ufw allow "${SSH_PORT}/tcp" comment "SSH access"
ufw allow 80/tcp comment "HTTP / ACME challenge"
ufw allow 443/tcp comment "HTTPS"

echo "[3/4] Enabling UFW..."
ufw --force enable
ufw status verbose

echo "[4/4] CRITICAL DOCKER SECURITY NOTE:"
cat <<'EOF'
Docker manipulates iptables directly and BYPASSES UFW rules for ports published
on 0.0.0.0 (e.g., "5432:5432"). Always verify with `ss -tulpn` that internal
services (PostgreSQL, Redis, Weaviate, n8n, Dify app ports) either:
  1. Are not published to the host at all (internal Docker network only), OR
  2. Bind strictly to 127.0.0.1 (e.g., "127.0.0.1:5678:5678").
For stricter host enforcement, filter external interfaces via the DOCKER-USER chain.
EOF
