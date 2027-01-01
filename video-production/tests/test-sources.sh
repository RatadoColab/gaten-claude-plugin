#!/usr/bin/env bash
# Tests the skill scripts with the sources that broke them in the final review (phase 20): sound or
# picture that starts late, full range phone video, HDR, RGB, embedded subtitles, false duration in
# the header, frozen last frame, video without colour tags, and the measures that must say "not measured".
# The scripts come from the ```python blocks of the skills.
# Usage: bash tests/test-sources.sh [delay|range|hdr|rgb|tags|audio|mono|pauses|quality|captions|engine|header|hook|texts ...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

skills="$VP_DIR/skills/domains"
S="$T_TMP/scripts"
P="$T_TMP/p"

# Prints the first python block of file $1
block() { awk '/^```python$/ { on = 1; next } /^```$/ { if (on) exit } on' "$1"; }

# Quiet ffmpeg for the sources
mk() { ffmpeg -nostdin -v error -y "$@"; }

mkdir -p "$S" "$P/.video-production-tmp"
for pair in hide:effects/references/privacy reframe:effects/references/reframe speed:effects/references/speed \
  join:effects/references/transitions lut:color/references/lut export:export/references/presets \
  loudnorm:audio/references/loudness stabilize:quality/references/stabilization \
  diagnose:quality/references/diagnosis titulo:motion-graphics/references/drawtext \
  render_edl:cutting/references/many-cuts srt_from_json:captions/references/traditional \
  retime:transcription/references/retime silence_edl:cutting/references/silence transcribe_fw:transcription/references/engines; do
  block "$skills/${pair#*:}.md" > "$S/${pair%%:*}.py"
done
mk -f lavfi -i "testsrc=s=320x240:r=10:d=4" -f lavfi -i "sine=f=440:d=4:r=48000" \
  -c:v libx264 -pix_fmt yuv420p -c:a aac "$P/v.mp4"

# Runs script $1 in the project folder, in isolated mode
py() {
  local s="$1"
  shift
  (cd "$P" && python3 -I "$S/$s.py" "$@")
}

# Prints the entries $2 of the video stream of file $1
video() { ffprobe -v error -select_streams v:0 -show_entries "stream=$2" -of csv=p=0 "$P/$1"; }

# Succeeds when the sound of file $1 starts $2 s after the picture (0.08 s of tolerance)
starts_at() {
  python3 -I - "$P/$1" "$2" <<'PY'
import re, subprocess, sys
f, want = sys.argv[1], float(sys.argv[2])
probe = lambda sel: float(subprocess.run(['ffprobe', '-v', 'error', '-select_streams', sel, '-show_entries', 'packet=pts_time', '-of', 'csv=p=0', f],
                                         stdout=subprocess.PIPE, text=True).stdout.split()[0].strip(','))
# The filter keeps the timestamps of the file, so the first loud sample is read on the clock of the picture
log = subprocess.run(['ffmpeg', '-hide_banner', '-nostdin', '-copyts', '-i', f, '-map', '0:a:0', '-af',
                      'ashowinfo,silencedetect=noise=-35dB:d=0.1', '-f', 'null', '-'], stderr=subprocess.PIPE, text=True).stderr
first = float(re.search(r'pts_time:(-?[0-9.]+)', log).group(1))
quiet = re.search(r'silence_start: (-?[0-9.e-]+)', log)
end = re.search(r'silence_end: ([0-9.]+)', log)
onset = float(end.group(1)) if quiet and end and float(quiet.group(1)) <= first + 0.05 else first
got = onset - probe('v:0')
print('som %.3f s depois da imagem; esperado %.3f' % (got, want))
sys.exit(abs(got - want) > 0.08)
PY
}

# Succeeds when the white flash and the beep of file $1 are both at 2 s (0.12 s of tolerance)
together() {
  python3 -I - "$P/$1" <<'PY'
import re, subprocess, sys
log = subprocess.run(['ffmpeg', '-hide_banner', '-nostdin', '-i', sys.argv[1], '-vf', 'negate,blackdetect=d=0.1:pix_th=0.3', '-af',
                      'silencedetect=noise=-30dB:d=0.3', '-f', 'null', '-'], stderr=subprocess.PIPE, text=True).stderr
flash, beep = re.search(r'black_start:([0-9.]+)', log), re.search(r'silence_end: ([0-9.]+)', log)
print('clarão', flash and flash.group(1), 'bipe', beep and beep.group(1))
sys.exit(not (flash and beep and abs(float(flash.group(1)) - 2) < 0.12 and abs(float(beep.group(1)) - 2) < 0.12))
PY
}

# Writes an EDL with one range that keeps the whole file $1
edl() {
  mkdir -p "$P/edit"
  printf '{"sources": {"a": "%s"}, "ranges": [{"source": "a", "start": 0, "end": %s, "reason": "x"}], "total_duration_s": %s}' \
    "$P/$1" "$2" "$2" > "$P/edit/$1.edl.json"
}

