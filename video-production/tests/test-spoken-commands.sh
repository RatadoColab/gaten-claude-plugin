#!/usr/bin/env bash
# Tests the two scripts of the spoken edit orders (issue #22): spoken_commands.py finds the orders in
# a transcript and spoken_edl.py cuts them out, together with the pauses and the cuts they ask for.
# The transcripts are written by hand and the videos come from lavfi, so no speech engine is needed.
# The case numbers (CT-n) are the ones of .claude/specs/spoken-commands.md.
# Usage: bash tests/test-spoken-commands.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

ref="$VP_DIR/skills/domains/transcription/references/spoken-commands.md"
W=".video-production-tmp"

# Prints the n-th python block of a file: nth_block <n> <file>
nth_block() { awk -v n="$1" '/^```python$/ { k++; on = 1; next } /^```$/ { on = 0 } on && k == n' "$2"; }

setup() {
  nth_block 1 "$ref" > "$T_TMP/find.py"
  nth_block 2 "$ref" > "$T_TMP/cut.py"
  nth_block 2 "$VP_DIR/skills/domains/cutting/references/edl.md" > "$T_TMP/check_edl.py"
  nth_block 1 "$VP_DIR/skills/domains/cutting/references/many-cuts.md" > "$T_TMP/render_edl.py"
  nth_block 1 "$VP_DIR/skills/domains/transcription/references/retime.md" > "$T_TMP/retime.py"
  nth_block 1 "$VP_DIR/skills/domains/cutting/references/silence.md" > "$T_TMP/silence_edl.py"
  # Builds a transcript from "text@start" pieces: each word lasts 0.3 s and the next one follows it
  cat > "$T_TMP/say.py" <<'PY'
import json, sys
words = []
for piece in sys.argv[2:]:
    text, t = piece.rsplit('@', 1)
    t = float(t)
    for w in text.split():
        words.append({'word': w, 'start': round(t, 3), 'end': round(t + 0.3, 3)})
        t += 0.3
json.dump({'words': words, 'segments': [{'start': words[0]['start'], 'end': words[-1]['end'], 'text': ' '.join(w['word'] for w in words)}],
           'word_timestamps': True}, open(sys.argv[1], 'w', encoding='utf-8'), ensure_ascii=False)
PY
}

# Removes one file of the temporary folder, so that a script that refuses to overwrite runs again
drop() { rm -f -- "${T_TMP:?}/${1:?}"; }

# say <name> "text@start"...: writes $T_TMP/<name>.json
say() { local n="$1"; shift; python3 -I "$T_TMP/say.py" "$T_TMP/$n.json" "$@"; }

# find_in <name>: runs the search over $T_TMP/<name>.json, always into a new $T_TMP/<name>.ord.json
find_in() { drop "$1.ord.json"; python3 -I "$T_TMP/find.py" "$T_TMP/$1.json" "$T_TMP/$1.ord.json"; }

# states <name>: states of the orders found, in order, separated by spaces ("nenhuma" without file)
states() {
  find_in "$1" > /dev/null 2>&1
  if [ -f "$T_TMP/$1.ord.json" ]; then jq -r '[.ordens[].estado] | join(" ")' "$T_TMP/$1.ord.json"; else echo nenhuma; fi
}

# state_of "text": state of a transcript with that text alone
state_of() { say one "$1@1"; states one; }

# get <file> <jq filter>: whole numbers come without ".0", which only newer versions of jq keep
get() { jq -r "$2" "$T_TMP/$1" | sed -e 's/\([0-9]\)\.0\([^0-9]\)/\1\2/g' -e 's/\([0-9]\)\.0$/\1/'; }

case_found() { # CT-1
  say three "Hoje é a aula dois.@0" "Comando editor, corte a última frase, fim do comando.@4" "Agora o assunto.@9" \
    "Comando editor, coloque o título aqui, fim do comando.@12" "Mais um ponto.@17" "Comando editor, acelere este trecho, fim do comando.@20" "Acabou.@26"
  assert "3 ordens: roda" find_in three
  assert "3 ordens ok" equals "$(states three)" "ok ok ok"
  assert "numeradas na sequência do vídeo" equals "$(get three.ord.json '[.ordens[].n | tostring] | join(" ")')" "1 2 3"
  assert "texto só do que está entre as expressões" equals "$(get three.ord.json '.ordens[0].texto')" "corte a última frase,"
  assert "tempo da abertura ao fechamento" equals "$(get three.ord.json '.ordens[0] | "\(.inicio) \(.fim)"')" "4 6.7"
  assert "frase anterior, com tempo" equals "$(get three.ord.json '.ordens[0].antes | "\(.inicio) \(.fim) \(.texto)"')" "0 1.5 Hoje é a aula dois."
  assert "frase seguinte" equals "$(get three.ord.json '.ordens[0].depois.texto')" "Agora o assunto."
  assert "contagem" equals "$(get three.ord.json '.contagem.ok')" 3
  say follow "Primeira frase.@0" "Comando editor corte isso fim do comando@2" "Comando editor corte a última frase fim do comando@5" "Fim.@9"
  assert "duas ordens seguidas: as duas ok" equals "$(states follow)" "ok ok"
  assert "duas ordens seguidas: a frase anterior pula a outra ordem" equals "$(get follow.ord.json '.ordens[1].antes.texto')" "Primeira frase."
}

