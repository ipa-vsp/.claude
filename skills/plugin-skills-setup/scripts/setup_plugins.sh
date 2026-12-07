#!/usr/bin/env bash
# Install and check the third-party plugins this config relies on (ponytail,
# caveman) plus the portable /simplify stand-in, for every coding agent on this
# machine: Claude Code, Codex, Antigravity CLI (agy) and GitHub Copilot CLI.
# User scope everywhere; ponytail/caveman stay off until asked.
# Never touches statusLine or hooks in ~/.claude/settings.json, never installs
# the caveman CLI, and runs caveman's installer with telemetry disabled.
#
#   setup_plugins.sh check     [--agent A]
#   setup_plugins.sh install   [ponytail|caveman|simplify|all] [--agent A] [--upgrade] [--keep-upstream-default] [--dry-run]
#   setup_plugins.sh defaults  [ponytail|caveman|all]
#   setup_plugins.sh uninstall <ponytail|caveman|simplify> [--agent A]
#
#   A = claude | codex | agy | copilot | all (default: all agents on PATH)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"        # .claude/skills
SIMPLIFY_SKILL="$SKILLS_DIR/code-simplify"            # portable stand-in for /simplify

# name | GitHub repo (marketplace source) | plugin id | default mode we set
REGISTRY=(
  "ponytail|DietrichGebert/ponytail|ponytail@ponytail|off"
  "caveman|JuliusBrussee/caveman|caveman@caveman|manual"
)
ALL_AGENTS=(claude codex agy copilot)
# The caveman skills upstream ships to agents without hooks (installer's HERMES_SKILL_DIRS).
CAVEMAN_SKILLS=(caveman ultracave megacave caveman-commit caveman-review caveman-help caveman-stats caveman-compress cavecrew)

CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
COPILOT_HOME="${COPILOT_HOME:-$HOME/.copilot}"
# User skill folders each agent reads (for the code-simplify link).
declare -A USER_SKILL_DIR=(
  [codex]="$HOME/.agents/skills"
  [agy]="$HOME/.gemini/config/skills"
  [copilot]="$COPILOT_HOME/skills"
)

