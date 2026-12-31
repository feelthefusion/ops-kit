# Ops context — {{REPO}}
<!-- Drafted by ops-init from the repo. Every Ops Kit skill reads this; keep it TRUE and short.
     Edit freely — ops-init never overwrites it. -->

## What runs this (hosting & runtime)
- Host / platform: ? (Railway · Vercel · Cloudflare · a Mac host · anywhere else)
- Runtime: ? (node / python version, worker count, cron/scheduled services)
- DB / storage: ? (managed Postgres · SQLite · R2 buckets · volumes)
- Domains / hostnames: ? (public domain, origin URL, CDN)

## Services & ports
| Service | Where | Port | Health check | Restart |
|---|---|---|---|---|
| ? | ? | ? | ? | ? |

## Scheduled work
| When | What | Where | Last known status |
|---|---|---|---|
| ? | ? | ? | ? |

## Backups
- What is backed up: ? (DBs, files, secrets — and what is deliberately excluded as regenerable)
- Local latest copy: ? (path)
- Off-site copy: ? (bucket / prefix / encryption / retention days)
- Verification & last restore drill: ?

## Secrets
- Where env vars live: ? (provider env, keychain, `.env` never committed)
- Anything the ops scripts need that a new machine wouldn't have: ?

## Incident log
- `YYYY-MM-DD` — symptom → cause → fix → guard added