case_spelling() { # CT-2 and CT-3
  local s
  for s in "Comando editor" "comandos editor" "comando de editor" "comando auditor" "com mando editor" "comandoeditor" "COMANDO ÉDITOR!" "comando, e editor"; do
    assert "abertura aceita: $s" equals "$(state_of "oi $s corte isso fim do comando tchau")" ok
  done
  for s in "fim do comando" "fim de comando" "enfim do comando" "fim dos comandos" "Fim, do comando!" "fimdocomando" "sim do comando"; do
    assert "fechamento aceito: $s" equals "$(state_of "oi comando editor corte isso $s tchau")" ok
  done
  assert "abertura com 3 letras de diferença: dúvida" equals "$(state_of "oi comando diretor corte isso fim do comando tchau")" duvida
  assert "fechamento com 3 letras de diferença: dúvida" equals "$(state_of "oi comando editor corte isso final do comando tchau")" duvida
  assert "abertura com mais de 3 letras de diferença não é reconhecida" equals "$(state_of "oi comando do diretor corte isso fim do comando tchau")" sem_abertura
  assert "fechamento com 4 letras de diferença não é reconhecido" equals "$(state_of "oi comando editor corte isso fim do comandante tchau")" sem_fechamento
  assert "'do comando' dentro da ordem não a fecha" equals "$(state_of "comando editor corte a fala do comando anterior fim do comando")" ok
  assert "e o texto da ordem fica inteiro" equals "$(get one.ord.json '.ordens[0].texto')" "corte a fala do comando anterior"
}

case_common() { # CT-4
  local s
  for s in "o editor roda o comando" "todo comando tem um fim" "abra o editor e digite o comando" "saiu do comando e voltou" "no fim do dia o comando mudou"; do
    assert "fala comum não é ordem: $s" equals "$(state_of "$s")" nenhuma
  done
  assert "'o comando do editor de texto' só gera pergunta" equals "$(state_of "o comando do editor de texto abre a janela")" sem_fechamento
}

case_unclosed() { # CT-5 and CT-6
  say nested "Comando editor corte isso@1" "comando editor corte aquilo fim do comando@5"
  assert "abre, abre, fecha" equals "$(states nested)" "sem_fechamento ok"
  assert "o texto da ordem aberta para na ordem seguinte" equals "$(get nested.ord.json '.ordens[0].texto')" "corte isso"
  say at599 "comando editor corte@1" "fim do comando@60.9"
  say at600 "comando editor corte@1" "fim do comando@61"
  say at601 "comando editor corte@1" "fim do comando@61.1"
  assert "fechamento a 59,9 s" equals "$(states at599)" ok
  assert "fechamento a 60 s" equals "$(states at600)" ok
  assert "fechamento a 60,1 s" equals "$(states at601)" sem_fechamento
  assert "o fechamento distante é dito" equals "$(get at601.ord.json '.ordens[0].fim_possivel')" 62
  assert "abertura no fim do vídeo" equals "$(state_of "acabou a aula comando editor")" sem_fechamento
}

case_lonely() { # CT-7
  assert "fechamento sem abertura" equals "$(state_of "corte isso fim do comando e agora")" sem_abertura
  assert "nada entre as duas" equals "$(state_of "oi comando editor fim do comando tchau")" vazia
}

# Succeeds when the search over $1 stops with one ERRO: line, no traceback and no file
clean_error() {
  local out
  out=$(find_in "$1" 2>&1) && { echo "não falhou"; return 1; }
  case "$out" in
    *Traceback*) printf '%s\n' "$out"; return 1 ;;
    ERRO:*) [ ! -e "$T_TMP/$1.ord.json" ] ;;
    *) printf '%s\n' "$out"; return 1 ;;
  esac
}

