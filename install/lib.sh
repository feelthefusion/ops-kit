#!/usr/bin/env bash
# =============================================================================
# Ops Kit — shared installer library (sourced by install.sh / hermes.sh)
# =============================================================================
OPS_BIN="$HOME/.local/bin"
KIT_SKILLS="ops-kit fleet-ops backup-policy incident-response"

say()  { printf '%s\n' "$*"; }
ok()   { printf '  · %s ✓\n' "$*"; }
warn() { printf '  ⚠ %s\n' "$*"; }

kit_self_update() {   # $1 = kit root
    local root="$1" before after
    [ "${KIT_NO_PULL:-0}" = 1 ] && { say "▶ self-update skipped (KIT_NO_PULL=1)"; return 0; }
    git -C "$root" rev-parse --git-dir >/dev/null 2>&1 || { say "▶ self-update skipped — not a git clone"; return 0; }
    say "▶ self-update: pulling latest Ops Kit"
    if [ -n "$(git -C "$root" status --porcelain)" ]; then warn "local changes — not pulling"; return 0; fi
    before="$(git -C "$root" rev-parse --short HEAD)"
    git -C "$root" pull --ff-only --quiet 2>/dev/null || { warn "pull failed (offline/diverged) — using local copy"; return 0; }
    after="$(git -C "$root" rev-parse --short HEAD)"
    [ "$before" = "$after" ] && ok "already at latest ($after)" || ok "updated $before → $after"
}

link_skill() {   # link_skill <src-dir> <dst-dir>
    local src="$1" dst="$2"
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then ok "$(basename "$dst") linked"; return 0; fi
    { [ -e "$dst" ] || [ -L "$dst" ]; } && rm -rf "$dst"
    ln -sfn "$src" "$dst" && ok "$(basename "$dst") → $src"
}

link_bins() {   # link_bins <kit root>
    local root="$1" b
    mkdir -p "$OPS_BIN"
    for b in ops-doctor ops-audit ops-update; do
        ln -sfn "$root/bin/$b" "$OPS_BIN/$b" && ok "ops bin: $b"
    done
    ln -sfn "$root/install/init-project.sh" "$OPS_BIN/ops-init" && ok "ops bin: ops-init"
    chmod +x "$root/bin/"* "$root/install/"*.sh 2>/dev/null || true
}

write_marked_block() {   # write_marked_block <file> <key> <block file>
    local file="$1" key="$2" block="$3"
    mkdir -p "$(dirname "$file")"
    python3 - "$file" "$key" "$block" <<'PY'
import os, re, sys
path, key, blockf = sys.argv[1:4]
block = open(blockf).read().strip()
s, e = f"<!-- {key}:start -->", f"<!-- {key}:end -->"
txt = open(path).read() if os.path.exists(path) else ""
txt = re.sub(re.escape(s) + r".*?" + re.escape(e) + r"\n?", "", txt, flags=re.S).rstrip()
open(path, "w").write((txt + "\n\n" if txt else "") + f"{s}\n{block}\n{e}\n")
PY
}

write_kit_version() {   # write_kit_version <kit root> <target dir>
    git -C "$1" rev-parse --short=12 HEAD > "$2/.kit-version" 2>/dev/null || true
}
