---
name: incident-response
description: "Use when something is broken in production or on a host: service down, site returns 5xx, disk full, backup failed, tunnel or domain down, CI minutes exhausted, runaway process. Triage order, playbooks and the postmortem line."
---

# Incident response — triage order and playbooks

## Order (always this, never jump)

1. **What changed?** `git log -n 5`, recent deploys, `launchctl` reloads, cron edits, a new
   process, a disk filling. An incident usually has a timestamp.
2. **Is it still failing?** Re-run the check twice. A one-off retry is not an incident — record
   it and move on; a repeat is.
3. **Blast radius?** One user? one service? the tunnel? disk? Check the shared dependency before
   the noisy one.
4. **Mitigate first, diagnose after** — roll back, restart the smallest thing, free the disk,
   raise the timeout so it doesn't die while you look.
5. **Root cause**, then **permanent guard** — a check, a lint, a test, an exclude rule, an alert.
   The fix is not done until the same failure cannot come back silently.

## Playbooks

- **Disk full ≤ 10 %**: `df -h /`, biggest dirs: `du -sh /tmp/nexus-* ~/Backups/* | sort -h`,
  clear the stale `/tmp` leftovers of killed jobs, old parts, old backups. Do not delete the
  local latest copy of a backup.
- **Service down**: `launchctl list | grep <label>` → `launchctl kickstart -k gui/<uid>/<label>`;
  if 000/refused check its port (`lsof -nP -iTCP:<port>`), its log, and the tunnel.
- **Tunnel / hostname down**: `pgrep -fl cloudflared`, `cloudflared tunnel info`, the ingress
  mapping; a 530 on one hostname means the ingress or the origin is wrong, other hostnames
  working means the tunnel is fine.
- **Backup failed**: check `cron/jobs.json` (`last_status`, `failure_streak`), the log line it
  stopped at, the run duration vs timeout, the snapshot sizes (a data dir crept in), `/tmp`
  leftovers. Fix cause → run once manually → confirm green twice.
- **GitHub Actions minutes 100 %**: run `ops-audit`, move offenders to `CI_RUNS_ON` /
  self-hosted, or drop the workflow; a spent quota blocks hosted jobs until the cycle resets.
- **Runaway process**: `ps -axo pid,%cpu,rss,command | sort -k2 -nr | head`; identify by owner
  (an emulator, a model server); stop only that process; a sleep/idle policy beats a kill loop.

## After every incident

Write one line in the repo docs (or `.agents/ops-context.md` → Incident log):
`YYYY-MM-DD — symptom → cause → fix → guard added`. If no guard was added, the incident isn't
closed.
