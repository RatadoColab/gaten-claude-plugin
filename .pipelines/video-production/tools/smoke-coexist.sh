#!/usr/bin/env bash
# Coexistence with fullstack-development (CT-35, CA-14): with both plugins loaded in a Go folder
# without videos, a code request gets no video-production hook line and never reaches its router.
# A control run in a folder with a video proves that the hook line would be seen if printed.
# Usage: bash .pipelines/video-production/tools/smoke-coexist.sh
# Exit: 0 coexistence holds, 1 it does not, 2 the runs could not be made

set -u

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/vp-coexist.XXXXXX") || exit 2
trap 'rm -rf -- "${tmp:?}"' EXIT
mkdir "$tmp/go" "$tmp/control"
printf 'module example.com/api\n\ngo 1.22\n' > "$tmp/go/go.mod"
printf 'package main\n\nimport "net/http"\n\nfunc main() {\n\thttp.ListenAndServe(":8080", nil)\n}\n' > "$tmp/go/main.go"
ffmpeg -v error -f lavfi -i testsrc2=s=320x240:d=2 -pix_fmt yuv420p "$tmp/control/video.mp4" || exit 2

# Runs one request in a folder with both plugins: run <folder> <turns> <log> <prompt>
run() {
  (cd "$1" && timeout 270 claude -p "$4" \
    --plugin-dir "$repo/fullstack-development" --plugin-dir "$repo/video-production" \
    --output-format stream-json --verbose --include-hook-events --max-turns "$2" \
    --permission-mode default --allowedTools Read Glob Grep Skill \
    --disallowedTools Bash Write Edit > "$3" 2> "$3.err")
}

run "$tmp/go" 6 "$tmp/go.jsonl" "crie o endpoint de listagem"
run "$tmp/control" 1 "$tmp/control.jsonl" "responda apenas: ok"

python3 -I - "$tmp/go.jsonl" "$tmp/control.jsonl" <<'PY'
import json, re, sys

# Returns the loaded plugins, whether the hook line appears and the tool calls of a stream
def scan(path):
    plugins, line_seen, calls, answered = set(), False, [], False
    for raw in open(path, encoding='utf-8'):
        try:
            event = json.loads(raw)
        except ValueError:
            continue
        if event.get('type') == 'system' and event.get('subtype') == 'init':
            plugins |= {p.get('name') for p in event.get('plugins', [])}
        if event.get('type') == 'system' and str(event.get('subtype', '')).startswith('hook'):
            if re.search(r'video-production: \d+ v', json.dumps(event, ensure_ascii=False)):
                line_seen = True
        answered = answered or event.get('type') == 'assistant'
        content = (event.get('message') or {}).get('content')
        for item in content if isinstance(content, list) else []:
            if isinstance(item, dict) and item.get('type') == 'tool_use':
                calls.append((item['name'], item.get('input', {})))
    return plugins, line_seen, calls, answered

plugins, line_seen, calls, answered = scan(sys.argv[1])
control_line = scan(sys.argv[2])[1]
missing = {'video-production', 'fullstack-development'} - plugins
if missing or not control_line:
    print('ERRO: plugins não carregados: %s; linha no controle com vídeo: %s' % (sorted(missing), control_line))
    sys.exit(2)
if not answered:
    print('ERRO: o claude não respondeu ao pedido na pasta Go')
    sys.exit(2)
reached = [n for n, a in calls
           if 'video-production-router' in a.get('skill', '')
           or '/video-production/skills/' in a.get('file_path', '')]
print('plugins carregados: os dois; linha do hook na pasta Go: %s; router ou skills do video-production lidos: %s'
      % ('sim' if line_seen else 'não', 'sim' if reached else 'não'))
print('chamadas na pasta Go: %s' % (', '.join(n for n, _ in calls) or 'nenhuma'))
sys.exit(1 if line_seen or reached else 0)
PY
