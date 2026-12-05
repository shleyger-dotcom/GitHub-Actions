#!/usr/bin/env bash
# Check GitHub Actions workflow files.
# CLI mode:  check-workflow.sh FILE...   (prints errors and warnings)
# Hook mode: no arguments, PostToolUse JSON on stdin. Silent unless the edited file is a
#            workflow with errors: then it prints them to stderr and exits 2 so Claude sees them.
# Exit codes: 0 = no errors, 2 = errors found.
set -u
here=$(cd "$(dirname "$0")" && pwd)

files=()
if [ $# -gt 0 ]; then
  files=("$@")
else
  # No jq on a default Windows setup: pull file_path out of the JSON with sed.
  path=$(tr -d '\n' | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
  path=${path//\\\\//} # JSON escapes Windows backslashes as \\
  case $path in
    */.github/workflows/*.yml | */.github/workflows/*.yaml)
      [ -f "$path" ] && files=("$path")
      ;;
  esac
fi
[ ${#files[@]} -eq 0 ] && exit 0

errors=""
warnings=""
err() { errors+="$1"$'\n'; }
warn() { warnings+="$1"$'\n'; }

for f in "${files[@]}"; do
  grep -Eq '^[[:space:]]*permissions:' "$f" ||
    err "$f: no 'permissions:' block. Add 'permissions: contents: read' at top level."
  grep -q 'pull_request_target' "$f" &&
    err "$f: 'pull_request_target' runs untrusted fork code with secrets. Use 'pull_request'."
  grep -q 'timeout-minutes' "$f" ||
    warn "$f: no 'timeout-minutes'. A stuck job runs for 6 hours by default."
  grep -E '^[[:space:]-]*uses:' "$f" | grep -Ev '@[0-9a-f]{40}|uses:[[:space:]]*\./' | grep -q . &&
    warn "$f: some actions are pinned to a tag, not a commit SHA."

  if command -v actionlint >/dev/null 2>&1; then
    out=$(actionlint "$f" 2>&1) || err "$out"
  else
    warn "actionlint is not installed: syntax check skipped."
  fi

  if command -v zizmor >/dev/null 2>&1; then
    case $f in
      */.github/workflows/*) root=${f%/.github/workflows/*} ;;
      *) root=. ;;
    esac
    if [ -f "$root/.github/zizmor.yml" ] || [ -f "$root/zizmor.yml" ]; then
      out=$(zizmor "$f" 2>&1)
      code=$?
    else
      out=$(zizmor --config "$here/../config/zizmor.yml" "$f" 2>&1)
      code=$?
    fi
    # 13-14 = medium/high finding: error. 11-12 = info/low: warning. 0 = clean.
    # Other codes are tool errors, not a workflow problem.
    if [ "$code" -ge 13 ] && [ "$code" -le 14 ]; then
      err "$out"
    elif [ "$code" -ge 11 ] && [ "$code" -le 12 ]; then
      warn "$f: zizmor found low-severity issues. Run 'zizmor $f' to see them."
    fi
  else
    warn "zizmor is not installed: security check skipped."
  fi
done

if [ -n "$errors" ]; then
  printf 'Workflow check failed:\n%s\n%s' "$errors" "$warnings" >&2
  exit 2
fi
[ $# -gt 0 ] && [ -n "$warnings" ] && printf '%s' "$warnings"
exit 0