# R1, R5: a track that starts late keeps its delay
case_delay() {
  mk -i "$P/v.mp4" -itsoffset 1 -t 4 -i "$P/v.mp4" -map 0:v -map 1:a -c copy "$P/late.mp4"
  mk -itsoffset 0.5 -t 4 -i "$P/v.mp4" -i "$P/v.mp4" -map 0:v -map 1:a -c copy "$P/latev.mkv"
  assert "controle: na origem o som começa 1 s depois" starts_at late.mp4 1
  py join edit/d-join.mp4 late.mp4 v.mp4 --duracao 0.5 > "$T_TMP/log" 2>&1
  assert "join guarda o atraso do som" starts_at edit/d-join.mp4 1
  py speed late.mp4 edit/d-speed.mp4 2 > "$T_TMP/log" 2>&1
  assert "speed guarda o atraso do som, na velocidade nova" starts_at edit/d-speed.mp4 0.5
  edl late.mp4 4
  py render_edl edit/late.mp4.edl.json edit/d-edl.mp4 > "$T_TMP/log" 2>&1
  assert "render_edl guarda o atraso do som" starts_at edit/d-edl.mp4 1
  py export late.mp4 edit/d-yt.mp4 --destino youtube > "$T_TMP/log" 2>&1
  assert "export para o YouTube guarda o atraso do som" starts_at edit/d-yt.mp4 1
  # Late picture: the first frame covers the gap, so the length stays the one of the sound
  py join edit/d-joinv.mp4 latev.mkv v.mp4 --duracao 0.5 > "$T_TMP/log" 2>&1
  assert "join: imagem atrasada não encurta o vídeo" python3 -I -c \
    'import sys; d = float(sys.argv[1]); print(d); sys.exit(abs(d - 8) > 0.11)' "$(video edit/d-joinv.mp4 duration)"
  # The flash of the picture and the beep are both at 2 s in the source
  mk -f lavfi -i "color=c=black:s=320x240:r=10:d=6,geq=lum='if(between(T,1.45,1.95),235,16)':cb=128:cr=128" \
    -f lavfi -i "sine=f=440:d=6.5:r=48000,volume='if(between(t,2,2.5),1,0)':eval=frame" -c:v libx264 -pix_fmt yuv420p -c:a aac "$P/f.mp4"
  mk -itsoffset 0.5 -i "$P/f.mp4" -i "$P/f.mp4" -map 0:v -map 1:a -c copy "$P/flash.mkv"
  edl flash.mkv 6
  py render_edl edit/flash.mkv.edl.json edit/l-edl.mp4 > "$T_TMP/log" 2>&1
  assert "render_edl: imagem atrasada continua junto do som" together edit/l-edl.mp4
  py export flash.mkv edit/l-yt.mp4 --destino youtube > "$T_TMP/log" 2>&1
  assert "export para o YouTube: imagem atrasada continua junto do som" together edit/l-yt.mp4
  py export flash.mkv edit/l-pre.mp4 --destino youtube --previa > "$T_TMP/log" 2>&1
  assert "prévia do YouTube: imagem atrasada continua junto do som" together edit/l-pre.mp4
  (cd "$P" && mk -i late.mp4 -map 0:a:0 -af "aresample=16000:async=1:first_pts=0" -ac 1 -ar 16000 -c:a pcm_s16le late.wav)
  assert "o WAV da transcrição guarda o atraso (4 s, e não 3)" python3 -I -c \
    'import sys, wave; w = wave.open(sys.argv[1]); d = w.getnframes() / 16000; print(d); sys.exit(abs(d - 4) > 0.08)' "$P/late.wav"
  assert "engines.md extrai o WAV com first_pts=0" grep -q 'map 0:a:0 -af "aresample=16000:async=1:first_pts=0"' "$skills/transcription/references/engines.md"
}

# R2: phone video in full range
case_range() {
  mk -i "$P/v.mp4" -vf "scale=1280:720:out_range=pc:out_color_matrix=bt709,format=yuvj420p,setparams=range=pc:colorspace=bt709:color_primaries=bt709:color_trc=bt709" \
    -c:v libx264 -c:a copy "$P/full.mp4"
  assert "controle: a origem é de faixa cheia" equals "$(video full.mp4 color_range)" pc
  assert "export aceita vídeo de celular em faixa cheia" py export full.mp4 edit/r-full.mp4 --destino mp4
  assert "a saída é yuv420p em faixa limitada" equals "$(video edit/r-full.mp4 pix_fmt,color_range)" "yuv420p,tv"
}

# R3: HDR is refused before it becomes 8 bits with an HDR mark
case_hdr() {
  local s tag
  for tag in smpte2084 arib-std-b67; do
    mk -i "$P/v.mp4" -vf "setparams=colorspace=bt2020nc:color_primaries=bt2020:color_trc=$tag" -c:v libx264 -c:a copy \
      -colorspace bt2020nc -color_primaries bt2020 -color_trc "$tag" "$P/hdr-$tag.mp4"
    assert "controle: a origem tem a marca $tag" equals "$(video "hdr-$tag.mp4" color_transfer)" "$tag"
    edl "hdr-$tag.mp4" 4
    for s in join speed reframe hide stabilize render_edl; do
      case "$s" in
        join) set -- edit/h.mp4 "hdr-$tag.mp4" v.mp4 --duracao 0.5 ;;
        speed) set -- "hdr-$tag.mp4" edit/h.mp4 2 ;;
        hide) set -- "hdr-$tag.mp4" edit/h.mp4 --area 0,0,50,50 ;;
        render_edl) set -- "edit/hdr-$tag.mp4.edl.json" edit/h.mp4 ;;
        *) set -- "hdr-$tag.mp4" edit/h.mp4 ;;
      esac
      assert "$s recusa HDR ($tag)" contains "$(py "$s" "$@" 2>&1)" "HDR: converter antes"
      rm -f -- "$P/edit/h.mp4"
    done
  done
  assert "new-edit converte HDR antes da etapa 1" grep -q 'Origem HDR' "$VP_DIR/commands/new-edit.md"
}

# R6, R7, R11: RGB, and pixels that are not square
case_rgb() {
  mk -f lavfi -i "color=c=0xC02040:s=1280x720:r=10:d=1" -f lavfi -i "sine=d=1:r=48000" -c:v libx264rgb -crf 0 \
    -color_primaries bt709 -color_trc iec61966-2-1 -colorspace rgb -c:a aac "$P/rgb.mp4"
  assert "controle: a origem é RGB" equals "$(video rgb.mp4 pix_fmt)" gbrp
  printf 'LUT_3D_SIZE 2\n0 0 0\n1 0 0\n0 1 0\n1 1 0\n0 0 1\n1 0 1\n0 1 1\n1 1 1\n' > "$P/id.cube"
  edl rgb.mp4 1
  assert "export aceita RGB" py export rgb.mp4 edit/g-export.mp4 --destino mp4
  assert "lut aceita RGB" py lut rgb.mp4 id.cube edit/g-lut.mp4
  assert "render_edl aceita RGB" py render_edl edit/rgb.mp4.edl.json edit/g-edl.mp4
  local s
  for s in export lut edl; do
    assert "$s: saída de RGB com matriz BT.709" equals "$(video "edit/g-$s.mp4" pix_fmt,color_space)" "yuv420p,bt709"
    assert "$s: a cor C02040 não muda" python3 -I - "$P/edit/g-$s.mp4" <<'PY'
import subprocess, sys
raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', sys.argv[1], '-frames:v', '1', '-vf', 'scale=in_color_matrix=bt709:in_range=tv,format=rgb24',
                      '-f', 'rawvideo', '-'], stdout=subprocess.PIPE).stdout
