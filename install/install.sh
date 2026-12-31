#!/usr/bin/env bash
# =============================================================================
# Ops Kit — CLAUDE CODE installer.   bash install/install.sh   (re-run = update)
#   Kit skills  symlinked into ~/.claude/skills/ (live from this checkout)
#   CLIs        ops-init, ops-doctor, ops-audit, ops-update  (in ~/.local/bin)
#   Stanza      always-on rules in ~/.claude/CLAUDE.md
# =============================================================================
set -euo pipefail
SELF="${BASH_SOURCE[0]}"; while [ -L "$SELF" ]; do SELF="$(readlink "$SELF")"; done
KIT_ROOT="$(cd "$(dirname "$SELF")/.." && pwd)"
# shellcheck source=install/lib.sh
source "$KIT_ROOT/install/lib.sh"
CLAUDE_DIR="$HOME/.claude"; SKILLS_DIR="$CLAUDE_DIR/skills"

say "── Ops Kit · Claude Code ──────────────────────────────"
kit_self_update "$KIT_ROOT"

say "▶ kit skills (symlinked — live from $KIT_ROOT)"
mkdir -p "$SKILLS_DIR"
for s in $KIT_SKILLS; do link_skill "$KIT_ROOT/skills/$s" "$SKILLS_DIR/$s"; done

say "▶ kit CLIs"
link_bins "$KIT_ROOT"

say "▶ always-on stanza (~/.claude/CLAUDE.md)"
STANZA="$(mktemp)"
cat > "$STANZA" <<'MD'
# Ops Kit (always on for operations work)
- Nothing runs that isn't written down: every service, cron, tunnel and backup lives in the repo's `.agents/ops-context.md` (or the host's `OPS.md`). Run `ops-doctor` when something is unclear.
- A backup is not a backup until it restored once: local latest → encrypted off-site → verify after upload → prune → restore drill; alerts fire on change, not on state.
- Restart the smallest thing: `launchctl kickstart -k`, never `killall` for apps shared by several users (use `sudo pkill -U <uid> -x <App>` + kickstart). Every incident ends with a permanent guard and one line in the incident log.
- GitHub Actions: private-repo jobs run on the self-hosted runner via `runs-on: ${{ fromJSON(vars.CI_RUNS_ON || '"ubuntu-latest"') }}`; `ops-audit` fails on hosted-only jobs.
- Repo without `.agents/ops-context.md`? Run `ops-init` — unless CLAUDE.md/AGENTS.md says `kit:opt-out`. Full map: skill `ops-kit`.
MD
write_marked_block "$CLAUDE_DIR/CLAUDE.md" ops-kit "$STANZA"; rm -f "$STANZA"
ok "stanza written"
git -C "$KIT_ROOT" rev-parse --short=12 HEAD > "$CLAUDE_DIR/.ops-kit-version" 2>/dev/null || true

say "─── done ───────────────────────────────────────────────"
say "✓ Everything is enabled — in each repo: ops-init, then ops-doctor"
