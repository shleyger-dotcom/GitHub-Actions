#!/usr/bin/env bash
# Tests for scripts/check-workflow.sh. Run: bash tests/test-check-workflow.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
script="$here/../scripts/check-workflow.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/.github/workflows"
fails=0

expect() { # expect NAME WANTED_EXIT ACTUAL_EXIT
  if [ "$2" -eq "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (want $2, got $3)"; fails=$((fails + 1)); fi
}

good="$tmp/.github/workflows/good.yml"
cat >"$good" <<'EOF'
name: t
on: push
permissions:
  contents: read
jobs:
  a:
    runs-on: ubuntu-latest
    timeout-minutes: 5
    steps:
      - run: echo hi
EOF

no_perm="$tmp/.github/workflows/no-perm.yml"
grep -v -e '^permissions:' -e '^  contents: read' "$good" >"$no_perm"

prt="$tmp/.github/workflows/prt.yml"
sed 's/on: push/on: pull_request_target/' "$good" >"$prt"

hook() { printf '{"tool_input":{"file_path":"%s"}}' "$1" | bash "$script" >/dev/null 2>&1; }

bash "$script" "$good" >/dev/null 2>&1;    expect "happy path: good workflow" 0 $?
bash "$script" "$no_perm" >/dev/null 2>&1; expect "edge: missing permissions" 2 $?
bash "$script" "$prt" >/dev/null 2>&1;     expect "edge: pull_request_target" 2 $?
hook "$no_perm";                           expect "hook: bad workflow" 2 $?
hook "$tmp/readme.md";                     expect "hook: non-workflow path ignored" 0 $?
hook "$tmp/.github/workflows/gone.yml";    expect "hook: missing file ignored" 0 $?
echo '' | bash "$script" >/dev/null 2>&1;  expect "hook: empty stdin" 0 $?

if command -v zizmor >/dev/null 2>&1; then
  inj="$tmp/.github/workflows/inj.yml"
  sed -e 's/on: push/on: issues/' -e 's/echo hi/echo "${{ github.event.issue.title }}"/' "$good" >"$inj"
  bash "$script" "$inj" >/dev/null 2>&1;   expect "zizmor: template injection" 2 $?
fi

if command -v cygpath >/dev/null 2>&1; then
  win=$(cygpath -w "$no_perm" | sed 's/\\/\\\\/g') # escape like JSON does
  hook "$win";                             expect "hook: Windows-style path" 2 $?
fi

if [ "$fails" -eq 0 ]; then echo "all passed"; else echo "$fails failed"; exit 1; fi
