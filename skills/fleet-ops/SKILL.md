---
name: fleet-ops
description: "Use for checking, restarting or inventorying running services: launchd agents/daemons, cron, Cloudflare tunnels, listening ports, users/accounts, disk and memory on a Mac host or fleet; and for keeping GitHub Actions on the self-hosted runner (CI_RUNS_ON, ops-audit)."
---

# Fleet ops — inventory, health, safe restarts

## Inventory (read-only first)

```bash
ops-doctor                                   # repo + machine summary, every finding + fix
launchctl list | awk '$1!=0'                 # loaded jobs whose last exit != 0
ls ~/Library/LaunchAgents /Library/LaunchAgents /Library/LaunchDaemons
crontab -l
lsof -nP -iTCP -sTCP:LISTEN | awk '{print $1,$9}' | sort -u
pgrep -fl cloudflared
df -h / ; vm_stat | head -5
```

On a multi-user Mac, a service is usually per-user: `~/Library/LaunchAgents/com.<x>.plist` with
`RunAtLoad` + `KeepAlive`, and it only starts once that user has a GUI login.

## Safe restarts

- `launchctl kickstart -k gui/<uid>/<label>` for a LaunchAgent; `sudo launchctl kickstart -k
  system/<label>` for a LaunchDaemon.
- **Never `killall` an app shared by several users** (Messages, BlueBubbles): it closes it for
  everyone. Per-user: `sudo pkill -U <uid> -x <App>`, then
  `launchctl kickstart -k gui/<uid>/com.bluebubbles.server`.
- Launchd domains for another user: `sudo -n launchctl asuser <uid> <cmd>` (e.g. `sqlite3` on
  their chat.db) works where `sudo -u <user> <cmd>` is refused.
- `launchctl bootstrap <domain> <plist>` may be blocked inside an agent gateway — make plist
  changes from a real terminal, or use `kickstart` for an already-loaded job.

## Health checks that mean something

- A service that returns **401** is alive (protected). 000/refused is down. 530 = tunnel or
  origin missing. Check the real path (hostname → port) rather than the process alone.
- Backups: last successful run age, and the remote objects exist and match sizes.
- Hermes cron: `~/.hermes/cron/jobs.json` → `last_status`, `failure_streak`, `next_run_at`.
- A cron script gets killed at its timeout; if a run needs more than the default, the script is
  doing too much — split it or raise `cron.script_timeout_seconds` deliberately.

## GitHub Actions spend guard

Self-hosted minutes are free; hosted minutes are metered and run out. Every workflow job must use
the fallback-safe pattern:

```yaml
runs-on: ${{ fromJSON(vars.CI_RUNS_ON || '"ubuntu-latest"') }}
```

`ops-audit` (in the repo or per org) fails if any private-repo workflow job still says
`runs-on: ubuntu-latest`, and `ops-doctor` runs it on the current repo. Jobs that read secrets
other than `GITHUB_TOKEN`, or use `services:`/`container:`, need a job-local Postgres or a
manual dispatch instead — move them, don't leave them hosted.

## Recording

Every service you verify or fix gets a row in the repo's `.agents/ops-context.md` (or the host's
`OPS.md`): host, URL, port, launchd label, where logs are, how to restart, who it serves.
