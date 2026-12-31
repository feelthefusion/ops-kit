#!/usr/bin/env bash
# =============================================================================
# Ops Kit — per-repo init.   cd <app repo> && ops-init      (idempotent; re-run anytime)
#
#   .agents/ops-context.md        what runs this, services & ports, scheduled work, backups,
#                                 secrets, incident log — auto-drafted once, yours afterwards
#   AGENTS.md / CLAUDE.md         marked Ops Kit block
#   verify.sh                     marked ops step: registry present + workflow spend audit
#   .github/workflows/ops-kit-sync.yml   webhook receiver for kit pushes → auto-re-sync PR
#   .agents/.ops-kit-version      pin of the kit commit that last touched this repo
# =============================================================================
set -euo pipefail
SELF="${BASH_SOURCE[0]}"; while [ -L "$SELF" ]; do SELF="$(readlink "$SELF")"; done
KIT_ROOT="$(cd "$(dirname "$SELF")/.." && pwd)"
REPO="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$REPO"

if [ -f .claude/kit-optout ] || grep -qs 'kit:opt-out' CLAUDE.md AGENTS.md; then
    echo "✗ $(pwd) opts out of the kits (kit:opt-out). Nothing was written."
    exit 0
fi
echo "── ops-init · $REPO"
mkdir -p .agents

# --- ops-context.md (drafted once; yours afterwards) ---------------------------
if [ ! -f .agents/ops-context.md ]; then
    python3 - "$REPO" "$KIT_ROOT/templates/OPS.md" <<'PY'
import os, sys
root, tpl = sys.argv[1:3]
txt = open(tpl).read().replace("{{REPO}}", os.path.basename(root))
open(".agents/ops-context.md", "w").write(txt)
PY
    echo "  · .agents/ops-context.md drafted — fill the ? lines ✓"
else
    echo "  · .agents/ops-context.md kept (edit freely) ✓"
fi

# --- marked block in CLAUDE.md / AGENTS.md ------------------------------------
BLOCK="$(mktemp)"
cat > "$BLOCK" <<'MD'
## Ops Kit (operations work in this repo)

- **Registry:** `.agents/ops-context.md` is the truth — what runs this, services & ports, scheduled
  work, backups, secrets. Update it in the same change as the ops change. Run `ops-doctor` to check.
- **Backups:** local latest copy + encrypted off-site copy, verified after upload, pruned by
  retention, and a restore drill logged. Read the `backup-policy` skill before changing a backup job.
- **Restarts & incidents:** `launchctl kickstart -k` for one job; never `killall` an app several
  users share (use `sudo pkill -U <uid> -x <App>` + kickstart). Triage order and playbooks live in
  the `incident-response` skill; end every incident with a permanent guard and a log line.
- **Actions spend:** private-repo workflows run on the self-hosted runner with
  `runs-on: ${{ fromJSON(vars.CI_RUNS_ON || '"ubuntu-latest"') }}`; `ops-audit` enforces it.
MD
python3 - "$REPO" "$BLOCK" <<'PY'
import os, re, sys
root, blockf = sys.argv[1:3]
block = open(blockf).read().strip()
s, e = "<!-- ops-kit:start -->", "<!-- ops-kit:end -->"
def upsert(path):
    txt = open(path).read() if os.path.exists(path) else ""
    txt = re.sub(re.escape(s) + r".*?" + re.escape(e) + r"\n?", "", txt, flags=re.S).rstrip()
    open(path, "w").write((txt + "\n\n" if txt else "") + f"{s}\n{block}\n{e}\n")
    return os.path.basename(path)
claude, agents = os.path.join(root, "CLAUDE.md"), os.path.join(root, "AGENTS.md")
def is_pointer(p):
    return os.path.exists(p) and len(open(p).read().strip().splitlines()) <= 3 and "AGENTS.md" in open(p).read()
target = claude if os.path.exists(claude) and not is_pointer(claude) else agents
print(f"  · {upsert(target)} += Ops Kit block ✓")
PY
rm -f "$BLOCK"

# --- verify.sh ops step -------------------------------------------------------
if [ -f verify.sh ]; then
    python3 - verify.sh <<'PY'
import re, sys
p = sys.argv[1]; txt = open(p).read()
s, e = "# >>> ops-kit", "# <<< ops-kit"
txt = re.sub(re.escape(s) + r".*?" + re.escape(e) + r"\n*", "", txt, flags=re.S)
block = f'''{s}
if [ -f .agents/ops-context.md ] && command -v ops-audit >/dev/null 2>&1; then
  step "ops kit: workflow spend audit" 2>/dev/null || true
  ops-audit --repo || exit 1
fi
{e}
'''
m = re.search(r"^printf '\\n✓ verify passed.*$", txt, flags=re.M)
txt = txt[:m.start()] + block + "\n" + txt[m.start():] if m else txt.rstrip() + "\n\n" + block
open(p, "w").write(txt)
print("  · verify.sh += ops step ✓")
PY
else
    echo "  · no verify.sh (Skill Starter Kit gate) — ops checks run via ops-doctor"
fi

# --- GitHub webhook receiver ---------------------------------------------------
if git remote get-url origin 2>/dev/null | grep -q "github.com"; then
    KIT_SLUG="$(git -C "$KIT_ROOT" remote get-url origin 2>/dev/null | sed -E 's#(git@github.com:|https://github.com/)##; s#\.git$##' || true)"
    mkdir -p .github/workflows
    sed "s#__KIT_REPO__#${KIT_SLUG:-feelthefusion/ops-kit}#g" "$KIT_ROOT/templates/github/ops-kit-sync.yml" > .github/workflows/ops-kit-sync.yml
    echo "  · .github/workflows/ops-kit-sync.yml (webhook receiver) ✓"
fi

# --- living-repo stamp ----------------------------------------------------------
git -C "$KIT_ROOT" rev-parse --short=12 HEAD > .agents/.ops-kit-version 2>/dev/null || true
echo "Next: fill the ? lines in .agents/ops-context.md · ops-doctor"
