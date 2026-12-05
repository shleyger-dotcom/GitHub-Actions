---
name: github-action
description: Create, check and fix GitHub Actions workflows (.github/workflows/*.yml), end to end. Use when the user asks for CI, a GitHub Action, a workflow, "проверь workflow", "сделай CI", "CI упал", "почему красный", "github actions", or edits a workflow file. Not for starting a new project: the new-project skill does that first. Also runs as /github-action.
argument-hint: "[check | fix]"
---

# GitHub Action

Do the whole local cycle without asking. Stop only at the hard stops below.
Arguments: none = full cycle, `check` = steps 1-3 only (no edits), `fix` = steps 1-4.

## Cycle

1. **Scout.** Run `git rev-parse --is-inside-work-tree`. If it fails, follow the git rules in the global CLAUDE.md. List `.github/workflows/*.yml`.
2. **Create if missing.** No `ci.yml`: invoke the `new-project` skill. It owns the CI templates. Do not write a second copy of them.
   - If `new-project` already ran in this session, skip this step.
   - If `new-project` is not installed, say so and ask the user what to do. Do not write a workflow from memory.
3. **Check.** Run `"${CLAUDE_PLUGIN_ROOT}/scripts/check-workflow.sh" .github/workflows/*.yml`.
   - Exit 2 = errors. Printed warnings = advice, report them.
   - `actionlint` and `zizmor` are optional. If the script says one is missing, say so in the report. Ask before installing anything.
4. **Fix.** Change only the lines that cause an error. Do not change action versions or the gitleaks step from the templates. Repeat step 3. Stop after 3 rounds and show the user what remains.
5. **Local run (optional).** If `act` is installed and Docker runs, run `act -l`, then the main job on Ubuntu. If not, skip and say so.
   - Always pass `-P ubuntu-latest=catthehacker/ubuntu:act-latest`. Without it `act` asks a question on first run, and nobody can answer.
   - For a matrix job add `--matrix os:ubuntu-latest`. `act` does not emulate Windows and macOS: say that GitHub must check them.
6. **Commit locally.** Run `git status`. Add only workflow files and files of this task. Author is shleyger-dotcom. English message. Never `git add -A` if secrets or extra files appear. If `new-project` already committed `ci.yml` and nothing changed since, make no second commit.
7. **Report.** Three lines: checked, fixed, skipped. Name any file or step you did not verify.

## Hard stops (ask the user first)

- `git push`, `git remote add`, `gh repo create`: only after the user gives the repo URL. Before the first push: scan history for secrets and show what will go out. Wait for a clear yes.
- After a confirmed push: `gh run watch`, then `gh run view --log-failed` on failure. Fix, then ask again before the next push.
- Installing `actionlint`, `zizmor`, `act`, or any other tool.
- Deleting any file.
- A secret in a workflow: report file, line, type, mask (first 4 chars + `***`). Do not commit it. Use `${{ secrets.NAME }}` instead.

## Rules for every workflow you write or fix

- Top-level `permissions: contents: read`. Add more only per job and only when needed.
- `timeout-minutes` on every job.
- Never `pull_request_target` with a checkout of fork code.
- Never put `${{ github.event.* }}` text straight into a `run:` line. Pass it through `env:`.
