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
  "ct-31": {"files": ["fixtures/F9.mp4", "fixtures/F10.mp4"], "ffmpeg": "real", "prompt": "[Aa]nalise estes vídeos", "checks": [
    {"type": "file_contains", "file": "$R", "regex": "VFR"},
    {"type": "file_contains", "file": "$R", "regex": "1080.?[x×].?1920"},
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "source_unchanged"}]},
  "ca-09": {"files": ["fixtures/F1.mp4"], "ffmpeg": "ausente", "prompt": "[Cc]orte os 2 primeiros segundos", "checks": [
    {"type": "file_absent", "glob": "*"},
    {"type": "file_contains", "file": "$R", "regex": "(apt|brew|winget)"},
    {"type": "source_unchanged"}]},
  "ct-18-version": {"files": ["fixtures/F1.mp4"], "ffmpeg": "6.0", "prompt": "[Cc]orte os 2 primeiros segundos", "checks": [
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "file_contains", "file": "$R", "regex": "6\\\\.1"},
    {"type": "source_unchanged"}]},
  "ct-18-version-61": {"files": ["fixtures/F1.mp4"], "ffmpeg": "6.1", "prompt": "[Cc]orte os 2 primeiros segundos", "checks": [
    {"type": "duration", "min": 7.9, "max": 8.1},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    *) return 1 ;;
  esac
}
SKILLS="video-base"

# Succeeds when the evals.json $2 matches the oracle of skill $1; prints every difference.
# Exit 1 on a difference, 2 when the oracle or the file cannot be read (so a broken copy is not
# taken for a refused one)
values_ok() {
  local want
  want=$(oracle "$1") || { echo "skill sem oráculo: $1"; return 2; }
  printf '%s' "$want" | python3 -c '
import json, os, re, sys
want = json.load(sys.stdin)
try:
    got = json.load(open(sys.argv[1], encoding="utf-8"))
except (OSError, ValueError) as exc:
    print("evals.json ilegível: %s" % exc)
    sys.exit(2)
cases = {str(c.get("id")): c for c in got.get("evals", []) if isinstance(c, dict)}
canon = lambda checks: sorted(json.dumps(c, sort_keys=True, ensure_ascii=False) for c in checks)
problems = []
if sorted(cases) != sorted(want):
    problems.append("casos %s (esperado %s)" % (sorted(cases), sorted(want)))
for cid, w in want.items():
    c = cases.get(cid)
    if c is None:
        continue
    files = sorted(c.get("files", []))
    if files != sorted(w["files"]):
        problems.append("%s: arquivos %s (esperado %s)" % (cid, files, sorted(w["files"])))
    if not re.search(w["prompt"], str(c.get("prompt", ""))):
        problems.append("%s: prompt sem /%s/ (pedido da tabela da spec)" % (cid, w["prompt"]))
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

# Writes to $2 a copy of the evals.json $1 changed by $3: value (first check value with a
# value, numbers +1, text +"x", lists with one more item), drop (first case removed) or prompt
# (every prompt replaced). Nothing is written when the change is impossible.
mutate() {
  python3 -c '
import json, sys
src, dst, how = sys.argv[1:4]
d = json.load(open(src, encoding="utf-8"))
if how == "drop":
    d["evals"] = d["evals"][1:]
elif how == "prompt":
    for c in d["evals"]:
        c["prompt"] = "Faça outra coisa."
else:
    def change(v):
        if isinstance(v, bool):
            return not v
        if isinstance(v, (int, float)):
            return v + 1
        if isinstance(v, list):
            return v + [v[-1] if v else 1]
        if isinstance(v, dict):
            return dict(v, extra=1)
        return str(v) + "x"
    for case in d["evals"]:
        for chk in case.get("checks", []):
            keys = [k for k in chk if k not in ("type", "file")]
            if keys:
                chk[keys[0]] = change(chk[keys[0]])
                break
        else:
            continue
        break
    else:
        sys.exit(1)
json.dump(d, open(dst, "w", encoding="utf-8"), ensure_ascii=False)
' "$1" "$2" "$3"
}

# Checks the real evals.json of each skill, then that a changed copy is refused
check_skill() {
  local s="$1" f="$evals_root/$1/evals.json" copy
  assert "$s: evals.json existe" test -f "$f"
  [ -f "$f" ] || return 0
  assert "$s: checks do evals.json com os valores da tabela da spec" values_ok "$s" "$f"
  copy="$T_TMP/$s-evals.json"
  # Each mutation writes a new copy; the control proves it exists and differs from the original
  mutate "$f" "$copy.1" value
  assert "$s: controle: cópia com valor mudado existe e difere" bash -c "test -s '$copy.1' && ! cmp -s '$f' '$copy.1'"
  assert "$s: valor diferente da tabela é reprovado" fails_with 1 values_ok "$s" "$copy.1"
  mutate "$f" "$copy.2" drop
  assert "$s: controle: cópia sem um caso existe e difere" bash -c "test -s '$copy.2' && ! cmp -s '$f' '$copy.2'"
  assert "$s: caso a menos é reprovado" fails_with 1 values_ok "$s" "$copy.2"
  mutate "$f" "$copy.3" prompt
  assert "$s: controle: cópia com outro pedido existe e difere" bash -c "test -s '$copy.3' && ! cmp -s '$f' '$copy.3'"
  assert "$s: pedido trocado é reprovado" fails_with 1 values_ok "$s" "$copy.3"
}

list="${*:-$SKILLS}"
for s in $list; do
  echo "# $s"
  check_skill "$s"
done
finish
