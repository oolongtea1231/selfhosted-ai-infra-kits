# Zero-Downtime Migration Runbook: Vercel / Heroku → Hetzner + Coolify

A structured checklist for moving web apps, APIs, and PostgreSQL/Redis databases from high-cost managed PaaS tiers to a self-hosted Coolify server without breaking production traffic or losing data.

## Phase 1: Pre-Flight Audit (24 Hours Before Cutover)

- [ ] **Lower DNS TTL** to `60s`–`300s` on target domains at least 24 hours before switching traffic.
- [ ] **Inventory every dependency**: web/frontend app, backend workers, cron jobs, PostgreSQL/MySQL/Redis versions, file storage (S3/R2), and webhooks.
- [ ] **Export all environment variables** cleanly into an encrypted local checklist (distinguish build-time vs runtime vars).
- [ ] **Provision & harden VPS**: Run `scripts/vps-init-hardening.sh` on Ubuntu 24.04, confirm SSH key login works, and enable provider-level automated backups/snapshots.

## Phase 2: Parallel Staging Bring-Up on Coolify

- [ ] Install Coolify, bind Coolify dashboard to an HTTPS admin subdomain (e.g., `coolify.example.com`), and close public port `8000`.
- [ ] Deploy PostgreSQL / Redis inside Coolify with **persistent volumes** and **scheduled automated backups** (e.g., S3/Cloudflare R2).
- [ ] Connect Git repository (GitHub App / deploy key) and deploy app to a staging subdomain (`staging.example.com`).
- [ ] Run a **full dry-run DB dump & restore** into the new Coolify database and test critical user flows (auth, webhooks, payments, file uploads).

## Phase 3: Production Cutover Window

1. Enable brief read-only/maintenance mode on legacy app (if DB writes are frequent).
2. Capture final consistent DB dump (`pg_dump --format=custom`) and restore to Coolify PostgreSQL.
3. Verify row counts & smoke-test application against new DB via temporary `hosts` override.
4. Update DNS `A` / `AAAA` records to the new VPS IP and verify Let's Encrypt TLS issuance (`curl -I https://yourdomain.com`).
5. Keep legacy Vercel/Heroku deployment intact (paused, not deleted) for **48–72 hours** as an instant rollback safety net.

## Phase 4: Post-Cutover Handover

- [ ] Verify automated DB backups actually land in off-host storage and test one restore.
- [ ] Confirm disk/CPU/health alerts are routed to Slack, Discord, or email.
- [ ] Rotate any temporary SSH keys or deploy tokens used during migration.
