#!/usr/bin/env bash
# Fresh Ubuntu 24.04 VPS security bootstrap (Hetzner / DigitalOcean / Vultr)
# Prepares a clean host for Coolify, n8n, or Dify with:
#   - 4 GB swapfile (OOM cushion for 4-8 GB nodes)
#   - Fail2ban SSH protection
#   - Unattended security updates
#   - UFW baseline firewall (22, 80, 443; optionally Coolify 8000 restricted to admin IP)
#
# Review every variable before running as root.

set -euo pipefail

SWAP_SIZE="${SWAP_SIZE:-4G}"
SSH_PORT="${SSH_PORT:-22}"
ADMIN_IP="${ADMIN_IP:-}"  # Optional: e.g. 203.0.113.10 to allow Coolify UI port 8000 only from your IP

if [[ "${EUID}" -ne 0 ]]; then
  echo "Please run as root." >&2
  exit 1
fi

echo "[1/5] Updating packages & installing baseline security tools..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl ca-certificates gnupg ufw fail2ban unattended-upgrades

echo "[2/5] Configuring ${SWAP_SIZE} swapfile (if not already present)..."
if ! swapon --show | grep -q '/swapfile'; then
  fallocate -l "${SWAP_SIZE}" /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
  sysctl -w vm.swappiness=10
  echo 'vm.swappiness=10' > /etc/sysctl.d/99-swap.conf
fi

echo "[3/5] Enabling Fail2ban & automatic security updates..."
systemctl enable --now fail2ban
dpkg-reconfigure -f noninteractive unattended-upgrades

echo "[4/5] Applying UFW firewall rules..."
ufw default deny incoming
ufw default allow outgoing
ufw allow "${SSH_PORT}/tcp" comment "SSH"
ufw allow 80/tcp comment "HTTP"
ufw allow 443/tcp comment "HTTPS"
if [[ -n "${ADMIN_IP}" ]]; then
  ufw allow from "${ADMIN_IP}" to any port 8000 proto tcp comment "Coolify UI (admin IP only)"
fi
ufw --force enable

echo "[5/5] Bootstrap complete. Recommended next checks:"
echo "  1. Confirm SSH key login works in a SECOND terminal before disabling PasswordAuthentication."
echo "  2. Install Coolify via official docs: https://coolify.io/docs/installation"
echo "  3. Map a custom HTTPS domain to Coolify UI and close port 8000 afterward."
