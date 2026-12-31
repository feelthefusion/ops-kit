---
name: ops-kit
description: "Use for ANY fleet, operations, hosting, backup, monitoring, cron, launchd, tunnel, uptime, disk, or incident-response task on the sites/apps, and when installing or updating the Ops Kit. Gives the map: fleet-ops (inventory, health, safe restarts), backup-policy (local latest + encrypted off-site + verify + restore drill), incident-response (triage order + playbooks). Commands: ops-init, ops-doctor, ops-audit."
---

# Ops Kit (map + rules)

Recalled for anything operational: what runs where, is it healthy, is it backed up, and what do
we do when it breaks. The component skills load on their own triggers; this is the map.

## The loop

1. **Inventory** — `ops-doctor` (machine) and the repo's `.agents/ops-context.md` (services,
   cron, tunnels, backups, hostnames). Anything not written down doesn't exist.
2. **Check** — health per service: URL answers, launchd agent loaded, tunnel up, backup fresh,
   cron failure streak zero.
3. **Change** — restart the smallest thing that fixes it (`launchctl kickstart`), never a
   shared-user killall. Verify the check again.
4. **Record** — the registry (`.agents/ops-context.md` / `OPS.md`) and the incident log get the
   new fact. A permanent guard goes in the same change.

## The four rules

- **Nothing runs that isn't written down.** Every service, cron, tunnel, backup lives in the
  registry. `ops-doctor` must see it.
- **A backup is not a backup until it restored once.** Latest copy local → encrypted off-site →
  verify after upload → prune old → quarterly restore drill, recorded.
- **Alerts fire on change, not on state.** Quiet when healthy; one message on the transition.
- **Fix the cause, not the symptom.** Every incident ends with a permanent guard (check, test or
  lint rule) so the same failure cannot come back.

## Components

| Component | Owns |
|---|---|
| `fleet-ops` | machine inventory (launchd, cron, ports, tunnels, users, disk), health checks, safe restarts, GitHub Actions spend guard (`ops-audit`) |
| `backup-policy` | the backup contract: what, where, how often, encryption, verify, retention, restore drill |
| `incident-response` | triage order + playbooks (disk full, service down, backup failed, tunnel down, CI minutes gone) |

## Commands

- `ops-init` — per repo: drafts `.agents/ops-context.md`, adds the Ops Kit block to
  CLAUDE.md/AGENTS.md, adds the ops step to `verify.sh`, drops the sync workflow receiver.
- `ops-doctor` — repo + machine: registry completeness, verify step, workflow spend audit,
  launchd/cron/disk/tunnel/backup checks with the fix for each finding.
- `ops-audit` — any private repo workflow that would bill GitHub-hosted Actions minutes
  (`runs-on: ubuntu-latest` instead of the `CI_RUNS_ON` self-hosted pattern).
- `ops-update` — pull the kit and refresh linked skills/binaries.

## Repo without `.agents/ops-context.md`?

Run `ops-init` — unless its CLAUDE.md/AGENTS.md says `kit:opt-out` (ops-init refuses those).
