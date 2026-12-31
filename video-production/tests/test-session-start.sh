#!/usr/bin/env bash
# Tests hooks/session-start.sh with controlled PATHs (fake FFmpeg, fake python3, tool stubs) and,
# in the timing case, the real FFmpeg and python3 (CT-17, CT-19, D-16, RF-16).
# Usage: bash tests/test-session-start.sh [no-ffmpeg|timing|silent|detection|remotion|depth|uppercase|slow-python|adversarial-names|hooks-json ...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

hook="$VP_DIR/hooks/session-start.sh"
make_fake="$VP_DIR/tests/fakes/make-fake-ffmpeg.sh"

# Base PATH without FFmpeg, python and the optional tools; each case adds what it needs in front
base=$(path_without ffmpeg ffprobe python3 python auto-editor scenedetect espeak-ng)

# Literal line of the phase 03 spec ("Linha injetada"), built from the parts that change per case
line() {
  # $1 videos, $2 "ffmpeg X" part, $3 filters, $4 encoders, $5 tools, $6 python, $7 remotion
  printf 'video-production: %s vídeo(s); %s; filtros: %s; encoders: %s; ferramentas: %s; python: %s; remotion=%s' "$@"
}
F_ALL_61='whisper=não subtitles=sim drawtext=sim vidstabdetect=sim zscale=sim'
E_ALL='libx265=sim libsvtav1=sim'
T_NONE='auto-editor=não scenedetect=não espeak-ng=não'
P_NONE='faster_whisper=não whisperx=não'

# Fake python3 that prints the find_spec answer given as $2 ("1 0"), in the folder $1
fake_python() {
  mkdir -p "$1"
  printf '#!/usr/bin/env bash\necho "%s"\n' "$2" > "$1/python3"
  chmod +x "$1/python3"
}

# python3 that runs the real one without site packages (-S), so a machine with faster-whisper or
# WhisperX installed still gives the expected answers; PYTHONPATH is still honoured
bare_python() {
  mkdir -p "$1"
  printf '#!/usr/bin/env bash\nexec "%s" -S "$@"\n' "$(command -v python3)" > "$1/python3"
  chmod +x "$1/python3"
  printf '%s\n' "$1"
}

# Prints the additionalContext of the hook run in project $1 with PATH $2 (empty when silent)
context() {
  local out
  out=$(env PATH="$2" CLAUDE_PROJECT_DIR="$1" HOME="${HOOK_HOME:-$T_TMP/home}" bash "$hook")
  [ -n "$out" ] || return 0
  printf '%s' "$out" | jq -r '.hookSpecificOutput.additionalContext'
}

# Succeeds when the hook output is valid JSON with SessionStart as event name, or empty
valid_or_empty() {
  local out
  out=$(env PATH="$2" CLAUDE_PROJECT_DIR="$1" HOME="$T_TMP/home" bash "$hook")
  [ -z "$out" ] || printf '%s' "$out" | jq -e '.hookSpecificOutput.hookEventName=="SessionStart"' >/dev/null
}

# Project folder with N empty video files at the top level
project() {
  local d="$T_TMP/proj-$1" k
  rm -rf -- "${d:?}"
  mkdir -p "$d"
  k=1
  while [ "$k" -le "$2" ]; do : > "$d/v$k.mp4"; k=$((k + 1)); done
  printf '%s\n' "$d"
}

fake_ffmpeg() {
  local d="$T_TMP/ff-$1"
  [ -x "$d/ffmpeg" ] || bash "$make_fake" "$d" "$2" "$3" "$4" >/dev/null
  printf '%s\n' "$d"
}

mkdir -p "$T_TMP/home"

case_no-ffmpeg() {
  local p
  p=$(project noff 2)
  assert "sem ffmpeg no PATH (controle)" fails_with 1 env PATH="$base" bash -c 'command -v ffmpeg'
  assert "sem ffmpeg: ffmpeg não encontrado e filtros ?" equals "$(context "$p" "$base")" \
    "$(line 2 'ffmpeg não encontrado' 'whisper=? subtitles=? drawtext=? vidstabdetect=? zscale=?' 'libx265=? libsvtav1=?' "$T_NONE" "$P_NONE" não)"
  assert "sem ffmpeg: saída é JSON válido" valid_or_empty "$p" "$base"
}

