# Ops Kit — fleet, backups, monitoring and incident response for sites and apps

The operational counterpart to AI Kit, Marketing Kit, Design Kit and Security Kit. Those kits
cover what the product does; Ops Kit covers **keeping it alive**: what runs where, backups that
are actually verified, monitoring that costs nothing, and a runbook for when something breaks.

## Components

| Piece | What it is |
|---|---|
| `skills/ops-kit` | Map skill — the loop and the rules (read first) |
| `skills/fleet-ops` | Inventory + health + safe restarts: launchd, cron, tunnels, ports, host facts |
| `skills/backup-policy` | The backup contract: local latest → encrypted off-site → verify → prune → restore drill |
| `skills/incident-response` | Triage order + playbooks: disk full, service down, backup failed, tunnel down, CI minutes gone |
| `ops-init` | Per-repo init: `.agents/ops-context.md` (service registry), kit block, verify step, sync receiver |
| `ops-doctor` | One command: repo registry + machine health (launchd, cron, disk, tunnels, Hermes cron failures) |
| `ops-audit` | GitHub Actions spend guard: any private-repo workflow not on the self-hosted runner (CI_RUNS_ON) fails |
| `templates/` | `OPS.md` registry skeleton, sync workflow, `uptime.yml` workflow, watchdog launchd plist |

## Install (the same command updates)

```bash
# Claude Code
curl -fsSL https://raw.githubusercontent.com/feelthefusion/ops-kit/main/install/bootstrap.sh | bash
# Hermes
curl -fsSL https://raw.githubusercontent.com/feelthefusion/ops-kit/main/install/bootstrap.sh | bash -s -- hermes
# both
curl -fsSL https://raw.githubusercontent.com/feelthefusion/ops-kit/main/install/bootstrap.sh | bash -s -- both
```

Then in each app repo:

```bash
ops-init      # .agents/ops-context.md (auto-drafted), kit block, verify step, sync receiver
ops-doctor    # repo + machine health, with the fix for every finding
```

## Always latest, never a copy

- Kit skills are **symlinked** from `~/.ops-kit` (bootstrap `git pull`s every run).
- `ops-init` is idempotent: re-run it after a kit update to refresh managed blocks and the pin
  `.agents/.ops-kit-version`.
- The kit's own push notifies every repo via `repository_dispatch` (`ops-kit-sync.yml` receiver).

## The four rules

1. **Nothing runs that isn't written down.** Every service, cron, tunnel and backup lives in
   the repo's `.agents/ops-context.md` (or the machine's `OPS.md`). If ops-doctor can't see it,
   it doesn't exist.
2. **A backup is not a backup until it restored once.** Latest copy kept locally, encrypted copy
   off-site, verify after upload, prune old, and a quarterly restore drill — recorded.
3. **Alerts fire on change, not on state.** Quiet when healthy; one message on transition.
4. **Fix the cause, not the symptom.** Every incident ends with a permanent guard (a check, a
   test, a lint rule) so the same failure can't come back.

## Requirements

`bash`, `git`, `python3`, `curl`. On macOS launchd/cron are inspected with built-in tools.
`ops-audit` needs the `gh` CLI (read access to the repos it scans). No secrets, no tokens stored
by the kit.

## Directory layout

```
install/    bootstrap.sh install.sh hermes.sh init-project.sh lib.sh
bin/        ops-doctor ops-audit ops-update
skills/     ops-kit fleet-ops backup-policy incident-response
templates/  OPS.md github/ops-kit-sync.yml uptime.yml watchdog.plist
tests/      run.sh
```
