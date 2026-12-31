#!/usr/bin/env bash
# Tests scripts/make-fixtures.sh: F1–F17 with the properties and tolerances of the phase 02 spec,
# idempotent and deterministic runs, F11 skipped without espeak-ng, exit 2 without FFmpeg and no
# truncated fixture after a failure. Usage: bash tests/test-fixtures.sh [properties|repeat|no-espeak|failures]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

mf="$VP_DIR/scripts/make-fixtures.sh"
fx="$VP_DIR/evals/fixtures"

# Prints a stream or format field of a file (ffprobe)
field() {
  ffprobe -v error -select_streams "$2" -show_entries "$3" -of default=nw=1:nk=1 "$1" | head -n 1
}

# Succeeds when |value - expected| <= tolerance
near() {
  python3 -c 'import sys; v, e, t = map(float, sys.argv[1:4]); sys.exit(0 if abs(v - e) <= t + 1e-9 else 1)' "$1" "$2" "$3" \
    || { echo "valor $1, esperado $2 ± $3"; return 1; }
}

# Prints "start duration" from silencedetect lines (start, then the duration field)
gaps() {
  ffmpeg -nostdin -hide_banner -nostats -i "$1" -map 0:a:0 -af "silencedetect=noise=$2:d=$3" -f null - 2>&1 \
    | awk '/silence_start:/ { s = $NF } /silence_duration:/ { print s, $NF }'
}

# Integrated loudness (LUFS) of a file
lufs() {
  ffmpeg -nostdin -hide_banner -nostats -i "$1" -map 0:a:0 -af ebur128=peak=true -f null - 2>&1 \
    | awk '/^ *I:/ { v = $2 } END { print v }'
}

sha() { { sha256sum "$1" 2>/dev/null || shasum -a 256 "$1"; } | awk '{ print $1 }'; }

case_properties() {
  local log g
  log=$(bash "$mf" 2>&1)
  assert "make-fixtures sai 0" bash "$mf"
  # F1
  assert "F1 dura 10,00 ± 0,05 s" near "$(field "$fx/F1.mp4" v format=duration)" 10 0.05
  assert "F1 tem 1920x1080" equals "$(field "$fx/F1.mp4" v stream=width)x$(field "$fx/F1.mp4" v stream=height)" 1920x1080
  assert "F1 tem 30/1 fps" equals "$(field "$fx/F1.mp4" v stream=r_frame_rate)" 30/1
  g=$(gaps "$fx/F1.mp4" -35dB 0.1)
  assert "F1 tem uma única pausa" equals "$(printf '%s\n' "$g" | grep -c .)" 1
  assert "F1: silêncio começa em 4,0 ± 0,02 s" near "$(printf '%s\n' "$g" | awk 'NR==1 { print $1 }')" 4.0 0.02
  assert "F1: silêncio dura 2,0 ± 0,02 s" near "$(printf '%s\n' "$g" | awk 'NR==1 { print $2 }')" 2.0 0.02
  # F2
  assert "F2 dura 10 s" near "$(field "$fx/F2.mp4" a format=duration)" 10 0.05
  assert "F2 é silêncio do início ao fim" equals "$(ffmpeg -nostdin -hide_banner -i "$fx/F2.mp4" -af volumedetect -f null - 2>&1 | awk '/max_volume/ { print $5 }')" -91.0
  # F3: pauses of 0.49, 0.50 and 0.51 s (± 0.005)
  g=$(gaps "$fx/F3.mp4" -35dB 0.1)
  assert "F3 tem 3 pausas" equals "$(printf '%s\n' "$g" | grep -c .)" 3
  assert "F3: primeira pausa 0,49 ± 0,005 s" near "$(printf '%s\n' "$g" | awk 'NR==1 { print $2 }')" 0.49 0.005
  assert "F3: segunda pausa 0,50 ± 0,005 s" near "$(printf '%s\n' "$g" | awk 'NR==2 { print $2 }')" 0.50 0.005
  assert "F3: terceira pausa 0,51 ± 0,005 s" near "$(printf '%s\n' "$g" | awk 'NR==3 { print $2 }')" 0.51 0.005
  # F4
  assert "F4 tem −30 ± 1 LUFS" near "$(lufs "$fx/F4.mp4")" -30 1
  # F5, F6, F7
  assert "F5 tem 1279x719" equals "$(field "$fx/F5.mp4" v stream=width)x$(field "$fx/F5.mp4" v stream=height)" 1279x719
  assert "F6 dura 60 ± 0,05 s" near "$(field "$fx/F6.mp4" v format=duration)" 60 0.05
  assert "F6 tem 1920x1080" equals "$(field "$fx/F6.mp4" v stream=width)x$(field "$fx/F6.mp4" v stream=height)" 1920x1080
  assert "F7 tem 1080x1920" equals "$(field "$fx/F7.mp4" v stream=width)x$(field "$fx/F7.mp4" v stream=height)" 1080x1920
  # F8: the picture jumps between frames (shift against the same pattern cropped at a fixed point)
  assert "F8 tem 1280x720 e 10 s" equals "$(field "$fx/F8.mp4" v stream=width)x$(field "$fx/F8.mp4" v stream=height) $(printf '%.0f' "$(field "$fx/F8.mp4" v format=duration)")" "1280x720 10"
  assert "F8 tem deslocamento variável entre quadros" python3 - "$fx/F8.mp4" <<'PY'
import subprocess, sys
def frames(args):
    p = subprocess.run(['ffmpeg', '-nostdin', '-v', 'error'] + args + ['-frames:v', '6', '-vf', 'scale=320:180,format=gray', '-f', 'rawvideo', '-'],
                       stdout=subprocess.PIPE, check=True)
    n = 320 * 180
    return [p.stdout[i * n:(i + 1) * n] for i in range(6)]
shaken = frames(['-i', sys.argv[1]])
fixed = frames(['-f', 'lavfi', '-i', 'testsrc2=size=1360x800:rate=30,crop=1280:720:40:40'])
diffs = [sum(abs(a - b) for a, b in zip(bytearray(s), bytearray(f))) / len(s) for s, f in zip(shaken, fixed)]
moved = sum(1 for d in diffs if d > 3)
print('diferença por quadro: ' + ' '.join('%.1f' % d for d in diffs))
sys.exit(0 if moved >= 4 else 1)
PY
  # F9: variable frame rate (standard deviation of the frame interval > 10% of the mean)
  assert "F9 é VFR (desvio-padrão do intervalo > 10% da média)" python3 - "$fx/F9.mp4" <<'PY'
import subprocess, sys, statistics
out = subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries', 'packet=pts_time', '-of', 'csv=p=0', sys.argv[1]],
                     stdout=subprocess.PIPE, check=True).stdout.decode().split()