case_timing() {
  local p="$T_TMP/big"
  rm -rf -- "${p:?}"
  python3 - "$p" <<'PY'
import os, sys
root = sys.argv[1]
for i in range(5000):
    d = os.path.join(root, 'd%02d' % (i % 50), 's%d' % (i % 7))
    os.makedirs(d, exist_ok=True)
    open(os.path.join(d, 'f%d.txt' % i), 'w').close()
for name in ('a.mp4', 'd01/b.mov', 'd02/s1/c.mkv'):
    open(os.path.join(root, name), 'w').close()
PY
  assert "pasta de teste tem 5.000 arquivos e 3 vídeos" equals "$(find "$p" -type f | wc -l | tr -d ' ')" 5003
  assert "com FFmpeg e python3 reais termina em até 5 s com a linha" python3 - "$hook" "$p" "$T_TMP/home" <<'PY'
import json, os, subprocess, sys, time
hook, proj, home = sys.argv[1:4]
env = dict(os.environ, CLAUDE_PROJECT_DIR=proj, HOME=home)
t = time.time()
out = subprocess.run(['bash', hook], env=env, stdout=subprocess.PIPE, timeout=30).stdout.decode()
dt = time.time() - t
ctx = json.loads(out)['hookSpecificOutput']['additionalContext']
print('%.2f s: %s' % (dt, ctx))
import shutil
real = shutil.which('ffmpeg') and shutil.which('python3')
sys.exit(0 if real and dt <= 5 and ctx.startswith('video-production: 3 vídeo(s); ffmpeg ') and 'não encontrado' not in ctx
         and 'não respondeu' not in ctx else 1)
PY
}

case_silent() {
  local p
  p=$(project empty 0)
  : > "$p/README.md"
  assert "pasta sem vídeo: silêncio" equals "$(context "$p" "$base")" ""
  assert "raiz /: silêncio" equals "$(context / "$base")" ""
  mkdir -p "$T_TMP/home2"
  : > "$T_TMP/home2/v.mp4"
  assert "\$HOME com vídeo: silêncio" equals "$(HOOK_HOME="$T_TMP/home2" context "$T_TMP/home2" "$base")" ""
  assert "\$HOME com barra final: silêncio" equals "$(HOOK_HOME="$T_TMP/home2/" context "$T_TMP/home2" "$base")" ""
  p="$T_TMP/goproj"
  mkdir -p "$p/internal/api"
  printf 'module exemplo\n\ngo 1.27\n' > "$p/go.mod"
  printf 'package main\n' > "$p/main.go"
  printf 'package api\n' > "$p/internal/api/list.go"
  assert "projeto Go sem vídeos: silêncio" equals "$(context "$p" "$base")" ""
  mkdir -p "$T_TMP/real-home"
  ln -s "$T_TMP/real-home" "$T_TMP/home-link"
  : > "$T_TMP/real-home/v.mp4"
  assert "\$HOME por link simbólico e projeto pelo caminho real: silêncio" equals "$(HOOK_HOME="$T_TMP/home-link" context "$T_TMP/real-home" "$base")" ""
  local b
  for b in build edit node_modules; do
    mkdir -p "$T_TMP/named/$b"
    : > "$T_TMP/named/$b/clip.mp4"
    assert "projeto cuja própria pasta se chama $b é examinado" contains "$(context "$T_TMP/named/$b" "$base")" "1 vídeo(s)"
  done
  # A one-letter folder is an ordinary project on Linux and macOS, and a drive root only on Git Bash
  local letter="" l
  for l in q w x y z; do [ -e "/$l" ] || { letter=$l; break; }; done
  if [ -n "$letter" ] && mkdir "/$letter" 2>/dev/null; then
    : > "/$letter/clip.mp4"
    assert "pasta de uma letra (/$letter) no Linux é examinada" contains "$(context "/$letter" "$base")" "1 vídeo(s)"
    mkdir -p "$T_TMP/uname-mingw"
    printf '#!/usr/bin/env bash\necho MINGW64_NT-10.0-19045\n' > "$T_TMP/uname-mingw/uname"
    chmod +x "$T_TMP/uname-mingw/uname"
    assert "raiz de unidade do Git Bash (/$letter com uname MINGW64): silêncio" equals "$(context "/$letter" "$T_TMP/uname-mingw:$base")" ""
    rm -rf -- "/${letter:?}"
  else
    printf '# pulado: sem permissão para criar uma pasta de uma letra em /\n'
  fi
  assert "pasta inexistente: silêncio" equals "$(context "$T_TMP/nao-existe" "$base")" ""
  assert "CLAUDE_PROJECT_DIR vazio usa o PWD" equals "$(cd "$p" && env PATH="$base" CLAUDE_PROJECT_DIR= HOME="$T_TMP/home" bash "$hook")" ""
  p=$(project pwd 1)
  assert "CLAUDE_PROJECT_DIR vazio com vídeo no PWD gera a linha" contains "$(cd "$p" && env PATH="$base" CLAUDE_PROJECT_DIR= HOME="$T_TMP/home" bash "$hook")" "1 vídeo(s)"
}

