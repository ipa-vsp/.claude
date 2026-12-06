---
name: plugin-skills-setup
description: "Install, check or remove the third-party Claude Code plugins this config uses: ponytail (write less code, DietrichGebert/ponytail) and caveman (terse replies, JuliusBrussee/caveman), at user scope with their default mode set to off. Also confirms /simplify, which is built in. Use when the user asks to install, set up, update, check or uninstall ponytail or caveman, or when /ponytail or /caveman is not found."
---

# plugin-skills-setup

Ponytail and caveman are **plugins** (hooks + skills), not plain skill folders. Copying their `SKILL.md` into `skills/` drops the hooks, so they must be installed through `claude plugin`. `/simplify` ships with Claude Code and needs nothing.

Everything goes through `scripts/setup_plugins.sh` (next to this file):

```bash
SP=.claude/skills/plugin-skills-setup/scripts/setup_plugins.sh   # from the workspace root; else use the absolute path
$SP check                                              # read-only: tools, install state, default modes
$SP install [ponytail|caveman|all] [--upgrade] [--keep-upstream-default]
$SP defaults [ponytail|caveman|all]                    # re-apply default mode only
$SP uninstall <ponytail|caveman>
```

## When to use
- "Install / set up / update ponytail or caveman", "is caveman installed?"
- `/ponytail` or `/caveman` is reported as unknown on this machine.

## When NOT to use
- To turn a mode on or off in a session: just use `/ponytail [lite|full|ultra|off]` or `/caveman`, "normal mode".
- For `/simplify`: it is built in. Nothing to install.

## Procedure
1. **Check:** `$SP check`. Needs `claude`, `node` (both plugins' hooks run on Node.js 18+) and `git`.
2. **Before a first install**, tell the user what will be added: ponytail = SessionStart/SubagentStart/UserPromptSubmit hooks, a band above the prompt, a local cost ledger in `~/.config/ponytail/band/` (webhook empty, so nothing leaves the machine); caveman = SessionStart/SubagentStart/UserPromptSubmit/SessionEnd hooks. Read upstream `skills/*/SKILL.md` if asked.
3. **Install** what is missing: `$SP install all`. Idempotent: existing marketplaces and plugins are skipped; `--upgrade` refreshes the marketplace and reinstalls. It installs at **user scope** (all projects) and then sets the default mode:
   - ponytail `defaultMode: "off"` and caveman `defaultMode: "manual"`, in `%APPDATA%\<name>\config.json` on Windows (`$XDG_CONFIG_HOME/<name>/` or `~/.config/<name>/` elsewhere). Upstream default is **on** in every session; pass `--keep-upstream-default` only if the user asks for that.
4. Tell the user to **restart Claude Code**: hooks and skills load at session start.
5. **Verify:** `$SP check` again: both installed and enabled, default modes `off` / `manual`.

## Rules
- Never change `statusLine` or existing hooks in `~/.claude/settings.json`. Both plugins nudge to install their own status line; decline it, because this machine uses the Orca status line.
- Never install the separate caveman CLI (`npx caveman …`): it sends usage telemetry by default. The plugin alone sends nothing.
- `uninstall` only when the user asks.
- To add another plugin, add one line to `REGISTRY` in the script: `name|owner/repo|plugin@marketplace|default-mode`.
