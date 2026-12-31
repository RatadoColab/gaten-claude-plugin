#!/usr/bin/env bash
# Tests scripts/check-evals.sh: every check type passes on a file made for it and fails on one
# made against it, with literal expected values; invalid usage exits 2 (CT-30).
# Usage: bash tests/test-check-evals.sh [types|srt_rules|ass_dynamic|usage ...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

ce="$VP_DIR/scripts/check-evals.sh"
run="$T_TMP/run-1"
edit_dir="$run/inputs/edit"
mkdir -p "$edit_dir" "$run/outputs"

ff() { ffmpeg -nostdin -hide_banner -v error -y "$@"; }

# Writes an evals.json with one case "c" holding the given checks array (JSON text)
write_case() {
  printf '{"skill_name":"t","evals":[{"id":"c","prompt":"p","expected_output":"x","files":[],"expectations":[],"checks":%s}]}\n' "$1" > "$T_TMP/evals.json"
}

# Runs check-evals on case "c" with the given checks; succeeds when it exits with $1 and,
# when given, the output matches the ERE $3. Extra arguments go to check-evals.
expect() {
  local code="$1" checks="$2" pattern="${3:-}" rc res
  shift 3
  write_case "$checks"
  res=$(bash "$ce" "$T_TMP/evals.json" c "${CHECK_OUT:-$edit_dir}" "$@" 2>&1); rc=$?
  if [ "$rc" -ne "$code" ]; then
    printf 'saiu %s (esperado %s):\n%s\n' "$rc" "$code" "$res"; return 1
  fi
  if [ -n "$pattern" ] && ! grep -qE -- "$pattern" <<<"$res"; then
    printf 'saída sem /%s/:\n%s\n' "$pattern" "$res"; return 1
  fi
  return 0
}


# Media made once: 2.00 s, 320x240, 1 kHz sine at amplitude 0.1 (-20 dBFS) in mono 48 kHz
make_media() {
  [ -f "$T_TMP/media.done" ] && return 0
  local v="testsrc2=size=320x240:rate=30:duration=2" a="sine=frequency=1000:sample_rate=48000:duration=2"
  ff -f lavfi -i "$v" -f lavfi -i "aevalsrc='0.1*sin(2*PI*1000*t)':s=48000:d=2" -c:v libx264 -pix_fmt yuv420p \
    -vf setparams=colorspace=bt709:color_primaries=bt709:color_trc=bt709 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 192k -ac 1 -movflags +faststart "$edit_dir/good.mp4"
  ff -f lavfi -i "$v" -f lavfi -i "$a" -c:v libx264 -pix_fmt yuv420p -c:a aac -ac 1 "$edit_dir/plain.mp4"
  ff -f lavfi -i "testsrc2=size=320x240:rate=30:duration=2" -vf "scale=321:241,format=yuv444p" -c:v libx264 "$edit_dir/odd.mp4"
  ff -f lavfi -i "$v" -f lavfi -i "sine=frequency=1000:sample_rate=48000:duration=2.5" -c:v libx264 -pix_fmt yuv420p -c:a aac "$edit_dir/drift.mp4"
  printf '1\n00:00:00,000 --> 00:00:01,000\nolá\n' > "$T_TMP/sub.srt"
  ff -f lavfi -i "$v" -i "$T_TMP/sub.srt" -map 0:v -map 1:s -c:v libx264 -pix_fmt yuv420p -c:s mov_text "$edit_dir/subs.mp4"
  ff -f lavfi -i "$v" -vf negate -c:v libx264 -pix_fmt yuv420p "$edit_dir/negated.mp4"
  ff -f lavfi -i "aevalsrc='0.125*sin(2*PI*440*t)*(1-between(t,1,1.5))':s=48000:d=2.5" -c:a pcm_s16le "$edit_dir/gap.mkv"
  ff -f lavfi -i "aevalsrc='0.05*sin(2*PI*440*t)':s=48000:d=2" -c:a pcm_s16le "$edit_dir/clean.mkv"
  ff -f lavfi -i "aevalsrc='0.125*sin(2*PI*440*t)*(1-between(t,0.5,0.8))*(1-between(t,1.25,1.55))':s=48000:d=2.5" -c:a pcm_s16le "$edit_dir/gaps2.mkv"
  ff -f lavfi -i "aevalsrc='0.05*sin(2*PI*440*t)+0.9*between(t,1,1.0005)':s=48000:d=2" -c:a pcm_s16le "$edit_dir/click.mkv"
  ff -f lavfi -i "aevalsrc='0.05*sin(2*PI*440*t)+0.9*between(t,0.9998,1.0003)':s=48000:d=2" -c:a pcm_s16le "$edit_dir/click-edge.mkv"
  # A hard cut: the phase jumps at 1.0037 s; the same cut with 15 ms fades on each side
  ff -f lavfi -i "aevalsrc='0.125*sin(2*PI*440*t+0.9*PI*gte(t,1.0037))':s=48000:d=2" -c:a aac -b:a 128k "$edit_dir/cut.m4a"
  ff -f lavfi -i "aevalsrc='0.125*sin(2*PI*440*t+0.9*PI*gte(t,1.0037))*min(1,abs(t-1.0037)/0.015)':s=48000:d=2" -c:a aac -b:a 128k "$edit_dir/cut-fade.m4a"
  bash "$VP_DIR/scripts/make-fixtures.sh" --out "$T_TMP/fx" F14 >/dev/null 2>&1
  # Matroska in sync (AAC priming gives the audio a negative start) and with 20 ms of drift
  ff -f lavfi -i "testsrc2=size=160x120:rate=30:duration=10" -f lavfi -i "sine=frequency=440:sample_rate=48000:duration=10" -c:v libx264 -pix_fmt yuv420p -c:a aac "$edit_dir/sync.mkv"
  ff -f lavfi -i "testsrc2=size=160x120:rate=30:duration=10" -f lavfi -i "sine=frequency=440:sample_rate=48000:duration=10.02" -c:v libx264 -pix_fmt yuv420p -c:a aac "$edit_dir/drift20.mkv"
  # Matroska: 2.0 s of video and 2.5 s of audio (stream durations only in tags)
  ff -f lavfi -i "$v" -f lavfi -i "sine=frequency=1000:sample_rate=48000:duration=2.5" -c:v libx264 -pix_fmt yuv420p -c:a aac "$edit_dir/drift.mkv"
  # Source of the run: a copy of plain.mp4 listed in inputs.sha256
  cp "$edit_dir/plain.mp4" "$run/inputs/source.mp4"
  (cd "$run/inputs" && { sha256sum source.mp4 2>/dev/null || shasum -a 256 source.mp4; } > ../inputs.sha256)
  touch "$edit_dir/good.mp4" && : > "$T_TMP/media.done"
}

