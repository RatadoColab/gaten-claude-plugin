#!/usr/bin/env bash
# Generates the synthetic fixtures F1–F17 (RF-26) from lavfi sources, plus F11 with espeak-ng
# when it exists. Idempotent: an existing fixture is kept unless --force is given. Each file is
# written in a temporary folder and renamed, so an interrupted run never leaves a truncated
# fixture under its final name.
# Usage: bash scripts/make-fixtures.sh [--out <dir>] [--force] [F1 F2 ...]
#   default dir: video-production/evals/fixtures (ignored by git)
# Exit: 0 done (F11 may be "pulado: sem espeak-ng"), 1 a fixture failed, 2 usage or ffmpeg missing.

set -u

plugin_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="$plugin_root/evals/fixtures"
force=0
names=""
all="F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12 F13 F14 F15 F16 F17"

while [ $# -gt 0 ]; do
  case "$1" in
    --out) [ $# -ge 2 ] || { echo "ERRO: --out exige uma pasta"; exit 2; }; out="$2"; shift 2 ;;
    --force) force=1; shift ;;
    F[0-9]|F1[0-7]) names="$names $1"; shift ;;
    *) echo "ERRO: argumento inválido: $1 (uso: make-fixtures.sh [--out <pasta>] [--force] [F1 ... F17])"; exit 2 ;;
  esac
done
names="${names:-$all}"

if ! command -v ffmpeg >/dev/null 2>&1 || ! command -v ffprobe >/dev/null 2>&1; then
  echo "ERRO: ffmpeg e ffprobe são necessários para gerar os fixtures"; exit 2
fi

mkdir -p "$out" || { echo "ERRO: não foi possível criar $out"; exit 2; }
tmp=$(mktemp -d "$out/.tmp.XXXXXX") || { echo "ERRO: não foi possível criar pasta temporária em $out"; exit 2; }

# Removes the temporary folder of this run (guarded against an empty variable)
cleanup() {
  case "${tmp:-}" in
    */.tmp.*) rm -rf -- "${tmp:?}" ;;
  esac
}
trap cleanup EXIT

# Quiet, non-interactive ffmpeg
ff() {
  ffmpeg -nostdin -hide_banner -v error -y "$@"
}

# Common encoders: H.264 4:2:0 and mono AAC at 48 kHz (no faststart, so export checks mean something)
venc() { printf '%s\n' -c:v libx264 -preset veryfast -crf 23 -pix_fmt yuv420p; }
aenc() { printf '%s\n' -c:a aac -b:a 128k -ar 48000 -ac 1; }

# Sine of 440 Hz at -18 dBFS, multiplied by a mask expression (1 = tone, 0 = silence)
tone() {
  printf "aevalsrc='0.125*sin(2*PI*440*t)*(%s)':s=48000:d=%s" "$1" "$2"
}

# Encodes a test pattern of the given size and duration with the given audio source into $1
av() {
  local dst="$1" size="$2" dur="$3" audio="$4"
  # shellcheck disable=SC2046
  ff -f lavfi -i "testsrc2=size=$size:rate=30:duration=$dur" -f lavfi -i "$audio" \
    $(venc) $(aenc) -shortest "$dst"
}