case_detection() {
  local p d f e t py
  p=$(project det 1)
  # whisper is hidden in the fakes: a real FFmpeg 8 or newer may have it (D77)
  d=$(fake_ffmpeg base 6.1.1 whisper -)
  assert "FFmpeg 6.1.1 com tudo presente (menos whisper)" equals "$(context "$p" "$d:$base")" \
    "$(line 1 'ffmpeg 6.1.1' "$F_ALL_61" "$E_ALL" "$T_NONE" "$P_NONE" não)"
  for f in subtitles drawtext vidstabdetect zscale; do
    d=$(fake_ffmpeg "f-$f" 6.1.1 "$f,whisper" -)
    assert "filtro $f ausente aparece como não" equals "$(context "$p" "$d:$base")" \
      "$(line 1 'ffmpeg 6.1.1' "$(printf '%s' "$F_ALL_61" | sed "s/$f=sim/$f=não/")" "$E_ALL" "$T_NONE" "$P_NONE" não)"
  done
  for e in libx265 libsvtav1; do
    d=$(fake_ffmpeg "e-$e" 6.1.1 whisper "$e")
    assert "encoder $e ausente aparece como não" equals "$(context "$p" "$d:$base")" \
      "$(line 1 'ffmpeg 6.1.1' "$F_ALL_61" "$(printf '%s' "$E_ALL" | sed "s/$e=sim/$e=não/")" "$T_NONE" "$P_NONE" não)"
  done
  # A build with the whisper filter (FFmpeg 9.0), simulated by a stub that only lists
  d="$T_TMP/ff-whisper"
  mkdir -p "$d"
  printf '#!/usr/bin/env bash\ncase "$*" in\n *-version*) echo "ffmpeg version 9.0.2 Copyright";;\n *-filters*) printf " T.. whisper A->A x\\n ... subtitles V->V x\\n ... drawtext V->V x\\n ... vidstabdetect V->V x\\n ... zscale V->V x\\n";;\n *-encoders*) printf " V..... libx265 x\\n V..... libsvtav1 x\\n";;\nesac\n' > "$d/ffmpeg"
  chmod +x "$d/ffmpeg"
  assert "FFmpeg 9.0.2 com whisper aparece como sim" equals "$(context "$p" "$d:$base")" \
    "$(line 1 'ffmpeg 9.0.2' 'whisper=sim subtitles=sim drawtext=sim vidstabdetect=sim zscale=sim' "$E_ALL" "$T_NONE" "$P_NONE" não)"
  d=$(fake_ffmpeg v60 6.0 - -)
  assert "versão do FFmpeg falso 6.0" contains "$(context "$p" "$d:$base")" "; ffmpeg 6.0; "
  d=$(fake_ffmpeg vn n7.1.2-12-gabc - -)
  assert "versão com prefixo n e sufixo de build vira 7.1.2" contains "$(context "$p" "$d:$base")" "; ffmpeg 7.1.2; "
  # Optional tools, one at a time
  for t in auto-editor scenedetect espeak-ng; do
    mkdir -p "$T_TMP/tool-$t"
    printf '#!/usr/bin/env bash\nexit 0\n' > "$T_TMP/tool-$t/$t"
    chmod +x "$T_TMP/tool-$t/$t"
    assert "ferramenta $t no PATH aparece como sim" equals "$(context "$p" "$T_TMP/tool-$t:$base")" \
      "$(line 1 'ffmpeg não encontrado' 'whisper=? subtitles=? drawtext=? vidstabdetect=? zscale=?' 'libx265=? libsvtav1=?' "$(printf '%s' "$T_NONE" | sed "s/$t=não/$t=sim/")" "$P_NONE" não)"
  done
  # Python packages (fake python3 answering find_spec)
  for py in "1 0:faster_whisper=sim whisperx=não" "0 1:faster_whisper=não whisperx=sim" "1 1:faster_whisper=sim whisperx=sim" "0 0:faster_whisper=não whisperx=não"; do
    fake_python "$T_TMP/py-${py%%:*}" "${py%%:*}"
    assert "python3 responde ${py%%:*}: ${py#*:}" contains "$(context "$p" "$T_TMP/py-${py%%:*}:$base")" "; python: ${py#*:}; "
  done
  # The real python3 runs the hook's snippet: a package on PYTHONPATH is found (not imported)
  mkdir -p "$T_TMP/pkgs/faster_whisper"
  printf 'raise SystemExit("importado")\n' > "$T_TMP/pkgs/faster_whisper/__init__.py"
  local bare
  bare=$(bare_python "$T_TMP/py-bare")
  assert "python3 real acha faster_whisper sem importá-lo" contains \
    "$(env PATH="$bare:$base" PYTHONPATH="$T_TMP/pkgs" CLAUDE_PROJECT_DIR="$p" HOME="$T_TMP/home" bash "$hook" | jq -r .hookSpecificOutput.additionalContext)" \
    "; python: faster_whisper=sim whisperx=não; "
  # A project types.py or faster_whisper/ folder is neither run nor taken for an installed package
  local evil="$T_TMP/evil"
  mkdir -p "$evil/faster_whisper"
  : > "$evil/v.mp4"
  printf 'open("PWNED", "w").close()\n' > "$evil/types.py"
  : > "$evil/faster_whisper/__init__.py"
  assert "pasta do projeto não entra no sys.path do python3" contains \
    "$(cd "$evil" && env PATH="$bare:$base" CLAUDE_PROJECT_DIR="$evil" HOME="$T_TMP/home" bash "$hook" | jq -r .hookSpecificOutput.additionalContext)" \
    "; python: faster_whisper=não whisperx=não; "
  assert "types.py do projeto não foi executado nem compilado" bash -c "test ! -e '$evil/PWNED' && test ! -e /PWNED && test ! -d '$evil/__pycache__'"
  # With an empty item in PYTHONPATH, a sitecustomize.py of the project would run when python starts
  printf 'open("PWNED", "w").close()\n' > "$evil/sitecustomize.py"
  assert "controle: PYTHONPATH com item vazio executa o sitecustomize.py da pasta" bash -c "cd '$evil' && PYTHONPATH=':/x' '$(command -v python3)' -c '' && test -e PWNED && rm -f PWNED"
  (cd "$evil" && env PYTHONPATH=":/x" CLAUDE_PROJECT_DIR="$evil" HOME="$T_TMP/home" bash "$hook" >/dev/null)
  assert "sitecustomize.py do projeto não roda no hook" test ! -e "$evil/PWNED"
  # Like a pyenv shim: the project's own interpreter is picked only when python runs in the project
  mkdir -p "$T_TMP/py-shim"
  printf '#!/usr/bin/env bash\nif [ "$(pwd -P)" = "%s" ]; then echo "1 0"; else echo "0 0"; fi\n' "$(cd "$p" && pwd -P)" > "$T_TMP/py-shim/python3"
  chmod +x "$T_TMP/py-shim/python3"
  assert "python roda na pasta do projeto (versão do pyenv ou asdf do projeto)" contains "$(context "$p" "$T_TMP/py-shim:$base")" "; python: faster_whisper=sim whisperx=não; "
  # FFmpeg whose filter list stops in the middle: the list says nothing, so every filter is ?
  mkdir -p "$T_TMP/ff-half"
  printf '#!/usr/bin/env bash\ncase "$*" in\n *-version*) echo "ffmpeg version 6.1.1 Copyright";;\n *-filters*) printf " ... subtitles V->V x\\n"; sleep 10;;\n *-encoders*) printf " V..... libx265 x\\n V..... libsvtav1 x\\n";;\nesac\n' > "$T_TMP/ff-half/ffmpeg"
  chmod +x "$T_TMP/ff-half/ffmpeg"
  assert "lista de filtros cortada no meio: filtros ? e o resto lido" equals "$(context "$p" "$T_TMP/ff-half:$base")" \
    "$(line 1 'ffmpeg 6.1.1' 'whisper=? subtitles=? drawtext=? vidstabdetect=? zscale=?' "$E_ALL" "$T_NONE" "$P_NONE" não)"
  # A filter list that does not end even when stopped uses up the read time: the encoders, answered
  # at once, are still read (this was the cause of the P-004 failures)
  mkdir -p "$T_TMP/ff-stuck"
  printf '#!/usr/bin/env bash\ncase "$*" in\n *-version*) echo "ffmpeg version 6.1.1 Copyright";;\n *-filters*) trap "" TERM; for i in 1 2 3 4 5 6; do sleep 1; done;;\n *-encoders*) printf " V..... libx265 x\\n V..... libsvtav1 x\\n";;\nesac\n' > "$T_TMP/ff-stuck/ffmpeg"
  chmod +x "$T_TMP/ff-stuck/ffmpeg"
  assert "lista de filtros que esgota o prazo: os encoders já respondidos são lidos" contains "$(context "$p" "$T_TMP/ff-stuck:$base")" "encoders: $E_ALL"
  # FFmpeg that ignores the stop signal in the three calls: the line still comes before the 5 s timeout
  mkdir -p "$T_TMP/ff-deaf"
  printf '#!/usr/bin/env bash\ntrap "" TERM; for i in 1 2 3 4 5 6; do sleep 1; done\n' > "$T_TMP/ff-deaf/ffmpeg"
  chmod +x "$T_TMP/ff-deaf/ffmpeg"
  local t0=$SECONDS deaf
  deaf=$(context "$p" "$T_TMP/ff-deaf:$base")
  assert "FFmpeg que ignora o sinal: a linha sai antes do limite de 5 s do hook" test "$((SECONDS - t0))" -le 5
  assert "FFmpeg que ignora o sinal: a linha diz que ele não respondeu" contains "$deaf" "ffmpeg não respondeu"
  # Windows python prints CRLF
  fake_python "$T_TMP/py-crlf" "$(printf '1 0\r')"
  assert "resposta do python com CRLF é lida" contains "$(context "$p" "$T_TMP/py-crlf:$base")" "; python: faster_whisper=sim whisperx=não; "
  # python3 is the Store shortcut, python is the real one
  mkdir -p "$T_TMP/py-store"
  printf '#!/usr/bin/env bash\nexit 9009\n' > "$T_TMP/py-store/python3"
  printf '#!/usr/bin/env bash\necho "0 1"\n' > "$T_TMP/py-store/python"
  chmod +x "$T_TMP/py-store/python3" "$T_TMP/py-store/python"
  assert "python3 do Store falha e o python responde" contains "$(context "$p" "$T_TMP/py-store:$base")" "; python: faster_whisper=não whisperx=sim; "
  # FFmpeg in PATH that does not answer
  mkdir -p "$T_TMP/ff-broken"
  printf '#!/usr/bin/env bash\nexit 1\n' > "$T_TMP/ff-broken/ffmpeg"
  chmod +x "$T_TMP/ff-broken/ffmpeg"
  assert "FFmpeg que não responde: não respondeu e filtros ?" equals "$(context "$p" "$T_TMP/ff-broken:$base")" \
    "$(line 1 'ffmpeg não respondeu' 'whisper=? subtitles=? drawtext=? vidstabdetect=? zscale=?' 'libx265=? libsvtav1=?' "$T_NONE" "$P_NONE" não)"
  # The real python3 is asked without importing: the hook passes -c with importlib.util.find_spec
  assert "o hook usa importlib.util.find_spec, sem import dos pacotes" bash -c "grep -q 'importlib.util' '$hook' && ! grep -qE '^[^#]*import (faster_whisper|whisperx)' '$hook'"
}

