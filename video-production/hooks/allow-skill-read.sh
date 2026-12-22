#!/usr/bin/env bash
# PreToolUse hook (matcher: Read): auto-approves reads of SKILL.md and reference files that
# live inside this plugin's own skills/ directory. Any other path is left to the regular
# permission flow (no output, no decision).

input=$(cat)
plugin_root="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

# Turns a Windows drive path (C:\x or C:/x) into the Git Bash form (/c/x); other paths are kept
canon() {
  case "$1" in
    [A-Za-z]:[\\/]*|[A-Za-z]:)
      printf '/%s%s' "$(printf '%s' "${1%%:*}" | tr 'A-Z' 'a-z')" "$(printf '%s' "${1#?:}" | tr '\\' '/' | tr -s '/')"
      ;;
    *) printf '%s' "$1" ;;
  esac
}

plugin_root=$(canon "$plugin_root")
plugin_root="${plugin_root%/}"
skills_prefix="$plugin_root/skills/"

# The plugin root must be absolute, otherwise a relative path could pass the prefix check
case "$plugin_root" in
  /?*) ;;
  *) exit 0 ;;
esac

# Extracts tool_input.file_path; jq is used when available, sed otherwise (and then the
# key must appear once, so no other field can stand in for the real target)
if command -v jq >/dev/null 2>&1; then
  path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
else
  [ "$(printf '%s' "$input" | grep -o '"file_path"' | wc -l | tr -d ' ')" = 1 ] || exit 0
  path=$(printf '%s' "$input" | tr -d '\n' \
    | sed -n 's/.*"tool_input"[[:space:]]*:[[:space:]]*{[^}]*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
fi
path=$(canon "$path")

# Only absolute paths under skills/, without parent-directory traversal, markdown files only,
# outside skill-creator workspaces
case "$path" in
  "$skills_prefix"*.md) ;;
  *) exit 0 ;;
esac
case "$path" in
  *..*) exit 0 ;;
esac
case "${path#"$skills_prefix"}" in
  *-workspace/*) exit 0 ;;
esac

# A symlink could point outside the plugin: the file must not be one, and its folder,
# when it exists, must resolve inside skills/
[ -L "$path" ] && exit 0
dir="${path%/*}"
if [ -d "$dir" ]; then
  real_dir=$(cd -P "$dir" 2>/dev/null && pwd -P) || exit 0
  real_skills=$(cd -P "$plugin_root/skills" 2>/dev/null && pwd -P) || exit 0
  case "$real_dir/" in
    "$real_skills"/*) ;;
    *) exit 0 ;;
  esac
fi

printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow","permissionDecisionReason":"Leitura de skill do plugin video-production"}}\n'
exit 0
