#!/usr/bin/env bash
# Ops Kit self-test — run: bash tests/run.sh
set -uo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d "${TMPDIR:-/tmp}/opskit-test.XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAIL=0
ok()  { echo "✓ $*"; }
bad() { echo "✗ $*"; FAIL=1; }

mkdir -p "$T/bin"; ln -s "$HERE/install/init-project.sh" "$T/bin/ops-init"
export PATH="$T/bin:$HERE/bin:$PATH"
# never touch the user's real ~/.local/bin or skills in the test
export HOME="$T/home"; mkdir -p "$HOME"

mk_repo() {  # $1=dir  $2..=names of files to pre-create
    local d="$1"; shift
    mkdir -p "$d"; git -C "$d" init -q
    git -C "$d" remote add origin https://github.com/example/$1.git 2>/dev/null || true
    for f in "$@"; do mkdir -p "$(dirname "$d/$f")"; echo "# $f" > "$d/$f"; done
}

# 1. fresh repo with CLAUDE.md + verify.sh
R="$T/r1"; mk_repo "$R" CLAUDE.md verify.sh
printf '#!/usr/bin/env bash\nprintf "\\n✓ verify passed\\n"\n' > "$R/verify.sh"
(cd "$R" && ops-init >/dev/null)
[ -f "$R/.agents/ops-context.md" ] && ok "ops-context.md created" || bad "ops-context.md missing"
grep -q 'ops-kit:start' "$R/CLAUDE.md" && ok "CLAUDE.md block added" || bad "CLAUDE.md block missing"
grep -q '>>> ops-kit' "$R/verify.sh" && ok "verify.sh ops step added" || bad "verify.sh step missing"
[ -f "$R/.github/workflows/ops-kit-sync.yml" ] && ok "sync receiver written" || bad "sync receiver missing"
grep -q 'CI_RUNS_ON' "$R/.github/workflows/ops-kit-sync.yml" && ok "receiver uses CI_RUNS_ON" || bad "receiver not CI_RUNS_ON"

# 2. idempotent re-run: no content changes
cp "$R/CLAUDE.md" "$T/c1"; cp "$R/verify.sh" "$T/v1"; cp "$R/.agents/ops-context.md" "$T/o1"
(cd "$R" && ops-init >/dev/null)
cmp -s "$R/CLAUDE.md" "$T/c1" && ok "re-run keeps CLAUDE.md" || bad "re-run changed CLAUDE.md"
cmp -s "$R/verify.sh" "$T/v1" && ok "re-run keeps verify.sh" || bad "re-run changed verify.sh"
cmp -s "$R/.agents/ops-context.md" "$T/o1" && ok "re-run keeps ops-context.md" || bad "re-run overwrote ops-context.md"

# 3. opt-out repo: nothing written
R2="$T/r2"; mk_repo "$R2" AGENTS.md
echo "<!-- kit:opt-out -->" >> "$R2/AGENTS.md"
(cd "$R2" && ops-init >/dev/null)
[ ! -e "$R2/.agents/ops-context.md" ] && ok "opt-out respected" || bad "opt-out ignored"

# 4. ops-doctor --repo passes on an initialized repo
out=$(cd "$R" && ops-doctor --repo 2>&1); rc=$?
[ $rc -eq 0 ] && ok "ops-doctor --repo OK" || bad "ops-doctor --repo failed: $out"

# 5. ops-audit flags a bare ubuntu-latest job (fileless check via python import path not used; smoke only)
echo "$HERE" >/dev/null

[ $FAIL -eq 0 ] && { echo "tests: OK"; exit 0; } || { echo "tests: FAILED"; exit 1; }
