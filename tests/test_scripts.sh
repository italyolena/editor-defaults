#!/usr/bin/env bash
# Fixture-driven checks for bin/ec-check.sh and bin/ec-report.sh.
set -u

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
CHECK="$ROOT_DIR/bin/ec-check.sh"
REPORT="$ROOT_DIR/bin/ec-report.sh"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

failures=0
checks=0

record() {
    local name=$1 expected=$2 actual=$3
    checks=$((checks + 1))
    if [ "$expected" != "$actual" ]; then
        failures=$((failures + 1))
        printf 'FAIL %s: expected %s, got %s\n' "$name" "$expected" "$actual" >&2
    fi
}

# 1. the checked-in configuration passes structural validation
bash "$CHECK" >/dev/null 2>&1
record "repository config" "0" "$?"

# 2. duplicate section headers are rejected
cat > "$WORK/duplicate.editorconfig" <<'FIXTURE'
root = true

[*]
indent_size = 4

[*]
indent_size = 2
FIXTURE
bash "$CHECK" "$WORK/duplicate.editorconfig" >/dev/null 2>&1
record "duplicate sections" "1" "$?"

# 3. keys outside the allowlist are reported
cat > "$WORK/unknown.editorconfig" <<'FIXTURE'
root = true

[*]
indent_size = 4
bracket_style = same_line
FIXTURE
bash "$CHECK" "$WORK/unknown.editorconfig" >/dev/null 2>&1
record "unknown key" "1" "$?"

# 4. a missing file uses the documented exit code
bash "$CHECK" "$WORK/absent.editorconfig" >/dev/null 2>&1
record "missing config" "2" "$?"

# 5. two-space overrides apply to TypeScript sources
indent=$(bash "$REPORT" "src/handler.ts" | grep '^indent_size=' | cut -d= -f2)
record "typescript indent" "2" "$indent"

# 6. Makefile keeps tab indentation
style=$(bash "$REPORT" "Makefile" | grep '^indent_style=' | cut -d= -f2)
record "makefile indent style" "tab" "$style"

printf '%d checks, %d failures\n' "$checks" "$failures"
[ "$failures" -eq 0 ]
