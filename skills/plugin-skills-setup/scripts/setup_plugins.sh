#!/usr/bin/env bash
# Install and check the third-party Claude Code plugins this config relies on
# (ponytail, caveman), user scope, and set each one's default mode.
# Never touches statusLine or hooks in ~/.claude/settings.json and never installs
# the caveman CLI. /simplify is built into Claude Code and needs no install.
#
#   setup_plugins.sh check
#   setup_plugins.sh install   [name|all] [--upgrade] [--keep-upstream-default]
#   setup_plugins.sh defaults  [name|all]
#   setup_plugins.sh uninstall <name>
set -euo pipefail

# name | GitHub repo (marketplace source) | plugin id | default mode we set
REGISTRY=(
  "ponytail|DietrichGebert/ponytail|ponytail@ponytail|off"
  "caveman|JuliusBrussee/caveman|caveman@caveman|manual"
)

die() { echo "error: $*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
row() { printf '  %-22s %s\n' "$1" "$2"; }

field() { # field <entry> <1-4>
  echo "$1" | cut -d'|' -f"$2"
}

entries() { # entries <name|all>
  local want="${1:-all}" e found=0
  for e in "${REGISTRY[@]}"; do
    if [[ "$want" == all || "$(field "$e" 1)" == "$want" ]]; then
      echo "$e"; found=1
    fi
  done
  [[ $found == 1 ]] || die "unknown plugin '$want' (known: $(for e in "${REGISTRY[@]}"; do printf '%s ' "$(field "$e" 1)"; done))"
}

# Same resolution order as both plugins' config loaders.
config_path() {
  local name="$1"
  if [[ -n "${XDG_CONFIG_HOME:-}" ]]; then
    echo "$XDG_CONFIG_HOME/$name/config.json"
  elif [[ -n "${APPDATA:-}" ]]; then
    echo "$APPDATA/$name/config.json"
  else
    echo "$HOME/.config/$name/config.json"
  fi
}

plugin_json() { claude plugin list --json 2>/dev/null || echo '[]'; }
marketplace_json() { claude plugin marketplace list --json 2>/dev/null || echo '[]'; }

# json_query <json> <js expression over `d`> — prints the result or nothing.
json_query() {
  node -e '
    let d; try { d = JSON.parse(process.argv[1]); } catch { process.exit(0); }
    const r = (new Function("d", "return (" + process.argv[2] + ")"))(d);
    if (r !== undefined && r !== null && r !== "") console.log(r);
  ' "$1" "$2"
}

plugin_status() { # plugin_status <plugins json> <id> -> "<version> enabled|disabled" or empty
  json_query "$1" "(p => p ? (p.version + ' ' + (p.enabled ? 'enabled' : 'disabled') + ' (' + p.scope + ')') : '')(d.find(p => p.id === '$2'))"
}

marketplace_known() { # marketplace_known <marketplaces json> <name>
  [[ -n "$(json_query "$1" "d.some(m => m.name === '$2') ? 'y' : ''")" ]]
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
  echo "tools:"
  for bin in claude node git; do
    if have "$bin"; then row "$bin" "$("$bin" --version 2>/dev/null | head -n1)"; else row "$bin" "MISSING"; fi
  done
  have node || echo "  note: both plugins' hooks run on node; install Node.js 18+ first"
  echo "built-in:"
  row "/simplify" "bundled with Claude Code (no install)"
  have claude && have node || die "claude and node are required for the plugin checks"
  local pj mj e name id st
  pj="$(plugin_json)"; mj="$(marketplace_json)"
  echo "plugins (user scope):"
  for e in "${REGISTRY[@]}"; do
    name="$(field "$e" 1)"; id="$(field "$e" 3)"
    st="$(plugin_status "$pj" "$id")"
    row "$id" "${st:-NOT INSTALLED}"
    if marketplace_known "$mj" "$name"; then row "  marketplace" "ok ($(field "$e" 2))"; else row "  marketplace" "not added"; fi
    row "  defaultMode" "$(read_default_mode "$name") [want: $(field "$e" 4)] $(config_path "$name")"
  done
}

cmd_defaults() {
  local e name mode f
  while IFS= read -r e; do
    name="$(field "$e" 1)"; mode="$(field "$e" 4)"; f="$(config_path "$name")"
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

cmd_install() {
  local want="$1" upgrade="$2" keep="$3"
  have claude || die "claude is not on PATH"
  have node || die "node is not on PATH (plugin hooks need Node.js 18+)"
  have git || die "git is not on PATH"
  local pj mj e name repo id
  pj="$(plugin_json)"; mj="$(marketplace_json)"
  while IFS= read -r e; do
    name="$(field "$e" 1)"; repo="$(field "$e" 2)"; id="$(field "$e" 3)"
    if marketplace_known "$mj" "$name"; then
      if [[ "$upgrade" == 1 ]]; then claude plugin marketplace update "$name"; fi
    else
      claude plugin marketplace add "$repo" --scope user
    fi
    if [[ -n "$(plugin_status "$pj" "$id")" && "$upgrade" != 1 ]]; then
      echo "$id already installed ($(plugin_status "$pj" "$id")); pass --upgrade to reinstall"
    else
      claude plugin install "$id" -s user
    fi
    echo "$id upstream commit: $(git ls-remote "https://github.com/$repo" HEAD | cut -f1)"
  done < <(entries "$want")
  if [[ "$keep" != 1 ]]; then cmd_defaults "$want"; fi
  echo "restart Claude Code so the plugins' hooks and skills load"
}

cmd_uninstall() {
  [[ -n "${1:-}" && "$1" != all ]] || die "uninstall needs one plugin name"
  local e; e="$(entries "$1")"
  claude plugin uninstall "$(field "$e" 3)"
  echo "config left in place: $(config_path "$1")"
}

sub="${1:-}"; shift || true
case "$sub" in
  check) cmd_check ;;
  install)
    want=all upgrade=0 keep=0
    for a in "$@"; do
      case "$a" in
        --upgrade) upgrade=1 ;;
        --keep-upstream-default) keep=1 ;;
        -*) die "unknown option $a" ;;
        *) want="$a" ;;
      esac
    done
    cmd_install "$want" "$upgrade" "$keep" ;;
  defaults) cmd_defaults "${1:-all}" ;;
  uninstall) cmd_uninstall "${1:-}" ;;
  ""|-h|--help|help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//' ;;
  *) die "unknown subcommand '$sub' (check | install | defaults | uninstall)" ;;
esac