case_remotion() {
  local p="$T_TMP/remotion"
  mkdir -p "$p/src"
  printf '{\n  "name": "abertura",\n  "dependencies": {\n    "react": "19.0.0",\n    "remotion": "4.0.300"\n  }\n}\n' > "$p/package.json"
  assert "Remotion sem vídeos: linha com 0 vídeo(s) e remotion=sim" equals "$(context "$p" "$base")" \
    "$(line 0 'ffmpeg não encontrado' 'whisper=? subtitles=? drawtext=? vidstabdetect=? zscale=?' 'libx265=? libsvtav1=?' "$T_NONE" "$P_NONE" sim)"
  printf '{"devDependencies": {"@remotion/cli": "4.0.300"}}\n' > "$p/package.json"
  assert "pacote @remotion/ conta como Remotion" contains "$(context "$p" "$base")" "remotion=sim"
  printf '{"name": "sem-remotion", "description": "falamos de remotion aqui"}\n' > "$p/package.json"
  assert "a palavra remotion fora de dependência não conta" equals "$(context "$p" "$base")" ""
  rm -f -- "$p/package.json"
  mkdir -p "$p/sub"
  printf '{"dependencies": {"remotion": "4.0.300"}}\n' > "$p/sub/package.json"
  assert "package.json fora da raiz do projeto não conta" equals "$(context "$p" "$base")" ""
}

