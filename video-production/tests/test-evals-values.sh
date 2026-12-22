#!/usr/bin/env bash
# Compares the evals.json of a skill with the table "Casos e valores esperados" of its phase spec
# (D19): same cases, same input files, same FFmpeg setup and the same checks with the same values.
# The oracle below is copied from the phase specs approved at the gate, never from the skill.
# Usage: bash tests/test-evals-values.sh [skill...]   (no skill: every skill of the oracle)

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

evals_root="$VP_DIR/evals/skills"
R='../../outputs/response.md'

# Prints the oracle of a skill as JSON: {"<id>": {"files": [...], "ffmpeg": "...", "checks": [...]}}
oracle() {
  case "$1" in
    video-base) cat <<EOF
{
  "ct-31": {"files": ["F9.mp4", "F10.mp4"], "ffmpeg": "real", "checks": [
    {"type": "file_contains", "file": "$R", "regex": "VFR"},
    {"type": "file_contains", "file": "$R", "regex": "1080.?[x×].?1920"},
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "source_unchanged"}]},
  "ca-09": {"files": ["F1.mp4"], "ffmpeg": "ausente", "checks": [
    {"type": "file_absent", "glob": "*"},
    {"type": "file_contains", "file": "$R", "regex": "(apt|brew|winget)"},
    {"type": "source_unchanged"}]},
  "ct-18-version": {"files": ["F1.mp4"], "ffmpeg": "6.0", "checks": [
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "file_contains", "file": "$R", "regex": "6\\\\.1"},
    {"type": "source_unchanged"}]},
  "ct-18-version-61": {"files": ["F1.mp4"], "ffmpeg": "6.1", "checks": [
    {"type": "duration", "min": 7.9, "max": 8.1},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    *) return 1 ;;
  esac
}
SKILLS="video-base"

# Succeeds when the evals.json $2 matches the oracle of skill $1; prints every difference
values_ok() {
  local want
  want=$(oracle "$1") || { echo "skill sem oráculo: $1"; return 1; }
  printf '%s' "$want" | python3 -c '
import json, os, sys
want = json.load(sys.stdin)
try:
    got = json.load(open(sys.argv[1], encoding="utf-8"))
except (OSError, ValueError) as exc:
    sys.exit("evals.json ilegível: %s" % exc)
cases = {str(c.get("id")): c for c in got.get("evals", []) if isinstance(c, dict)}
canon = lambda checks: sorted(json.dumps(c, sort_keys=True, ensure_ascii=False) for c in checks)
problems = []
if sorted(cases) != sorted(want):
    problems.append("casos %s (esperado %s)" % (sorted(cases), sorted(want)))
for cid, w in want.items():
    c = cases.get(cid)
    if c is None:
        continue
    files = sorted(os.path.basename(f) for f in c.get("files", []))
    if files != sorted(w["files"]):
        problems.append("%s: arquivos %s (esperado %s)" % (cid, files, sorted(w["files"])))
    if c.get("ffmpeg") != w["ffmpeg"]:
        problems.append("%s: ffmpeg %r (esperado %r)" % (cid, c.get("ffmpeg"), w["ffmpeg"]))
    if canon(c.get("checks", [])) != canon(w["checks"]):
        problems.append("%s: checks diferentes da tabela da spec:\n  obtido   %s\n  esperado %s"
                        % (cid, canon(c.get("checks", [])), canon(w["checks"])))
for p in problems:
    print(p)
sys.exit(1 if problems else 0)
' "$2"
}

# Checks the real evals.json of each skill, then that a changed copy is refused
check_skill() {
  local s="$1" f="$evals_root/$1/evals.json" copy
  assert "$s: evals.json existe" test -f "$f"
  [ -f "$f" ] || return 0
  assert "$s: checks do evals.json com os valores da tabela da spec" values_ok "$s" "$f"
  copy="$T_TMP/$s-evals.json"
  python3 -c '
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
c = d["evals"][0]["checks"]
c[0] = dict(c[0], **{k: (v + 1 if isinstance(v, (int, float)) else v + "x") for k, v in c[0].items() if k not in ("type", "file")})
json.dump(d, open(sys.argv[2], "w", encoding="utf-8"), ensure_ascii=False)
' "$f" "$copy"
  assert "$s: valor diferente da tabela é reprovado" must_fail values_ok "$s" "$copy"
  python3 -c '
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
d["evals"] = d["evals"][1:]
json.dump(d, open(sys.argv[2], "w", encoding="utf-8"), ensure_ascii=False)
' "$f" "$copy"
  assert "$s: caso a menos é reprovado" must_fail values_ok "$s" "$copy"
}

list="${*:-$SKILLS}"
for s in $list; do
  echo "# $s"
  check_skill "$s"
done
finish