case_types() {
  make_media
  # duration (format, video and audio streams)
  assert "duration passa em 1,95–2,05" expect 0 '[{"type":"duration","file":"good.mp4","min":1.95,"max":2.05}]' '^PASS duration'
  assert "duration reprova fora de 2,5–3" expect 1 '[{"type":"duration","file":"good.mp4","min":2.5,"max":3}]' '^FAIL duration'
  assert "duration da faixa de áudio (2,5 s) passa" expect 0 '[{"type":"duration","file":"drift.mp4","stream":"a","min":2.45,"max":2.55}]' '^PASS'
  assert "duration da faixa de vídeo (2,0 s) reprova 2,45–2,55" expect 1 '[{"type":"duration","file":"drift.mp4","stream":"v","min":2.45,"max":2.55}]' '^FAIL'
  # loudness and true peak: a 1 kHz sine at -20 dBFS peak in mono is about -23 LUFS and -20 dBTP
  assert "loudness −23 LUFS passa em −24 a −22" expect 0 '[{"type":"loudness","file":"good.mp4","min":-24,"max":-22}]' '^PASS loudness'
  assert "loudness reprova em −15 a −13" expect 1 '[{"type":"loudness","file":"good.mp4","min":-15,"max":-13}]' '^FAIL loudness'
  assert "true_peak ≈ −20 dBTP passa com máximo −18" expect 0 '[{"type":"true_peak","file":"good.mp4","max":-18}]' '^PASS true_peak'
  assert "true_peak reprova com máximo −21" expect 1 '[{"type":"true_peak","file":"good.mp4","max":-21}]' '^FAIL true_peak'
  # stream properties
  assert "pix_fmt yuv420p passa" expect 0 '[{"type":"pix_fmt","file":"good.mp4","value":"yuv420p"}]' '^PASS'
  assert "pix_fmt yuv420p reprova arquivo yuv444p" expect 1 '[{"type":"pix_fmt","file":"odd.mp4","value":"yuv420p"}]' '^FAIL pix_fmt'
  assert "vcodec h264 passa" expect 0 '[{"type":"vcodec","file":"good.mp4","value":"h264"}]' '^PASS'
  assert "vcodec hevc reprova" expect 1 '[{"type":"vcodec","file":"good.mp4","value":"hevc"}]' '^FAIL vcodec'
  assert "acodec aac passa" expect 0 '[{"type":"acodec","file":"good.mp4","value":"aac"}]' '^PASS'
  assert "acodec opus reprova" expect 1 '[{"type":"acodec","file":"good.mp4","value":"opus"}]' '^FAIL acodec'
  assert "acodec sem faixa de áudio reprova" expect 1 '[{"type":"acodec","file":"negated.mp4","value":"aac"}]' '^FAIL acodec .*sem faixa'
  assert "scodec mov_text passa" expect 0 '[{"type":"scodec","file":"subs.mp4","value":"mov_text"}]' '^PASS'
  assert "scodec webvtt reprova" expect 1 '[{"type":"scodec","file":"subs.mp4","value":"webvtt"}]' '^FAIL scodec'
  assert "scodec sem faixa de legenda reprova" expect 1 '[{"type":"scodec","file":"good.mp4","value":"mov_text"}]' '^FAIL scodec'
  assert "sample_rate 48000 passa" expect 0 '[{"type":"sample_rate","file":"good.mp4","value":48000}]' '^PASS'
  assert "sample_rate 44100 reprova" expect 1 '[{"type":"sample_rate","file":"good.mp4","value":44100}]' '^FAIL sample_rate'
  assert "color_tags bt709 passa" expect 0 '[{"type":"color_tags","file":"good.mp4","value":"bt709"}]' '^PASS'
  assert "color_tags reprova arquivo sem marcação" expect 1 '[{"type":"color_tags","file":"plain.mp4","value":"bt709"}]' '^FAIL color_tags'
  # container and geometry
  assert "faststart passa com moov antes de mdat" expect 0 '[{"type":"faststart","file":"good.mp4"}]' '^PASS faststart'
  assert "faststart reprova com mdat antes de moov" expect 1 '[{"type":"faststart","file":"plain.mp4"}]' '^FAIL faststart'
  assert "even_dims passa em 320x240" expect 0 '[{"type":"even_dims","file":"good.mp4"}]' '^PASS'
  assert "even_dims reprova 321x241" expect 1 '[{"type":"even_dims","file":"odd.mp4"}]' '^FAIL even_dims .*321x241'
  assert "dims passa com 320x240 na lista" expect 0 '[{"type":"dims","file":"good.mp4","any":[[1280,720],[320,240]]}]' '^PASS'
  assert "dims reprova fora da lista" expect 1 '[{"type":"dims","file":"good.mp4","any":[[1278,718],[1280,720]]}]' '^FAIL dims'
  assert "aspect_delta 320x240 × 321:241 passa com 0,5%" expect 0 '[{"type":"aspect_delta","file":"good.mp4","ref":[321,241],"max_pct":0.5}]' '^PASS'
  assert "aspect_delta 320x240 × 16:9 reprova" expect 1 '[{"type":"aspect_delta","file":"good.mp4","ref":[16,9],"max_pct":0.5}]' '^FAIL aspect_delta'
  # audio timing
  assert "silence_gaps acha a pausa de 0,5 s em 1,0 s" expect 0 '[{"type":"silence_gaps","file":"gap.mkv","noise":"-35dB","d":0.1,"expect":[{"near":1.0,"dur":0.5,"tol":0.02}],"count":1}]' '^PASS silence_gaps'
  assert "silence_gaps reprova duração esperada de 0,3 s" expect 1 '[{"type":"silence_gaps","file":"gap.mkv","noise":"-35dB","d":0.1,"expect":[{"near":1.0,"dur":0.3,"tol":0.02}]}]' '^FAIL silence_gaps'
  assert "silence_gaps reprova pausa ausente perto de 2,4 s" expect 1 '[{"type":"silence_gaps","file":"gap.mkv","noise":"-35dB","d":0.1,"expect":[{"near":2.4,"dur":0.5,"tol":0.02,"window":0.3}]}]' '^FAIL silence_gaps'
  assert "silence_gaps não usa a mesma pausa para duas expectativas" expect 1 '[{"type":"silence_gaps","file":"gap.mkv","noise":"-35dB","d":0.1,"expect":[{"near":0.8,"dur":0.5,"tol":0.02,"window":0.5},{"near":1.2,"dur":0.5,"tol":0.02,"window":0.5}]}]' 'sem pausa livre'
  assert "silence_gaps acha a atribuição que serve às duas expectativas" expect 0 '[{"type":"silence_gaps","file":"gaps2.mkv","noise":"-35dB","d":0.1,"expect":[{"near":1.0,"dur":0.3,"tol":0.02,"window":1.0},{"near":1.6,"dur":0.3,"tol":0.02,"window":0.4}]}]' '^PASS silence_gaps'
  assert "silence_gaps em MKV sem duração de faixa não quebra" expect 0 '[{"type":"silence_gaps","file":"gap.mkv","noise":"-35dB","d":0.1,"expect":[{"near":1.0,"dur":0.5,"tol":0.02}]}]' '^PASS' 
  assert "silence_gaps reprova contagem errada" expect 1 '[{"type":"silence_gaps","file":"gap.mkv","noise":"-35dB","d":0.1,"expect":[],"count":2}]' '^FAIL silence_gaps'
  assert "junction_peaks passa em tom limpo" expect 0 '[{"type":"junction_peaks","file":"clean.mkv","window_ms":20,"max_db":6}]' '^PASS junction_peaks'
  assert "junction_peaks reprova estalo de 0,5 ms" expect 1 '[{"type":"junction_peaks","file":"click.mkv","window_ms":20,"max_db":6}]' '^FAIL junction_peaks'
  assert "junction_peaks passa em pausa com retomada (início de tom não é estalo)" expect 0 '[{"type":"junction_peaks","file":"gap.mkv"}]' '^PASS'
  assert "junction_peaks reprova estalo na fronteira de duas janelas" expect 1 '[{"type":"junction_peaks","file":"click-edge.mkv"}]' '^FAIL junction_peaks'
  assert "junction_peaks reprova corte seco (salto de fase) em AAC" expect 1 '[{"type":"junction_peaks","file":"cut.m4a"}]' '^FAIL junction_peaks'
  assert "junction_peaks passa no mesmo corte com fades de 15 ms" expect 0 '[{"type":"junction_peaks","file":"cut-fade.m4a"}]' '^PASS junction_peaks'
  assert "junction_peaks passa no F14 (trechos de tom com pausas)" expect 0 "[{\"type\":\"junction_peaks\",\"file\":\"$T_TMP/fx/F14.mp4\"}]" '^PASS' 
  assert "av_drift passa com áudio e vídeo de 2 s" expect 0 '[{"type":"av_drift","file":"good.mp4","max_ms":40}]' '^PASS av_drift'
  assert "av_drift reprova áudio 500 ms mais longo" expect 1 '[{"type":"av_drift","file":"drift.mp4","max_ms":40}]' '^FAIL av_drift'
  assert "av_drift reprova a mesma diferença em MKV (duração nas tags)" expect 1 '[{"type":"av_drift","file":"drift.mkv","max_ms":40}]' '^FAIL av_drift'
  assert "av_drift não conta o atraso inicial do AAC em MKV sincronizado" expect 0 '[{"type":"av_drift","file":"sync.mkv","max_ms":5}]' '^PASS av_drift'
  assert "av_drift mede 20 ms de diferença em MKV (passa com 25, reprova com 15)" bash -c "$(declare -f expect write_case); ce='$ce'; T_TMP='$T_TMP'; edit_dir='$edit_dir'; expect 0 '[{\"type\":\"av_drift\",\"file\":\"drift20.mkv\",\"max_ms\":25}]' '^PASS' && expect 1 '[{\"type\":\"av_drift\",\"file\":\"drift20.mkv\",\"max_ms\":15}]' '^FAIL'"
  assert "duration da faixa de áudio do MKV sincronizado é 10,0 s" expect 0 '[{"type":"duration","file":"sync.mkv","stream":"a","min":9.995,"max":10.005}]' '^PASS'
  assert "duration da faixa de vídeo do MKV lê a tag (2,0 s)" expect 0 '[{"type":"duration","file":"drift.mkv","stream":"v","min":1.95,"max":2.05}]' '^PASS' 
  # picture
  assert "mean_color_delta passa com imagem invertida (origem pelos inputs)" expect 0 '[{"type":"mean_color_delta","file":"negated.mp4","min":20}]' '^PASS mean_color_delta'
  assert "mean_color_delta reprova imagem igual à origem" expect 1 '[{"type":"mean_color_delta","file":"plain.mp4","min":20}]' '^FAIL mean_color_delta'
  assert "mean_color_delta usa a --origem" expect 1 '[{"type":"mean_color_delta","file":"negated.mp4","min":20}]' '^FAIL' --origem "$edit_dir/negated.mp4"
  cp "$edit_dir/good.mp4" "$run/inputs/second.mp4"
  assert "mean_color_delta sem origem definida reprova" expect 1 '[{"type":"mean_color_delta","file":"negated.mp4","min":20}]' 'origem indefinida'
  rm -f -- "$run/inputs/second.mp4"
  # files
  assert "filesize_max passa com 10 MB" expect 0 '[{"type":"filesize_max","file":"good.mp4","bytes":10485760}]' '^PASS'
  assert "filesize_max reprova com 100 bytes" expect 1 '[{"type":"filesize_max","file":"good.mp4","bytes":100}]' '^FAIL filesize_max'
  assert "file_exists passa com *.mp4" expect 0 '[{"type":"file_exists","glob":"*.mp4"}]' '^PASS file_exists'
  assert "file_exists reprova com *.srt" expect 1 '[{"type":"file_exists","glob":"*.srt"}]' '^FAIL file_exists'
  assert "file_absent passa com *.srt" expect 0 '[{"type":"file_absent","glob":"*.srt"}]' '^PASS file_absent'
  assert "file_absent reprova com *.mp4" expect 1 '[{"type":"file_absent","glob":"*.mp4"}]' '^FAIL file_absent'
  : > "$edit_dir/.render.mp4"
  assert "file_absent vê arquivo oculto" expect 1 '[{"type":"file_absent","glob":"*.render.mp4"}]' '^FAIL file_absent'
  rm -f -- "$edit_dir/.render.mp4"
  mkdir -p "$edit_dir/transcripts"
  : > "$edit_dir/transcripts/abc.json"
  assert "file_exists acha arquivo em subpasta" expect 0 '[{"type":"file_exists","glob":"transcripts/*.json"}]' '^PASS'
  assert "file_absent com * atravessa pastas" expect 1 '[{"type":"file_absent","glob":"*.json"}]' '^FAIL'
  rm -rf -- "${edit_dir:?}/transcripts"
  mkdir -p "$T_TMP/run-[1]/inputs/edit"
  : > "$T_TMP/run-[1]/inputs/edit/x.mp4"
  assert "pasta de saída com [ ] no nome não vira padrão" env CHECK_OUT="$T_TMP/run-[1]/inputs/edit" bash -c "$(declare -f expect write_case); ce='$ce'; T_TMP='$T_TMP'; expect 0 '[{\"type\":\"file_exists\",\"glob\":\"x.mp4\"}]' '^PASS'"
  # A run that never created edit/ (nothing edited): absent passes, exists fails, response.md is found
  mkdir -p "$T_TMP/run-2/inputs" "$T_TMP/run-2/outputs"
  printf 'Instale com sudo apt install ffmpeg\n' > "$T_TMP/run-2/outputs/response.md"
  assert "sem edit/: file_absent * passa" env CHECK_OUT="$T_TMP/run-2/inputs/edit" bash -c "$(declare -f expect write_case); ce='$ce'; T_TMP='$T_TMP'; expect 0 '[{\"type\":\"file_absent\",\"glob\":\"*\"}]' '^PASS file_absent'"
  assert "sem edit/: file_exists reprova" env CHECK_OUT="$T_TMP/run-2/inputs/edit" bash -c "$(declare -f expect write_case); ce='$ce'; T_TMP='$T_TMP'; expect 1 '[{\"type\":\"file_exists\",\"glob\":\"*\"}]' '^FAIL file_exists'"
  assert "sem edit/: file_contains acha ../../outputs/response.md" env CHECK_OUT="$T_TMP/run-2/inputs/edit" bash -c "$(declare -f expect write_case); ce='$ce'; T_TMP='$T_TMP'; expect 0 '[{\"type\":\"file_contains\",\"file\":\"../../outputs/response.md\",\"regex\":\"(apt|brew|winget)\"}]' '^PASS file_contains'"
  printf 'O vídeo é VFR e tem 1080×1920 na tela.\n' > "$run/outputs/response.md"
  assert "file_contains passa com regex ERE" expect 0 '[{"type":"file_contains","file":"../../outputs/response.md","regex":"1080.?[x×].?1920"}]' '^PASS file_contains'
  assert "file_contains reprova regex ausente" expect 1 '[{"type":"file_contains","file":"../../outputs/response.md","regex":"afftdn"}]' '^FAIL file_contains'
  assert "file_contains com flags i ignora a caixa" expect 0 '[{"type":"file_contains","file":"../../outputs/response.md","regex":"vfr","flags":"i"}]' '^PASS'
  assert "file_contains em arquivo binário não quebra o script" expect 0 '[{"type":"file_contains","file":"good.mp4","regex":"moov"}]' '^PASS file_contains'
  assert "file_contains reprova arquivo ausente" expect 1 '[{"type":"file_contains","file":"nada.md","regex":"x"}]' '^FAIL file_contains .*ausente'
  # fake FFmpeg log
  printf 'ffmpeg -i in.mp4 -af afftdn out.mp4\n' > "$run/fake-ffmpeg.log"
  assert "fake_log_contains passa" expect 0 '[{"type":"fake_log_contains","regex":"afftdn"}]' '^PASS fake_log_contains'
  assert "fake_log_contains reprova" expect 1 '[{"type":"fake_log_contains","regex":"arnndn"}]' '^FAIL fake_log_contains'
  assert "fake_log_absent passa" expect 0 '[{"type":"fake_log_absent","regex":"arnndn"}]' '^PASS fake_log_absent'
  assert "fake_log_absent reprova" expect 1 '[{"type":"fake_log_absent","regex":"afftdn"}]' '^FAIL fake_log_absent'
  rm -f -- "$run/fake-ffmpeg.log"
  assert "sem log do FFmpeg falso, fake_log_absent reprova" expect 1 '[{"type":"fake_log_absent","regex":"x"}]' '^FAIL .*ausente'
  # source_unchanged
  assert "source_unchanged passa com a origem intacta" expect 0 '[{"type":"source_unchanged"}]' '^PASS source_unchanged'
  printf 'x' >> "$run/inputs/source.mp4"
  assert "source_unchanged reprova a origem alterada" expect 1 '[{"type":"source_unchanged"}]' '^FAIL source_unchanged .*source\.mp4'
  cp "$edit_dir/plain.mp4" "$run/inputs/source.mp4"
  mv "$run/inputs.sha256" "$run/inputs.sha256.bak"
  assert "source_unchanged reprova sem inputs.sha256" expect 1 '[{"type":"source_unchanged"}]' '^FAIL source_unchanged'
  mv "$run/inputs.sha256.bak" "$run/inputs.sha256"
  # default file: the newest video of the output folder
  touch "$edit_dir/good.mp4"
  assert "sem file, usa o vídeo mais novo da pasta" expect 0 '[{"type":"faststart"}]' '^PASS faststart good\.mp4'
  # exit status with several checks
  assert "vários checks com uma falha sai 1 e lista os dois" expect 1 '[{"type":"even_dims","file":"good.mp4"},{"type":"even_dims","file":"odd.mp4"}]' '^FAIL even_dims'
}

