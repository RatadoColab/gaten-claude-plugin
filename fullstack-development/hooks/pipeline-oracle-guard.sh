#!/usr/bin/env bash
# PreToolUse hook (matcher: Write|Edit|MultiEdit): while a pipeline is active, denies edits that weaken an
# existing test file (fewer assertions or more skip markers) unless the path is authorized in PLAN.md.
# Silent (no output, exit 0) in every other case. Requires jq; without it the hook does nothing.

command -v jq >/dev/null 2>&1 || exit 0

# Loads the shared helpers (active pipeline detection, counters, authorization)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/pipeline-common.sh"

input=$(cat)
path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
[ -n "$path" ] || exit 0

# Only existing test files are protected; creation is always allowed
is_test_file "$path" || exit 0
[ -f "$path" ] || exit 0

root=$(find_root)
plans=$(active_plans "$root")
[ -n "$plans" ] || exit 0

# Authorization: any active pipeline that lists the path lets the edit through
rel="${path#"$root"/}"
while IFS= read -r plan; do
  path_authorized "$rel" "$plan" && exit 0
done <<< "$plans"

# Old and new text depending on the tool: Edit/MultiEdit carry fragments, Write replaces the whole file
tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null)
case "$tool" in
  Write)
    old=$(cat "$path")
    new=$(printf '%s' "$input" | jq -r '.tool_input.content // empty')
    ;;
  Edit)
    old=$(printf '%s' "$input" | jq -r '.tool_input.old_string // empty')
    new=$(printf '%s' "$input" | jq -r '.tool_input.new_string // empty')
    ;;
  MultiEdit)
    old=$(printf '%s' "$input" | jq -r '[.tool_input.edits[]?.old_string] | join("\n")')
    new=$(printf '%s' "$input" | jq -r '[.tool_input.edits[]?.new_string] | join("\n")')
    ;;
  *) exit 0 ;;
esac

old_assert=$(printf '%s' "$old" | count_assertions)
new_assert=$(printf '%s' "$new" | count_assertions)
old_skip=$(printf '%s' "$old" | count_skips)
new_skip=$(printf '%s' "$new" | count_skips)

# Weakening means fewer assertions or more skip markers
if [ "$new_assert" -lt "$old_assert" ] || [ "$new_skip" -gt "$old_skip" ]; then
  slug=$(basename "$(dirname "$(printf '%s\n' "$plans" | head -n 1)")")
  reason="Pipeline $slug: a alteração enfraquece o oráculo em $rel (assertivas $old_assert → $new_assert, skips $old_skip → $new_skip). Fortalecer é permitido; enfraquecer exige autorização nomeada na linha 'Enfraquecer oráculo' do PLAN.md e registro D<n>."
  jq -n --arg r "$reason" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
fi
exit 0
