#!/usr/bin/env bash
# Tests what the screen recording of phase 05 broke (D70): the frame rate measured as inventory.md of
# video-base tells (F16 declares 60 fps and is variable), the cut that starts in a still stretch, the
# still stretch at the end, and the pauses hidden by a mains hum (F17). Commands and scripts come from the skill files.
# Usage: bash tests/test-screen-recording.sh [fps|cut|tail|hum|speech|export|opening ...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

fx="$VP_DIR/evals/fixtures"
domains="$VP_DIR/skills/domains"
cutting="$VP_DIR/skills/domains/cutting/references"
inventory="$VP_DIR/skills/base/video-base/references/inventory.md"

bash "$VP_DIR/scripts/make-fixtures.sh" F1 F2 F3 F9 F10 F16 F17 >/dev/null 2>&1

# Prints the first block of language $1 of file $2 that contains $3
block() {
  awk -v lang="$1" -v want="$3" '
    $0 == "```" lang { on = 1; text = ""; next }
    on && /^```$/ { on = 0; if (index(text, want)) { printf "%s", text; exit } }
    on { text = text $0 "\n" }' "$2"
}
block bash "$inventory" "packet=pts_time" | sed 's/"entrada.mp4"/"$1"/' > "$T_TMP/fps.sh"
block python "$cutting/silence.md" "silencedetect" > "$T_TMP/silence_edl.py"
block python "$cutting/many-cuts.md" "filter_complex" > "$T_TMP/render_edl.py"

block bash "$domains/transcription/references/engines.md" "RMS_level" | sed 's/"\.\/aula.mp4"/"$1"/' > "$T_TMP/levels.sh"
block python "$domains/export/references/presets.md" "PRESETS" > "$T_TMP/export.py"
block python "$domains/motion-graphics/references/drawtext.md" "DISSOLVE" > "$T_TMP/titulo.py"

measure() { bash "$T_TMP/fps.sh" "$1"; }

# Makes a clip of 300 frames in $1; the other arguments go to the output
clip() {
  local dst="$1"
  shift
  ffmpeg -nostdin -v error -y -f lavfi -i "testsrc=size=64x64:rate=30:duration=10" "$@" -c:v libx264 -preset ultrafast -pix_fmt yuv420p "$dst"
}

case_fps() {
  assert "o comando do inventário foi achado" test -s "$T_TMP/fps.sh"
  assert "F1 é CFR" contains "$(measure "$fx/F1.mp4")" "último em 9.97 s; medida: 30.00 fps; intervalos de 33 a 33 ms, 100.0% deles em 33 ms; CFR"
  assert "F10 é CFR" contains "$(measure "$fx/F10.mp4")" "; CFR"
  assert "F9 é VFR com destino 30" contains "$(measure "$fx/F9.mp4")" "VFR, destino 30 fps"
  assert "F16, que declara 60 nos dois campos, é VFR" contains "$(measure "$fx/F16.mkv")" "; VFR, destino "
  # D88: still screens pull the average down, so an irregular recording never goes below 30
  ffmpeg -nostdin -v error -y -f lavfi -i "testsrc=s=320x240:r=50:d=12" -vf "select='lt(mod(t,4),0.6)+not(mod(n,40))'" -fps_mode vfr \
    -c:v libx264 -pix_fmt yuv420p "$T_TMP/still.mkv"
  assert "gravação irregular de média baixa: destino 30" equals \
    "$(measure "$T_TMP/still.mkv" | sed -E 's/.*medida: ([0-9])[0-9]?\.[0-9]+ .*(VFR.*)/\2/')" "VFR, destino 30 fps"
  assert "F16: destino não é o declarado" must_fail contains "$(measure "$fx/F16.mkv")" "destino 60"
  # MKV keeps milliseconds: 29.97 fps comes out as 33 and 34 ms and is still constant
  ffmpeg -nostdin -v error -y -f lavfi -i "testsrc=size=64x64:rate=30000/1001:duration=6" -c:v libx264 -preset ultrafast "$T_TMP/ms.mkv"
  assert "29,97 fps em MKV é CFR" contains "$(measure "$T_TMP/ms.mkv")" "; CFR"
  # Phone: 30 fps with a few lost frames; the mean is 29.6 and the target is still 30
  clip "$T_TMP/lost.mp4" -vf "select='not(eq(n,50)+eq(n,120)+eq(n,121)+eq(n,200))'" -fps_mode passthrough
  assert "quadros perdidos: VFR, média abaixo de 29,7 e destino 30" equals \
    "$(measure "$T_TMP/lost.mp4" | sed -E 's/.*medida: (29\.[0-6]).*(VFR.*)/\1 \2/')" "29.6 VFR, destino 30 fps"
  clip "$T_TMP/one.mp4" -frames:v 1
  assert "um quadro só: diz que não dá para medir" contains "$(measure "$T_TMP/one.mp4")" "poucos para medir"
  # AVI with B-frames: part of the packets has no time, so there is no verdict from the packets
  ffmpeg -nostdin -v error -y -f lavfi -i "testsrc=size=64x64:rate=30:duration=3" -c:v mpeg4 -bf 2 "$T_TMP/b.avi"
  assert "AVI com quadros sem tempo: não dá veredito" contains "$(measure "$T_TMP/b.avi")" "quadros sem tempo: "
  assert "AVI: com o tempo dos quadros decodificados, é CFR" contains \
    "$(sed 's/packet=pts_time/frame=best_effort_timestamp_time/' "$T_TMP/fps.sh" > "$T_TMP/fps-frame.sh"; bash "$T_TMP/fps-frame.sh" "$T_TMP/b.avi")" "medida: 30.00 fps; intervalos de 33 a 33 ms, 100.0% deles em 33 ms; CFR"
  # An awk that follows the locale must not read 0.033 as 0
  assert "sort e awk do comando rodam com LC_ALL=C" equals "$(grep -oE 'LC_ALL=C (sort|awk)' "$T_TMP/fps.sh" | tr '\n' ' ')" "LC_ALL=C sort LC_ALL=C awk "
  if locale -a 2>/dev/null | grep -qiE '^pt_BR\.utf-?8$'; then
    assert "com vírgula decimal no locale, a medida não muda" equals "$(LC_ALL=pt_BR.UTF-8 measure "$fx/F1.mp4")" "$(measure "$fx/F1.mp4")"
  else
    echo "  pulado - locale pt_BR.UTF-8 ausente"
  fi
}

# Prints when the picture of $1 turns from red to green
turns_green() {
  ffmpeg -nostdin -v error -i "$1" -vf "scale=16:16,signalstats,metadata=print:key=lavfi.signalstats.VAVG:file=-" -f null - \
    | awk '/pts_time/ { split($3, a, ":"); t = a[2] } /VAVG/ { split($0, b, "="); if (b[2] + 0 < 128) { print t; exit } }'
}
# Same, for a video with a dark card first: the last change from red (V above 200) to green
turns_red_green() {
  ffmpeg -nostdin -v error -i "$1" -vf "scale=16:16,signalstats,metadata=print:key=lavfi.signalstats.VAVG:file=-" -f null - \
    | awk '/pts_time/ { split($3, a, ":"); t = a[2] } /VAVG/ { split($0, b, "="); if (b[2] > 200) red = 1; if (red && b[2] < 128) { print t; exit } }'
}
# Succeeds when |$1 - $2| <= $3
near() { awk -v a="$1" -v b="$2" -v t="$3" 'BEGIN { d = a - b; if (d < 0) d = -d; if (a == "" || d > t) { print "valor " a ", esperado " b " ± " t; exit 1 } }'; }

case_cut() {
  local src fps name
  # Kept: 0.5-1.5 s and 2.2-8.0 s. There is no frame from 2.0 to 3.0 s, so the second piece starts in
  # a still stretch; the turn at 4.0 s has to come out at 1.0 + (4.0 - 2.2) = 2.8 s
  fps=$(measure "$fx/F16.mkv" | sed -nE 's/.*destino ([0-9/]+) fps$/\1/p')
  assert "F16: o comando dá um fps de destino" test -n "$fps"
  ffmpeg -nostdin -v error -y -i "$fx/F16.mkv" -fps_mode cfr -r "$fps" -c:v libx264 -c:a copy "$T_TMP/cfr.mkv"
  assert "o intermediário é CFR" contains "$(measure "$T_TMP/cfr.mkv")" "; CFR"
  for name in original cfr; do
    src="$T_TMP/cfr.mkv"
    [ "$name" = cfr ] || src="$fx/F16.mkv"
    printf '{"sources": {"v": "%s"}, "ranges": [{"source": "v", "start": 0.5, "end": 1.5}, {"source": "v", "start": 2.2, "end": 8.0}]}' "$src" > "$T_TMP/$name.json"
    python3 -I "$T_TMP/render_edl.py" "$T_TMP/$name.json" "$T_TMP/$name-out.mp4" >/dev/null 2>&1
  done
  assert "cortado depois da passada para CFR, imagem e som continuam juntos" near "$(turns_green "$T_TMP/cfr-out.mp4")" 2.8 0.15
  assert "controle: sem a passada, a imagem se adianta" must_fail near "$(turns_green "$T_TMP/original-out.mp4")" 2.8 0.5
}

# Difference between the ends of picture and sound of $1, in seconds
ends_apart() {
  local v a
  v=$(ffprobe -v error -select_streams v:0 -show_entries stream=duration -of csv=p=0 "$1")
  a=$(ffprobe -v error -select_streams a:0 -show_entries stream=duration -of csv=p=0 "$1")
  awk -v v="$v" -v a="$a" 'BEGIN { print a - v }'
}

# F16 ends in a still stretch: the pass has to hold the last frame until the sound ends
case_tail() {
  local last total gap
  last=$(measure "$fx/F16.mkv" | sed -nE 's/.*último em ([0-9.]+) s.*/\1/p')
  total=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$fx/F16.mkv")
  gap=$(awk -v t="$total" -v l="$last" 'BEGIN { print t - l }')
  assert "F16: a duração passa do último quadro em mais de 0,1 s" awk -v g="$gap" 'BEGIN { exit !(g > 0.1) }'
  ffmpeg -nostdin -v error -y -i "$fx/F16.mkv" -vf "fps=30,tpad=stop_mode=clone:stop_duration=$gap" -c:v libx264 -c:a copy "$T_TMP/held.mkv"
  ffmpeg -nostdin -v error -y -i "$fx/F16.mkv" -fps_mode cfr -r 30 -c:v libx264 -c:a copy "$T_TMP/short.mkv"
  for name in held short; do
    printf '{"sources": {"v": "%s"}, "ranges": [{"source": "v", "start": 0.5, "end": 1.5}, {"source": "v", "start": 2.2, "end": 12.0}]}' "$T_TMP/$name.mkv" > "$T_TMP/$name.json"
    python3 -I "$T_TMP/render_edl.py" "$T_TMP/$name.json" "$T_TMP/$name-out.mp4" >/dev/null 2>&1
  done
  assert "com o último quadro repetido, imagem e som acabam juntos (40 ms)" near "$(ends_apart "$T_TMP/held-out.mp4")" 0 0.04
  assert "controle: sem repetir, a imagem acaba antes" must_fail near "$(ends_apart "$T_TMP/short-out.mp4")" 0 0.5
}

# Makes a 10 s video in $1 with the sound expression $2
sound() {
  ffmpeg -nostdin -v error -y -f lavfi -i "color=size=64x64:rate=30:duration=10" -f lavfi -i "aevalsrc='$2':s=48000:d=10" \
    -c:v libx264 -preset ultrafast -pix_fmt yuv420p -c:a aac -shortest "$T_TMP/$1"
}

# Runs the pauses script over fixture $1, writing the EDL $2
edl() { python3 -I "$T_TMP/silence_edl.py" "$fx/$1" "$T_TMP/$2.edl.json" 2>&1; }
# Prints a field of the EDL $1
of_edl() { jq -c "$2" "$T_TMP/$1.edl.json"; }

case_hum() {
  local out
  out=$(edl F17.mp4 hum)
  assert "F17: 2 pausas achadas com o zumbido" contains "$out" "3 trechos, 2 pausas encurtadas"
  assert "F17: o script avisa do zumbido" contains "$out" "AVISO: som grave contínuo (zumbido ou música), pausas medidas sem os graves (120 Hz)"
  assert "F17: a EDL registra a medida sem os graves" equals "$(of_edl hum .medida_sem_graves)" 120
  assert "F17: 10 s viram 7,3 s" near "$(of_edl hum .total_duration_s)" 7.3 0.05
  assert "F17: monta" python3 -I "$T_TMP/render_edl.py" "$T_TMP/hum.edl.json" "$T_TMP/hum-out.mp4"
  assert "F17: na saída, medidas sem os graves, 2 pausas de 0,15 ± 0,02 s" equals \
    "$(ffmpeg -nostdin -hide_banner -nostats -i "$T_TMP/hum-out.mp4" -map 0:a:0 -af "highpass=f=120,highpass=f=120,silencedetect=noise=-35dB:d=0.1" -f null - 2>&1 \
      | awk '/silence_duration:/ { n++; if ($NF < 0.13 || $NF > 0.17) bad++ } END { print n + 0, bad + 0 }')" "2 0"
  assert "F17: o zumbido continua no som entregue" near \
    "$(ffmpeg -nostdin -hide_banner -nostats -i "$T_TMP/hum-out.mp4" -map 0:a:0 -af "lowpass=f=80,lowpass=f=80,volumedetect" -f null - 2>&1 | awk '/mean_volume/ { print $5 }')" \
    "$(ffmpeg -nostdin -hide_banner -nostats -i "$fx/F17.mp4" -map 0:a:0 -af "lowpass=f=80,lowpass=f=80,volumedetect" -f null - 2>&1 | awk '/mean_volume/ { print $5 }')" 1
  # Clean sources: same answer as before the change, and no notice
  assert "F1: 1 pausa, sem aviso" equals "$(edl F1.mp4 clean)" "2 trechos, 1 pausas encurtadas, 8.133 s"
  assert "F1: medida com o som inteiro" equals "$(of_edl clean .medida_sem_graves)" 0
  assert "F3: 2 pausas (0,49 s fica), sem aviso" contains "$(edl F3.mp4 limits)" "3 trechos, 2 pausas encurtadas"
  assert "F2: só silêncio" contains "$(edl F2.mp4 silent)" "só silêncio (pico de -91.0 dB)"
  # A tone without pauses is still "nothing to remove"; a hum alone is not content
  assert "F9: som sem pausa continua com 0 pausas e sem aviso" contains "$(edl F9.mp4 none)" "1 trechos, 0 pausas encurtadas"
  assert "F9: medida com o som inteiro" equals "$(of_edl none .medida_sem_graves)" 0
  # Hum of 120 Hz (rectified mains): the first filter is not enough, the second one is
  sound hum120.mp4 '0.07*sin(2*PI*120*t)+0.125*sin(2*PI*700*t)*(1-between(t,3,5))'
  out=$(python3 -I "$T_TMP/silence_edl.py" "$T_TMP/hum120.mp4" "$T_TMP/hum120.edl.json" 2>&1)
  assert "zumbido de 120 Hz: 1 pausa, medida sem os graves (200 Hz)" contains "$out" "2 trechos, 1 pausas encurtadas"
  assert "zumbido de 120 Hz: a EDL registra 200" equals "$(of_edl hum120 .medida_sem_graves)" 200
  # Quiet voice under the hum: the peak without the bass leads to a lower threshold. Expected peak:
  # 0.012 of voice plus 0.07 / 17 of hum (24 dB less after the two filters), about 0.016 or -36 dB
  sound quiet.mp4 '0.07*sin(2*PI*60*t)+0.012*sin(2*PI*700*t)*(1-between(t,3,5))'
  out=$(python3 -I "$T_TMP/silence_edl.py" "$T_TMP/quiet.mp4" "$T_TMP/quiet.edl.json" 2>&1)
  assert "som baixo sob zumbido: dá o pico sem os graves, entre -60 e -35 dB" near \
    "$(printf '%s\n' "$out" | sed -nE 's/.*pico sem os graves de (-[0-9.]+) dB.*/\1/p')" -36 1
  out=$(python3 -I "$T_TMP/silence_edl.py" "$T_TMP/quiet.mp4" "$T_TMP/quiet.edl.json" -45dB 2>&1)
  assert "som baixo sob zumbido: com limiar de -45 dB, acha a pausa" contains "$out" "2 trechos, 1 pausas encurtadas"
  sound only-hum.mp4 '0.07*sin(2*PI*60*t)'
  assert "só zumbido: diz que só há som grave e não grava EDL" contains "$(python3 -I "$T_TMP/silence_edl.py" "$T_TMP/only-hum.mp4" "$T_TMP/only.edl.json" 2>&1)" "só som grave contínuo"
  assert "só zumbido: nenhuma EDL" test ! -e "$T_TMP/only.edl.json"
}

# Prints how much (dB) the level of the half-second windows of $1 varies, without the first window (the
# filter settles) and the last one (cut short). Silent windows (-inf) are left out.
spread() {
  bash "$T_TMP/levels.sh" "$1" | sed 's/RMS_level=//;1d;$d' \
    | awk '/^-?[0-9]/ { if (!n++ || $1 < lo) lo = $1; if (n == 1 || $1 > hi) hi = $1 } END { if (!n) print "sem medida"; else printf "%.1f\n", hi - lo }'
}
at_least() { awk -v a="$1" -v b="$2" 'BEGIN { if (a !~ /^[0-9.]+$/ || a + 0 < b + 0) { print "valor " a ", mínimo " b; exit 1 } }'; }

case_speech() {
  # "Voice": 700 Hz that goes up and down twice a second, 14 dB under the hum, from 3 to 8 s
  local voice='0.03*sin(2*PI*700*t)*(0.6+0.4*sin(2*PI*2*t))*between(t,3,8)'
  assert "o comando dos níveis foi achado" test -s "$T_TMP/levels.sh"
  sound voice60.mp4 "0.14*sin(2*PI*60*t)+$voice"
  assert "voz sob zumbido de 60 Hz: o nível varia 10 dB ou mais" at_least "$(spread "$T_TMP/voice60.mp4")" 10
  sound voice120.mp4 "0.14*sin(2*PI*120*t)+$voice"
  assert "voz sob zumbido de 120 Hz: o nível varia 4 dB ou mais" at_least "$(spread "$T_TMP/voice120.mp4")" 4
  sed 's/highpass=f=200,highpass=f=200,//' "$T_TMP/levels.sh" > "$T_TMP/levels-full.sh"
  mv "$T_TMP/levels.sh" "$T_TMP/levels-new.sh"; cp "$T_TMP/levels-full.sh" "$T_TMP/levels.sh"
  assert "controle: com os graves, a mesma voz parece sinal constante (menos de 1 dB)" near "$(spread "$T_TMP/voice60.mp4")" 0 1
  mv "$T_TMP/levels-new.sh" "$T_TMP/levels.sh"
  assert "F17: som e pausa se distinguem sob o zumbido" at_least "$(spread "$fx/F17.mp4")" 10
  assert "F9: um tom continua parecendo sinal constante" near "$(spread "$fx/F9.mp4")" 0 1
  sound hum-alone.mp4 '0.14*sin(2*PI*60*t)'
  assert "só zumbido: o texto manda separar som grave de silêncio" grep -q "dizer que há um zumbido grave, não silêncio" "$domains/transcription/references/engines.md"
  assert "só zumbido continua parecendo sinal constante" near "$(spread "$T_TMP/hum-alone.mp4")" 0 1
}

# Prints the rate the file $1 declares
rate_of() { ffprobe -v error -select_streams v:0 -show_entries stream=r_frame_rate -of csv=p=0 "$1"; }

case_export() {
  local out fps
  fps=$(measure "$fx/F16.mkv" | sed -nE 's/.*destino ([0-9/]+) fps$/\1/p')
  out=$(cd "$T_TMP" && python3 -I export.py "$fx/F16.mkv" yt.mp4 --destino youtube --fps "$fps")
  assert "F16 exportado com o destino do inventário" contains "$out" "(taxa medida no inventário)"
  # ffprobe writes a whole rate as 30/1
  assert "F16 exportado sai no fps de destino" equals "$(rate_of "$T_TMP/yt.mp4" | sed 's#/1$##')" "$fps"
  assert "F16 exportado é CFR" contains "$(measure "$T_TMP/yt.mp4")" "; CFR"
  assert "F16 exportado: a troca de cor continua em 4,0 s" near "$(turns_green "$T_TMP/yt.mp4")" 4.0 0.15
  assert "F16 exportado: imagem e som acabam juntos (40 ms)" near "$(ends_apart "$T_TMP/yt.mp4")" 0 0.04
  # Phone with lost frames: 30, not the 29.97 of the mean
  clip "$T_TMP/phone.mp4" -vf "select='not(eq(n,50)+eq(n,120)+eq(n,121)+eq(n,200))'" -fps_mode passthrough
  (cd "$T_TMP" && python3 -I export.py phone.mp4 phone-30.mp4 --destino mp4 --fps 30 >/dev/null)
  assert "celular com quadros perdidos sai em 30" equals "$(rate_of "$T_TMP/phone-30.mp4")" 30/1
  (cd "$T_TMP" && python3 -I export.py "$fx/F16.mkv" size.mp4 --destino mp4 --tamanho 1MB --fps 29.97 >/dev/null)
  assert "tamanho-alvo com --fps 29.97 sai em 30000/1001" equals "$(rate_of "$T_TMP/size.mp4")" 30000/1001
  assert "tamanho-alvo: imagem e som acabam juntos (50 ms)" near "$(ends_apart "$T_TMP/size.mp4")" 0 0.05
  out=$(cd "$T_TMP" && python3 -I export.py "$fx/F16.mkv" preview.mp4 --destino mp4 --fps 30 --previa --inicio 7)
  assert "prévia a partir de 7 s, com um trecho parado: passa e dura 5 s" near "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$T_TMP/preview.mp4")" 5 0.1
  # The matrix of an untagged SD source depends on the header, not on the measured rate
  assert "SD sem marca: --fps 25 não troca a conversão de cor" contains "$(grep -c "fps_cab in (23.976" "$T_TMP/export.py")" 1
  (cd "$T_TMP" && python3 -I export.py "$fx/F16.mkv" master.mov --destino mestre --fps 30 >/dev/null)
  assert "arquivo mestre com --fps sai constante em 30" contains "$(measure "$T_TMP/master.mov")" "medida: 30.00 fps; intervalos de 33 a 33 ms, 100.0% deles em 33 ms; CFR"
  assert "--fps fora dos padrões é recusado" contains "$(cd "$T_TMP" && python3 -I export.py "$fx/F16.mkv" x.mp4 --destino mp4 --fps 28.4)" "ERRO: --fps 28.4"
  assert "--fps que não é número é recusado" contains "$(cd "$T_TMP" && python3 -I export.py "$fx/F16.mkv" x.mp4 --destino mp4 --fps abc)" "ERRO: --fps abc"
  assert "--fps nan é recusado" contains "$(cd "$T_TMP" && python3 -I export.py "$fx/F16.mkv" x.mp4 --destino mp4 --fps nan)" "ERRO: --fps nan"
  assert "as recusas não gravaram saída" test ! -e "$T_TMP/x.mp4"
}

case_opening() {
  local out
  opening() { (cd "$T_TMP" && python3 -I titulo.py "$fx/F16.mkv" "$@" --texto Oi); }
  out=$(opening open.mp4 --modo abertura --fps 30)
  assert "abertura com --fps: diz que usou a taxa medida" contains "$out" "fps constante em 30 na saída (taxa medida no inventário)"
  assert "abertura com --fps 30 sai constante em 30" contains "$(measure "$T_TMP/open.mp4")" "medida: 30.00 fps; intervalos de 33 a 33 ms, 100.0% deles em 33 ms; CFR"
  assert "abertura: a troca de cor vem 4 s depois, em 8,0 s" near "$(turns_red_green "$T_TMP/open.mp4")" 8.0 0.15
  assert "título com --fps é recusado" contains "$(opening y.mp4 --modo titulo --fps 30)" "ERRO: --fps é do modo abertura"
  assert "abertura com --fps fora dos padrões é recusada" contains "$(opening y.mp4 --modo abertura --fps 28.4)" "ERRO: --fps 28.4"
  assert "abertura com --fps que não é número é recusada" contains "$(opening y.mp4 --modo abertura --fps abc)" "ERRO: --fps abc"
  assert "abertura com --fps nan é recusada" contains "$(opening y.mp4 --modo abertura --fps nan)" "ERRO: --fps nan"
  assert "abertura: o som não perde o fim (12,05 + 4 s)" near "$(ffprobe -v error -select_streams a:0 -show_entries stream=duration -of csv=p=0 "$T_TMP/open.mp4")" 16.05 0.05
  assert "abertura: imagem e som acabam juntos (40 ms)" near "$(ends_apart "$T_TMP/open.mp4")" 0 0.04
}

run_cases "fps cut tail hum speech export opening" "$@"