gen_F1() { av "$1" 1920x1080 10 "$(tone '1-between(t,4,6)' 10)"; }
gen_F2() { av "$1" 1280x720 10 "anullsrc=r=48000:cl=mono:d=10"; }
gen_F3() { av "$1" 1280x720 10 "$(tone '(1-between(t,2,2.49))*(1-between(t,4.49,4.99))*(1-between(t,6.99,7.5))' 10)"; }
gen_F4() {
  # shellcheck disable=SC2046
  ff -f lavfi -i "testsrc2=size=1280x720:rate=30:duration=10" \
    -f lavfi -i "aevalsrc='0.047*sin(2*PI*440*t)':s=48000:d=10" \
    -f lavfi -i "anoisesrc=color=pink:seed=1:amplitude=0.047:sample_rate=48000:duration=10" \
    -filter_complex "[1:a][2:a]amix=inputs=2:normalize=0[a]" -map 0:v -map "[a]" \
    $(venc) $(aenc) -shortest "$1"
}
gen_F5() {
  # Odd dimensions need 4:4:4 (4:2:0 requires even sizes)
  # shellcheck disable=SC2046
  ff -f lavfi -i "testsrc2=size=1280x720:rate=30:duration=5" -f lavfi -i "$(tone 1 5)" \
    -vf "scale=1279:719,format=yuv444p" -c:v libx264 -preset veryfast -crf 23 $(aenc) -shortest "$1"
}
gen_F6() { av "$1" 1920x1080 60 "$(tone 1 60)"; }
gen_F7() { av "$1" 1080x1920 10 "$(tone 1 10)"; }
gen_F8() {
  # Synthetic shake: a larger pattern cropped with a pseudo-random offset (random() seeded with 1 and 2)
  # shellcheck disable=SC2046
  ff -f lavfi -i "testsrc2=size=1360x800:rate=30:duration=10" -f lavfi -i "$(tone 1 10)" \
    -vf "crop=1280:720:x='0*if(eq(n,0),st(1,1))+40+30*(2*random(1)-1)':y='0*if(eq(n,0),st(2,2))+40+30*(2*random(2)-1)'" \
    $(venc) $(aenc) -shortest "$1"
}
gen_F9() {
  # Frame intervals alternate between 20 ms and 46.7 ms (variable frame rate)
  # shellcheck disable=SC2046
  ff -f lavfi -i "testsrc2=size=1280x720:rate=30:duration=10" -f lavfi -i "$(tone 1 10)" \
    -vf "settb=1/1000,setpts='(floor(N/2)/15+mod(N,2)*0.02)/TB'" -fps_mode passthrough -enc_time_base:v 1/1000 \
    $(venc) $(aenc) -shortest "$1"
}
gen_F10() {
  # 1920x1080 coded, 90° display matrix: shown as 1080x1920
  local base="$tmp/F10-base.mp4"
  av "$base" 1920x1080 10 "$(tone 1 10)" || return 1
  ff -display_rotation:v:0 90 -i "$base" -c copy "$1"
  local rc=$?
  rm -f -- "$base"
  return "$rc"
}
gen_F11() {
  local wav="$tmp/F11.wav" rc
  espeak-ng -m -v pt-br -w "$wav" \
    '<speak>Esta é a primeira frase do teste.<break time="800ms"/>Agora vem a segunda frase.<break time="800ms"/>Esta é a terceira frase.<break time="800ms"/>E esta é a última frase.</speak>' \
    || return 1
  # shellcheck disable=SC2046
  ff -f lavfi -i "color=c=black:size=1280x720:rate=30" -i "$wav" -map 0:v -map 1:a $(venc) $(aenc) -shortest "$1"
  rc=$?
  rm -f -- "$wav"
  return "$rc"
}
gen_F12() {
  # 17^3 inversion LUT; red varies fastest, as the .cube format requires
  {
    printf 'TITLE "F12 inversao"\nLUT_3D_SIZE 17\n'
    awk 'BEGIN { for (b = 0; b < 17; b++) for (g = 0; g < 17; g++) for (r = 0; r < 17; r++)
      printf "%.6f %.6f %.6f\n", 1 - r / 16, 1 - g / 16, 1 - b / 16 }'
  } > "$1"
}
gen_F13() {
  # Invalid .cube: declared size 17, only 3 data lines, one of them not numeric
  printf 'TITLE "F13 invalido"\nLUT_3D_SIZE 17\n0.0 0.0 0.0\nabc def ghi\n1.0 1.0\n' > "$1"
}
gen_F14() { av "$1" 1280x720 44.2 "$(tone 'lt(mod(t,1.8),1)' 44.2)"; }
gen_F15() {
  # Copy of F1 with space, accent, apostrophe and colon in the name
  if [ ! -f "$out/F1.mp4" ]; then
    make_one F1 || return 1
  fi
  cp "$out/F1.mp4" "$1"
}
gen_F16() {
  # Screen recording: regular 60 fps for 2 s, then 1 frame in 7 and none at all in 1 of every 3 s.
  # The picture turns from red to green at 4 s. The remux only declares 60 fps in both header fields.
  local base="$tmp/F16-base.mkv" rc
  # shellcheck disable=SC2046
  ff -f lavfi -i "color=c=red:size=640x360:rate=60:duration=12" -f lavfi -i "$(tone 1 12)" \
    -vf "drawbox=color=green:t=fill:enable='gte(t,4)',select='lt(t,2)+gte(t,2)*not(mod(n,7))*lt(mod(t,3),2)'" \
    -fps_mode passthrough $(venc) $(aenc) "$base" || return 1
  ff -i "$base" -c copy -r 60 -fflags +bitexact "$1"  # bitexact: no random MKV ids
  rc=$?
  rm -f -- "$base"
  return "$rc"
}
gen_F17() {
  # Tone with pauses at 3-5 s and 7-8 s, over a mains hum (60 Hz at about -23 dB, 120 Hz at -37 dB)
  av "$1" 1280x720 10 "aevalsrc='0.125*sin(2*PI*440*t)*(1-between(t,3,5)-between(t,7,8))+0.07*sin(2*PI*60*t)+0.014*sin(2*PI*120*t)':s=48000:d=10"
}

# Final file name of a fixture
file_of() {
  case "$1" in
    F12|F13) printf '%s.cube' "$1" ;;
    F15) printf "aula d'água: teste.mp4" ;;
    F16) printf '%s.mkv' "$1" ;;
    *) printf '%s.mp4' "$1" ;;
  esac
}

# Generates one fixture into the temporary folder and renames it; prints its status
make_one() {
  local name="$1" final dst part
  final=$(file_of "$name")
  dst="$out/$final"
  if [ -f "$dst" ] && [ "$force" -eq 0 ]; then
    echo "$name: já existe ($final)"; return 0
  fi
  if [ "$name" = F11 ] && ! command -v espeak-ng >/dev/null 2>&1; then
    echo "$name: pulado: sem espeak-ng"; return 0
  fi
  part="$tmp/$final"
  rm -f -- "$part"
  if "gen_$name" "$part" && [ -s "$part" ]; then
    mv -f -- "$part" "$dst" && { echo "$name: gerado ($final)"; return 0; }
  fi
  rm -f -- "$part"
  echo "$name: FALHA ao gerar $final"
  return 1
}

status=0
for n in $names; do
  make_one "$n" || status=1
done
exit "$status"