t = sorted(float(x) for x in out if x)
iv = [b - a for a, b in zip(t, t[1:])]
m, sd = statistics.mean(iv), statistics.pstdev(iv)
print('média %.4f s, desvio %.4f s' % (m, sd))
sys.exit(0 if sd > 0.1 * m else 1)
PY
  # F10: 1920x1080 coded with a 90° display matrix
  assert "F10 tem 1920x1080 codificado" equals "$(field "$fx/F10.mp4" v stream=width)x$(field "$fx/F10.mp4" v stream=height)" 1920x1080
  assert "F10 tem displaymatrix de 90°" equals "$(ffprobe -v error -select_streams v -show_entries stream_side_data=rotation -of default=nw=1:nk=1 "$fx/F10.mp4" | head -n 1 | tr -d '-')" 90
  # F11
  if command -v espeak-ng >/dev/null 2>&1; then
    assert "F11 gerado com espeak-ng" test -s "$fx/F11.mp4"
    assert "F11 tem 3 pausas de fala" equals "$(gaps "$fx/F11.mp4" -35dB 0.6 | grep -c .)" 3
  else
    assert "F11 pulado: sem espeak-ng" contains "$log" "F11: pulado: sem espeak-ng"
    assert "F11 não existe sem espeak-ng" test ! -e "$fx/F11.mp4"
  fi
  # F12, F13
  assert "F12 declara LUT_3D_SIZE 17" grep -qx 'LUT_3D_SIZE 17' "$fx/F12.cube"
  assert "F12 tem 4.913 linhas de dados" equals "$(grep -cE '^[0-9.]+ [0-9.]+ [0-9.]+$' "$fx/F12.cube")" 4913
  assert "F12 é aceita pelo lut3d" ffmpeg -nostdin -v error -f lavfi -i "color=size=64x64" -vf "lut3d=file=$fx/F12.cube" -frames:v 1 -f null -
  assert "F12 inverte a cor (branco vira preto)" equals "$(ffmpeg -nostdin -v error -f lavfi -i 'color=c=white:size=8x8' -vf "lut3d=file=$fx/F12.cube,format=gray" -frames:v 1 -f rawvideo - | od -An -tu1 | awk '{ for (i = 1; i <= NF; i++) if ($i > 20) bad = 1 } END { print bad ? "não" : "sim" }')" sim
  assert "F13 é recusada pelo lut3d (erro de dados inválidos)" contains \
    "$(ffmpeg -nostdin -v error -f lavfi -i "color=size=64x64" -vf "lut3d=file=$fx/F13.cube" -frames:v 1 -f null - 2>&1; echo "rc=$?")" "Invalid data"
  assert "F13 faz o ffmpeg sair com erro" must_fail ffmpeg -nostdin -v error -f lavfi -i "color=size=64x64" -vf "lut3d=file=$fx/F13.cube" -frames:v 1 -f null -
  # F14: 25 tone segments, 24 pauses of 0.8 s
  g=$(gaps "$fx/F14.mp4" -35dB 0.5)
  assert "F14 tem 24 pausas" equals "$(printf '%s\n' "$g" | grep -c .)" 24
  assert "F14: toda pausa tem 0,8 ± 0,02 s" equals "$(printf '%s\n' "$g" | awk '{ d = $2 - 0.8; if (d < 0) d = -d; if (d > 0.02) bad++ } END { print bad + 0 }')" 0
  # F15
  assert "F15 tem o nome com espaço, acento, apóstrofo e dois-pontos" test -f "$fx/aula d'água: teste.mp4"
  assert "F15 é cópia de F1" equals "$(sha "$fx/aula d'água: teste.mp4")" "$(sha "$fx/F1.mp4")"
  # F16: the header says 60 fps twice, the frames say otherwise
  assert "F16 declara 60/1 nos dois campos" equals "$(field "$fx/F16.mkv" v stream=r_frame_rate) $(field "$fx/F16.mkv" v stream=avg_frame_rate)" "60/1 60/1"
  assert "F16 tem menos de 200 quadros em 12 s" test "$(ffprobe -v error -select_streams v -show_entries packet=pts_time -of csv=p=0 "$fx/F16.mkv" | grep -c .)" -lt 200
  # F17: the hum hides both pauses at the default threshold
  assert "F17 não tem pausa a -35 dB" equals "$(gaps "$fx/F17.mp4" -35dB 0.5)" ""
  assert "nenhum temporário deixado na pasta" equals "$(find "$fx" -name '.tmp*' | wc -l | tr -d ' ')" 0
}