case_bad_input() { # CT-8 and CT-9
  say none "uma aula sem nenhuma ordem@0"
  assert "sem ordem: sai com 1" fails_with 1 find_in none
  assert "sem ordem: diz NENHUMA" contains "$(find_in none)" "NENHUMA"
  assert "sem ordem: nenhum arquivo" test ! -e "$T_TMP/none.ord.json"
  local f
  printf '{"words": [' > "$T_TMP/broken.json"
  printf '[1, 2]' > "$T_TMP/numbers.json"
  printf '"oi"' > "$T_TMP/text.json"
  printf '{"words": [{"word": "a", "start": "x", "end": 1}]}' > "$T_TMP/badtime.json"
  for f in broken numbers text badtime missing; do
    assert "entrada ruim ($f): ERRO, sem traceback e sem arquivo" clean_error "$f"
  done
  printf '%s' '{"segments": [{"start": 0, "end": 4, "text": "Comando editor corte fim do comando"}], "words": [], "word_timestamps": false}' > "$T_TMP/phrases.json"
  assert "só tempo por frase: recusa" clean_error phrases
  assert "só tempo por frase: explica" contains "$(find_in phrases 2>&1)" "tempo de cada palavra"
  say whole "oi comando editor corte isso fim do comando@1"
  jq 'del(.words[3].start, .words[3].end)' "$T_TMP/whole.json" > "$T_TMP/gap.json"
  assert "palavra sem tempo no meio da ordem (whisperx)" equals "$(states gap)" ok
}

case_volume() { # CT-18
  python3 -I - "$T_TMP/big.json" <<'PY'
import json, sys
base = 'o editor abre o comando e depois grava o arquivo no fim do dia com calma'.split()
ws = [{'word': base[i % len(base)], 'start': i * 0.36, 'end': i * 0.36 + 0.3} for i in range(10000)]
for k in (2000, 6000):
    for j, w in enumerate('Comando editor corte isso fim do comando'.split()): ws[k + j]['word'] = w
json.dump({'words': ws}, open(sys.argv[1], 'w'))
PY
  local t0=$SECONDS
  assert "10 mil palavras: acha as 2 ordens" equals "$(states big)" "ok ok"
  assert "10 mil palavras em até 5 s" test $((SECONDS - t0)) -le 5
}

# clip <name> <total seconds> <start-end of sound>...: 20 fps video with a tone only in those intervals
clip() {
  local n="$1" d="$2" e="" r
  shift 2
  for r in "$@"; do e="$e+between(t,${r%-*},${r#*-})"; done
  ffmpeg -nostdin -v error -y -f lavfi -i "color=s=64x64:r=${CLIP_FPS:-20}:d=$d" -f lavfi -i "aevalsrc='0.3*sin(2*PI*440*t)*(0$e)':s=48000:d=$d" \
    -c:v libx264 -preset ultrafast -c:a aac -b:a 160k "$T_TMP/$n.mp4"
}

# cut_of <name> [options]: cuts the orders of <name> into a new $T_TMP/<name>.edl.json
cut_of() {
  local n="$1"
  shift
  drop "$n.edl.json"
  python3 -I "$T_TMP/cut.py" "$T_TMP/$n.mp4" "$T_TMP/$n.json" "$T_TMP/$n.ord.json" "$T_TMP/$n.edl.json" "$@"
}

# kept <name>: kept ranges as "a-b a-b", with the end of the file (last range) in whole seconds
kept() { get "$1.edl.json" '[.ranges[] | "\(.start)-\(.end)"] | join(" ")'; }
kept_open() { kept "$1" | sed 's/\(-[0-9]*\)[.0-9]*$/\1/'; }

case_margins() { # CT-10
  # Order from 3.0 to 5.1 (7 words); the speech around it at different distances
  say m5 "um dois três@1.6" "comando editor corte isso fim do comando@3" "quatro cinco@5.6"; clip m5 8 1.6-2.5 3-5.1 5.6-6.2
  find_in m5 > /dev/null
  assert "pausa de 0,5 s: roda" cut_of m5
  assert "pausa de 0,5 s: 0,10 s depois da fala e 0,05 s antes" equals "$(kept_open m5)" "0-2.6 5.55-8"
  assert "pausa de 0,5 s: sem aviso de emenda" must_fail contains "$(cut_of m5)" "AVISO:"
  say m1 "um dois três@2" "comando editor corte isso fim do comando@3" "quatro cinco@5.2"; clip m1 8 2-2.9 3-5.1 5.2-5.8
  find_in m1 > /dev/null
  cut_of m1 > /dev/null
  assert "pausa de 0,1 s: a folga cabe na pausa" equals "$(kept_open m1)" "0-3 5.15-8"
  say m0 "um dois três@2.1" "comando editor corte isso fim do comando@3" "quatro cinco@5.1"; clip m0 8 2.1-5.7
  find_in m0 > /dev/null
  assert "sem pausa: avisa dos dois lados" equals "$(cut_of m0 | grep -c 'AVISO:.*não há pausa' | tr -d ' ')" 2
  assert "sem pausa: corte exato entre as palavras" equals "$(kept_open m0)" "0-3 5.1-8"
  assert "sem pausa: nenhum limite dentro de palavra" python3 -I "$T_TMP/check_edl.py" "$T_TMP/m0.edl.json" "$T_TMP/m0.json"
}

