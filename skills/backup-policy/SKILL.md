---
name: backup-policy
description: "Use when designing, changing, checking or restoring any backup: database dumps (Postgres, SQLite), file mirrors, secrets snapshots, the nightly job, its verification, off-site copies, retention, or a restore drill. Companion to security-kit's backup-resilience."
---

# Backup policy — local latest + encrypted off-site + verify + restore drill

`security-kit`'s `backup-resilience` owns the security side (private, encrypted, separate trust
boundaries). This skill owns the **mechanics of the nightly job** and the traps that break it.

## The contract (every data store)

1. **Dump ⇒ local latest** — the newest copy always lives locally (e.g. `~/Backups/<store>/`).
   One file per store, atomic replace (write `.tmp`, rename only when the dump command exit 0).
   Compress before it touches disk (`pg_dump | gzip`, `sqlite3 .backup | gzip`).
2. **Encrypt ⇒ off-site** — AES-256 (`openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -salt`) with
   the shared `studio-backup` keychain password, to the private bucket (R2 `studio-backup`).
   Never upload an unencrypted dump.
3. **Verify after upload** — list remote objects and compare size/hash; a "success" exit code
   from `wrangler` is not proof. Fail the job if anything is missing.
4. **Prune** — keep newest N days only (R2 list + delete older), and prune only keys matching the
   exact naming pattern. Never let a prune touch another store's prefix.
5. **Restore drill at least quarterly** — restore the newest artifact into a scratch DB, compare
   row counts, log the date in the repo docs.

## Known traps (each one cost a night)

- **A data dir creeping into the mirror.** rsync the repos with excludes (`.git`, `node_modules`,
  `.venv`, model weights) and a fresh look at sizes; a 15 GB research directory
  (`.cushion-history`) turned a 5 GB dev snapshot into 20 GB and made the job miss its timeout.
  After adding an exclude, verify the snapshot size went back down.
- **wrangler `r2 object put` caps an object at 300 MiB.** Split bigger encrypted files into
  250 MB parts (`split -b 250m`), upload each as `<key>.part-aa…`, and teach the prune regex to
  match `.part-[a-z]+`. Restore: `cat parts | openssl enc -d … | gunzip`.
- **Wrangler OAuth vs API token.** The `studio-backup` bucket lives in the account the OAuth
  login owns; the `~/.cloudflare/api-token` is a different account (tunnels). Use the OAuth
  session for uploads and read the OAuth token from
  `~/Library/Preferences/.wrangler/config/default.toml` for GraphQL listings. Do not set
  `CLOUDFLARE_API_TOKEN` unless `wrangler whoami` fails.
- **Leftover temp files.** A killed script leaves `/tmp/nexus-*` — gigabytes each night. Trap
  them on EXIT, and clean stale ones at startup.
- **Timeout budget.** A no-agent cron script is killed at `cron.script_timeout_seconds`
  (default 3600). Know your runtime; keep a margin; if you must grow the budget, raise it with
  `hermes config set cron.script_timeout_seconds N` rather than living on the edge.
- **Transient rsync noise marks a run failed.** Exclude plugin caches (`temp_git_*`) that appear
  mid-run instead of treating rsync's exit 23 as failure.
- **`services:`/hosted CI minutes** count against you in the Actions bill; dump jobs belong on
  the self-hosted runner (mac-ci) or the host's own cron.
- **Verify script bugs hide prunes.** A verify script that raises before the prune step leaves
  objects forever; test the failure path once by hand.

## Checklist (tick when true)

- [ ] Local latest copy exists for every store; its mtime is from the last run
- [ ] Off-site objects exist, encrypted, named `<store>-<YYYY-MM-DD>.*`
- [ ] Verification compares remote list with local list (ties out)
- [ ] Retention prune ran and left only N days
- [ ] `/tmp` clean, exit code 0, `last_status` ok, `failure_streak` 0
- [ ] Restore drill performed and date recorded

## Inventory

| Store | Local | Off-site | Cadence |
|---|---|---|---|
| Studio core (hermes, claude, host-config, dev-repos, postgres dump, sqlite snapshot) | `~/Backups/` | R2 `studio-backup/daily/` | nightly 03:00 |
| Railway Postgres (per project) | `~/Backups/railway-dumps/<project>.sql.gz` | R2 `studio-backup/railway/` | nightly 05:15 |
| coin (SQLite on AWS) | — | R2 `coin-backups/daily/` | nightly 03:52 |
