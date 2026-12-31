#!/usr/bin/env bash
# Checks the plugin documents (RF-31, CT-29): the dependency row of each skill in the README, the
# order of the installation steps, the version and tag link of the CHANGELOG, the sections and the
# feature matrix of CLAUDE.md, and that every plugin path named in the documents exists.
# Usage: bash video-production/tests/test-docs.sh [readme|order|changelog|claude|paths|installs ...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

readme="$VP_DIR/README.md"
changelog="$VP_DIR/CHANGELOG.md"
claude_md="$VP_DIR/CLAUDE.md"
skills="video-base cutting transcription captions audio quality color effects motion-graphics export"
version=$(jq -r .version "$VP_DIR/.claude-plugin/plugin.json")
# Tag format chosen by the user (D-20, P-003): the one "claude plugin tag" creates
tag_base='https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/video-production--v'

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
    if s != 'video-base' and 'Python 3' not in cells[1]:
        problems.append('%s: a coluna "Usa" não cita o Python 3' % s)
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
    ('Git Bash instalado', 'winget install -e --id Git.Git'),
    ('FFmpeg instalado', 'winget install -e --id Gyan.FFmpeg'),
    ('FFmpeg do Homebrew no PATH', 'brew --prefix ffmpeg-full'),
    ('Python instalado', 'winget install -e --id Python.Python.'),
    ('python3-venv instalado', 'python3-venv'),
    ('conferência', 'ffmpeg -hide_banner -version'),
    ('plugin instalado', '/plugin install video-production --marketplace RatadoColab/gaten-claude-plugin'),
    ('primeiro pedido', 'analise este vídeo'),
]
pos = [(name, m[1].find(cmd)) for name, cmd in steps]
problems = ['ausente: %s' % n for n, p in pos if p < 0]
# apt comes before winget in the Python table: both only have to come before the check
pos = [x for x in pos if x[0] != 'python3-venv instalado'] if 0 <= dict(pos)['python3-venv instalado'] < dict(pos)['conferência'] else pos
problems += ['fora de ordem: "%s" vem antes de "%s"' % (b[0], a[0]) for a, b in zip(pos, pos[1:]) if 0 <= b[1] < a[1]]
nums = [int(n) for n in re.findall(r'(?m)^### (\d+)\.', m[1])]
if nums != list(range(1, len(nums) + 1)) or len(nums) < 4:
    problems.append('passos numerados: %s' % nums)
print('\n'.join(problems))
sys.exit(1 if problems else 0)
PY
}

# Succeeds when the newest entry of the changelog has the given version and the link of its tag, and
# the changelog keeps the first release: changelog_ok <file> <version>
changelog_ok() {
  local first
  first=$(awk '/^## \[[0-9]/ { sub(/^## \[/, ""); sub(/\].*/, ""); print; exit }' "$1")
  equals "$first" "$2" || return 1
  grep -qxF -- "[$2]: $tag_base$2" "$1" || { echo "sem o link da tag: $tag_base$2"; return 1; }
  grep -q '^## \[0\.1\.0\]' "$1" || { echo 'sem ## [0.1.0]'; return 1; }
}

# Succeeds when the two README files show the given version: readme_versions <plugin readme> <root readme> <version>
readme_versions() {
  grep -qxF -- "> Versão $3" "$1" || { echo "README do plugin sem a versão $3"; return 1; }
  grep -qF -- "| [\`video-production\`](./video-production/) | $3 |" "$2" || { echo "README da raiz sem a versão $3"; return 1; }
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
  assert "controle: a cópia perdeu o Python 3 da effects" edited '/^| `effects` |/s/FFmpeg e Python 3 |/FFmpeg |/' "$readme" "$f"
  assert "skill sem o Python 3 na coluna Usa reprova" must_fail deps_ok "$f"
  assert "controle: a cópia perdeu o pip do scenedetect" edited 's/-m pip install scenedetect/-m pip install outro/' "$readme" "$f"
  assert "pacote Python sem pip reprova" must_fail deps_ok "$f"
  assert "controle: a cópia voltou ao ffmpeg comum do Homebrew" edited 's/brew install ffmpeg-full/brew install ffmpeg/' "$readme" "$f"
  assert "ffmpeg comum do Homebrew reprova" must_fail deps_ok "$f"
}

