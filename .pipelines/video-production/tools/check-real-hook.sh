#!/usr/bin/env bash
# Pipeline tool (phase 05): runs the SessionStart hook over a folder of real videos and checks its
# line against the FFmpeg in use: version, the 5 filters and the 2 encoders, each one read here
# straight from ffmpeg. Also checks the number of videos, the 5 s limit and that no file of the
# folder changed. With --truncated, does the same over copies cut in half, in a temporary folder.
# Prints numbers and versions only, never a file name or a path of the folder (D14).
# Usage: bash .pipelines/video-production/tools/check-real-hook.sh [--truncated] <folder>
# VP_HOOK replaces the hook under test (tests of this tool).
# Exit: 0 ok, 1 the line is wrong or late or a file changed, 2 nothing to check with

set -u

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
hook="${VP_HOOK:-$repo/video-production/hooks/session-start.sh}"
truncated=0
if [ "${1:-}" = --truncated ]; then
  truncated=1
  shift
fi
dir="${1:-}"
[ -n "$dir" ] && [ -d "$dir" ] || { echo "ERRO: pasta não encontrada (uso: check-real-hook.sh [--truncated] <pasta>)"; exit 2; }
for t in ffmpeg python3; do
  command -v "$t" >/dev/null 2>&1 || { echo "ERRO: $t não encontrado"; exit 2; }
done

tmp=$(mktemp -d "${TMPDIR:-/tmp}/vp-real-hook.XXXXXX") || exit 2
trap 'rm -rf -- "${tmp:?}"' EXIT

# Prints the videos of the first level of $1, each name followed by a NUL byte
list() {
  find "$1/." -maxdepth 1 -type f ! -name '._*' \( -iname '*.mp4' -o -iname '*.mov' -o -iname '*.mkv' \
    -o -iname '*.webm' -o -iname '*.m4v' -o -iname '*.avi' -o -iname '*.mxf' \) -print0 2>/dev/null
}
count() { list "$1" | tr -dc '\000' | wc -c | tr -d ' '; }

# The hook also counts videos in subfolders; here every video has to be in the first level
if [ -n "$(find "$dir/." -mindepth 1 -maxdepth 1 -type d 2>/dev/null | head -n 1)" ]; then
  echo "ERRO: a pasta tem subpastas; usar uma pasta só com os vídeos"
  exit 2
fi
videos=$(count "$dir")
[ "$videos" -gt 0 ] || { echo "ERRO: nenhum vídeo no primeiro nível da pasta"; exit 2; }

target="$dir"
if [ "$truncated" -eq 1 ]; then
  # Half of each file, at most 4 MiB: the copy never has the end of the original
  target="$tmp/project"
  mkdir "$target" || exit 2
  n=0
  while IFS= read -r -d '' f; do
    n=$((n + 1))
    size=$(wc -c < "$f" | tr -d ' ')
    half=$((size / 2))
    [ "$half" -le 4194304 ] || half=4194304
    head -c "$half" "$f" > "$target/v$n.${f##*.}" || { echo "ERRO: cópia truncada falhou"; exit 2; }
  done < <(list "$dir")
fi

rc=0
fail() { echo "FALHA: $1"; rc=1; }

# Size, date and name of everything in the folder, before and after. Without the ".." entry: it is
# the parent folder, and with --truncated that one gets out.json (its size changes on tmpfs)
state() { ls -lAR "$1" 2>/dev/null | cksum; }
before=$(state "$target")
TIMEFORMAT=%R
elapsed=$( { time CLAUDE_PROJECT_DIR="$target" bash "$hook" </dev/null > "$tmp/out.json" 2>/dev/null; } 2>&1 | tail -n 1 | tr ',' '.')
[ "$before" = "$(state "$target")" ] || fail "a pasta mudou enquanto o hook rodava"
awk -v t="$elapsed" 'BEGIN { exit !(t != "" && t + 0 <= 5) }' || fail "o hook levou $elapsed s (limite: 5 s)"

line=$(python3 -I - "$tmp/out.json" <<'PY'
import json, sys
try:
    out = json.load(open(sys.argv[1], encoding='utf-8'))['hookSpecificOutput']
    assert out['hookEventName'] == 'SessionStart' and '\n' not in out['additionalContext']
    sys.stdout.buffer.write(out['additionalContext'].encode('utf-8'))
except Exception:
    sys.exit(1)
PY
) || line=""
if [ -z "$line" ]; then
  fail "o hook não devolveu um JSON com a linha"
  exit 1
fi

# Whole line: every part in its place, up to the last one
case "$line" in
  "video-production: "*" vídeo(s); ffmpeg "*"; filtros: "*"; encoders: "*"; ferramentas: "*"; python: "*"; remotion="?*) ;;
  *) fail "linha incompleta" ;;
esac
case "$line" in
  "video-production: $videos vídeo(s); "*) ;;
  *) fail "a quantidade de vídeos não é $videos" ;;
esac

# Version: the first line of ffmpeg -version, with or without the "n" prefix and the distro suffix
raw=$(ffmpeg -version 2>/dev/null | awk 'NR == 1 { sub(/\r$/, ""); print $3 }')
version=${line#*; ffmpeg }
version=${version%%;*}
case "$raw" in
  "") fail "ffmpeg -version não respondeu" ;;
  "$version"|"n$version"|"N$version"|"$version"-*|"n$version"-*|"N$version"-*) ;;
  *) fail "versão $version na linha, $raw no ffmpeg" ;;
esac

# Each entry of the lists is compared with $2 of the ffmpeg listing
check_list() {
  local label="$1" option="$2" x want listing
  shift 2
  listing=$(ffmpeg -hide_banner "$option" 2>/dev/null) || fail "ffmpeg $option não respondeu"
  for x in "$@"; do
    if [ -n "$(printf '%s\n' "$listing" | awk -v x="$x" '{ sub(/\r$/, "") } $2 == x')" ]; then want=sim; else want=não; fi
    case "$line" in
      *" $x=$want"[\ \;]*) ;;
      *) fail "$label $x: o ffmpeg diz $want e a linha não" ;;
    esac
  done
}
check_list filtro -filters whisper subtitles drawtext vidstabdetect zscale
check_list encoder -encoders libx265 libsvtav1

[ "$rc" -eq 0 ] || exit 1
[ "$truncated" -eq 0 ] || echo "(cópias cortadas ao meio)"
echo "$line"
echo "OK: $videos vídeo(s), linha igual ao FFmpeg $raw em uso, hook em $elapsed s"
