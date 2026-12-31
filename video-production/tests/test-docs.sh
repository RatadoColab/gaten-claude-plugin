#!/usr/bin/env bash
# Checks the plugin documents (RF-31, CT-29): the dependency row of each skill in the README, the
# order of the installation steps, the version and tag link of the CHANGELOG, the sections and the
# feature matrix of CLAUDE.md, and that every plugin path named in the documents exists.
# Usage: bash video-production/tests/test-docs.sh [readme|order|changelog|claude|paths ...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

readme="$VP_DIR/README.md"
changelog="$VP_DIR/CHANGELOG.md"
claude_md="$VP_DIR/CLAUDE.md"
skills="video-base cutting transcription captions audio quality color effects motion-graphics export"
# Tag format chosen by the user (D-20, P-003): the one "claude plugin tag" creates
tag_link='[0.1.0]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/video-production--v0.1.0'

# Copies a file with one sed edit and fails when the edit changed nothing: edited <sed script> <file> <copy>
edited() {
  sed "$1" "$2" > "$3"
  ! cmp -s "$2" "$3"
}

# Succeeds when each skill has a row in "Dependências por skill" with an install command per system,
# and each optional Python package has its pip command
deps_ok() {
  python3 -I - "$1" $skills <<'PY'
import re, sys
text = open(sys.argv[1], encoding='utf-8').read()
problems = []
m = re.search(r'(?ms)^## Dependências por skill\n(.*?)(?=^## |\Z)', text)
if not m:
    sys.exit('sem a seção "Dependências por skill"')
section = m[1]
for s in sys.argv[2:]:
    rows = [l for l in section.splitlines() if l.startswith('| `%s` |' % s)]
    if len(rows) != 1:
        problems.append('%s: %d linhas (esperado 1)' % (s, len(rows)))
        continue
    cells = [c.strip() for c in rows[0].strip('|').split('|')]
    if len(cells) != 5:
        problems.append('%s: %d colunas (esperado 5)' % (s, len(cells)))
        continue
    for cell, want in zip(cells[2:], ('sudo apt install ', 'brew install ', 'winget install -e --id ')):
        if '`' + want not in cell:
            problems.append('%s: coluna sem `%s...`' % (s, want))
for p in ('faster-whisper', 'whisperx', 'auto-editor', 'scenedetect', 'Pillow'):
    if not re.search(r'-m pip install %s\b' % re.escape(p), section):
        problems.append('%s sem comando pip' % p)
# The plain Homebrew ffmpeg has no libass, libfreetype, libvidstab nor libzimg
if re.search(r'brew install [^`\n]*\bffmpeg(?!-full)\b', text):
    problems.append('brew install ffmpeg sem -full: falta a biblioteca de legenda, título e estabilização')
print('\n'.join(problems))
sys.exit(1 if problems else 0)
PY
}

# Succeeds when what a step of "Instalação" needs comes before the step that uses it
order_ok() {
  python3 -I - "$1" <<'PY'
import re, sys
text = open(sys.argv[1], encoding='utf-8').read()
m = re.search(r'(?ms)^## Instalação\n(.*?)(?=^## )', text)
if not m:
    sys.exit('sem a seção "Instalação"')
steps = [
    ('FFmpeg instalado', 'winget install -e --id Gyan.FFmpeg'),
    ('FFmpeg do Homebrew no PATH', 'brew --prefix ffmpeg-full'),
    ('Python instalado', 'winget install -e --id Python.Python.'),
    ('conferência', 'ffmpeg -hide_banner -version'),
    ('plugin instalado', '/plugin install video-production --marketplace RatadoColab/gaten-claude-plugin'),
    ('primeiro pedido', 'analise este vídeo'),
]
pos = [(name, m[1].find(cmd)) for name, cmd in steps]
problems = ['ausente: %s' % n for n, p in pos if p < 0]
problems += ['fora de ordem: "%s" vem antes de "%s"' % (b[0], a[0]) for a, b in zip(pos, pos[1:]) if 0 <= b[1] < a[1]]
nums = [int(n) for n in re.findall(r'(?m)^### (\d+)\.', m[1])]
if nums != list(range(1, len(nums) + 1)) or len(nums) < 4:
    problems.append('passos numerados: %s' % nums)
print('\n'.join(problems))
sys.exit(1 if problems else 0)
PY
}

# Succeeds when the changelog has the version of plugin.json and the link of its tag
changelog_ok() {
  grep -q '^## \[0\.1\.0\]' "$1" || { echo 'sem ## [0.1.0]'; return 1; }
  grep -qxF -- "$tag_link" "$1" || { echo "sem o link da tag: $tag_link"; return 1; }
}

# Succeeds when CLAUDE.md has the required sections and names every skill
claude_ok() {
  local s rc=0
  for s in "Estrutura" "Carregamento" "Matriz de recursos" "Como testar"; do
    grep -qx "## $s" "$1" || { echo "sem a seção $s"; rc=1; }
  done
  for s in $skills; do
    grep -q "^| \`$s\` |" "$1" || { echo "sem a baseline de $s"; rc=1; }
  done
  return $rc
}

# Prints the feature table (header row to the first line outside it) of a document
matrix_of() { awk '/^\| Recurso \| Depende de \|/ { on = 1 } on && !/^\|/ { exit } on' "$1"; }
same_matrix() {
  [ "$(matrix_of "$1" | wc -l | tr -d ' ')" -eq 10 ] || { echo "matriz sem as 8 linhas"; return 1; }
  equals "$(matrix_of "$1")" "$(matrix_of "$2")"
}

