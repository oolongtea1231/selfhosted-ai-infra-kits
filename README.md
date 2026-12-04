# Self-Hosted AI Infrastructure Kits (n8n · Dify · Coolify)

[![Infrastructure CI](https://github.com/oolongtea1231/selfhosted-ai-infra-kits/actions/workflows/validate.yml/badge.svg)](https://github.com/oolongtea1231/selfhosted-ai-infra-kits/actions/workflows/validate.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Production-minded, security-hardened Docker & Linux deployment templates for self-hosting **n8n**, **Dify**, and **Coolify** on standard Linux VPS providers (Hetzner, DigitalOcean, Vultr, AWS Lightsail/EC2).

Built from real systems & security implementation practices: **localhost-bound databases, persistent volumes, automated backups, reverse-proxy WebSocket support, log rotation, and repeatable handover runbooks.**

```mermaid
flowchart LR
    Client["Browser / Webhook Caller"] -->|HTTPS 443| Nginx["Nginx / Traefik Reverse Proxy + Let's Encrypt TLS"]
    Nginx -->|127.0.0.1 Internal Only| App["n8n / Dify / Coolify App Containers"]
    App -->|Private Docker Network| DB["PostgreSQL 16 + Persistent Volume"]
    App -->|Private Docker Network| Redis["Redis 7 (Auth Enabled)"]
    DB -->|Cron Daily Verified Dump| Backup["Encrypted / Off-Host Backups"]
```

## Included Kits

| Directory | What It Solves | Key Production Safeguards |
|---|---|---|
| [`n8n-prod-postgres-nginx/`](n8n-prod-postgres-nginx/) | Production n8n stack (migrating off fragile SQLite to PostgreSQL 16 + Redis queue mode) | `N8N_ENCRYPTION_KEY` preservation, WebSocket-safe Nginx reverse proxy, verified daily `pg_dump` retention script |
| [`dify-vps-hardened/`](dify-vps-hardened/) | Hardening & OOM-proofing Dify's ~15-container Docker Compose stack on 4–16 GB VPS nodes | Memory caps, log rotation (`max-size: 20m`), `127.0.0.1` binding + `DOCKER-USER` UFW firewall note, upgrade checklist |
| [`coolify-hetzner-migration/`](coolify-hetzner-migration/) | Migrating apps from Vercel/Heroku to a hardened Hetzner/VPS Coolify server | Ubuntu 24.04 VPS security bootstrap, zero-downtime DNS/DB cutover & rollback runbook |

## Security & Operational Baseline

Every configuration in this repository follows five non-negotiable rules:

1. **No Public Database Ports**: PostgreSQL, Redis, and vector stores bind strictly to internal Docker networks or `127.0.0.1`—never `0.0.0.0` (remembering that Docker bypasses standard UFW rules unless ports are bound to localhost or filtered in `DOCKER-USER`).
2. **Explicit Persistence & Verified Backups**: Named volumes plus automated backups verified with integrity checks (`gzip -t`) before old snapshots rotate out.
3. **Log & Memory Ceilings**: Bounded container logs and memory limits prevent runaway workers or disk-full crashes from corrupting databases.
4. **Zero Hardcoded Secrets**: All credentials live exclusively in git-ignored `.env` files generated with `openssl rand`.
5. **Clean Handover**: Every deployment ships with exact restart, upgrade, and credential-rotation commands so your team keeps 100% ownership.

## Verified Live Smoke Test (`n8n-prod-postgres-nginx`)

End-to-end validation executed locally on Docker Engine 29 / Docker Compose v5 (`postgres:16-alpine` + `redis:7-alpine` + `n8n` main & worker queue mode) alongside the bundled zero-secret workflow [`workflows/selfhosted-health-monitor.json`](n8n-prod-postgres-nginx/workflows/selfhosted-health-monitor.json):

- **Healthy 4-container stack with `127.0.0.1`-only host exposure** (PostgreSQL & Redis stay strictly on the internal Docker bridge network):
  ![n8n healthy stack](docs/images/01-n8n-healthy-stack.png)
- **Automated `/healthz` HTTP `200 OK` + verified `pg_dump` / `gzip -t` backup smoke test (`./scripts/verify_stack.sh`)**:
  ![n8n verified backup](docs/images/02-n8n-verified-backup.png)
- **Live Queue-Mode workflow execution** (`Self-Hosted Ops: Health Check & Incident Router` — probing, normalizing telemetry, and routing cleanly with zero external API keys):
  ![n8n workflow executed](docs/images/03-n8n-editor-ready.png)

## Disclaimer & Usage

- All domains (`n8n.example.com`), IPs, and environment variables in this repository are **synthetic placeholders**.
- Always test configuration changes on a staging server or take a VPS snapshot before applying changes to production.

## Need Deployment or Troubleshooting Help?

Available for fixed-price self-hosted deployments, SQLite-to-PostgreSQL migrations, Docker/Nginx/SSL troubleshooting, and white-label backend infrastructure support for automation agencies.

- **Contact**: Reach out via GitHub [@oolongtea1231](https://github.com/oolongtea1231) or open an issue with your stack details (secrets masked) for a quick scope & quote check.
- **Escrow / Contracting**: Upwork Direct Contracts (no client Upwork account required) or standard invoice.
