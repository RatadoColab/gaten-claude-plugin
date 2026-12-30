#!/usr/bin/env bash
# Smoke test with the plugin loaded: in a temporary folder with a 2 s video, a natural language
# request must invoke the router and read the given skill by path.
# Usage: bash .pipelines/video-production/tools/smoke-router.sh [skill]   (default: video-base)
# Exit: 0 router invoked and skill read, 1 not, 2 the run could not be made

set -u

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
skill="${1:-video-base}"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/vp-smoke.XXXXXX") || exit 2
trap 'rm -rf -- "${tmp:?}"' EXIT
mkdir "$tmp/project"
cd "$tmp/project" || exit 2
ffmpeg -v error -f lavfi -i testsrc2=s=320x240:d=2 -pix_fmt yuv420p video.mp4 || exit 2

# A turn limit reached is not a failure: the stream is what gets checked
timeout 240 claude -p "Quero cortar o primeiro segundo do video.mp4." \
  --plugin-dir "$repo/video-production" --output-format stream-json --verbose --max-turns 6 \
  --permission-mode default --allowedTools Read Glob Grep Skill \
  --disallowedTools Bash Write Edit > "$tmp/stream.jsonl" 2> "$tmp/err.log"

python3 -I - "$tmp/stream.jsonl" "$skill" <<'PY'
import json, re, sys

stream, skill = sys.argv[1:]
router = read = seen = False
for line in open(stream, encoding='utf-8'):
    try:
        event = json.loads(line)
    except ValueError:
        continue
    seen = seen or event.get('type') == 'assistant'
    content = (event.get('message') or {}).get('content')
    for item in content if isinstance(content, list) else []:
        if not isinstance(item, dict) or item.get('type') != 'tool_use':
            continue
        args = item.get('input', {})
        if item['name'] == 'Skill' and re.fullmatch(r'(?:[\w-]+:)?video-production-router', args.get('skill', '')):
            router = True
        if item['name'] == 'Read' and args.get('file_path', '').endswith('/%s/SKILL.md' % skill):
            read = True
if not seen:
    print('ERRO: o claude não respondeu')
    sys.exit(2)
print('router invocado: %s; %s lida: %s' % ('sim' if router else 'não', skill, 'sim' if read else 'não'))
sys.exit(0 if router and read else 1)
PY