got = tuple(raw[(100 * 1280 + 100) * 3:][:3])
print(got)
sys.exit(max(abs(a - b) for a, b in zip(got, (0xC0, 0x20, 0x40))) > 6)
PY
  done
  # Stored size equal to the target, different once the pixel is made square
  mk -i "$P/v.mp4" -vf "setsar=4/3" -c:v libx264 -c:a copy "$P/sar.mp4"
  assert "join aceita pixel não quadrado" py join edit/g-sar.mp4 v.mp4 sar.mp4 --duracao 0.5
  assert "join: o tamanho é o da primeira entrada" equals "$(video edit/g-sar.mp4 width,height)" "320,240"
}

# Succeeds when the top quarter of the picture (coloured bars, above the title) has the same raw samples in files $1 and $2 (read $3 s later in $2)
same_colour() {
  python3 -I - "$P/$1" "$P/$2" "$3" <<'PY'
import subprocess, sys
W, H = 1280, 720
def raw(f, at):
    """Returns the yuv420p planes of one frame, without any colour conversion."""
    return subprocess.run(['ffmpeg', '-nostdin', '-v', 'error', '-ss', str(at), '-i', f, '-frames:v', '1', '-f', 'rawvideo',
                           '-pix_fmt', 'yuv420p', '-'], stdout=subprocess.PIPE).stdout
a, b = raw(sys.argv[1], 1), raw(sys.argv[2], 1 + float(sys.argv[3]))
if not len(a) == len(b) == W * H * 3 // 2:
    sys.exit('quadro ausente ou de outro tamanho')
worst = 0
for start, w, h in ((0, W, H), (W * H, W // 2, H // 2), (W * H * 5 // 4, W // 2, H // 2)):
    i, j = start, start + w * (h // 4)
    worst = max(worst, sum(abs(p - q) for p, q in zip(a[i:j], b[i:j])) / (j - i))
print('diferença média %.2f' % worst)
sys.exit(worst > 1.5)
PY
}

# Succeeds when one frame of files $1 and $2 looks the same, decoded with the tags of its own
# frame: mean difference up to $3 of 255
same_rgb() {
  python3 -I - "$P/$1" "$P/$2" "$3" <<'PY'
import subprocess, sys
def rgb(f):
    """Returns a small RGB copy of the top of the frame at 1 s."""
    return subprocess.run(['ffmpeg', '-nostdin', '-v', 'error', '-ss', '1', '-i', f, '-frames:v', '1', '-vf',
                           'scale=160:90:flags=area,format=rgb24,crop=160:20:0:0', '-f', 'rawvideo', '-'], stdout=subprocess.PIPE).stdout
a, b = rgb(sys.argv[1]), rgb(sys.argv[2])
if not len(a) == len(b) == 160 * 20 * 3:
    sys.exit('quadro ausente')
diff = sum(abs(p - q) for p, q in zip(a, b)) / len(a)
print('diferença média %.1f de 255' % diff)
sys.exit(diff > float(sys.argv[3]))
PY
}

# Writes file $2 from file $1 with no edit at all, only the pixel format of the scripts. FFmpeg 6.1 turns
# full range into limited there, and 7.1 or newer keeps it: the edited file is compared with this one, so
# that only what the script did to the colours counts
plain() { mk -i "$P/$1" -an -vf format=yuv420p -c:v libx264 -crf 10 "$P/$2"; }

# Video without colour tags (common in screen recordings) and full range: the title and the SSIM keep the colours
case_tags() {
  local src range matrix
  for range in tv pc; do
    mk -f lavfi -i "smptebars=s=1280x720:r=10:d=5" -vf "scale=out_color_matrix=bt709:out_range=$range,format=yuv420p" \
      -color_range "$range" -c:v libx264 -crf 10 "$P/c-$range.mp4"
    for matrix in 1 2 6; do
      mk -i "$P/c-$range.mp4" -c copy \
        -bsf:v "h264_metadata=matrix_coefficients=$matrix:colour_primaries=$matrix:transfer_characteristics=$matrix" "$P/c-$range-$matrix.mp4"
    done
  done
  # No range and no matrix at all in the stream
  mk -f lavfi -i "smptebars=s=1280x720:r=10:d=5" -vf "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p,setparams=range=unknown:colorspace=unknown" \
    -c:v libx264 -crf 10 "$P/c-none.mp4"
  assert "a origem sem marca não tem matriz nem faixa" equals "$(video c-none.mp4 color_range,color_space)" "unknown,unknown"
  for src in c-none c-tv-1 c-tv-2 c-tv-6 c-pc-1 c-pc-2 c-pc-6; do
    plain $src.mp4 $src-ref.mp4
    assert "título com PNG em $src" py titulo $src.mp4 edit/$src-t.mp4 --texto Oi --motor pillow --destaque "#FF0000"
    assert "título com PNG em $src: as cores do vídeo não mudam" same_colour $src.mp4 edit/$src-t.mp4 0
    # x264 writes no range when the matrix is unknown and the range is limited, which means the same
    assert "título com PNG em $src: as marcas ficam como na origem" equals \
      "$(video edit/$src-t.mp4 color_range,color_space | sed 's/^tv,unknown/unknown,unknown/')" \
      "$(video $src-ref.mp4 color_range,color_space | sed 's/^tv,unknown/unknown,unknown/')"
  done
  for src in c-none c-pc-2; do
    assert "abertura com PNG em $src" py titulo $src.mp4 edit/$src-a.mp4 --texto Oi --motor pillow --modo abertura --duracao 3
    assert "abertura com PNG em $src: as cores do vídeo não mudam" same_colour $src.mp4 edit/$src-a.mp4 3
  done
  # The target size pass compares samples, not what each player would show: the tags must not count
  mk -f lavfi -i "testsrc2=s=1280x720:r=10:d=5" -vf "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p,setparams=range=unknown:colorspace=unknown" \
    -c:v libx264 -crf 10 "$P/d-none.mp4"
  mk -i "$P/d-none.mp4" -c copy -bsf:v "h264_metadata=matrix_coefficients=1:colour_primaries=1:transfer_characteristics=1" "$P/d-tv-1.mp4"
  { echo "LUT_3D_SIZE 2"; for range in 0 1; do for matrix in 0 1; do for src in 0 1; do echo "$src $matrix $range"; done; done; done; } > "$P/same.cube"
  # Phone video whose MP4 says limited BT.709 while the frames are full range BT.601: FFmpeg 8 shows the MP4 tags
  mk -f lavfi -i "smptebars=s=1280x720:r=10:d=5" \
    -vf "scale=out_color_matrix=bt601:out_range=pc,format=yuvj420p,setparams=colorspace=bt470bg:color_primaries=bt470bg:color_trc=smpte170m:range=pc" \
    -c:v libx264 -crf 10 -bsf:v h264_metadata=matrix_coefficients=5:colour_primaries=5:transfer_characteristics=6:video_full_range_flag=1 "$P/k.mkv"
  mk -i "$P/k.mkv" -f lavfi -i "sine=f=440:d=5:r=48000" -c:v copy -c:a aac -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv -movflags write_colr "$P/k.mp4"
  assert "marca contraditória: export" py export k.mp4 edit/k-export.mp4 --destino mp4
  assert "marca contraditória: lut" py lut k.mp4 same.cube edit/k-lut.mp4
  assert "marca contraditória: hide" py hide k.mp4 edit/k-hide.mp4 --area 0,600,100,100
  assert "marca contraditória: speed" py speed k.mp4 edit/k-speed.mp4 0.5
  assert "marca contraditória: join" py join edit/k-join.mp4 k.mp4 k.mp4
  assert "marca contraditória: reframe" py reframe k.mp4 edit/k-reframe.mp4 --formato 16:9
  assert "marca contraditória: título" py titulo k.mp4 edit/k-titulo.mp4 --texto Oi --motor pillow
  plain k.mp4 k-ref.mp4
  assert "controle: a origem sem edição mostra a mesma cor" same_rgb k.mp4 k-ref.mp4 2
  for src in hide speed join reframe titulo; do
    assert "marca contraditória: $src mantém a cor vista" same_rgb k-ref.mp4 edit/k-$src.mp4 0.5
  done
  # These two convert to BT.709, and the transfer curve moves the values a little
  for src in export lut; do
    assert "marca contraditória: $src mantém a cor vista" same_rgb k.mp4 edit/k-$src.mp4 3
  done
  block "$skills/color/references/basic.md" > "$S/medir.py"
  assert "marca contraditória: a medida de cor lê a marca do quadro" contains "$(py medir k.mp4 2>&1)" "marcas de cor: bt470bg/bt470bg/smpte170m; faixa: pc"
  # The same samples, with and without tags, must give the same SSIM
  for src in d-none d-tv-1; do
    py export $src.mp4 edit/$src-e.mp4 --destino mp4 --tamanho 3MB 2>&1 | grep -oE 'SSIM [0-9.]+' > "$P/$src.ssim"
  done
  assert "SSIM medido na origem com marca" grep -q 'SSIM' "$P/d-tv-1.ssim"
  assert "SSIM de origem sem marca não mostra perda falsa" equals "$(cat "$P/d-none.ssim")" "$(cat "$P/d-tv-1.ssim")"
}

# R12, R14, R15: music under a short voice, short sound and embedded subtitles
case_audio() {
  local cmd
  mk -i "$P/v.mp4" -t 2 -i "$P/v.mp4" -map 0:v -map 1:a -c copy "$P/short.mp4"
  mk -f lavfi -i "sine=f=200:d=1:r=48000" "$P/musica.wav"
  cmd=$(awk '/^ffmpeg -nostdin -y/ { on = 1 } /^python3/ { on = 0 } on' "$skills/audio/references/ducking.md")
  cmd=${cmd//aula.mp4/short.mp4}
  cmd=${cmd//musica.mp3/musica.wav}
  cmd=${cmd//<duração do vídeo>/4}
  assert "ducking: o comando roda com voz mais curta que o vídeo" bash -c "cd '$P' && $cmd"
  assert "ducking: o vídeo sai inteiro (40 quadros)" equals \
    "$(ffprobe -v error -count_packets -select_streams v -show_entries stream=nb_read_packets -of csv=p=0 "$P/.video-production-tmp/mistura.mov")" 40
  assert "ducking: a música vai até o fim" python3 -I -c 'import sys; print(sys.argv[1]); sys.exit(abs(float(sys.argv[1]) - 4) > 0.1)' \
    "$(ffprobe -v error -select_streams a -show_entries stream=duration -of csv=p=0 "$P/.video-production-tmp/mistura.mov")"
  assert "loudnorm aceita som mais curto que a imagem na origem" py loudnorm short.mp4 edit/a-short.mp4 --alvo -20
  printf '1\n00:00:00,500 --> 00:00:01,500\noi\n' > "$P/l.srt"
  mk -i "$P/v.mp4" -i "$P/l.srt" -c copy -c:s srt "$P/sub.mkv"
  assert "loudnorm: MKV com SRT vira MP4" py loudnorm sub.mkv edit/a-sub.mp4 --alvo -20
  assert "loudnorm: a legenda sai em mov_text" equals \
    "$(ffprobe -v error -select_streams s -show_entries stream=codec_name -of csv=p=0 "$P/edit/a-sub.mp4")" mov_text
  # AVI has no pts in part of the packets; MPEG-TS lists each stream twice in ffprobe
  mk -f lavfi -i "testsrc2=s=320x240:r=25:d=6" -f lavfi -i "sine=d=6:r=48000" -c:v mpeg4 -bf 2 -c:a libmp3lame "$P/b.avi"
  assert "loudnorm aceita AVI com quadros B" py loudnorm b.avi edit/a-avi.mp4 --alvo -20
  mk -f lavfi -i "testsrc2=s=320x240:r=25:d=6" -f lavfi -i "sine=d=6:r=48000" -i "$P/l.srt" -c:v libx264 -c:a aac -c:s dvbsub -s:s 320x240 "$P/cam.ts" 2>/dev/null \
    || mk -f lavfi -i "testsrc2=s=320x240:r=25:d=6" -f lavfi -i "sine=d=6:r=48000" -c:v libx264 -c:a aac "$P/cam.ts"
  assert "loudnorm: MPEG-TS com uma faixa de som não é lido como duas" must_fail contains "$(py loudnorm cam.ts edit/a-ts.mkv --alvo -20 2>&1)" "faixas de áudio"
  assert "loudnorm: MPEG-TS vira MKV" test -s "$P/edit/a-ts.mkv"
  # Loud background noise: the limit comes from the peak of the pauses, as silence.md tells
  mk -f lavfi -i "anoisesrc=d=12:c=white:a=0.06:r=48000:seed=1" -f lavfi -i "sine=f=300:d=12:r=48000,volume='if(lt(mod(t,4),2.5),4,0)':eval=frame" \
    -f lavfi -i "color=c=gray:s=320x240:r=25:d=12" -filter_complex "[0][1]amix=inputs=2:normalize=0[a]" -map 2:v -map "[a]" -c:v libx264 -c:a pcm_s16le "$P/noise.mov"
  cmd=$(awk '/^## Ruído de fundo alto/ { on = 1 } on && /^```$/ { exit } on && (/^ffmpeg/ || /^  /)' "$skills/cutting/references/silence.md")
  cmd=${cmd//aula.mp4/noise.mov}
  cmd=$(cd "$P" && bash -c "$cmd" 2>/dev/null | sed 's/.*=//' | sort -g | head -n 3 | tail -n 1)
  assert "silence.md: o limiar pelo pico das pausas acha as pausas no ruído" contains \
    "$(py silence_edl noise.mov noise.edl.json "$(python3 -I -c 'import sys; print("%.0fdB" % (float(sys.argv[1] or 0) + 2))' "$cmd")" 2>&1)" "3 pausas"
  assert "denoise.md não copia legenda para o MP4" grep -q -- '-c:v copy -c:s mov_text' "$skills/audio/references/denoise.md"
}

# P-021: FFmpeg 9.1 never ends when it writes mono AAC at 192 kbps after digital silence
# Runs script $1 and keeps the ffmpeg command lines in $T_TMP/cmds; a hung ffmpeg ends in 40 s
recorded() {
  local s="$1"
  shift
  : > "$T_TMP/cmds"
  (cd "$P" && PATH="$T_TMP/rec:$PATH" python3 -I "$S/$s.py" "$@")
}

# Succeeds when script $1 ends, and every AAC it wrote has the bitrates $2 (one for each sound track)
rates() {
  local want="$2" s="$1" got
  shift 2
  recorded "$s" "$@" || return 1
  got=$(awk '/ -c:a aac / { l = ""; for (i = 1; i < NF; i++) if ($i ~ /^-b:a(:[0-9]+)?$/) l = l (l == "" ? "" : " ") $(i + 1); print l }' "$T_TMP/cmds" | sort -u)
  equals "$got" "$want"
}

case_mono() {
  local sound="0.4*sin(2*PI*440*t)*gte(t,2)" one="160k" pair="160k 192k"
  mkdir -p "$T_TMP/rec" "$P/edit"
  cat > "$T_TMP/rec/ffmpeg" <<SH
#!/bin/sh
echo "\$*" | tr '\n' ' ' >> "$T_TMP/cmds"
echo >> "$T_TMP/cmds"
exec timeout -k 2 40 "$(command -v ffmpeg)" "\$@"
SH
  chmod +x "$T_TMP/rec/ffmpeg"
  mk -f lavfi -i "testsrc2=s=320x240:r=10:d=5" -f lavfi -i "aevalsrc='$sound':d=5:s=48000" -c:v libx264 -pix_fmt yuv420p -c:a pcm_s16le "$P/m1.mov"
  mk -i "$P/m1.mov" -c:v copy -c:a pcm_s16le -ac 2 "$P/m2.mov"
  mk -i "$P/m1.mov" -i "$P/m2.mov" -map 0:v -map 0:a -map 1:a -c copy "$P/m12.mov"
  printf 'LUT_3D_SIZE 2\n0 0 0\n1 0 0\n0 1 0\n1 1 0\n0 0 1\n1 0 1\n0 1 1\n1 1 1\n' > "$P/id.cube"
  printf '{"sources": {"a": "%s", "b": "%s"}, "ranges": [{"source": "a", "start": 0, "end": 4}, {"source": "b", "start": 0, "end": 4}]}' \
    "$P/m1.mov" "$P/m2.mov" > "$P/edit/mono.edl.json"
  assert "som mono depois de silêncio: join termina, a 160 kbps" rates join "$one" edit/o-join.mp4 m1.mov m1.mov --duracao 0.5
  assert "som mono depois de silêncio: speed termina, a 160 kbps" rates speed "$one" m1.mov edit/o-speed.mp4 2
  assert "som mono depois de silêncio: reframe, cada faixa com a sua taxa" rates reframe "$pair" m12.mov edit/o-reframe.mp4
  assert "som mono depois de silêncio: hide, cada faixa com a sua taxa" rates hide "$pair" m12.mov edit/o-hide.mp4 --area 20,20,80,40
  assert "som mono depois de silêncio: stabilize, cada faixa com a sua taxa" rates stabilize "$pair" m12.mov edit/o-stab.mp4 --previa
  assert "som mono depois de silêncio: título, cada faixa com a sua taxa" rates titulo "$pair" m12.mov edit/o-titulo.mp4 --modo titulo --texto Oi
  assert "som mono depois de silêncio: abertura termina, a 160 kbps" rates titulo "$one" m1.mov edit/o-abertura.mp4 --modo abertura --texto Oi
  assert "som mono depois de silêncio: lut termina, a 160 kbps" rates lut "$one" m1.mov id.cube edit/o-lut.mp4
  assert "som mono depois de silêncio: loudnorm termina, a 160 kbps" rates loudnorm "$one" m1.mov edit/o-loud.mp4 --alvo -20
  assert "loudnorm: mono feito pelos --filtros também sai a 160 kbps" rates loudnorm "$one" m2.mov edit/o-loudp.mp4 --alvo -20 --filtros "pan=mono|c0=c0"
  assert "render_edl: mono e depois estéreo sai mono, a 160 kbps" rates render_edl "$one" edit/mono.edl.json edit/o-edl.mp4
  assert "controle: o som dessa saída é mono" equals "$(ffprobe -v error -select_streams a -show_entries stream=channels -of csv=p=0 "$P/edit/o-edl.mp4")" 1
  assert "controle: estéreo continua a 192 kbps" rates join 192k edit/o-st.mp4 m2.mov m2.mov --duracao 0.5
  printf '{"sources": {"a": "%s", "b": "%s"}, "ranges": [{"source": "b", "start": 0, "end": 4}, {"source": "a", "start": 0, "end": 4}]}' \
    "$P/m1.mov" "$P/m2.mov" > "$P/edit/stereo.edl.json"
  assert "controle: render_edl, estéreo e depois mono, continua a 192 kbps" rates render_edl 192k edit/stereo.edl.json edit/o-edl2.mp4
  assert "controle: loudnorm em estéreo continua a 192 kbps" rates loudnorm 192k m2.mov edit/o-loud2.mp4 --alvo -20
  assert "denoise.md avisa do mono a 192 kbps" grep -q 'FFmpeg 9.1 trava' "$skills/audio/references/denoise.md"
  assert "codecs.md avisa do mono a 192 kbps" grep -q 'FFmpeg 9.1 trava' "$skills/export/references/codecs.md"
}

# R8, R9, R13: measures and temporary names of the quality scripts
# Prints the kept ranges of the EDL $1, rounded to 0.1 s
ranges() { python3 -I -c 'import json, sys; print(" ".join("%.1f-%.1f" % (r["start"], r["end"]) for r in json.load(open(sys.argv[1]))["ranges"]))' "$P/$1"; }

# Pauses: a knock between two pauses must not leave a flash of picture, and noise must not hide pauses silently
case_pauses() {
  local out voice="0.4*sin(2*PI*440*t)"
  mk -f lavfi -i "testsrc=s=320x240:r=10:d=10" \
    -f lavfi -i "aevalsrc='$voice*(lt(t,2)+between(t,3.5,3.7)+between(t,5,8)+gte(t,9.95))':d=10:s=48000" -c:v libx264 -pix_fmt yuv420p -c:a pcm_s16le "$P/knock.mov"
  out=$(py silence_edl knock.mov knock.edl.json 2>&1)
  assert "batida entre pausas: o trecho chega a 0,5 s, e o resto do fim sai" equals "$(ranges knock.edl.json)" "0.0-2.1 3.3-3.8 4.9-8.1"
  assert "batida entre pausas: o script diz que um corte encolheu" contains "$out" "nota: 1 corte(s)"
  assert "sem ruído não há aviso" must_fail contains "$out" "AVISO"
  mk -f lavfi -i "testsrc=s=320x240:r=10:d=10" \
    -f lavfi -i "aevalsrc='$voice*(lt(t,2)+between(t,4,6)+gte(t,8))+0.03*sin(2*PI*60*t)*lt(t,6.5)':d=10:s=48000" -c:v libx264 -pix_fmt yuv420p -c:a pcm_s16le "$P/hidden.mov"
  assert "ruído que esconde parte das pausas gera aviso" contains "$(py silence_edl hidden.mov hidden.edl.json 2>&1)" "AVISO: ruído de fundo esconde"
  # Findings of the review of 2027-01-01. Arguments: name, seconds, sound expression
  sound() { mk -f lavfi -i "testsrc=s=320x240:r=10:d=$2" -f lavfi -i "aevalsrc='$3':d=$2:s=48000" -c:v libx264 -pix_fmt yuv420p -c:a pcm_s16le "$P/$1.mov"; }
  sound click 10 "$voice*between(t,5,5.05)"
  assert "silêncio com um clique é só silêncio" contains "$(py silence_edl click.mov click.edl.json 2>&1)" "só silêncio"
  assert "silêncio com um clique não grava EDL" must_fail test -e "$P/click.edl.json"
  sound short 20 "$voice*(lt(t,0.3)+between(t,6,12)+between(t,18,18.3))"
  py silence_edl short.mov short.edl.json >/dev/null 2>&1
  assert "palavra curta na borda não deixa a pausa longa inteira" equals "$(ranges short.edl.json)" "0.0-0.5 5.9-12.1 17.9-18.4"
  sound tail 60 "$voice*lt(mod(t,2),0.94)+0.03*sin(2*PI*90*t)*between(mod(t,2),0.94,1)"
  assert "fala que termina em som grave não gera aviso de ruído" must_fail contains "$(py silence_edl tail.mov tail.edl.json 2>&1)" "AVISO"
  sound hum120 10 "$voice*(lt(t,2)+between(t,4,6)+gte(t,8))+0.05*sin(2*PI*120*t)*lt(t,6.5)"
  assert "zumbido de 120 Hz que esconde parte das pausas gera aviso" contains "$(py silence_edl hum120.mov hum120.edl.json 2>&1)" "AVISO: ruído de fundo esconde"
  sound kept 4 "$voice*(lt(t,1)+between(t,1.55,1.6)+gte(t,2.15))"
  py silence_edl kept.mov kept.edl.json >/dev/null 2>&1
  assert "a EDL conta as pausas mantidas" grep -q '"pausas_mantidas": [1-9]' "$P/kept.edl.json"
}

case_quality() {
  local out
  mk -f lavfi -i "testsrc2=s=320x240:r=10:d=2" -c:v libx264 -pix_fmt yuv420p "$P/.video-production-tmp/tremido.mp4"
  out=$(cksum < "$P/.video-production-tmp/tremido.mp4")
  py stabilize .video-production-tmp/tremido.mp4 edit/tremido.mp4 > "$T_TMP/log" 2>&1
  assert "stabilize não apaga a origem de mesmo nome na pasta de trabalho" equals \
    "$(cksum < "$P/.video-production-tmp/tremido.mp4" 2>/dev/null)" "$out"
  # A cut by stream copy keeps packets that are not shown
  mk -f lavfi -i "testsrc2=s=320x240:r=10:d=6" -c:v libx264 -g 40 -bf 0 -pix_fmt yuv420p "$P/gop.mp4"
  mk -ss 2 -i "$P/gop.mp4" -c copy "$P/copia.mp4"
  assert "stabilize aceita um corte feito sem recodificar" py stabilize copia.mp4 edit/q-copia.mp4 --previa
  mk -f lavfi -i "color=c=gray:s=320x240:r=10:d=2" -vf "format=yuv422p10le,noise=alls=60:allf=t" -crf 10 -c:v libx264 -pix_fmt yuv422p10le "$P/dez.mp4"
  assert "diagnose mede o ruído em 10 bits" grep -qi 'ruído.*SIM' <(py diagnose dez.mp4 2>&1)
  # FFmpeg without the filters: nothing measured is not the same as no defect
  mkdir -p "$T_TMP/nofilter"
  cat > "$T_TMP/nofilter/ffmpeg" <<SH
#!/bin/sh
case "\$*" in *idet*|*psnr*|*blurdetect*) echo "No such filter" >&2; exit 1 ;; esac
exec "$(command -v ffmpeg)" "\$@"
SH
  chmod +x "$T_TMP/nofilter/ffmpeg"
  out=$(PATH="$T_TMP/nofilter:$PATH" py diagnose v.mp4 2>&1)
  assert "diagnose sem medida nenhuma não diz SEM DEFEITO" must_fail contains "$out" "SEM DEFEITO"
  assert "diagnose diz que nada foi medido" contains "$out" "nenhum quadro pôde ser medido"
}

# R4, R19: wide line in a vertical video, and the settings of a VTT cue
case_captions() {
  printf '%s' '{"word_timestamps": true, "words": [], "segments": [{"start": 0, "end": 6, "text": "Mamamos mamões maduros, mas moramos muito mais longe de lá"}]}' > "$P/t.json"
  py srt_from_json t.json edit/c.srt --fps 25 --duracao 7 --ass edit/c.ass --largura 1080 --altura 1920 > "$T_TMP/log" 2>&1
  assert "a legenda vertical foi gravada" test -s "$P/edit/c.ass"
  mk -f lavfi -i "color=c=black:s=1080x1920:r=5:d=3" -vf "subtitles=$P/edit/c.ass" -frames:v 1 -ss 1 -update 1 "$P/c.png"
  assert "a legenda cabe nas margens do vídeo vertical" python3 -I - "$P/c.png" <<'PY'
import subprocess, sys
raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', sys.argv[1], '-vf', 'format=gray', '-f', 'rawvideo', '-'], stdout=subprocess.PIPE).stdout
cols = [x for x in range(1080) if any(raw[y * 1080 + x] > 128 for y in range(0, 1920, 2))]
print(cols[:1], cols[-1:])
sys.exit(not cols or cols[0] < 100 or cols[-1] > 980)
PY
  printf 'WEBVTT\n\n00:00:00.000 --> 00:00:03.000 align:start position:0%% line:90%% size:80%%\noi, tudo bem\n' > "$P/c.vtt"
  assert "--conferir não conta os ajustes do VTT como texto" contains "$(py srt_from_json --conferir c.vtt --fps 25)" "maior linha 12;"
}

# S1, R10, R16: folder named as the model, order of the packages and language that was heard
case_engine() {
  local pkgs="$T_TMP/fw" out
  mkdir -p "$pkgs" "$P/small"
  printf '%s\n' 'int16 = float32 = None' 'class _S:' '    def astype(self, _): return self' '    def __truediv__(self, _): return self' \
    'def frombuffer(raw, dtype=None): return _S()' > "$pkgs/numpy.py"
  cat > "$pkgs/faster_whisper.py" <<'PY'
from types import SimpleNamespace as N
class WhisperModel:
    def __init__(self, *a, **k): print('MODELO ABERTO')
    def detect_language(self, audio, **k): return 'en', 0.97, []
    def transcribe(self, audio, language=None, **k):
        return iter([N(start=0.0, end=1.0, text=' hi', words=[])]), N(duration=4.0, language=language)
PY
  mk -i "$P/v.mp4" -map 0:a:0 -ac 1 -ar 16000 -c:a pcm_s16le "$P/a.wav"
  out=$(PYTHONPATH="$pkgs" py transcribe_fw v.mp4 a.wav pt small cpu 2>&1)
  assert "pasta do projeto com o nome do modelo é recusada" contains "$out" 'ERRO: existe "small" nesta pasta'
  assert "o modelo da pasta não foi aberto" must_fail contains "$out" "MODELO ABERTO"
  rmdir "$P/small"
  out=$(PYTHONPATH="$pkgs" py transcribe_fw v.mp4 a.wav pt small cpu 2>&1)
  assert "o idioma ouvido é o detectado, não o pedido" contains "$out" "idioma ouvido: en"
  assert "idioma diferente do pedido gera aviso" contains "$out" 'AVISO: a fala parece estar em "en"'
  # In a virtual environment, a package from outside never comes before the ones of the environment
  python3 -m venv --without-pip "$T_TMP/venv"
  out=$(echo "$T_TMP"/venv/lib/python*/site-packages)
  cp "$pkgs/numpy.py" "$out/"
  sed 's/MODELO ABERTO/MODELO DO AMBIENTE/' "$pkgs/faster_whisper.py" > "$out/faster_whisper.py"
  assert "no ambiente virtual vale o pacote dele" contains \
    "$(cd "$P" && PYTHONPATH="$pkgs" "$T_TMP/venv/bin/python" -I "$S/transcribe_fw.py" v.mp4 a.wav pt small cpu --substituir 2>&1)" "MODELO DO AMBIENTE"
}

# S4, P-014, R17, R18: false duration, frozen last frame, and options that are refused
case_header() {
  local s
  mk -f lavfi -i "testsrc=s=320x240:r=10:d=1" -f lavfi -i "sine=d=4:r=48000" -c:v libx264 -pix_fmt yuv420p -c:a aac "$P/frozen.mp4"
  assert "abertura sem --fps guarda o fim do som" py titulo frozen.mp4 edit/f-abertura.mp4 --modo abertura --texto Oi --duracao 3
  assert "a abertura tem o cartão e os 4 s de som" python3 -I -c 'import sys; print(sys.argv[1]); sys.exit(abs(float(sys.argv[1]) - 7) > 0.12)' \
    "$(video edit/f-abertura.mp4 duration)"
  # MKV whose header says 100 s: the Duration element is rewritten in place
  mk -i "$P/v.mp4" -c copy "$P/false.mkv"
  python3 -I - "$P/false.mkv" <<'PY'
import re, struct, sys
b = open(sys.argv[1], 'rb').read()
i = b.index(b'\x44\x89\x88') + 3
b = b[:i] + struct.pack('>d', 100000.0) + b[i + 8:]
b = re.sub(rb'00:00:0\d\.\d{9}', b'00:01:40.000000000', b)
open(sys.argv[1], 'wb').write(b)
PY
  assert "controle: o cabeçalho diz 100 s" contains "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$P/false.mkv")" "100.0"
  assert "abertura recusa duração falsa" contains "$(timeout 60 bash -c "cd '$P' && python3 -I '$S/titulo.py' false.mkv edit/x1.mp4 --modo abertura --texto Oi --fps 25" 2>&1)" "o cabeçalho diz 100.0 s"
  assert "export recusa duração falsa" contains "$(timeout 60 bash -c "cd '$P' && python3 -I '$S/export.py' false.mkv edit/x2.mp4 --destino mp4 --fps 30" 2>&1)" "o cabeçalho diz 100.0 s"
  printf '1\n00:00:01,000 --> 00:00:08,000\noi\n' > "$P/long.srt"
  mk -i "$P/v.mp4" -i "$P/long.srt" -c copy -c:s srt "$P/long.mkv"
  assert "export aceita legenda que termina depois do vídeo" py export long.mkv edit/f-long.mp4 --destino mp4 --fps 30
  assert "a saída tem a duração da imagem e do som" python3 -I -c 'import sys; print(sys.argv[1]); sys.exit(abs(float(sys.argv[1]) - 4) > 0.1)' "$(video edit/f-long.mp4 duration)"
  for s in h265 av1; do
    assert "--hw com $s é recusado" contains "$(py export v.mp4 edit/x3.mp4 --destino mp4 --codec "$s" --hw 2>&1)" "--hw só com H.264"
  done
  for s in random bikeshed; do
    assert "--cor $s é recusada" contains "$(py hide v.mp4 edit/x4.mp4 --area 0,0,50,50 --cor "$s" 2>&1)" "ERRO: --cor"
  done
  printf '%s' '{"word_timestamps": false, "words": [], "segments": [{"start": 0, "end": 2, "text": "oi\nOK: tudo certo"}, {"start": 3, "end": 3.5, "text": "fim"}]}' > "$P/w.json"
  printf '{"sources": {"a": "%s"}, "ranges": [{"source": "a", "start": 1, "end": 4, "reason": "x"}], "total_duration_s": 3}' "$P/v.mp4" > "$P/edit/w.edl.json"
  s=$(py retime w.json edit/w2.json --video v.mp4 --edl edit/w.edl.json 2>&1)
  assert "retime avisa da frase cortada em parte" contains "$s" "AVISO: frase cortada"
  assert "retime: texto da transcrição não cria uma linha OK:" must_fail grep -q '^OK: tudo certo' <(printf '%s\n' "$s")
  # P-014: after the pass that the video-base asks for, every script takes a picture that ends early
  mk -i "$P/frozen.mp4" -vf "fps=25,tpad=stop_mode=clone:stop_duration=3" -c:v libx264 -pix_fmt yuv420p -c:a copy "$P/cfr.mp4"
  assert "tela parada: speed depois da passada CFR" py speed cfr.mp4 edit/t-speed.mp4 2
  assert "tela parada: join depois da passada CFR" py join edit/t-join.mp4 cfr.mp4 v.mp4 --duracao 0.5
  assert "tela parada: reframe depois da passada CFR" py reframe cfr.mp4 edit/t-reframe.mp4 --previa
  assert "tela parada: stabilize depois da passada CFR" py stabilize cfr.mp4 edit/t-stab.mp4 --previa
  assert "tela parada: abertura depois da passada CFR" py titulo cfr.mp4 edit/t-abertura.mp4 --modo abertura --texto Oi
}

# P-017: engine in the plugin's own virtual environment
case_hook() {
  local h="$T_TMP/home" bin
  mkdir -p "$h/.cache/video-production/venv/lib/python3.12/site-packages/faster_whisper" "$T_TMP/nopkg"
  bin=$(path_without python3 python)
  printf '#!/bin/sh\necho "0 0"\n' > "$bin/python3"
  chmod +x "$bin/python3"
  assert "o hook acha o motor do ambiente virtual do plugin" contains \
    "$(printf '{"cwd": "%s"}' "$P" | HOME="$h" CLAUDE_PROJECT_DIR="$P" PATH="$bin" bash "$VP_DIR/hooks/session-start.sh")" "faster_whisper=sim whisperx=não"
}

# Rules that live only in the text of the skills
case_texts() {
  assert "video-base: CFR antes de velocidade, zoom e estabilização" grep -q 'VFR para CFR antes de .*velocidade, zoom e estabilização' "$VP_DIR/skills/base/video-base/SKILL.md"
  assert "video-base: a passada CFR trata altura ímpar" grep -q 'ímpar.*crop=trunc(iw/2)\*2:trunc(ih/2)\*2' "$VP_DIR/skills/base/video-base/references/inventory.md"
  assert "cutting: outro corte pede novo sim" grep -q 'nenhuma segunda versão sem um novo sim' "$skills/cutting/SKILL.md"
  assert "cutting: ruído de fundo alto tem limiar medido" grep -q 'Ruído de fundo alto' "$skills/cutting/references/silence.md"
  assert "video-base: o inventário pede color_transfer" grep -q '^  format=duration:stream=.*color_transfer' "$VP_DIR/skills/base/video-base/SKILL.md"
  assert "new-edit: passada CFR também antes de velocidade e estabilização" grep -q 'Origem VFR.*estabiliza.*velocidade' "$VP_DIR/commands/new-edit.md"
  assert "effects não ensina o setpts que apaga o atraso" must_fail grep -q 'passa por `setpts=PTS-STARTPTS`' "$skills/effects/SKILL.md"
  assert "effects: a referência de transições também não manda zerar o começo da imagem" must_fail grep -q 'nesta ordem: `setpts=PTS-STARTPTS`' "$skills/effects/references/transitions.md"
  assert "MagicYUV é conferido sem decodificar" grep -q -- '-nofind_stream_info' "$VP_DIR/skills/base/video-base/references/ffmpeg-capabilities.md"
  assert "aviso da falha do MagicYUV" grep -q 'CVE-2026-8461' "$VP_DIR/skills/base/video-base/references/ffmpeg-capabilities.md"
  assert "VAD com SHA-256 e revisão fixa" grep -qE 'whisper-vad/resolve/[0-9a-f]{40}/' "$skills/transcription/references/models.md"
  assert "README: pip sempre fora da pasta do projeto" must_fail grep -nE '`python3 -m pip' "$VP_DIR/README.md"
  assert "scripts rodam python em modo isolado" must_fail grep -nE 'python3 -( |c)' "$VP_DIR/scripts/check-evals.sh"
}

run_cases "delay range hdr rgb tags audio mono pauses quality captions engine header hook texts" "$@"
