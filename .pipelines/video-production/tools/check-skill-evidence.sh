#!/usr/bin/env bash
# Pipeline tool (D4): checks the skill-creator evidence of a skill (RF-24, RF-25, CA-12, D6, D20):
# evals.json with 2 to 5 cases, each with prompt, expectations and checks, source_unchanged in every
# case that has a video among its files, and iteration-log.md with 2 or more iterations, each with
# the rate with and without the plugin.
# Usage: bash check-skill-evidence.sh <skill>   (files in $VP_EVALS_DIR or video-production/evals/skills/<skill>/)
# iteration-log.md format, one section per iteration:
#   ## Iteração <N> — <AAAA-MM-DD>
#   - Taxa com o plugin: <x>% ...
#   - Taxa sem o plugin: <y>% ...
#   - O que mudou: ...
# Exit: 0 complete, 1 incomplete, 2 invalid usage or missing files.

set -u

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
evals_dir="${VP_EVALS_DIR:-$repo/video-production/evals/skills}"
skill="${1:-}"
[ -n "$skill" ] && [ $# -eq 1 ] || { echo "uso: check-skill-evidence.sh <skill>"; exit 2; }
dir="$evals_dir/$skill"
[ -f "$dir/evals.json" ] || { echo "ERRO: $dir/evals.json não existe"; exit 2; }
[ -f "$dir/iteration-log.md" ] || { echo "ERRO: $dir/iteration-log.md não existe"; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "ERRO: python3 é necessário"; exit 2; }

exec python3 - "$skill" "$dir/evals.json" "$dir/iteration-log.md" <<'PY'
import json, re, sys
skill, evals_path, log_path = sys.argv[1:4]
VIDEO = re.compile(r'\.(mp4|mov|mkv|webm|m4v|avi|mts|mxf)$', re.I)
problems = []
try:
    data = json.load(open(evals_path, encoding='utf-8'))
except ValueError as exc:
    print('ERRO: evals.json inválido: %s' % exc)
    sys.exit(2)
if not isinstance(data, dict):
    print('ERRO: evals.json não é um objeto')
    sys.exit(2)
if data.get('skill_name') != skill:
    problems.append('skill_name "%s" diferente de "%s"' % (data.get('skill_name'), skill))
cases = data.get('evals') if isinstance(data.get('evals'), list) else []
if not 2 <= len(cases) <= 5:
    problems.append('%d casos (esperado de 2 a 5)' % len(cases))
ids = []
for k, c in enumerate(cases, 1):
    cid = str(c.get('id', '#%d' % k)) if isinstance(c, dict) else '#%d' % k
    if not isinstance(c, dict):
        problems.append('caso %d não é objeto' % k)
        continue
    ids.append(cid)
    if not str(c.get('prompt', '')).strip():
        problems.append('%s sem prompt' % cid)
    if not isinstance(c.get('expectations'), list) or not c['expectations']:
        problems.append('%s sem expectations para o grader' % cid)
    checks = c.get('checks')
    if not isinstance(checks, list) or not checks:
        problems.append('%s sem checks' % cid)
        checks = []
    files = c.get('files', [])
    if not isinstance(files, list):
        problems.append('%s: "files" não é lista' % cid)
        files = []
    videos = [f for f in files if isinstance(f, str) and VIDEO.search(f)]
    if videos and not any(isinstance(x, dict) and x.get('type') == 'source_unchanged' for x in checks):
        problems.append('%s tem vídeo de entrada (%s) sem source_unchanged' % (cid, ', '.join(videos)))
if len(set(ids)) != len(ids):
    problems.append('ids de caso repetidos')
text = open(log_path, encoding='utf-8').read()
sections = re.split(r'(?m)^## Itera[cç][aã]o\s+', text)[1:]
if len(sections) < 2:
    problems.append('iteration-log.md com %d iteração(ões) (esperado 2 ou mais)' % len(sections))
for s in sections:
    name = s.split('\n', 1)[0].strip()
    if not re.search(r'(?mi)^\s*-\s*Taxa com o plugin:\s*\d+([.,]\d+)?\s*%', s):
        problems.append('iteração %s sem "Taxa com o plugin"' % name)
    if not re.search(r'(?mi)^\s*-\s*Taxa sem o plugin:\s*\d+([.,]\d+)?\s*%', s):
        problems.append('iteração %s sem "Taxa sem o plugin"' % name)
for p in problems:
    print('FALHA: %s: %s' % (skill, p))
if problems:
    sys.exit(1)
print('OK: %s com %d casos e %d iterações registradas' % (skill, len(cases), len(sections)))
PY