DRY=0
die() { echo "error: $*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
row() { printf '  %-24s %s\n' "$1" "$2"; }
run() { # run <cmd...>: echo, then execute unless --dry-run
  echo "  \$ $*"
  [[ $DRY == 1 ]] || "$@"
}

field() { echo "$1" | cut -d'|' -f"$2"; }

entries() { # entries <name|all>
  local want="${1:-all}" e found=0
  for e in "${REGISTRY[@]}"; do
    if [[ "$want" == all || "$(field "$e" 1)" == "$want" ]]; then echo "$e"; found=1; fi
  done
  [[ $found == 1 ]] || die "unknown plugin '$want' (known: ponytail caveman simplify)"
}

agents() { # agents <A|all>: the requested agents that are on PATH
  local want="${1:-all}" a
  if [[ "$want" != all ]]; then
    [[ " ${ALL_AGENTS[*]} " == *" $want "* ]] || die "unknown agent '$want' (known: ${ALL_AGENTS[*]} all)"
    have "$want" || die "$want is not on PATH"
    echo "$want"; return
  fi
  for a in "${ALL_AGENTS[@]}"; do have "$a" && echo "$a"; done
}

# Same resolution order as both plugins' config loaders.
config_path() {
  if [[ -n "${XDG_CONFIG_HOME:-}" ]]; then echo "$XDG_CONFIG_HOME/$1/config.json"
  elif [[ -n "${APPDATA:-}" ]]; then echo "$APPDATA/$1/config.json"
  else echo "$HOME/.config/$1/config.json"; fi
}

# json_query <json> <js expression over `d`>: prints the result or nothing.
json_query() {
  node -e '
    let d; try { d = JSON.parse(process.argv[1]); } catch { process.exit(0); }
    const r = (new Function("d", "return (" + process.argv[2] + ")"))(d);
    if (r !== undefined && r !== null && r !== "") console.log(r);
  ' "$1" "$2"
}

# Local checkout of a plugin repo: reuse Claude's marketplace clone (same version
# Claude runs) or keep our own shallow clone in the cache.
src_dir() { # src_dir <name> <repo> <upgrade>
  local claude_clone="$HOME/.claude/plugins/marketplaces/$1"
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/plugin-skills-setup/$1"
  if [[ -d "$claude_clone/.git" ]]; then echo "$claude_clone"; return; fi
  if [[ -d "$cache/.git" ]]; then
    [[ "$3" == 1 ]] && git -C "$cache" pull --ff-only -q >&2
  else
    git clone -q --depth 1 "https://github.com/$2" "$cache" >&2
  fi
  echo "$cache"
}

# ---------- status per (plugin, agent) -------------------------------------------

status() { # status <name> <agent>: one line, empty = not installed
  local name="$1" agent="$2" id
  if [[ "$name" == simplify ]]; then
    if [[ "$agent" == claude ]]; then echo "built in (/simplify)"; return; fi
    local l="${USER_SKILL_DIR[$agent]}/code-simplify"
    if [[ -L "$l" && -e "$l" ]]; then echo "linked $l"; elif [[ -L "$l" ]]; then echo "BROKEN LINK $l"; fi
    return
  fi
  id="$(field "$(entries "$name")" 3)"
  case "$agent" in
    claude)
      json_query "$(claude plugin list --json 2>/dev/null || echo '[]')" \
        "(p => p ? (p.version + ' ' + (p.enabled ? 'enabled' : 'disabled') + ' (' + p.scope + ')') : '')(d.find(p => p.id === '$id'))" ;;
    codex)
      if [[ "$name" == ponytail ]]; then
        json_query "$(codex plugin list --json 2>/dev/null || echo '{}')" \
          "(p => p ? (p.version + ' ' + (p.enabled ? 'enabled' : 'disabled')) : '')((d.installed || []).find(p => p.pluginId === '$id'))"
      elif [[ -d "$CODEX_HOME/caveman" ]]; then echo "skills + SessionStart hook ($CODEX_HOME/caveman)"; fi ;;
    copilot)
      if [[ "$name" == ponytail ]]; then
        copilot plugin list 2>/dev/null | grep -m1 -w "$name" | sed 's/^[[:space:]]*//' || true
      elif [[ -f "$COPILOT_HOME/hooks/caveman.json" ]]; then echo "skills + session hook ($COPILOT_HOME/hooks/caveman.json)"; fi ;;
    agy)
      json_query "$(agy plugin list --json 2>/dev/null || echo '[]')" \
        "(p => p ? ((p.version || '') + ' ' + (p.enabled === false ? 'disabled' : 'enabled')).trim() : '')((Array.isArray(d) ? d : (d.plugins || [])).find(p => p.name === '$name'))" ;;
  esac
}

read_default_mode() {
  local f; f="$(config_path "$1")"
  [[ -f "$f" ]] || { echo "unset (upstream default: on)"; return; }
  node -e '
    try { const c = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
          console.log(c.defaultMode ?? "unset (upstream default: on)"); }
    catch (e) { console.log("unreadable: " + e.message); }
  ' "$f"
}

cmd_check() {
  local want_agent="$1" a e name
  echo "tools:"
  for a in "${ALL_AGENTS[@]}" node git; do
    if have "$a"; then row "$a" "$("$a" --version 2>/dev/null | head -n1)"; else row "$a" "not on PATH (skipped)"; fi
  done
  have node || die "node is required (both plugins' hooks run on Node.js 18+)"
  for e in "${REGISTRY[@]}"; do
    name="$(field "$e" 1)"
    echo "$name  (defaultMode: $(read_default_mode "$name") [want: $(field "$e" 4)] $(config_path "$name"))"
    while IFS= read -r a; do s="$(status "$name" "$a")"; row "$a" "${s:-NOT INSTALLED}"; done < <(agents "$want_agent")
  done
  echo "simplify  (Claude Code built-in; other agents get skills/code-simplify)"
  while IFS= read -r a; do s="$(status simplify "$a")"; row "$a" "${s:-NOT INSTALLED}"; done < <(agents "$want_agent")
  echo "notes:"
  echo "  codex: trust new hooks once with /hooks in a Codex session"
  echo "  agy: caveman is installed skills-only (no always-on rule), so it waits for /caveman"
}

