# TODO

> Written by Claude (Claude Code) while slimming this fork, 2026-12-16. These are notes for later work,
> not reviewed specs. Not part of the installed plugin.

## 1. Bring back task-to-pr for any git host

Upstream's `ponytail-task-to-pr` (deleted here; see upstream or this repo's first commit) turned a task into a
reviewed GitHub PR. It only worked with GitHub through `gh`. Its steps:

1. Read the task: ticket URL/ID (via `gh issue view` or a connector), plain text, or a PR link to continue.
   Restate it and wait for the user's go.
2. Reuse a linked worktree, else `git worktree add` from the up-to-date default branch; always a feature
   branch (repo convention, else `feat/<ticket>-<slug>` / `fix/<slug>`).
3. Implement, run tests and linters, commit, push, open the PR from the repo's template.
4. Review loop, max 10 rounds: a fresh subagent (not a fork) runs ponytail-review and posts one GitHub
   review with inline comments; the main agent fixes / rejects each (with a reason), replies, resolves.
   Keep a "decisions" list of rejected findings so later rounds don't repeat them. Human threads that were
   rejected stay open.
5. Report: PR link, rounds, fixed, rejected and why, open human threads.

Suggested host-independent design:

- Run the review loop **locally**: the review agent writes findings to a file (e.g. `.ponytail/review-<n>.md`)
  instead of PR comments; fix, record decisions, repeat until a round has no findings. Only git is needed.
- At the end, push and open the PR/MR with whichever CLI is installed and matches the remote:
  `gh pr create` (GitHub), `glab mr create` (GitLab), `az repos pr create` (Azure DevOps),
  `tea pulls create` or `fj` (Gitea/Forgejo/Codeberg). No CLI: print the host's "new PR" URL.
- Optional later: post the final review summary as one PR comment through the same CLI.
- Keep `disable-model-invocation: true`: it pushes, so it runs only when called by name.

## 2. Other hosts

Removed here; upstream supported them. Each host needs its own hook wiring and output shape:

| Host | Detected by | State dir | Hook output |
|---|---|---|---|
| Codex | `PLUGIN_DATA` set | `$PLUGIN_DATA` | `{"hookSpecificOutput":{"hookEventName":E,"additionalContext":C}}`; never `systemMessage` (Codex shows it as a warning) |
| GitHub Copilot (CLI / VS Code) | `COPILOT_PLUGIN_DATA`, or `CLAUDE_PLUGIN_ROOT` under `.vscode/agent-plugins` | `$COPILOT_PLUGIN_DATA` or `~/.claude` | `{"additionalContext":C}` on SessionStart only, `{}` elsewhere |
| Qoder | `QODER_SESSION_ID` | `$QODER_CONFIG_DIR` or `~/.qoder` | Same JSON as Codex. No SessionStart: inject the full ruleset on every UserPromptSubmit, one JSON per call |
| CodeBuddy | `CODEBUDDY_PLUGIN_ROOT` | `$CODEBUDDY_CONFIG_DIR` or `~/.codebuddy` | Same JSON as Codex (raw stdout gets echoed into the chat) |
| Cursor | `CURSOR_VERSION` (set only for hook processes) | `~/.cursor` | `{"additional_context":C}`, plus `"continue":true` on beforeSubmitPrompt; empty stdout when nothing to say. Step back if `.cursor/rules/ponytail.mdc` exists |

Codex and Cursor also need the level's ruleset re-sent when the level changes (no skill load there).

## 3. PowerShell hooks

The hooks are bash only, since Git for Windows ships bash. For Windows machines without Git Bash, add
`.ps1` twins of each hook script and a way for hooks.json to pick between them.

## 4. A benchmark of our own

Upstream's savings figures come from its own benchmark, which this repo doesn't include. To check this fork's
effect:

- A fixed task set: repo snapshot, prompt and hidden tests per task. Include tasks where cutting corners
  is wrong (security, data loss).
- For each task run `claude -p "<prompt>" --output-format json` N times (≥3) with `--plugin-dir plugin`
  and N times without.
- Record cost and tokens from the JSON, duration, `git diff --shortstat`, and whether the hidden tests pass.
- Compare medians per task. Report correctness next to size, so smaller-but-broken never counts as a win.