case_depth() {
  local p="$T_TMP/depth" dir
  rm -rf -- "${p:?}"
  mkdir -p "$p/a/b/c" "$p/edit" "$p/x/edit"
  : > "$p/a/b/nivel3.mp4"
  : > "$p/a/b/c/nivel4.mp4"
  : > "$p/edit/saida.mp4"
  : > "$p/x/edit/saida.mp4"
  for dir in node_modules .git vendor dist build; do
    mkdir -p "$p/$dir"
    : > "$p/$dir/ignorado.mp4"
  done
  assert "vídeo no nível 3 conta; nível 4, edit/ e pastas ignoradas não" contains "$(context "$p" "$base")" "video-production: 1 vídeo(s);"
  rm -f -- "$p/a/b/nivel3.mp4"
  assert "só vídeos no nível 4 e em pastas ignoradas: silêncio" equals "$(context "$p" "$base")" ""
  ln -s "$T_TMP/fora.mp4" "$p/link-video.mp4"
  : > "$T_TMP/fora.mp4"
  assert "vídeo que é link simbólico conta" contains "$(context "$p" "$base")" "video-production: 1 vídeo(s);"
  rm -f -- "$p/link-video.mp4"
  mkdir -p "$p/link-alvo" "$p/pasta.mp4"
  ln -s "$p/link-alvo" "$p/pasta-link"
  : > "$p/link-alvo/real.mp4"
  assert "link para pasta não conta o vídeo duas vezes e pasta.mp4 não é vídeo" contains "$(context "$p" "$base")" "video-production: 1 vídeo(s);"
  ln -s "$T_TMP/sumiu.mp4" "$p/antigo.mp4"
  ln -s "$p/link-alvo" "$p/pasta-link.mov"
  assert "link quebrado e link para pasta com nome de vídeo não contam" contains "$(context "$p" "$base")" "video-production: 1 vídeo(s);"
  dd if=/dev/zero of="$T_TMP/cartao.MTS" bs=1024 count=300 2>/dev/null
  printf 'export default {}\n' > "$T_TMP/pequeno.mts"
  ln -s "$T_TMP/cartao.MTS" "$p/clip.MTS"
  ln -s "$T_TMP/pequeno.mts" "$p/config.mts"
  assert ".MTS de câmera por link conta (tamanho do destino); .mts pequeno por link não" contains "$(context "$p" "$base")" "video-production: 2 vídeo(s);"
}