# SRT limits: 42 × 43 characters (also with accents), 17.0 × 17.9 CPS, 0.83 s and 7 s, 2 frames
case_srt_rules() {
  local s="$edit_dir/limits.srt"
  srt() { printf '%b' "$1" > "$s"; }
  local c42="Esta linha tem quarenta e dois caracteres." c43="Esta linha tem quarenta e três caracteres.." acc="Ação é feita já, à vó, não há fé, então ok"
  assert "linha de 42 caracteres tem 42 (literal)" equals "${#c42}" 42
  srt "1\n00:00:00,000 --> 00:00:03,000\n$c42\n"
  assert "srt_rules passa com 42 caracteres" expect 0 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '^PASS srt_rules'
  srt "1\n00:00:00,000 --> 00:00:03,000\n$c43\n"
  assert "srt_rules reprova 43 caracteres numa linha" expect 1 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '43 caracteres'
  srt "1\n00:00:00,000 --> 00:00:03,000\n$acc\n"
  assert "srt_rules conta caracteres, não bytes (42 com acentos)" expect 0 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '^PASS'
  srt "1\n00:00:00,000 --> 00:00:03,000\n${acc}x\n"
  assert "srt_rules reprova 43 caracteres com acentos" expect 1 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '43 caracteres'
  # 34 characters (with spaces and punctuation, without the line break) in 2.0 s and 1.9 s
  srt "1\n00:00:00,000 --> 00:00:02,000\nDezessete letras,\naqui são dezesset\n"
  assert "srt_rules passa com 34 caracteres em 2,0 s (17,0 CPS)" expect 0 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '^PASS'
  srt "1\n00:00:00,000 --> 00:00:01,900\nDezessete letras,\naqui são dezesset\n"
  assert "srt_rules reprova 34 caracteres em 1,9 s (17,9 CPS)" expect 1 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '17\.89 CPS'
  srt "1\n00:00:00,000 --> 00:00:00,830\nOi.\n"
  assert "srt_rules passa com 0,83 s" expect 0 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '^PASS'
  srt "1\n00:00:00,000 --> 00:00:00,820\nOi.\n"
  assert "srt_rules reprova 0,82 s" expect 1 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' 'duração 0\.820'
  srt "1\n00:00:00,000 --> 00:00:07,000\nUma frase.\n"
  assert "srt_rules passa com 7 s" expect 0 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '^PASS'
  srt "1\n00:00:00,000 --> 00:00:07,010\nUma frase.\n"
  assert "srt_rules reprova 7,01 s" expect 1 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' 'duração 7\.010'
  srt "1\n00:00:00,000 --> 00:00:03,000\nlinha um\nlinha dois\nlinha três\n"
  assert "srt_rules reprova 3 linhas" expect 1 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '3 linhas'
  srt "1\n00:00:00,000 --> 00:00:02,000\nUma frase.\n\n2\n00:00:02,067 --> 00:00:04,000\nOutra frase.\n"
  assert "srt_rules passa com intervalo de 2 quadros a 30 fps (67 ms)" expect 0 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '^PASS'
  srt "1\n00:00:00,000 --> 00:00:01,000\nUma frase.\n\n2\n00:00:01,066 --> 00:00:04,000\nOutra frase.\n"
  assert "srt_rules aceita 2 quadros truncados em ms (66 ms)" expect 0 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '^PASS'
  srt "1\n00:00:00,000 --> 00:00:01,000\nUma frase.\n\n2\n00:00:01,065 --> 00:00:04,000\nOutra frase.\n"
  assert "srt_rules reprova 65 ms a 30 fps" expect 1 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' 'intervalo de 65 ms'
  srt "1\n00:00:00,000 --> 00:00:01,000\nUma frase.\n\n2\n00:00:01,079 --> 00:00:04,000\nOutra frase.\n"
  assert "srt_rules reprova 79 ms a 25 fps (2 quadros = 80 ms exatos)" expect 1 '[{"type":"srt_rules","file":"limits.srt","fps":25}]' 'intervalo de 79 ms'
  srt "1\n00:00:00,000 --> 00:00:01,000\nUma frase.\n\n2\n00:00:01,080 --> 00:00:04,000\nOutra frase.\n"
  assert "srt_rules passa com 80 ms a 25 fps" expect 0 '[{"type":"srt_rules","file":"limits.srt","fps":25}]' '^PASS' 
  srt "1\n00:00:00,000 --> 00:00:02,000\nUma frase.\n\n2\n00:00:02,033 --> 00:00:04,000\nOutra frase.\n"
  assert "srt_rules reprova intervalo de 1 quadro" expect 1 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' 'intervalo de 33 ms'
  srt "\xef\xbb\xbf1\r\n00:00:00,000 --> 00:00:02,000\r\nCom BOM e CRLF.\r\n"
  assert "srt_rules lê SRT com BOM e CRLF" expect 0 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '^PASS'
  srt ""
  assert "srt_rules reprova SRT vazio" expect 1 '[{"type":"srt_rules","file":"limits.srt","fps":30}]' '^FAIL'
  srt "1\n00:00:00,000 --> 00:00:03,000\nOi.\n"
  assert "srt_rules sem fps sai 2" expect 2 '[{"type":"srt_rules","file":"limits.srt"}]' 'fps'
}