case_frames() { # CT-5 of the spec's acceptance: the cut video lasts what the EDL says
  # Words off the 30 fps grid, five orders: edges in the middle of a frame added up to 2 frames
  say fr "um dois@0.51" "comando editor sobe fim do comando@1.61" "três quatro@4.07" "comando editor desce fim do comando@5.23" "cinco seis@7.59" "comando editor para fim do comando@8.77" \
    "sete oito@11.13" "comando editor anda fim do comando@12.29" "nove dez@14.67" "comando editor volta fim do comando@15.83" "onze doze@18.19"
  CLIP_FPS=30 clip fr 20 0.51-1.11 1.61-3.41 4.07-4.67 5.23-7.03 7.59-8.19 8.77-10.57 11.13-11.73 12.29-14.09 14.67-15.27 15.83-17.63 18.19-18.79
  find_in fr > /dev/null
  assert "5 ordens fora da grade de quadros: EDL" cut_of fr
  assert "toda emenda num quadro inteiro" equals "$(get fr.edl.json '[.ranges[] | .start, .end | (. * 30) as $f | select((($f | round) - $f) | fabs > 0.001)] | length')" 0
  assert "a folga não fica menor que a pedida" equals "$(get fr.edl.json '[.removido[] | .start] | map(. * 1000 | round | tostring) | join(" ")')" "1233 4800 8300 11833 15400"
  assert "montagem" python3 -I "$T_TMP/render_edl.py" "$T_TMP/fr.edl.json" "$T_TMP/fr-out.mp4"
  # Frames, not the stream duration: the FFmpeg 7.1 leaves the last frame of a concat without duration
  assert "o vídeo cortado tem os quadros da EDL, nenhum a mais" equals "$(ffprobe -v error -select_streams v:0 -count_packets -show_entries stream=nb_read_packets -of csv=p=0 "$T_TMP/fr-out.mp4")" \
    "$(get fr.edl.json '.total_duration_s * 30 | round')"
}

case_edges() { # CT-11
  say e1 "comando editor corte isso fim do comando@1" "um dois três@4" "comando editor sobe fim do comando@6" "comando editor desce fim do comando@8.5"; clip e1 11 1-3.1 4-4.9 6-7.8 8.5-10.3
  find_in e1 > /dev/null
  assert "ordem no começo, no fim e duas seguidas: roda" cut_of e1
  assert "sobra só a fala do meio, sem trecho vazio" equals "$(kept e1)" "3.95-5"
  assert "as duas seguidas viram um corte" equals "$(get e1.edl.json '[.removido[].reason] | join(" | ")')" "ordem 1 | ordem 2, ordem 3"
  say e2 "um dois@0.5" "comando editor corte isso fim do comando@6" "três quatro@9"; clip e2 11 0.5-1.1 6-8.1 9-9.6
  find_in e2 > /dev/null
  assert "pausa longa antes da ordem: nota" contains "$(cut_of e2)" "nota: ordem 1: o corte leva 4.8 s sem fala antes"
  cut_of e2 --manter-pausa 1 > /dev/null
  assert "--manter-pausa deixa a pausa" equals "$(kept_open e2)" "0-6 8.1-11"
  say e3 "um dois@0.5" "comando editor corte isso fim do comando@2" "sim@4.4" "comando editor corte isso fim do comando@5" "três quatro@7.5"; clip e3 9 0.5-1.1 2-4.1 4.4-4.7 5-7.1 7.5-8.1
  find_in e3 > /dev/null
  cut_of e3 > /dev/null
  assert "palavra curta entre duas ordens fica" contains "$(kept e3)" " 4.35-4.8 "
}

# words_kept <name>: words that stay in the caption after the EDL of <name>
words_kept() {
  drop "$1-t.json"
  python3 -I "$T_TMP/retime.py" "$T_TMP/$1.json" "$T_TMP/$1-t.json" --video "$T_TMP/$1.mp4" --edl "$T_TMP/$1.edl.json" > /dev/null
  get "$1-t.json" '[.words[].word] | join(" ")'
}

case_one_edl() { # CT-12: with and without the pauses, a requested cut and an order left out
  local b t s n=0 o want
  say all "um dois três.@0.5" "esta frase sai.@2.5" "comando editor corte a última frase fim do comando@4" "quatro cinco seis.@8.5" "comando editor corte isso fim do comando@10" "sete oito.@13.5"
  clip all 16 0.5-1.4 2.5-3.4 4-6.7 8.5-9.4 10-12.1 13.5-14.1
  find_in all > /dev/null
  python3 -I "$T_TMP/silence_edl.py" "$T_TMP/all.mp4" "$T_TMP/all-p.edl.json" > /dev/null
  for b in "" "--base $T_TMP/all-p.edl.json"; do
    for t in "" "--tirar 2.5-3.4"; do
      for s in "" "--sem 2"; do
        n=$((n + 1)); o="pausas ${b:+sim}, corte ${t:+sim}, de fora ${s:+2}"
        want="um dois três.$([ -n "$t" ] || echo " esta frase sai.") quatro cinco seis.$([ -z "$s" ] || echo " comando editor corte isso fim do comando") sete oito."
        # shellcheck disable=SC2086
        assert "$n ($o): uma EDL" cut_of all $b $t $s
        assert "$n ($o): check_edl aprova" python3 -I "$T_TMP/check_edl.py" "$T_TMP/all.edl.json" "$T_TMP/all.json"
        assert "$n ($o): as palavras certas ficam" equals "$(words_kept all)" "$want"
      done
    done
  done
  cut_of all --base "$T_TMP/all-p.edl.json" > /dev/null
  assert "com as pausas, nenhum resto de menos de 0,5 s" equals "$(get all.edl.json '[.ranges[] | select(.end - .start < 0.5)] | length')" 0
  say other "um dois@1" "comando editor corte isso fim do comando@2"; clip other 6 1-1.6 2-4.1
  find_in other > /dev/null
  assert "--base de outro vídeo é recusada" contains "$(cut_of other --base "$T_TMP/all-p.edl.json" 2>&1)" "ERRO: --base é de outro vídeo"
}