case_uppercase() {
  local p="$T_TMP/upper"
  rm -rf -- "${p:?}"
  mkdir -p "$p"
  : > "$p/IMG_0001.MOV"
  : > "$p/clip.Mp4"
  : > "$p/tela.WEBM"
  dd if=/dev/zero of="$p/x.MTS" bs=1024 count=300 2>/dev/null
  : > "$p/nota.txt"
  printf 'export default {}\n' > "$p/vite.config.mts"
  : > "$p/._clip.mp4"
  assert ".MOV, .Mp4, .WEBM e .MTS de câmera contam; .mts de TypeScript e ._ do macOS não" contains "$(context "$p" "$base")" "video-production: 4 vídeo(s);"
  local ts="$T_TMP/tsproj"
  mkdir -p "$ts/src"
  printf 'export default {}\n' > "$ts/vite.config.mts"
  printf 'export const x = 1\n' > "$ts/src/index.mts"
  assert "projeto TypeScript com .mts e sem vídeo: silêncio" equals "$(context "$ts" "$base")" ""
}

case_slow-python() {
  local p d
  p=$(project slowpy 1)
  d="$T_TMP/slowpy"
  mkdir -p "$d"
  printf '#!/usr/bin/env bash\nsleep 10\necho "1 1"\n' > "$d/python3"
  chmod +x "$d/python3"
  assert "python3 que demora 10 s: hook termina em menos de 5 s e pacotes saem não" python3 - "$hook" "$p" "$d:$base" "$T_TMP/home" <<'PY'
import json, os, subprocess, sys, time
hook, proj, path, home = sys.argv[1:5]
env = dict(os.environ, CLAUDE_PROJECT_DIR=proj, PATH=path, HOME=home)
t = time.time()
out = subprocess.run(['/usr/bin/env', 'bash', hook], env=env, stdout=subprocess.PIPE, timeout=30).stdout.decode()
dt = time.time() - t
ctx = json.loads(out)['hookSpecificOutput']['additionalContext']
print('%.2f s: %s' % (dt, ctx))
sys.exit(0 if dt < 4.5 and '; python: faster_whisper=não whisperx=não; ' in ctx else 1)
PY
  # A hung FFmpeg and a hung python3 together still end before the 5 s timeout
  mkdir -p "$T_TMP/ff-slow"
  printf '#!/usr/bin/env bash\nsleep 10\n' > "$T_TMP/ff-slow/ffmpeg"
  chmod +x "$T_TMP/ff-slow/ffmpeg"
  assert "FFmpeg e python3 travados: hook termina em menos de 5 s" python3 - "$hook" "$p" "$T_TMP/ff-slow:$d:$base" "$T_TMP/home" <<'PY'
import json, os, subprocess, sys, time
hook, proj, path, home = sys.argv[1:5]
env = dict(os.environ, CLAUDE_PROJECT_DIR=proj, PATH=path, HOME=home)
t = time.time()
out = subprocess.run(['/usr/bin/env', 'bash', hook], env=env, stdout=subprocess.PIPE, timeout=30).stdout.decode()
dt = time.time() - t
ctx = json.loads(out)['hookSpecificOutput']['additionalContext']
print('%.2f s: %s' % (dt, ctx))
sys.exit(0 if dt < 4.5 and 'ffmpeg não respondeu' in ctx else 1)
PY
  # A hung FFmpeg does not hide the answer of a python3 that answered at once
  fake_python "$T_TMP/py-fast" "1 0"
  assert "FFmpeg travado e python3 rápido: a resposta do python3 é usada" contains \
    "$(context "$p" "$T_TMP/ff-slow:$T_TMP/py-fast:$base")" "ffmpeg não respondeu; filtros: whisper=? subtitles=? drawtext=? vidstabdetect=? zscale=?; encoders: libx265=? libsvtav1=?; ferramentas: $T_NONE; python: faster_whisper=sim whisperx=não; "
  # python3 answers and python hangs: python is stopped too, not left running after the hook
  local hung="$T_TMP/py-hung"
  mkdir -p "$hung"
  printf '#!/usr/bin/env bash\necho "0 1"\n' > "$hung/python3"
  printf '#!/usr/bin/env bash\nsleep 20\n' > "$hung/python"
  chmod +x "$hung/python3" "$hung/python"
  assert "python3 responde e python travado: resposta do python3" contains "$(context "$p" "$hung:$base")" "; python: faster_whisper=não whisperx=sim; "
  sleep 4
  assert "o python travado não continua rodando depois do hook" bash -c "! pgrep -f '[p]y-hung/python' >/dev/null"
  # Like the Microsoft Store shortcut: prints a message and fails
  d="$T_TMP/brokenpy"
  mkdir -p "$d"
  printf '#!/usr/bin/env bash\necho "Python was not found; run without arguments to install from the Microsoft Store" >&2\nexit 9009\n' > "$d/python3"
  chmod +x "$d/python3"
  assert "python3 quebrado conta como ausente" contains "$(context "$p" "$d:$base")" "; python: faster_whisper=não whisperx=não; "
  printf '#!/usr/bin/env bash\necho "Python 3.12"\n' > "$d/python3"
  assert "python3 com resposta inesperada conta como ausente" contains "$(context "$p" "$d:$base")" "; python: faster_whisper=não whisperx=não; "
}