cmd_defaults() {
  local e name mode f
  while IFS= read -r e; do
    name="$(field "$e" 1)"; mode="$(field "$e" 4)"; f="$(config_path "$name")"
    if [[ $DRY == 1 ]]; then echo "  would set $name defaultMode=$mode in $f"; continue; fi
    mkdir -p "$(dirname "$f")"
    node -e '
      const fs = require("fs"), [f, mode] = process.argv.slice(1);
      let c = {};
      if (fs.existsSync(f)) { c = JSON.parse(fs.readFileSync(f, "utf8")); }
      c.defaultMode = mode;
      fs.writeFileSync(f, JSON.stringify(c, null, 2) + "\n");
    ' "$f" "$mode"
    echo "set $name defaultMode=$mode in $f"
  done < <(entries "${1:-all}")
}

# ---------- install per (plugin, agent) ------------------------------------------

install_one() { # install_one <entry> <agent> <upgrade>
  local e="$1" agent="$2" upgrade="$3" name repo id st src
  name="$(field "$e" 1)"; repo="$(field "$e" 2)"; id="$(field "$e" 3)"
  st="$(status "$name" "$agent")"
  echo "[$name → $agent]"
  if [[ -n "$st" && "$upgrade" != 1 ]]; then echo "  already installed: $st (pass --upgrade to reinstall)"; return; fi
  case "$agent:$name" in
    claude:*)
      if json_query "$(claude plugin marketplace list --json 2>/dev/null || echo '[]')" "d.some(m => m.name === '$name') ? 'y' : ''" | grep -q y; then
        [[ "$upgrade" == 1 ]] && run claude plugin marketplace update "$name"
      else
        run claude plugin marketplace add "$repo" --scope user
      fi
      run claude plugin install "$id" -s user ;;
    codex:ponytail)
      codex plugin marketplace list 2>/dev/null | grep -qw "^$name" || run codex plugin marketplace add "$repo"
      [[ "$upgrade" == 1 ]] && run codex plugin marketplace upgrade "$name"
      run codex plugin add "$id" ;;
    copilot:ponytail)
      copilot plugin marketplace list 2>/dev/null | grep -qw "$name" || run copilot plugin marketplace add "$repo"
      run copilot plugin install "$id" ;;
    agy:ponytail)
      # The repo root is a valid agy plugin: 6 skills, no rules, no hooks.
      src="$(src_dir "$name" "$repo" "$upgrade")"
      [[ -n "$st" ]] && run agy plugin uninstall "$name"
      run agy plugin install "$src" ;;
    codex:caveman|copilot:caveman)
      # Upstream installer from the local checkout: skills via `npx skills add`
      # (telemetry off) + a session hook that follows defaultMode. No caveman CLI.
      src="$(src_dir "$name" "$repo" "$upgrade")"
      run env DISABLE_TELEMETRY=1 DO_NOT_TRACK=1 node "$src/installer/install.js" \
        --only "$agent" --non-interactive --no-color $([[ "$upgrade" == 1 ]] && echo --force) ;;
    agy:caveman)
      # Upstream's agy plugin adds an always-on rule that ignores defaultMode.
      # Stage the same skills without rules/, so caveman waits for /caveman.
      src="$(src_dir "$name" "$repo" "$upgrade")"
      local stage; stage="$(mktemp -d)/caveman"
      mkdir -p "$stage/skills"
      printf '{\n  "name": "caveman",\n  "version": "%s",\n  "description": "Caveman skills only (no always-on rule): terse replies on request"\n}\n' \
        "$(node -p "require('$src/package.json').version" 2>/dev/null || echo 0.0.0)" > "$stage/plugin.json"
      local s; for s in "${CAVEMAN_SKILLS[@]}"; do cp -r "$src/skills/$s" "$stage/skills/$s"; done
      [[ -n "$st" ]] && run agy plugin uninstall "$name"
      run agy plugin install "$stage"
      rm -rf "$(dirname "$stage")" ;;
  esac
}

install_simplify() { # install_simplify <agent>
  local agent="$1" dir link
  echo "[simplify → $agent]"
  if [[ "$agent" == claude ]]; then echo "  built in: /simplify"; return; fi
  [[ -f "$SIMPLIFY_SKILL/SKILL.md" ]] || die "missing $SIMPLIFY_SKILL/SKILL.md"
  dir="${USER_SKILL_DIR[$agent]}"; link="$dir/code-simplify"
  if [[ -L "$link" && "$(readlink -f "$link")" == "$SIMPLIFY_SKILL" ]]; then echo "  already linked: $link"; return; fi
  if [[ -e "$link" || -L "$link" ]]; then echo "  WARN $link exists and is not our link; left alone"; return; fi
  run mkdir -p "$dir"
  run ln -s "$SIMPLIFY_SKILL" "$link"
}