# word <name> <index> <start> <end>: gives one word of $T_TMP/<name>.json other times
word() { jq --argjson i "$2" --argjson a "$3" --argjson b "$4" '.words[$i].start = $a | .words[$i].end = $b' "$T_TMP/$1.json" > "$T_TMP/$1.tmp" && mv "$T_TMP/$1.tmp" "$T_TMP/$1.json"; }

case_keep_pause() { # Review: the kept pause next to another cut, and with the pauses EDL
  say kp "um dois três.@0.5" "esta frase sai.@2.5" "comando editor corte a última frase fim do comando@4" "quatro cinco seis.@12"; clip kp 14 0.5-1.4 2.5-3.4 4-6.7 12-12.9
  find_in kp > /dev/null
  cut_of kp --tirar 2.5-3.4 --manter-pausa 1 > /dev/null
  assert "pausa guardada ao lado de um corte pedido" equals "$(kept_open kp)" "0-1.5 3.4-4 6.7-14"
  say kq "um dois@0.5" "comando editor corte isso fim do comando@2" "comando editor sobe fim do comando@9" "três quatro@16"; clip kq 18 0.5-1.1 2-4.1 9-10.8 16-16.6
  find_in kq > /dev/null
  cut_of kq --manter-pausa 1 > /dev/null
  assert "pausa guardada entre duas ordens" equals "$(kept_open kq)" "0-2 4.1-9 15.95-18"
  say kb "um dois@0.5" "comando editor corte isso fim do comando@6" "três quatro@12"; clip kb 14 0.5-1.1 6-8.1 12-12.6
  find_in kb > /dev/null
  python3 -I "$T_TMP/silence_edl.py" "$T_TMP/kb.mp4" "$T_TMP/kb-p.edl.json" > /dev/null
  cut_of kb --base "$T_TMP/kb-p.edl.json" --manter-pausa 1 > /dev/null
  assert "pausa guardada não é encurtada pela --base" equals "$(kept kb)" "0.45-6 8.1-12.7"
}

case_engine_times() { # Review: times as a real engine gives them
  # "três." stretched over the pause (sound ends at 1.7), the order right after it
  say st "um dois três.@0.5" "comando editor corte isso fim do comando@2.4" "quatro cinco@5.3"; word st 2 1.1 2.4; clip st 7 0.5-1.7 2.4-4.5 5.3-5.9
  find_in st > /dev/null
  assert "palavra esticada, sem --base: roda" cut_of st
  assert "palavra esticada, sem --base: nenhum limite dentro dela" python3 -I "$T_TMP/check_edl.py" "$T_TMP/st.edl.json" "$T_TMP/st.json"
  assert "palavra esticada, sem --base: diz a pausa que fica" contains "$(cut_of st)" "nota: ordem 1: ficam 0.7 s de pausa antes dela"
  python3 -I "$T_TMP/silence_edl.py" "$T_TMP/st.mp4" "$T_TMP/st-p.edl.json" > /dev/null
  assert "palavra esticada, com --base: diz que o limite está em silêncio" contains "$(cut_of st --base "$T_TMP/st-p.edl.json")" 'fica dentro de "três." (1.100 a 2.400), esticada'
  assert "palavra esticada, com --base: nenhum resto mudo" equals "$(get st.edl.json '[.ranges[] | select(.end - .start < 0.5)] | length')" 0
  # Sound that the transcript does not have, between the speech and the order
  say sn "um dois@0.5" "comando editor corte isso fim do comando@3" "três quatro@6"; clip sn 8 0.5-1.1 1.4-2.7 3-5.1 6-6.6
  find_in sn > /dev/null
  assert "som sem palavra levado pelo corte: aviso" contains "$(cut_of sn)" "AVISO: ordem 1: o corte leva de 1.20 a 3.00 s, antes dela, com som"
  say z1 "um dois@0.5" "comando editor corte isso fim do comando@2" "Sim.@4.4" "comando editor corte isso fim do comando@5" "três quatro@7.5"; word z1 9 4.4 4.4; clip z1 9 0.5-1.1 2-4.1 4.4-4.7 5-7.1 7.5-8.1
  find_in z1 > /dev/null
  cut_of z1 > /dev/null
  assert "palavra sem duração entre duas ordens fica" contains "$(kept z1)" " 4.35-4."
  say z2 "um dois@0.5" "comando editor corte isso fim do comando@2" "três quatro@4.1"; word z2 7 3.5 4.1; word z2 8 4.1 4.1; clip z2 6 0.5-1.1 2-4.7
  find_in z2 > /dev/null
  cut_of z2 > /dev/null
  assert "palavra da ordem sem duração, na emenda, não volta à legenda" equals "$(words_kept z2)" "um dois três quatro"
  say ov "um dois@0.5" "comando editor corte isso fim do comando@1.1" "três@5"; word ov 1 0.8 1.2; clip ov 7 0.5-3.2 5-5.3
  find_in ov > /dev/null
  assert "tempos que se cruzam pouco: aviso" contains "$(cut_of ov)" 'AVISO: ordem 1: o tempo de "dois" cruza o dela'
  assert "e a palavra que fica não é cortada" python3 -I "$T_TMP/check_edl.py" "$T_TMP/ov.edl.json" <(jq '{words: .words[:2]}' "$T_TMP/ov.json")
  word ov 1 0.8 2.2
  find_in ov > /dev/null
  assert "tempos que se cruzam muito: recusa" contains "$(cut_of ov 2>&1)" 'ERRO: o tempo de "dois"'
  say back "um dois@5" "comando editor corte isso fim do comando@2"
  assert "tempos fora de ordem: recusa" clean_error back
}

