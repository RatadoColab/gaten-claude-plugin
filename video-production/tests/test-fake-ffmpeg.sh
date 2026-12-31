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
  # Same answer as the real FFmpeg 6.1 for an item it does not have: message on stdout, exit 0
  assert "-h filter=drawtext responde como filtro inexistente" equals "$(f ffmpeg -hide_banner -h filter=drawtext 2>/dev/null; echo "rc=$?")" "Unknown filter 'drawtext'.
rc=0"
  assert "-h encoder=libsvtav1 responde como encoder inexistente" equals "$(f ffmpeg -h encoder=libsvtav1 2>/dev/null; echo "rc=$?")" "Codec 'libsvtav1' is not recognized by FFmpeg.
rc=0"
  # FFmpeg 8.1 adds an empty line and "Exiting with exit code 0" after the message (D77)
  assert "o FFmpeg real responde igual para filtro inexistente" equals "$(ffmpeg -hide_banner -h filter=nao_existe 2>/dev/null | grep -vE '^(Exiting with exit code 0)?$'; echo "rc=${PIPESTATUS[0]}")" "Unknown filter 'nao_existe'.
rc=0"
  assert "-codecs não lista libx265 entre os encoders de hevc" fails_with 1 bash -c "env PATH='$fake:$PATH' ffmpeg -hide_banner -codecs | grep ' hevc ' | grep -q libx265"
  assert "-version não mostra --enable-libx265 nem --enable-libvidstab" fails_with 1 bash -c "env PATH='$fake:$PATH' ffmpeg -version | grep -qE 'enable-libx265|enable-libvidstab|enable-libfreetype'"
  assert "-buildconf não mostra --enable-libx265" fails_with 1 bash -c "env PATH='$fake:$PATH' ffmpeg -buildconf | grep -q 'enable-libx265'"
  assert "o banner de uma chamada comum mostra a versão falsa" contains "$(f ffprobe -f lavfi -i 'color=size=80x60' 2>&1 | head -n 1)" "ffprobe version 6.0 "
  assert "-filters sem -hide_banner mostra o banner falso, sem o real" equals "$(f ffmpeg -filters 2>&1 >/dev/null | head -n 1)" "ffmpeg version 6.0 Copyright (c) 2000-2026 the FFmpeg developers"
  assert "-filters sem -hide_banner não mostra a configuração real" fails_with 1 bash -c "env PATH='$fake:$PATH' ffmpeg -filters 2>&1 | grep -q 'enable-libvidstab'"
  assert "-h encoder=hevc não revela o libx265 oculto" equals "$(f ffmpeg -hide_banner -h encoder=hevc 2>&1)" "Codec 'hevc' is not recognized by FFmpeg."
  assert "ffprobe -show_program_version informa 6.0" contains "$(f ffprobe -v quiet -show_program_version -of compact)" "version=6.0|"
  assert "ffprobe -show_program_version sem --enable-libx265" fails_with 1 bash -c "env PATH='$fake:$PATH' ffprobe -v quiet -show_program_version -of compact | grep -q enable-libx265"
  # A codec whose only encoder is hidden loses the E flag
  local single
  single=$(ffmpeg -hide_banner -codecs 2>/dev/null | awk '/\(encoders: [^ )]+\)/ { s = $0; sub(/.*\(encoders: /, "", s); sub(/\).*/, "", s); print $2, s; exit }')
  if [ -n "$single" ]; then
    local sfake="$T_TMP/single"
    bash "$make_fake" "$sfake" 6.0 - "${single#* }" >/dev/null
    assert "codec com o único encoder oculto perde a flag E em -codecs (${single% *})" equals \
      "$(env PATH="$sfake:$PATH" ffmpeg -hide_banner -codecs | awk -v c="${single% *}" '$2 == c { print substr($1, 2, 1) }')" .
  fi
  local afake="$T_TMP/aom"
  bash "$make_fake" "$afake" 6.0 - libaom-av1 >/dev/null
  assert "libaom-av1 oculto remove --enable-libaom da configuração" fails_with 1 bash -c "env PATH='$afake:$PATH' ffmpeg -version | grep -q 'enable-libaom'"
  assert "com -v error não há banner" equals "$(f ffprobe -v error -f lavfi -i 'color=size=80x60' -show_entries stream=width -of csv=p=0 2>&1)" 80
  assert "-h filter=subtitles (não oculto) funciona" f ffmpeg -hide_banner -h filter=subtitles
}

case_refuse() {
  local src="testsrc2=size=160x120:rate=10:duration=1"
  assert "-vf com filtro oculto sai 1 com No such filter" refused "No such filter: 'vidstabdetect'" \
    ffmpeg -hide_banner -f lavfi -i "$src" -vf vidstabdetect=result=$T_TMP/x.trf -f null -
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
  assert "codec cujo primeiro encoder está oculto (hevc → libx265)" refused "Unknown encoder 'hevc'" \
    ffmpeg -hide_banner -f lavfi -i "$src" -c:v hevc -f null -
  assert "filtro oculto com nome de instância (@)" refused "No such filter: 'drawtext'" \
    ffmpeg -hide_banner -f lavfi -i "$src" -vf "drawtext@titulo=text=Oi" -f null -
  assert "filtro oculto com instância que tem hífen e ponto" refused "No such filter: 'drawtext'" \
    ffmpeg -hide_banner -f lavfi -i "$src" -vf "drawtext@titulo-1.a=text=Oi" -f null -
  ffmpeg -nostdin -v error -y -f lavfi -i "$src" -c:v libx264 "$T_TMP/h264.mp4"
  assert "-c:v antes do -i (decodificador) não é recusado" f ffmpeg -hide_banner -v error -c:v h264 -i "$T_TMP/h264.mp4" -f null -
  printf '[0:v]scale=80:60,vidstabdetect=result=%s/x.trf[v]\n' "$T_TMP" > "$T_TMP/graph.txt"
  assert "filtro oculto dentro de -filter_complex_script" refused "No such filter: 'vidstabdetect'" \
    ffmpeg -hide_banner -f lavfi -i "$src" -filter_complex_script "$T_TMP/graph.txt" -map "[v]" -f null -
  printf 'drawtext=text=a\n' > "$T_TMP/vgraph.txt"
  assert "filtro oculto dentro de -filter_script:v" refused "No such filter: 'drawtext'" \
    ffmpeg -hide_banner -f lavfi -i "$src" -filter_script:v "$T_TMP/vgraph.txt" -f null -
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
  local baked="$T_TMP/baked" blog="$T_TMP/run-1/fake-ffmpeg.log"
  mkdir -p "$T_TMP/run-1"
  bash "$make_fake" "$baked" 6.1 drawtext - "$blog" >/dev/null
  env -u FAKE_FFMPEG_LOG PATH="$baked:$PATH" ffmpeg -hide_banner -version >/dev/null
  env -u FAKE_FFMPEG_LOG PATH="$baked:$PATH" ffmpeg -vf drawtext=text=x >/dev/null 2>&1
  assert "log gravado no caminho dado na criação, sem variável de ambiente" equals "$(wc -l < "$blog" | tr -d ' ')" 2
  assert "FAKE_FFMPEG_LOG tem prioridade sobre o caminho da criação" bash -c "env PATH='$baked:$PATH' FAKE_FFMPEG_LOG='$T_TMP/other.log' ffmpeg -hide_banner -version >/dev/null; test -s '$T_TMP/other.log'"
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