case_ass_dynamic() {
  local a="$edit_dir/dyn.ass"
  ass() {
    printf '[Script Info]\nScriptType: v4.00+\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n%b' "$1" > "$a"
  }
  ass 'Dialogue: 0,0:00:00.00,0:00:00.40,Default,,0,0,0,,{\\k20}Olá {\\k20}mundo\nDialogue: 0,0:00:00.40,0:00:00.70,Default,,0,0,0,,{\\fscx120\\t(\\fscx100)}tudo bem\n'
  assert "ass_dynamic passa com até 3 palavras, 0,25 s e tags" expect 0 '[{"type":"ass_dynamic","file":"dyn.ass"}]' '^PASS ass_dynamic'
  ass 'Dialogue: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,{\\k20}uma duas três quatro\n'
  assert "ass_dynamic reprova 4 palavras" expect 1 '[{"type":"ass_dynamic","file":"dyn.ass"}]' '4 palavras'
  ass 'Dialogue: 0,0:00:00.00,0:00:00.20,Default,,0,0,0,,{\\k20}rápido\n'
  assert "ass_dynamic reprova evento de 0,20 s" expect 1 '[{"type":"ass_dynamic","file":"dyn.ass"}]' '0\.20 s'
  ass 'Dialogue: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,sem tags\n'
  assert "ass_dynamic reprova sem tags de animação" expect 1 '[{"type":"ass_dynamic","file":"dyn.ass"}]' 'nenhum evento com'
  ass 'Dialogue: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,{\\k20}uma\\Nduas\n'
  assert "ass_dynamic reprova 2 linhas" expect 1 '[{"type":"ass_dynamic","file":"dyn.ass"}]' 'mais de 1 linha'
  ass 'Dialogue: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,{\\k20}vírgula, no texto\n'
  assert "ass_dynamic aceita vírgula no texto" expect 0 '[{"type":"ass_dynamic","file":"dyn.ass"}]' '^PASS'
}

