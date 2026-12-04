# Self-Hosted Dify: Sizing, Upgrade Safety & Troubleshooting Runbook

Self-hosted Dify orchestrates ~15 interdependent containers (API, Worker, Web, PostgreSQL, Redis, Vector DB such as Weaviate/Qdrant, Sandbox, SSRF Proxy, Plugin Daemon, Nginx). Most production failures come from under-sized RAM, unbounded logs, or rushed upgrades without backups.

## Recommended VPS Sizing

| Workload | Minimum vCPU / RAM | Recommended Disk | Notes |
|---|---|---|---|
| Evaluation / Solo Builder | 2 vCPU / 4 GB RAM (+ 4 GB Swap) | 40 GB NVMe | Expect tight headroom under heavy PDF RAG indexing |
| Small Team Production | 4 vCPU / 8 GB RAM | 80 GB NVMe | Sweet spot for Hetzner/DO with `docker-compose.override.yml` limits |
| Multi-Team / Heavy RAG | 4–8 vCPU / 16 GB RAM | 120 GB+ NVMe | Consider separating managed PostgreSQL / external object storage |

## Pre-Upgrade Checklist (Never Skip)

1. **Snapshot the VPS** or back up both `./volumes/db` (via `pg_dump`) and `./volumes/weaviate` (plus `.env`).
2. **Diff `.env.example` vs `.env`** on the new Dify release tag—new releases frequently add required keys (e.g., plugin daemon or sandbox settings).
3. **Pull images before stopping** (`docker compose pull`) to minimize downtime.
4. **Watch migration logs** (`docker compose logs -f api db`) until HTTP 200 returns cleanly.

## Top 6 Real-World Dify Self-Hosting Errors

| Error / Symptom | Typical Root Cause | First Diagnostic Check |
|---|---|---|
| `502 Bad Gateway` right after startup | `api` container still executing Alembic DB migrations or OOM-killed | `docker compose ps` & `docker compose logs --tail 100 api` |
| Random container restarts (`Exit 137`) | Linux OOM killer terminating `weaviate` or `worker` on 4 GB VPS | `dmesg -T \| grep -i oom` & set `GOMEMLIMIT` + swap |
| Code execution node fails in `sandbox` | Sandbox egress blocked by `ssrf_proxy` or missing dependency whitelist | `docker compose logs --tail 100 sandbox ssrf_proxy` |
| RAG document indexing stuck at `Queued` | `worker` container crashed or Redis connection password mismatch | `docker compose logs --tail 100 worker redis` |
| Disk 100% full after weeks of running | Unbounded Docker JSON logs or unpruned old images | `df -h` & `docker system df` (enable `max-size: 20m` logging) |
| Infinite HTTPS redirect loop | Host reverse proxy + Cloudflare Flexible SSL mismatch | Set Cloudflare SSL mode to **Full (Strict)** and forward `X-Forwarded-Proto` |