# Prints the plugin paths and commands a document names between backticks, in code blocks or in links
# that do not exist
missing_paths() {
  python3 -I - "$1" "$VP_DIR" <<'PY'
import os, re, sys
text, root = open(sys.argv[1], encoding='utf-8').read(), sys.argv[2]
found = set(re.findall(r'(?<![\w./~-])(?:video-production/|\./)?((?:skills|scripts|tests|hooks|commands|evals|\.claude-plugin)/[\w./*<>-]+)', text))
for p in sorted(found):
    p = p.rstrip('.')
    if '<' in p or '*' in p or p.startswith(('evals/fixtures', 'evals/workspaces', 'evals/results')):
        continue
    if not os.path.exists(os.path.join(root, p)):
        print(p)
for c in sorted(set(re.findall(r'/video-production:([\w-]+)', text))):
    if not os.path.isfile(os.path.join(root, 'commands', c + '.md')):
        print('comando /video-production:' + c)
PY
}
paths_ok() {
  local out
  out=$(missing_paths "$1") || return 1
  [ -z "$out" ] || { printf '%s\n' "$out"; return 1; }
}

case_readme() {
  local f="$T_TMP/readme.md"
  assert "README existe" test -s "$readme"
  assert "cada skill com comando por sistema, e cada pacote Python com pip" deps_ok "$readme"
  assert "aviso de licença do Remotion com órgão público" grep -q 'órgão público.*autorização por escrito do Remotion' "$readme"
  assert "controle: a cópia perdeu a linha da color" edited '/^| `color` |/d' "$readme" "$f"
  assert "skill sem linha reprova" must_fail deps_ok "$f"
  assert "controle: a cópia perdeu o winget do FFmpeg na linha da video-base" \
    edited '/^| `video-base` |/s/`winget install[^`]*`/ver o site/' "$readme" "$f"
  assert "linha sem winget reprova" must_fail deps_ok "$f"
  assert "controle: a cópia perdeu o pip do scenedetect" edited 's/-m pip install scenedetect/-m pip install outro/' "$readme" "$f"
  assert "pacote Python sem pip reprova" must_fail deps_ok "$f"
  assert "controle: a cópia voltou ao ffmpeg comum do Homebrew" edited 's/brew install ffmpeg-full/brew install ffmpeg/' "$readme" "$f"
  assert "ffmpeg comum do Homebrew reprova" must_fail deps_ok "$f"
}

case_order() {
  local f="$T_TMP/order.md"
  assert "passos da instalação em ordem" order_ok "$readme"
  # Moves the plugin step to the top of the section, before the FFmpeg one
  python3 -I - "$readme" > "$f" <<'PY'
import re, sys
t = open(sys.argv[1], encoding='utf-8').read()
step = re.search(r'(?ms)^### 4\..*?(?=^### 5\.)', t)[0]
print(t.replace(step, '').replace('### 1. ', step + '### 1. ', 1))
PY
  assert "controle: a cópia ainda tem o passo do plugin" grep -q '/plugin install video-production' "$f"
  assert "plugin antes do FFmpeg reprova" must_fail order_ok "$f"
  assert "controle: a cópia perdeu o PATH do Homebrew" edited '/brew --prefix ffmpeg-full/d' "$readme" "$f"
  assert "instalação sem o PATH do Homebrew reprova" must_fail order_ok "$f"
}

case_changelog() {
  local f="$T_TMP/changelog.md"
  assert "CHANGELOG com [0.1.0] e o link da tag" changelog_ok "$changelog"
  assert "a versão do CHANGELOG é a do plugin.json" grep -q '"version": "0.1.0"' "$VP_DIR/.claude-plugin/plugin.json"
  assert "controle: a cópia tem a tag com um hífen" edited 's/video-production--v0/video-production-v0/' "$changelog" "$f"
  assert "tag com um hífen reprova" must_fail changelog_ok "$f"
}

case_claude() {
  local f="$T_TMP/claude.md" src="$VP_DIR/skills/base/video-base/references/ffmpeg-capabilities.md"
  assert "CLAUDE.md com as seções e as 10 skills" claude_ok "$claude_md"
  assert "matriz de recursos igual à da video-base" same_matrix "$claude_md" "$src"
  assert "controle: a cópia perdeu a seção Carregamento" edited 's/^## Carregamento$/## Outra/' "$claude_md" "$f"
  assert "CLAUDE.md sem seção reprova" must_fail claude_ok "$f"
  assert "controle: a cópia mudou a matriz" edited 's/| `deshake`/| `outro`/' "$claude_md" "$f"
  assert "matriz diferente reprova" must_fail same_matrix "$f" "$src"
}

case_paths() {
  local d f="$T_TMP/paths.md"
  for d in "$readme" "$claude_md" "$changelog"; do
    assert "caminhos e comandos citados existem: ${d##*/}" paths_ok "$d"
  done
  printf 'rodar `scripts/nao-existe.sh`\n' > "$f"
  assert "script inexistente reprova" must_fail paths_ok "$f"
  printf 'usar `/video-production:nao-existe`\n' > "$f"
  assert "comando inexistente reprova" must_fail paths_ok "$f"
}

run_cases "readme order changelog claude paths" "$@"
