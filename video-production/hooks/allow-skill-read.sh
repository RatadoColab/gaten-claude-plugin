#!/usr/bin/env bash
# PreToolUse hook (matcher: Read): auto-approves reads of SKILL.md and reference files that
# live inside this plugin's own skills/ directory. Any other path is left to the regular
# permission flow (no output, no decision). When in doubt the hook stays silent (fail closed).

# Turns a Windows drive path (C:\x or C:/x) into the Git Bash form (/c/x); other paths are kept
canon() {
  case "$1" in
    [A-Za-z]:[\\/]*)
      printf '/%s%s' "$(printf '%s' "${1%%:*}" | tr 'A-Z' 'a-z')" "$(printf '%s' "${1#?:}" | tr '\\' '/' | tr -s '/')"
      ;;
    *) printf '%s' "$1" ;;
  esac
}

# Succeeds when the argument is a Windows drive path
is_drive_path() {
  case "$1" in
    [A-Za-z]:[\\/]*) return 0 ;;
  esac
  return 1
}

main() {
  local input raw_root plugin_root skills_prefix raw_path path rest dir real_dir real_skills cr
  cr=$(printf '\r')
  input=$(cat)
  raw_root="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
  raw_root="${raw_root%"$cr"}"
  plugin_root=$(canon "$raw_root")
  plugin_root="${plugin_root%/}"
  skills_prefix="$plugin_root/skills/"

  # The plugin root must be absolute, otherwise a relative path could pass the prefix check
  case "$plugin_root" in
    /?*) ;;
    *) return 0 ;;
  esac

  # Extracts tool_input.file_path; jq is used when available, sed otherwise (and then the
  # key must appear once, so no other field can stand in for the real target). A native
  # jq.exe ends its output with CR, which is removed.
  if command -v jq >/dev/null 2>&1; then
    raw_path=$(printf '%s' "$input" | jq -j '.tool_input.file_path // empty' 2>/dev/null)
  else
    [ "$(printf '%s' "$input" | grep -o '"file_path"' | wc -l | tr -d ' ')" = 1 ] || return 0
    raw_path=$(printf '%s' "$input" | tr -d '\n' \
      | sed -n 's/.*"tool_input"[[:space:]]*:[[:space:]]*{[^}]*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
  fi
  raw_path="${raw_path%"$cr"}"

  # A root given as C:\... is read by Windows: a /c/... path would be resolved on the current
  # drive, so only a drive path can match it
  if is_drive_path "$raw_root" && ! is_drive_path "$raw_path"; then
    return 0
  fi
  path=$(canon "$raw_path")

  # Only absolute paths under skills/, markdown files only
  case "$path" in
    "$skills_prefix"*.md) ;;
    *) return 0 ;;
  esac
  rest="${path#"$skills_prefix"}"

  # No parent-directory traversal, no alternate data stream (:), no folder or file name ending
  # in a dot or a space (Windows drops them) and no skill-creator workspace, in any letter case
  case "$rest" in
    *..*|*:*|*./*|*' '/*) return 0 ;;
  esac
  case "$(printf '%s' "$rest" | tr 'A-Z' 'a-z')" in
    *-workspace/*|*-workspace) return 0 ;;
  esac

  # A symlink could point outside the plugin: the file must not be one, and its folder must
  # exist and resolve inside skills/, outside any workspace
  [ -L "$path" ] && return 0
  dir="${path%/*}"
  [ -d "$dir" ] || return 0
  real_dir=$(cd -P "$dir" 2>/dev/null && pwd -P) || return 0
  real_skills=$(cd -P "$plugin_root/skills" 2>/dev/null && pwd -P) || return 0
  case "$real_dir/" in
    "$real_skills"/*) ;;
    *) return 0 ;;
  esac
  case "$(printf '%s' "${real_dir#"$real_skills"}/" | tr 'A-Z' 'a-z')" in
    *-workspace/*) return 0 ;;
  esac

  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow","permissionDecisionReason":"Leitura de skill do plugin video-production"}}\n'
  return 0
}

# Runs only when executed, so the tests can source the helpers
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main
  exit 0
fi
