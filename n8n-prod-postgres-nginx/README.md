# Production Self-Hosted n8n (PostgreSQL 16 + Redis Queue + Nginx SSL)

A production-ready deployment template for teams moving off fragile single-file SQLite setups or high-cost hosted automation tiers.

## Why This Architecture?

- **PostgreSQL 16 + Execution Pruning**: Prevents SQLite database locks and unbounded disk growth.
- **Redis Queue Mode (`n8n` + `n8n-worker`)**: Decouples webhook ingestion/UI from heavy AI & API workflow execution.
- **Localhost-Only Port Binding (`127.0.0.1:5678`)**: Ensures n8n is unreachable except through HTTPS Nginx.
- **WebSocket-Safe Nginx Config**: Fixes the common `"Connection lost"` banner in the n8n editor caused by missing `Upgrade`/`Connection` headers.
- **Verified Backups**: `scripts/backup_postgres.sh` verifies archive integrity (`gzip -t`) before rotating older snapshots.

## Quick Start

```bash
cp .env.example .env
# Edit .env and generate real secrets via: openssl rand -hex 32
chmod 600 .env

docker compose up -d
docker compose ps
```

Verify local health and automated PostgreSQL backup end-to-end before exposing through Nginx:

```bash
./scripts/verify_stack.sh
```

Or check the health endpoint directly:

```bash
curl -sS -I http://127.0.0.1:5678/healthz
```

## Included Runnable Ops Workflow

Import [`workflows/selfhosted-health-monitor.json`](workflows/selfhosted-health-monitor.json) inside the n8n UI (**`...` → Import from File**) to test Queue Mode execution end-to-end with zero external API keys:

- Probes HTTP health endpoints across the internal Docker network (`http://n8n:5678/healthz` + configurable secondary check);
- Normalizes telemetry (`status_code`, `severity`, UTC timestamp) and routes healthy heartbeats vs. a Slack/Telegram/Discord-ready incident alert payload.

## Safe SQLite → PostgreSQL Migration Checklist

1. **Take a VPS snapshot** and copy the existing `.n8n` data directory off-host.
2. **Preserve `N8N_ENCRYPTION_KEY`**: Extract the exact `encryptionKey` from your old `.n8n/config` file and set it in `.env`. Changing this key breaks every saved credential.
3. **Export workflows & credentials** cleanly from the old instance using the n8n CLI (`n8n export:workflow --all` and `n8n export:credentials --all`).
4. **Boot the new PostgreSQL stack** in staging, import credentials first, then workflows, and verify webhook URLs match `https://your-domain/`.
5. **Switch DNS / Nginx upstream** only after testing one live webhook end-to-end.

## Common 502 / Webhook Fixes

| Symptom | Most Likely Cause | Verification Command |
|---|---|---|
| Editor shows `"Connection lost"` | Nginx missing `Upgrade` / `Connection "upgrade"` headers | `nginx -t && grep -n Upgrade /etc/nginx/sites-enabled/*` |
| Webhooks register with `http://localhost:5678` | Missing `WEBHOOK_URL=https://domain/` or `N8N_PROXY_HOPS=1` | `docker compose exec n8n env \| grep -E 'WEBHOOK\|N8N_HOST'` |
| `502 Bad Gateway` after restart | n8n still running DB migrations or crashed on bad `N8N_ENCRYPTION_KEY` | `docker compose logs --tail 100 n8n` |
