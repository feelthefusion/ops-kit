#!/usr/bin/env bash
# =============================================================================
# Ops Kit — HERMES installer.   bash install/hermes.sh   (re-run = update)
#   Kit skills  symlinked into ~/.hermes/skills/infrastructure/<name>
#   CLIs        ops-init, ops-doctor, ops-audit, ops-update  (in ~/.local/bin)
# =============================================================================
set -euo pipefail
SELF="${BASH_SOURCE[0]}"; while [ -L "$SELF" ]; do SELF="$(readlink "$SELF")"; done
KIT_ROOT="$(cd "$(dirname "$SELF")/.." && pwd)"
# shellcheck source=install/lib.sh
source "$KIT_ROOT/install/lib.sh"
CATEGORY="${OPS_HERMES_CATEGORY:-infrastructure}"
HERMES_DIR="${HERMES_DIR:-$HOME/.hermes}"
SKILLS_DIR="$HERMES_DIR/skills/$CATEGORY"

say "── Ops Kit · Hermes ───────────────────────────────────"
kit_self_update "$KIT_ROOT"

say "▶ kit skills (symlinked into $SKILLS_DIR)"
mkdir -p "$SKILLS_DIR"
for s in $KIT_SKILLS; do link_skill "$KIT_ROOT/skills/$s" "$SKILLS_DIR/$s"; done

say "▶ kit CLIs"
link_bins "$KIT_ROOT"

if [ -d "$HERMES_DIR" ]; then
    git -C "$KIT_ROOT" rev-parse --short=12 HEAD > "$HERMES_DIR/skills/.ops-kit-version" 2>/dev/null || true
fi

say "─── done ───────────────────────────────────────────────"
say "✓ Skills load next session — in each repo: ops-init, then ops-doctor"