case_adversarial-names() {
  local p="$T_TMP/adv" out
  rm -rf -- "${p:?}"
  mkdir -p "$p"
  : > "$p/\$(touch PWNED).mp4"
  : > "$p/\`touch PWNED2\`.mov"
  : > "$p/nome com espaço.mp4"
  : > "$p/$(printf 'quebra\nde linha.mkv')"
  : > "$p/aspas\"e\\barra.webm"
  out=$(cd "$p" && env PATH="$base" CLAUDE_PROJECT_DIR="$p" HOME="$T_TMP/home" bash "$hook")
  assert "saída é uma única linha" equals "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" 1
  assert "saída é JSON válido" bash -c "printf '%s' '$(printf '%s' "$out" | sed "s/'/'\\\\''/g")' | jq -e . >/dev/null"
  assert "os 5 nomes contam como 5 vídeos" contains "$out" "video-production: 5 vídeo(s);"
  assert "nenhum comando do nome foi executado" bash -c "test ! -e '$p/PWNED' && test ! -e '$p/PWNED2' && test ! -e PWNED && test ! -e '$VP_DIR/PWNED'"
  assert "nenhum nome de arquivo vai para a linha" bash -c "! printf '%s' '$(printf '%s' "$out" | sed "s/'/'\\\\''/g")' | grep -qE 'touch|espaço|quebra|barra'"
}

