# GitHub Actions plugin for Claude Code

A Claude Code plugin that creates, checks and fixes GitHub Actions workflows.

## What it does

- Adds the skill `/github-action`. Claude also starts it when you ask for CI, a workflow or a fix for a failed run.
- Runs a check hook after every edit of a file in `.github/workflows/`. If the check finds errors, Claude sees them and fixes the file.
- Checks for a missing `permissions:` block and for the `pull_request_target` trigger. Warns about a missing `timeout-minutes` and about actions pinned to a tag instead of a commit SHA.
- Uses `actionlint` (syntax) and `zizmor` (security) when they are installed. It blocks on medium and high `zizmor` findings.
- Never runs `git push`, installs tools or deletes files without your confirmation.

## Requirements

- [Claude Code](https://code.claude.com)
- Git
- Windows only: Git Bash. Claude Code runs the hook in it.
- Optional: the `new-project` skill (a personal skill in `~/.claude/skills/new-project/`). It creates the first `ci.yml` from a template. Without it, this plugin still checks and fixes workflows, but it does not create them.
- Optional: `actionlint`, `zizmor`, `shellcheck`, `gitleaks`, `gh` (GitHub CLI). The plugin works without them, with fewer checks.

## Installation

The repository is private. You need access to it. This repository is also a plugin marketplace named `shleyger-plugins`.

Install from the marketplace (PowerShell or Git Bash, two commands):

```powershell
claude plugin marketplace add shleyger-dotcom/GitHub-Actions
claude plugin install github-action@shleyger-plugins
```

Or in one step from inside a Claude Code session (Claude Code 2.1.275 or later):

```text
/plugin install github-action --marketplace shleyger-dotcom/GitHub-Actions
```

To develop the plugin, load it from a local clone instead:

1. Clone the repository (PowerShell or Git Bash):

   ```powershell
   git clone https://github.com/shleyger-dotcom/GitHub-Actions.git
   ```

2. Go to the folder (PowerShell or Git Bash):

   ```powershell
   cd GitHub-Actions
   ```

3. Start Claude Code with the plugin (PowerShell or Git Bash):

   ```powershell
   claude --plugin-dir .
   ```

The plugin has no dependencies and needs no environment variables.

Optional tools (PowerShell, no administrator rights):

```powershell
winget install --id rhysd.actionlint --exact
winget install --id koalaman.shellcheck --exact
winget install --id Gitleaks.Gitleaks --exact
uv tool install zizmor
```

## Usage

Run the full cycle in a project that has a git repository:

```text
/github-action
```

Other ways to start it:

- `/github-action check` runs the checks and changes nothing.
- `/github-action fix` runs the checks and fixes the errors.
- Write a request such as "check my workflow". Claude starts the skill by itself.

If another command already uses the name, type `/github-action:github-action`.

Check a file by hand (Git Bash):

```bash
bash scripts/check-workflow.sh .github/workflows/ci.yml
```

The script exits with code 2 when it finds errors.

Run the tests (Git Bash):

```bash
bash tests/test-check-workflow.sh
```

## Files

- `skills/github-action/SKILL.md`: the skill.
- `.claude-plugin/marketplace.json`: the marketplace manifest.
- `hooks/hooks.json`: the hook that runs after `Write` and `Edit`.
- `scripts/check-workflow.sh`: the check script.
- `config/zizmor.yml`: the default `zizmor` policy. It allows version tags for `actions/*`, `github/*` and `dependabot/*`. A `zizmor.yml` in your project replaces it.
- `.github/workflows/ci.yml`: CI for this plugin (Linux, macOS, Windows).

## Author and license

Author: Shleyger Ram.

License: MIT. See [LICENSE](LICENSE).