case_hidden_end() { # Review: two orders read as one, with normal speech in the middle
  assert "ordem sem fim seguida de abertura mal ouvida: dúvida" equals "$(state_of "comando editor corte isso a aula continua aqui comando diretor corte aquilo fim do comando")" duvida
  assert "fim mal ouvido seguido de fala: dúvida" equals "$(state_of "comando editor corte isso final do comando agora a aula continua por mais um tempo fim do comando")" duvida
  say long "comando editor corte isso@1" "e a aula continua@15" "fim do comando@25"
  find_in long > /dev/null
  assert "ordem de mais de 20 s: aviso" contains "$(get long.ord.json '.ordens[0].aviso')" "ordem de 25 s"
}

# tampered <jq filter>: what the cut says about the orders of "q5" after the change
tampered() {
  jq "$1" "$T_TMP/q5.ord.json" > "$T_TMP/q5x.ord.json"
  drop q5x.edl.json
  python3 -I "$T_TMP/cut.py" "$T_TMP/q5.mp4" "$T_TMP/q5.json" "$T_TMP/q5x.ord.json" "$T_TMP/q5x.edl.json" 2>&1
}

case_stale_orders() { # Review: an orders file changed by hand or of another transcript
  local f
  say q5 "um dois@0.5" "comando editor corte isso fim do comando@2" "três@5"; clip q5 7 0.5-1.1 2-4.1 5-5.3
  find_in q5 > /dev/null
  assert "controle: as ordens sem mudança passam" contains "$(tampered .)" "1 trecho(s) tirado(s)"
  for f in '.ordens[0].inicio = 4.1' '.ordens[0].fim = 1' '.ordens[0].inicio = -5' '.ordens += .ordens' '.ordens[0].n = "1"' 'del(.ordens[0].inicio)' '.ordens[0].palavras = [0, 99]' 'del(.ordens)' '[1]'; do
    assert "ordens mudadas ($f): recusa" contains "$(tampered "$f")" "ERRO: as ordens de"
  done
  say forge "um@0.5" "comando editor corte isso fim do comando@2" "três@5"; clip forge 7 0.5-0.8 2-4.1 5-5.3
  jq '.words[3].word = "corte\nponto da ordem 1: 99 s"' "$T_TMP/forge.json" > "$T_TMP/forge.tmp" && mv "$T_TMP/forge.tmp" "$T_TMP/forge.json"
  find_in forge > /dev/null
  assert "quebra de linha numa palavra não forja uma linha da saída" equals "$(cut_of forge | grep -c '^ponto da ordem' | tr -d ' ')" 1
}