cmd_install() {
  local want="$1" want_agent="$2" upgrade="$3" keep="$4" e a
  have node || die "node is not on PATH (plugin hooks need Node.js 18+)"
  have git || die "git is not on PATH"
  mapfile -t AG < <(agents "$want_agent")
  [[ ${#AG[@]} -gt 0 ]] || die "no supported agent on PATH"
  # Claude first, so later agents can reuse its marketplace clone.
  if [[ "$want" != simplify ]]; then
    while IFS= read -r e; do
      for a in "${AG[@]}"; do install_one "$e" "$a" "$upgrade"; done
      echo "  upstream HEAD: $(git ls-remote "https://github.com/$(field "$e" 2)" HEAD 2>/dev/null | cut -f1)"
    done < <(entries "$want")
    [[ "$keep" == 1 ]] || cmd_defaults "$want"
  fi
  if [[ "$want" == simplify || "$want" == all ]]; then
    for a in "${AG[@]}"; do install_simplify "$a"; done
  fi
  echo "restart each agent so new hooks and skills load; in Codex, trust new hooks with /hooks"
}

cmd_uninstall() {
  local name="$1" want_agent="$2" a
  [[ -n "$name" && "$name" != all ]] || die "uninstall needs one name: ponytail | caveman | simplify"
  while IFS= read -r a; do
    echo "[$name ✕ $a]"
    case "$a:$name" in
      *:simplify)
        [[ "$a" == claude ]] && { echo "  built in, nothing to remove"; continue; }
        local l="${USER_SKILL_DIR[$a]}/code-simplify"
        if [[ -L "$l" ]]; then run rm "$l"; else echo "  no link at $l"; fi ;;
      claude:*) run claude plugin uninstall "$(field "$(entries "$name")" 3)" ;;
      codex:ponytail) run codex plugin remove "$(field "$(entries "$name")" 3)" ;;
      copilot:ponytail) run copilot plugin uninstall "$name" ;;
      agy:*) run agy plugin uninstall "$name" ;;
      codex:caveman|copilot:caveman)
        # Upstream --uninstall removes caveman from EVERY agent and cannot be scoped.
        echo "  not automated: caveman's uninstaller removes it from all agents at once."
        echo "  Remove by hand: $([[ $a == codex ]] && echo "$CODEX_HOME/caveman/ and its entry in $CODEX_HOME/hooks.json" || echo "$COPILOT_HOME/hooks/caveman.json and $COPILOT_HOME/caveman/"),"
        echo "  plus the caveman skill folders (DISABLE_TELEMETRY=1 npx skills remove -g -a $([[ $a == codex ]] && echo codex || echo github-copilot) ${CAVEMAN_SKILLS[*]})." ;;
    esac
  done < <(agents "$want_agent")
  [[ "$name" == simplify ]] || echo "config left in place: $(config_path "$name")"
}

# ---------- argument parsing -------------------------------------------------------

sub="${1:-}"; shift || true
want="" agent=all upgrade=0 keep=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --agent) agent="${2:?--agent needs a value}"; shift ;;
    --agent=*) agent="${1#*=}" ;;
    --upgrade) upgrade=1 ;;
    --keep-upstream-default) keep=1 ;;
    --dry-run) DRY=1 ;;
    -*) die "unknown option $1" ;;
    *) want="$1" ;;
  esac
  shift
done

# Validate here: a `die` inside a <(...) process substitution would not stop the script.
[[ "$agent" == all || " ${ALL_AGENTS[*]} " == *" $agent "* ]] || die "unknown agent '$agent' (known: ${ALL_AGENTS[*]} all)"
[[ "$agent" == all ]] || have "$agent" || die "$agent is not on PATH"
case "${want:-all}" in ponytail|caveman|simplify|all) ;; *) die "unknown plugin '$want' (known: ponytail caveman simplify all)";; esac
[[ "$sub" != defaults || "$want" != simplify ]] || die "simplify has no default mode"

case "$sub" in
  check) cmd_check "$agent" ;;
  install)
    cmd_install "${want:-all}" "$agent" "$upgrade" "$keep" ;;
  defaults) cmd_defaults "${want:-all}" ;;
  uninstall) cmd_uninstall "$want" "$agent" ;;
  ""|-h|--help|help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//' ;;
  *) die "unknown subcommand '$sub' (check | install | defaults | uninstall)" ;;
esac