case_repeat() {
  local before after d
  bash "$mf" >/dev/null 2>&1
  before=$(cd "$fx" && for f in *; do printf '%s %s\n' "$f" "$(sha "$f")"; done)
  assert "segunda execução sai 0 e mantém os arquivos" contains "$(bash "$mf" F1 F12 2>&1)" "F1: já existe"
  after=$(cd "$fx" && for f in *; do printf '%s %s\n' "$f" "$(sha "$f")"; done)
  assert "segunda execução não muda nenhum fixture" equals "$after" "$before"
  # Determinism: a fresh generation in another folder gives the same bytes
  d="$T_TMP/again"
  bash "$mf" --out "$d" F1 F8 F9 F12 F14 F16 >/dev/null 2>&1
  for f in F1.mp4 F8.mp4 F9.mp4 F12.cube F14.mp4 F16.mkv; do
    assert "geração determinística: $f igual" equals "$(sha "$d/$f")" "$(sha "$fx/$f")"
  done
  assert "--force regera o arquivo" contains "$(bash "$mf" --out "$d" --force F12 2>&1)" "F12: gerado"
}

case_no-espeak() {
  local p d="$T_TMP/no-espeak" res rc
  p=$(path_without espeak-ng)
  res=$(env PATH="$p" bash "$mf" --out "$d" F11 F13 2>&1); rc=$?
  assert "sem espeak-ng sai 0" equals "$rc" 0
  assert "sem espeak-ng, F11 fica pulado: sem espeak-ng" contains "$res" "F11: pulado: sem espeak-ng"
  assert "sem espeak-ng, F11 não é criado" test ! -e "$d/F11.mp4"
  assert "os demais fixtures pedidos são gerados" test -s "$d/F13.cube"
}

case_failures() {
  local p d res rc
  p=$(path_without ffmpeg ffprobe)
  d="$T_TMP/no-ffmpeg"
  res=$(env PATH="$p" bash "$mf" --out "$d" F1 2>&1); rc=$?
  assert "sem FFmpeg sai 2" equals "$rc" 2
  assert "sem FFmpeg informa o motivo" contains "$res" "ffmpeg e ffprobe são necessários"
  assert "sem FFmpeg nenhum fixture é criado" test ! -e "$d/F1.mp4"
  # An ffmpeg that writes part of the output and then fails (interrupted run)
  local broken="$T_TMP/broken"
  mkdir -p "$broken"
  printf '#!/usr/bin/env bash\nfor a; do last="$a"; done\nprintf parcial > "$last"\nexit 1\n' > "$broken/ffmpeg"
  ln -s "$(command -v ffprobe)" "$broken/ffprobe"
  chmod +x "$broken/ffmpeg"
  d="$T_TMP/interrupted"
  res=$(env PATH="$broken:$PATH" bash "$mf" --out "$d" F1 F3 2>&1); rc=$?
  assert "falha no meio sai 1" equals "$rc" 1
  assert "falha no meio informa o fixture" contains "$res" "F1: FALHA"
  assert "falha no meio não deixa F1 com o nome final" test ! -e "$d/F1.mp4"
  assert "falha no meio não deixa F3 com o nome final" test ! -e "$d/F3.mp4"
  assert "falha no meio não deixa temporários" equals "$(find "$d" -name '.tmp*' | wc -l | tr -d ' ')" 0
  assert "argumento inválido sai 2" fails_with 2 bash "$mf" --out "$T_TMP/x" F18
  assert "--out sem pasta sai 2" fails_with 2 bash "$mf" --out
}

run_cases "properties repeat no-espeak failures" "$@"