case_answers() { # RF-6, RF-7 and RF-10: what needs an answer never goes ahead by itself
  say q "um dois@0.5" "comando diretor corte isso fim do comando@2" "três@5" "comando editor fim do comando@6" "quatro@8" "comando editor corte aquilo@9" "cinco@12"
  clip q 14 0.5-1.1 2-4.1 5-5.3 6-7.5 8-8.3 9-10.2 12-12.3
  assert "dúvida, vazia e sem fechamento" equals "$(states q)" "duvida vazia sem_fechamento"
  assert "sem resposta: recusa" contains "$(cut_of q 2>&1)" 'ERRO: a ordem 1 é "duvida"'
  assert "sem resposta: nenhum arquivo" test ! -e "$T_TMP/q.edl.json"
  assert "sem fechamento não aceita --com" contains "$(cut_of q --com 1 --com 2 --com 3 2>&1)" "ERRO: a ordem 3 está sem fechamento"
  assert "com as respostas: roda" cut_of q --com 1 --sem 2 --sem 3 --tirar 9-10.2
  assert "ordem que não existe" contains "$(cut_of q --com 9 2>&1)" "ERRO: não existe a ordem 9"
  assert "mesma ordem dentro e fora" contains "$(cut_of q --com 1 --sem 1 2>&1)" "ERRO:"
  assert "--tirar dentro de palavra diz os tempos certos" contains "$(cut_of q --com 1 --sem 2 --sem 3 --tirar 9.1-10.2 2>&1)" '(9.000 a 9.300)'
  assert "--tirar ao contrário" contains "$(cut_of q --com 1 --sem 2 --sem 3 --tirar 10-9 2>&1)" "ERRO: --tirar"
  assert "--tirar depois do fim do vídeo" contains "$(cut_of q --com 1 --sem 2 --sem 3 --tirar 20-30 2>&1)" "passa do fim do vídeo"
}

case_points() { # CT-14
  say p "um dois três@1" "comando editor título aqui fim do comando@3" "quatro cinco@6"; clip p 9 1-1.9 3-5.1 6-6.6
  find_in p > /dev/null
  assert "pontos: roda" cut_of p --ponto 1 --ponto 4 --ponto 6
  assert "antes não muda; dentro vai para a emenda; depois desconta" equals "$(get p.edl.json '[.pontos[].editado | tostring] | join(" ")')" "2 1 2 2.05"
  assert "o ponto da ordem é a emenda" equals "$(get p.edl.json '.pontos[0] | "\(.ordem) \(.origem) \(.editado)"')" "1 3 2"
}

case_nothing_left() { # CT-16
  say l49 "um@0.19" "comando editor corte isso fim do comando@0.49"; clip l49 2.6 0-2.6
  find_in l49 > /dev/null
  assert "sobra de 0,49 s: recusa" contains "$(cut_of l49 2>&1)" "nenhuma EDL gravada"
  assert "sobra de 0,49 s: nenhum arquivo" test ! -e "$T_TMP/l49.edl.json"
  say l50 "um@0.2" "comando editor corte isso fim do comando@0.5"; clip l50 2.6 0-2.6
  find_in l50 > /dev/null
  assert "sobra de 0,5 s: aceita" cut_of l50
  assert "sobra de 0,5 s: o trecho" equals "$(kept l50)" "0-0.5"
}

# Mean of plane $3 (Y, U or V) of the frame at $2 s of file $1
plane() { ffmpeg -nostdin -v error -ss "$2" -i "$1" -frames:v 1 -vf "signalstats,metadata=print:key=lavfi.signalstats.${3}AVG:file=-" -f null - | sed -n "s/.*${3}AVG=//p"; }
# Peak in dB of the tone around $2 Hz in the whole file $1
tone() { ffmpeg -nostdin -hide_banner -i "$1" -af "bandpass=f=$2:width_type=h:w=40,bandpass=f=$2:width_type=h:w=40,bandpass=f=$2:width_type=h:w=40,volumedetect" -f null - 2>&1 | sed -n 's/.*max_volume: \(.*\) dB/\1/p'; }
# Duration of the stream $2 of file $1
length() { ffprobe -v error -select_streams "$2" -show_entries stream=duration -of csv=p=0 "$1"; }
# Succeeds when $1 and $2 differ by less than $3
near() { awk -v a="$1" -v b="$2" -v m="$3" 'BEGIN { d = a - b; if (d < 0) d = -d; if (a == "" || b == "" || d >= m) { print a, b; exit 1 } }'; }
# Succeeds when $1 is a number greater than $2
above() { awk -v a="$1" -v b="$2" 'BEGIN { if (a == "" || a + 0 <= b) { print a, b; exit 1 } }'; }