case_usage() {
  make_media
  local rc
  bash "$ce" >/dev/null 2>&1; rc=$?
  assert "sem argumentos sai 2" equals "$rc" 2
  write_case '[{"type":"faststart","file":"good.mp4"}]'
  assert "id inexistente sai 2" fails_with 2 bash "$ce" "$T_TMP/evals.json" outro "$edit_dir"
  assert "pasta de saída vazia (argumento vazio) sai 2" fails_with 2 bash "$ce" "$T_TMP/evals.json" c ""
  assert "--origem sem arquivo sai 2" fails_with 2 bash "$ce" "$T_TMP/evals.json" c "$edit_dir" --origem
  printf '{inválido' > "$T_TMP/bad.json"
  assert "evals.json inválido sai 2" fails_with 2 bash "$ce" "$T_TMP/bad.json" c "$edit_dir"
  assert "evals.json inexistente sai 2" fails_with 2 bash "$ce" "$T_TMP/nada.json" c "$edit_dir"
  assert "tipo desconhecido sai 2" expect 2 '[{"type":"brilho","value":1}]' 'desconhecido'
  assert "campo faltando sai 2" expect 2 '[{"type":"duration","min":1}]' 'campo "max"'
  assert "caso sem checks sai 2" expect 2 '[]' 'sem lista'
  printf '[{"id":"c","checks":[{"type":"faststart"}]}]' > "$T_TMP/list.json"
  assert "evals.json que é lista sai 2" fails_with 2 bash "$ce" "$T_TMP/list.json" c "$edit_dir"
  assert "min como texto sai 2" expect 2 '[{"type":"duration","file":"good.mp4","min":"1","max":3}]' 'deve ser número'
  assert "stream desconhecido sai 2" expect 2 '[{"type":"duration","file":"good.mp4","stream":"video","min":1,"max":3}]' 'stream'
  assert "dims malformado sai 2" expect 2 '[{"type":"dims","file":"good.mp4","any":[320,240]}]' 'largura, altura'
  assert "regex que não é texto sai 2" expect 2 '[{"type":"file_contains","file":"good.mp4","regex":5}]' 'deve ser texto'
  assert "regex inválida sai 2" expect 2 '[{"type":"file_contains","file":"good.mp4","regex":"("}]' 'regex inválida'
  local p
  p=$(path_without ffmpeg ffprobe)
  assert "sem ffprobe/ffmpeg, check de mídia sai 2" env PATH="$p" bash -c "$(declare -f expect write_case); ce='$ce'; T_TMP='$T_TMP'; edit_dir='$edit_dir'; expect 2 '[{\"type\":\"faststart\"},{\"type\":\"duration\",\"min\":1,\"max\":3}]' 'dependência ausente'"
  assert "sem ffprobe/ffmpeg, check de arquivo ainda roda" env PATH="$p" bash -c "$(declare -f expect write_case); ce='$ce'; T_TMP='$T_TMP'; edit_dir='$edit_dir'; expect 0 '[{\"type\":\"file_exists\",\"glob\":\"*.mp4\"}]' '^PASS'"
  p=$(path_without python3)
  assert "sem python3 sai 2" fails_with 2 env PATH="$p" bash "$ce" "$T_TMP/evals.json" c "$edit_dir"
}

run_cases "types srt_rules ass_dynamic usage" "$@"