# Moves step 4 (the plugin) before step 1 and numbers the steps again, so only the order is wrong
plugin_first() {
  python3 -I - "$1" <<'PY'
import re, sys
t = open(sys.argv[1], encoding='utf-8').read()
step = re.search(r'(?ms)^### 4\..*?(?=^### 5\.)', t)[0]
t = t.replace(step, '').replace('### 1. ', step + '### 1. ', 1)
n = iter(range(1, 100))
print(re.sub(r'(?m)^### \d+\.', lambda m: '### %d.' % next(n), t))
PY
}

case_order() {
  local f="$T_TMP/order.md"
  assert "passos da instalação em ordem" order_ok "$readme"
  plugin_first "$readme" > "$f"
  assert "plugin antes do FFmpeg reprova" must_fail order_ok "$f"
  assert "e reprova pela ordem, não pela numeração" contains "$(order_ok "$f")" 'fora de ordem'
  assert "controle: a numeração da cópia está certa" must_fail contains "$(order_ok "$f")" 'passos numerados'
  assert "controle: a cópia perdeu o PATH do Homebrew" edited '/brew --prefix ffmpeg-full/d' "$readme" "$f"
  assert "instalação sem o PATH do Homebrew reprova" must_fail order_ok "$f"
  assert "controle: a cópia perdeu o python3-venv" edited 's/ python3-venv//' "$readme" "$f"
  assert "instalação sem o python3-venv reprova" must_fail order_ok "$f"
}

case_changelog() {
  local f="$T_TMP/changelog.md"
  assert "versão lida do plugin.json" test -n "$version"
  assert "CHANGELOG com a versão do plugin.json e o link da tag" changelog_ok "$changelog" "$version"
  assert "versão que não é a primeira entrada reprova" must_fail changelog_ok "$changelog" 9.9.9
  assert "controle: a cópia tem a tag com um hífen" edited 's/video-production--v0/video-production-v0/' "$changelog" "$f"
  assert "tag com um hífen reprova" must_fail changelog_ok "$f" "$version"
  assert "os dois READMEs mostram a versão do plugin.json" readme_versions "$readme" "$REPO_ROOT/README.md" "$version"
  assert "README com outra versão reprova" must_fail readme_versions "$readme" "$REPO_ROOT/README.md" 9.9.9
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

# Succeeds when the install commands shown by the skills in folder $1 are the ones of the README (P-008)
skill_installs_ok() {
  python3 -I - "$1" "$readme" <<'PY'
import glob, re, sys
root, readme = sys.argv[1], open(sys.argv[2], encoding='utf-8').read()
files = glob.glob(root + '/**/*.md', recursive=True)
text = {f: open(f, encoding='utf-8').read() for f in files}
everything = '\n'.join(text.values())
problems = []
for f, t in text.items():
    if re.search(r'brew install [^`\n]*\bffmpeg(?!-full)\b', t):
        problems.append('%s: brew install ffmpeg sem -full' % f)
    if re.search(r'python3 -m pip install Pillow', t):
        problems.append('%s: pip do sistema para o Pillow (recusado no Ubuntu, no Debian e no Homebrew)' % f)
pillow = re.search(r'[^`|]*pip install Pillow', re.search(r'(?m)^\| `motion-graphics` \|.*$', readme).group(0)).group(0)
path = re.search(r'(?m)^echo "export PATH=.*ffmpeg-full.*$', readme).group(0)
for want in ('brew install ffmpeg-full', path, 'sudo apt install ffmpeg', 'winget install -e --id Gyan.FFmpeg', 'python3-pil', 'brew install pillow', pillow):
    if want not in everything:
        problems.append('nenhuma skill mostra: %s' % want)
print('\n'.join(problems))
sys.exit(bool(problems))
PY
}

case_installs() {
  local d="$T_TMP/skills"
  assert "comandos de instalação das skills iguais aos do README" skill_installs_ok "$VP_DIR/skills"
  assert "a video-base diz o que fazer sem python3 no Windows" grep -q 'usar `python` no lugar de `python3`' "$VP_DIR/skills/base/video-base/SKILL.md"
  cp -R "$VP_DIR/skills" "$d"
  assert "controle: a cópia voltou ao ffmpeg comum do Homebrew" edited 's/brew install ffmpeg-full/brew install ffmpeg/' \
    "$VP_DIR/skills/base/video-base/SKILL.md" "$d/base/video-base/SKILL.md"
  assert "skill com o ffmpeg comum do Homebrew reprova" must_fail skill_installs_ok "$d"
}

run_cases "readme order changelog claude paths installs" "$@"
