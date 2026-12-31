#!/usr/bin/env bash
# Measures the router trigger rate (CT-24, CA-10, D7) and checks it against the target: at least
# 80% of the positive runs invoke the router and no negative run does.
# Usage: check-router-eval.sh [summary.json]                     runs the eval (slow), saves and checks
#        check-router-eval.sh --from <result.json> <summary.json>  summarizes a saved eval result
#        check-router-eval.sh --read <summary.json>                only checks a saved summary
# Exit: 0 target met, 1 target missed, 2 invalid use, missing or incomplete data

set -u

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
default_summary="$repo/.pipelines/video-production/notes/router-eval-16.json"
router="$repo/video-production/skills/video-production-router/SKILL.md"

# Writes the aggregate of an eval result: rates and counts per case only, no paths or prompts
summarize() {
  python3 -I - "$1" "$2" "$router" <<'PY'
import hashlib, json, sys

result, out, router = sys.argv[1:]
try:
    data = json.load(open(result, encoding='utf-8'))
    cases = []
    for case in data['cases']:
        name = case['name']
        if not name.startswith('router-'):
            continue
        negative = name.startswith('router-neg-')
        grader = 'not-fired' if negative else 'criteria'
        fired = runs = 0
        for run in case['arms']['with']:
            verdict = [g for g in run['graders'] if g['name'] == grader]
            if run.get('error') or not verdict:
                sys.exit('ERRO: execução sem resultado no caso ' + name)
            runs += 1
            fired += int(verdict[0]['passed'] is (not negative))
        if not runs:
            sys.exit('ERRO: caso sem execução: ' + name)
        cases.append({'name': name, 'kind': 'negative' if negative else 'positive',
                      'fired': fired, 'runs': runs})
    if data.get('partial'):
        sys.exit('ERRO: resultado parcial')
    line = [l for l in open(router, encoding='utf-8') if l.startswith('description:')][0]
    summary = {
        'date': data.get('startedAt', '')[:10],
        'claude_version': data.get('claudeVersion'),
        'description_sha256': hashlib.sha256(line.split(':', 1)[1].strip().encode()).hexdigest(),
        'cases': sorted(cases, key=lambda c: c['name']),
    }
except (OSError, ValueError, KeyError, TypeError, IndexError) as error:
    sys.exit('ERRO: resultado de eval ilegível: %s' % type(error).__name__)
with open(out, 'w', encoding='utf-8') as handle:
    json.dump(summary, handle, ensure_ascii=False, indent=2)
    handle.write('\n')
PY
}

# Prints the rates of a summary and applies the target; a summary of another description is stale
check() {
  python3 -I - "$1" "$router" <<'PY'
import hashlib, json, sys

try:
    summary = json.load(open(sys.argv[1], encoding='utf-8'))
    cases = summary['cases']
    line = [l for l in open(sys.argv[2], encoding='utf-8') if l.startswith('description:')][0]
    if summary.get('description_sha256') != hashlib.sha256(line.split(':', 1)[1].strip().encode()).hexdigest():
        print('ERRO: o resumo foi medido com outra description do router; medir de novo')
        sys.exit(2)
    pos = [c for c in cases if c['kind'] == 'positive']
    neg = [c for c in cases if c['kind'] == 'negative']
    for c in cases:
        print('%-28s %s %d/%d' % (c['name'], c['kind'], c['fired'], c['runs']))
    if len(pos) != 9 or len(neg) != 3 or any(c['runs'] < 3 for c in cases):
        print('ERRO: esperados 9 casos positivos e 3 negativos com 3 execuções ou mais')
        sys.exit(2)
    fired = sum(c['fired'] for c in pos)
    total = sum(c['runs'] for c in pos)
    false = sum(c['fired'] for c in neg)
    neg_total = sum(c['runs'] for c in neg)
except (OSError, ValueError, KeyError, TypeError, IndexError) as error:
    print('ERRO: resumo ausente ou ilegível: %s' % type(error).__name__)
    sys.exit(2)
print('positivos: %d/%d (%.1f%%, meta >= 80%%); negativos disparados: %d/%d (meta 0)'
      % (fired, total, 100.0 * fired / total, false, neg_total))
sys.exit(0 if fired * 100 >= total * 80 and false == 0 else 1)
PY
}

case "${1:-}" in
  --read)
    [ $# -eq 2 ] || { echo "ERRO: uso: --read <resumo.json>"; exit 2; }
    check "$2" ;;
  --from)
    [ $# -eq 3 ] || { echo "ERRO: uso: --from <resultado.json> <resumo.json>"; exit 2; }
    summarize "$2" "$3" || exit 2
    check "$3" ;;
  -*)
    echo "ERRO: opção desconhecida: $1"; exit 2 ;;
  *)
    out=$(mktemp -d "${TMPDIR:-/tmp}/vp-router-eval.XXXXXX") || exit 2
    # The eval exits 1 when a case scores below 1; the target is applied by check
    claude plugin eval "$repo/video-production" --runs 3 -j 4 --ablation none --no-publish \
      --trust-plugin --output-dir "$out"
    rc=2
    if summarize "$out/aggregate-result.json" "${1:-$default_summary}"; then
      check "${1:-$default_summary}"
      rc=$?
    fi
    echo "resultado completo (local, fora do git): $out"
    exit "$rc" ;;
esac
