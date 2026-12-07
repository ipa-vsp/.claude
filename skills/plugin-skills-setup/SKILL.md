---
name: plugin-skills-setup
description: "Install, check or remove the third-party plugins this config uses: ponytail (write less code, DietrichGebert/ponytail) and caveman (terse replies, JuliusBrussee/caveman), plus the code-simplify skill (portable /simplify), for Claude Code, Codex, Antigravity CLI (agy) and GitHub Copilot CLI, at user scope with ponytail/caveman off until asked. Use when the user asks to install, set up, update, check or uninstall ponytail, caveman or simplify on any agent, or when /ponytail, /caveman or $caveman is not found."
---

# plugin-skills-setup

Ponytail and caveman are **plugins** (hooks + skills), not plain skill folders. Copying their
`SKILL.md` into `skills/` drops the hooks, so they go through each agent's own plugin manager.
`/simplify` is built into Claude Code only; other agents get `skills/code-simplify`, linked
into their user skill folder.

Everything goes through `scripts/setup_plugins.sh` (next to this file):

```bash
SP=.claude/skills/plugin-skills-setup/scripts/setup_plugins.sh   # from the workspace root; else the absolute path
$SP check    [--agent A]                                           # read-only: tools, install state per agent, default modes
$SP install  [ponytail|caveman|simplify|all] [--agent A] [--upgrade] [--keep-upstream-default] [--dry-run]
$SP defaults [ponytail|caveman|all]                                # re-apply default mode only
$SP uninstall <ponytail|caveman|simplify> [--agent A]
# A = claude | codex | agy | copilot | all   (default: every agent on PATH; missing ones are skipped)
```

## What gets installed where

| | Claude Code | Codex | Antigravity CLI (`agy`) | Copilot CLI |
|---|---|---|---|---|
| **ponytail** | `claude plugin` (marketplace `DietrichGebert/ponytail`) | `codex plugin marketplace add` + `codex plugin add ponytail@ponytail` (skills + hooks) | `agy plugin install <local clone>`: 6 skills, no rules, no hooks | `copilot plugin marketplace add` + `copilot plugin install ponytail@ponytail` |
| **caveman** | `claude plugin` (marketplace `JuliusBrussee/caveman`) | upstream installer `--only codex`: skills + SessionStart hook in `~/.codex/hooks.json` | **skills-only** plugin staged by the script (upstream's agy plugin adds an always-on rule that ignores `defaultMode`) | upstream installer `--only copilot`: skills + `~/.copilot/hooks/caveman.json` |
| **simplify** | built in `/simplify` | link `~/.agents/skills/code-simplify` | link `~/.gemini/config/skills/code-simplify` | link `~/.copilot/skills/code-simplify` |
| **invoke** | `/ponytail`, `/caveman`, `/simplify` | `$ponytail`, `$caveman`, `$code-simplify` | `/ponytail`, `/caveman`, `/code-simplify` | `/ponytail:ponytail`, `/caveman`, `/code-simplify` |

Sources: the script reuses Claude's marketplace clone in `~/.claude/plugins/marketplaces/<name>`
(same version Claude runs), else a shallow clone in `~/.cache/plugin-skills-setup/<name>`.
Default modes live in one file per plugin and are shared by every agent's hooks:
ponytail `defaultMode: "off"`, caveman `defaultMode: "manual"` in `~/.config/<name>/config.json`
(`$XDG_CONFIG_HOME/<name>/`, `%APPDATA%\<name>\` on Windows).

## When to use
- "Install / set up / update ponytail, caveman or simplify", "is caveman installed in Codex?"
- `/ponytail`, `/caveman`, `$caveman` or `/code-simplify` is unknown on an agent.

## When NOT to use
- To turn a mode on or off in a session: `/ponytail [lite|full|ultra|off]`, `/caveman`, "normal mode".
- Repo skills (`skills/`) for other agents: those are workspace links, made by
  `scripts/link-agents.sh codex agy copilot` from the workspace root.

## Procedure
1. **Check:** `$SP check`. Needs `node` (both plugins' hooks run on Node.js 18+) and `git`;
   agents not on PATH are skipped.
2. **Before a first install**, tell the user what will be added: ponytail = SessionStart /
   SubagentStart / UserPromptSubmit hooks (Claude, Codex) and a local cost ledger in
   `~/.config/ponytail/band/`; caveman = SessionStart hooks (Claude, Codex, Copilot) that follow
   `defaultMode`. Show `$SP install all --dry-run`.
3. **Install:** `$SP install all` (or `--agent codex` etc.). Idempotent: installed pairs are
   skipped; `--upgrade` refreshes and reinstalls. Default modes are then set to off/manual;
   `--keep-upstream-default` only if the user asks.
4. Tell the user to **restart each agent**, and in **Codex run `/hooks` once and trust** the new hooks.
5. **Verify:** `$SP check` again: every agent installed, default modes `off` / `manual`.

## Rules
- Never change `statusLine` or existing hooks in `~/.claude/settings.json`. Both plugins nudge to
  install their own status line; decline it (this machine uses the Orca status line).
- Never install or run the caveman CLI (`npx caveman …`, `caveman …`): its telemetry is on by
  default. The installer is fine: it sends nothing itself, and the script runs it with
  `DISABLE_TELEMETRY=1 DO_NOT_TRACK=1` because it calls `npx skills add` (telemetry on by default).
- Never pass `--with-init`, `--all` or `--with-mcp-shrink` to the caveman installer: they write
  always-on rule files into the repo or add an MCP proxy.
- `uninstall` only when the user asks. Caveman on Codex/Copilot cannot be removed per agent
  (upstream `--uninstall` removes it from **every** agent); the script prints the files to delete.
- To add another plugin, add a line to `REGISTRY` and a `case` branch per agent in `install_one`.
