#!/usr/bin/env bash
# Tests tests/fakes/make-fake-ffmpeg.sh: the fake reports the chosen version, hides and refuses
# the chosen filters and encoders, logs every call and hands the rest to the real FFmpeg (D17).
# Usage: bash tests/test-fake-ffmpeg.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

make_fake="$VP_DIR/tests/fakes/make-fake-ffmpeg.sh"
fake="$T_TMP/fake"
bash "$make_fake" "$fake" 6.0 vidstabdetect,vidstabtransform,drawtext libx265,libsvtav1 >/dev/null
export FAKE_FFMPEG_LOG="$T_TMP/fake.log"
f() { env PATH="$fake:$PATH" "$@"; }

# Succeeds when the command fails with exit 1 and prints the given text on stderr
refused() {
  local msg="$1" err rc
  shift
  err=$(f "$@" 2>&1 >/dev/null); rc=$?
  [ "$rc" -eq 1 ] || { echo "saiu $rc: $err"; return 1; }
  contains "$err" "$msg"
}

# Succeeds when the listing printed by the command has (or has not, with "!") the name in column 2
listed() {
  local want="$1" name="$2"
  shift 2
  if [ "$want" = yes ]; then
    f "$@" 2>/dev/null | awk -v n="$name" '$2 == n { found = 1 } END { exit !found }'
  else
    f "$@" 2>/dev/null | awk -v n="$name" '$2 == n { found = 1 } END { exit found }'
  fi
}

case_version() {
  assert "ffmpeg -version informa 6.0" contains "$(f ffmpeg -version | head -n 1)" "ffmpeg version 6.0 "
  assert "ffprobe -version informa 6.0" contains "$(f ffprobe -version | head -n 1)" "ffprobe version 6.0 "
  assert "-hide_banner -version também" contains "$(f ffmpeg -hide_banner -version | head -n 1)" "version 6.0 "
  assert "o falso fica primeiro no PATH" equals "$(f bash -c 'command -v ffmpeg')" "$fake/ffmpeg"
}

case_listings() {
  assert "-filters esconde vidstabdetect" listed no vidstabdetect ffmpeg -hide_banner -filters
  assert "-filters esconde drawtext (argumentos em outra ordem)" listed no drawtext ffmpeg -filters -hide_banner
  assert "-filters mantém subtitles" listed yes subtitles ffmpeg -hide_banner -filters
  assert "-encoders esconde libx265" listed no libx265 ffmpeg -hide_banner -encoders
  assert "-encoders mantém libx264" listed yes libx264 ffmpeg -hide_banner -encoders
  assert "-h filter=drawtext falha" refused "Unknown filter 'drawtext'" ffmpeg -hide_banner -h filter=drawtext
  assert "-h encoder=libsvtav1 falha" refused "libsvtav1" ffmpeg -h encoder=libsvtav1
  assert "-h filter=subtitles (não oculto) funciona" f ffmpeg -hide_banner -h filter=subtitles
}

case_refuse() {
  local src="testsrc2=size=160x120:rate=10:duration=1"
  assert "-vf com filtro oculto sai 1 com No such filter" refused "No such filter: 'vidstabdetect'" \
    ffmpeg -hide_banner -f lavfi -i "$src" -vf vidstabdetect=result=x.trf -f null -
  assert "filtro oculto no meio da cadeia" refused "No such filter: 'drawtext'" \
    ffmpeg -hide_banner -f lavfi -i "$src" -vf "scale=80:60,drawtext=text=oi" -f null -
  assert "filtro oculto em -filter_complex antes do -i" refused "No such filter: 'vidstabtransform'" \
    ffmpeg -hide_banner -filter_complex "[0:v]vidstabtransform[v]" -f lavfi -i "$src" -map "[v]" -f null -
  assert "filtro oculto como fonte lavfi" refused "No such filter: 'drawtext'" \
    ffmpeg -hide_banner -f lavfi -i "color=size=80x60,drawtext=text=a" -frames:v 1 -f null -
  assert "encoder oculto em -c:v sai 1 com Unknown encoder" refused "Unknown encoder 'libx265'" \
    ffmpeg -hide_banner -f lavfi -i "$src" -c:v libx265 -f null -
  assert "encoder oculto em -vcodec" refused "Unknown encoder 'libsvtav1'" \
    ffmpeg -hide_banner -f lavfi -i "$src" -vcodec libsvtav1 -f null -
  assert "nome de arquivo parecido não é recusado" f ffmpeg -hide_banner -v error -f lavfi -i "$src" -frames:v 1 -y "$T_TMP/drawtext.png"
  assert "filtro não oculto passa para o FFmpeg real" f ffmpeg -hide_banner -v error -f lavfi -i "$src" -vf deshake -f null -
  assert "encoder não oculto passa para o FFmpeg real" f ffmpeg -hide_banner -v error -f lavfi -i "$src" -c:v libx264 -f null -
  assert "ffprobe passa para o real" f ffprobe -v error -f lavfi -i "$src" -show_entries stream=width -of csv=p=0
}

case_log() {
  : > "$FAKE_FFMPEG_LOG"
  f ffmpeg -hide_banner -filters >/dev/null 2>&1
  f ffmpeg -hide_banner -f lavfi -i "color=size=80x60" -vf deshake -frames:v 1 -f null - >/dev/null 2>&1
  f ffprobe -v error -version >/dev/null 2>&1
  assert "log tem uma linha por chamada" equals "$(wc -l < "$FAKE_FFMPEG_LOG" | tr -d ' ')" 3
  assert "log registra o filtro usado" grep -q 'ffmpeg .*-vf deshake' "$FAKE_FFMPEG_LOG"
  assert "log registra o ffprobe" grep -q '^ffprobe ' "$FAKE_FFMPEG_LOG"
  assert "chamada recusada também vai para o log" bash -c "env PATH='$fake:$PATH' FAKE_FFMPEG_LOG='$FAKE_FFMPEG_LOG' ffmpeg -vf drawtext=text=x >/dev/null 2>&1; grep -q 'drawtext' '$FAKE_FFMPEG_LOG'"
  assert "sem FAKE_FFMPEG_LOG não grava nada" bash -c "env -u FAKE_FFMPEG_LOG PATH='$fake:$PATH' ffmpeg -hide_banner -version >/dev/null; test ! -e '$fake/fake.log'"
}

case_none() {
  local p="$T_TMP/none" d
  bash "$make_fake" "$p" ausente - - >/dev/null
  assert "modo ausente: ffmpeg não existe no PATH" fails_with 1 env PATH="$p" bash -c 'command -v ffmpeg'
  assert "modo ausente: ffprobe não existe no PATH" fails_with 1 env PATH="$p" bash -c 'command -v ffprobe'
  assert "modo ausente: as demais ferramentas existem" env PATH="$p" bash -c 'command -v sed && command -v python3'
  d=$(f bash "$make_fake" "$T_TMP/f2" 9.0 whisper - 2>&1)
  assert "o falso de 9.0 aponta para o ffmpeg real, não para outro falso" bash -c "grep -q '^real=' '$T_TMP/f2/ffmpeg' && ! grep -q '$fake' '$T_TMP/f2/ffmpeg'"
  assert "uso sem argumentos sai 2" fails_with 2 bash "$make_fake"
}

run_cases "version listings refuse log none" "$@"