case_render() { # CT-13 and CT-15
  say r "Primeira parte da aula.@0.5" "Comando editor corte a pausa fim do comando@3.5" "Segunda parte da aula.@6.5"
  # Blue picture and 1500 Hz only while the order is spoken (3 to 6 s)
  ffmpeg -nostdin -v error -y -f lavfi -i "color=red:s=320x180:r=30:d=3" -f lavfi -i "color=blue:s=320x180:r=30:d=3" -f lavfi -i "color=red:s=320x180:r=30:d=3" \
    -f lavfi -i "aevalsrc='0.3*(between(t,0.5,1.7)+between(t,6.5,7.7))*sin(2*PI*440*t)+0.3*between(t,3.5,5.9)*sin(2*PI*1500*t)':s=48000:d=9" \
    -filter_complex "[0:v][1:v][2:v]concat=n=3:v=1:a=0,format=yuv420p[v]" -map "[v]" -map 3:a -c:v libx264 -preset ultrafast -c:a aac -b:a 160k "$T_TMP/r.mp4"
  find_in r > /dev/null
  assert "vídeo com cor e tom próprios na ordem: EDL" cut_of r
  assert "montagem" python3 -I "$T_TMP/render_edl.py" "$T_TMP/r.edl.json" "$T_TMP/r-out.mp4"
  assert "controle: a origem tem o tom da ordem" above "$(tone "$T_TMP/r.mp4" 1500)" -20
  assert "o final não tem o tom da ordem" must_fail above "$(tone "$T_TMP/r-out.mp4" 1500)" -45
  assert "o final tem o tom da fala" above "$(tone "$T_TMP/r-out.mp4" 440)" -20
  assert "controle: a origem é azul durante a ordem" above "$(plane "$T_TMP/r.mp4" 4 U)" 200
  local t v seen=0 blue=0 total
  total=$(get r.edl.json .total_duration_s)
  for t in $(awk -v d="$total" 'BEGIN { for (t = 0; t < d - 0.05; t += 0.2) print t }'); do
    v=$(plane "$T_TMP/r-out.mp4" "$t" U)
    [ -n "$v" ] && seen=$((seen + 1))
    above "$v" 150 > /dev/null && blue=$((blue + 1))
  done
  assert "quadros do final lidos" test "$seen" -ge 15
  assert "nenhum quadro azul no final" equals "$blue" 0
  assert "duração igual à da EDL, até 1 quadro" near "$(length "$T_TMP/r-out.mp4" v:0)" "$total" 0.034
  assert "som e imagem com a mesma duração, até 40 ms" near "$(length "$T_TMP/r-out.mp4" v:0)" "$(length "$T_TMP/r-out.mp4" a:0)" 0.04
  cp "$T_TMP/r-out.mp4" "$T_TMP/rr.mp4"
  assert "tempos refeitos" python3 -I "$T_TMP/retime.py" "$T_TMP/r.json" "$T_TMP/rr.json" --video "$T_TMP/rr.mp4" --edl "$T_TMP/r.edl.json"
  assert "nova procura não acha ordem" equals "$(states rr)" nenhuma
  assert "legenda sem palavra da ordem" equals "$(get rr.json '[.segments[].text] | join(" ")')" "Primeira parte da aula. Segunda parte da aula."
}

case_files() { # CT-17
  local d="$T_TMP/proj" v="aula: d'água.mp4"
  mkdir -p "$d/$W" "$T_TMP/outside"
  say f "um dois@1" "comando editor corte isso fim do comando@2" "três quatro@5"; clip f 7 1-1.6 2-4.1 5-5.6
  cp "$T_TMP/f.mp4" "$d/$v"
  cp "$T_TMP/f.json" "$d/t.json"
  # A json.py in the project folder must not be loaded by the scripts
  printf 'open("%s/hit", "w"); raise SystemExit(3)\n' "$T_TMP" > "$d/json.py"
  run() { (cd "$d" && python3 -I "$T_TMP/$1.py" "${@:2}"); }
  assert "nome com dois-pontos e apóstrofo: procura" run find t.json "$W/a.ordens.json"
  assert "nome com dois-pontos e apóstrofo: corte" run cut "$v" t.json "$W/a.ordens.json" "$W/a.edl.json"
  assert "a EDL guarda o nome certo" equals "$(jq -r .sources.v "$d/$W/a.edl.json")" "$(cd "$d" && pwd -P)/$v"
  assert "ordens que já existem não são trocadas" contains "$(run find t.json "$W/a.ordens.json" 2>&1)" "ERRO: já existe"
  assert "EDL que já existe não é trocada" contains "$(run cut "$v" t.json "$W/a.ordens.json" "$W/a.edl.json" 2>&1)" "ERRO: já existe"
  mv "$d/$W" "$d/kept"
  ln -s "$T_TMP/outside" "$d/$W"
  assert "pasta de trabalho que é link: procura recusa" contains "$(run find t.json "$W/b.ordens.json" 2>&1)" "é um link"
  assert "pasta de trabalho que é link: corte recusa" contains "$(run cut "$v" t.json kept/a.ordens.json "$W/b.edl.json" 2>&1)" "é um link"
  assert "nada foi gravado por ele" equals "$(find "$T_TMP/outside" -type f | wc -l | tr -d ' ')" 0
  assert "json.py da pasta do projeto não é carregado" test ! -e "$T_TMP/hit"
}

setup
run_cases "found spelling common unclosed lonely bad_input volume margins frames edges one_edl keep_pause engine_times hidden_end stale_orders answers points nothing_left render files" "$@"