case_hooks-json() {
  local j="$VP_DIR/hooks/hooks.json"
  assert "hooks.json é JSON válido" jq -e . "$j"
  assert "SessionStart com matcher startup|resume|clear|compact" jq -e '.hooks.SessionStart|length==1 and .[0].matcher=="startup|resume|clear|compact"' "$j"
  assert "SessionStart com timeout 5" jq -e '.hooks.SessionStart[0].hooks|length==1 and .[0].timeout==5 and .[0].type=="command"' "$j"
  assert "SessionStart chama hooks/session-start.sh" jq -e '.hooks.SessionStart[0].hooks[0].command=="bash \"${CLAUDE_PLUGIN_ROOT}/hooks/session-start.sh\""' "$j"
  assert "PreToolUse/Read intacto" jq -e '.hooks.PreToolUse==[{"matcher":"Read","hooks":[{"type":"command","command":"bash \"${CLAUDE_PLUGIN_ROOT}/hooks/allow-skill-read.sh\"","timeout":5}]}]' "$j"
  assert "nenhum outro evento registrado" jq -e '.hooks|keys==["PreToolUse","SessionStart"]' "$j"
  assert "o hook não escreve arquivos (sem redirecionamento para arquivo)" bash -c "! grep -nE '>[[:space:]]*[\"\$A-Za-z./]' '$VP_DIR/hooks/session-start.sh' | grep -vE '>/dev/null|>&2|2>/dev/null'"
}

run_cases "no-ffmpeg timing silent detection remotion depth uppercase slow-python adversarial-names hooks-json" "$@"
