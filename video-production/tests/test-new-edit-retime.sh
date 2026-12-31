#!/usr/bin/env bash
# Tests the transcript retiming script of the transcription skill (cut, clip offset, speed, opening
# card, joined clips), extracted from the file as an execution would do. Needs python3, ffmpeg and
# ffprobe. Usage: bash tests/test-new-edit-retime.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

script="$T_TMP/retime.py"
video="$T_TMP/video.mp4"

setup() {
  # The only python block of the reference
  awk '/^```python$/ { on=1; next } /^```$/ { on=0 } on { print }' "$VP_DIR/skills/domains/transcription/references/retime.md" > "$script"
  ffmpeg -nostdin -v error -y -f lavfi -i "color=s=64x64:r=10:d=20" "$video"
  # Four words; "dois" (1 to 2 s) is the one cut out; "ja" has no duration
  python3 - "$T_TMP" <<'PY'
import json, os, sys
d = sys.argv[1]
def save(name, obj): json.dump(obj, open(os.path.join(d, name), 'w', encoding='utf-8'))
W = lambda w, s, e: {'word': w, 'start': s, 'end': e}
base = {'segments': [{'start': 0, 'end': 4, 'text': 'um dois ja tres'}], 'word_timestamps': True}
save('t.json', dict(base, words=[W('um', 0, 1), W('dois', 1, 2), W('ja', 2.5, 2.5), W('tres', 3, 4)]))
save('notime.json', dict(base, words=[W('um', 0, 1), {'word': '5'}, W('tres', 3, 4)]))
save('phrases.json', {'segments': [{'start': 0, 'end': 4, 'text': 'so frases'}], 'words': [], 'word_timestamps': False})
save('span.json', {'segments': [{'start': 0, 'end': 4, 'text': 'longa'}], 'words': [W('longa', 0, 4)], 'word_timestamps': True})
save('cut.edl.json', {'sources': {'v': 'x.mp4'}, 'ranges': [{'source': 'v', 'start': 0, 'end': 1}, {'source': 'v', 'start': 2, 'end': 4}]})
save('mute.edl.json', {'sources': {'v': 'x.mp4'}, 'ranges': [{'source': 'v', 'start': 5, 'end': 6}]})
save('two.edl.json', {'sources': {'a': 'a.mp4', 'b': 'b.mp4'}, 'ranges': [{'source': 'a', 'start': 0, 'end': 4}, {'source': 'b', 'start': 2, 'end': 4}]})
PY
}

# Runs the script over $1 (output $T_TMP/$2) with the remaining options
retime() {
  local in="$1" out="$2"
  shift 2
  python3 "$script" "$T_TMP/$in" "$T_TMP/$out" --video "$video" "$@"
}

# Prints the words of $1 as "word start end; ..."
words() {
  python3 -c 'import json,sys; print("; ".join("%s %g %g" % (w["word"], w["start"], w["end"]) for w in json.load(open(sys.argv[1]))["words"]))' "$T_TMP/$1"
}

case_cut() {
  assert "corte: roda" retime t.json cut.json --edl "$T_TMP/cut.edl.json"
  assert "corte: a palavra cortada sai, a de duração zero fica" equals "$(words cut.json)" "um 0 1; ja 1.5 1.5; tres 2 3"
  assert "corte: texto da frase sem a palavra cortada" grep -q '"text": "um ja tres"' "$T_TMP/cut.json"
  assert "corte no meio de uma palavra: roda" retime span.json span-out.json --edl "$T_TMP/cut.edl.json"
  assert "corte no meio de uma palavra: ela continua uma só" equals "$(words span-out.json)" "longa 0 3"
}

case_order() {
  assert "clipe, velocidade e atraso: roda" retime t.json order.json --clipe 9 --velocidade 2 --atraso 4
  assert "ordem da conta: (clipe + tempo) / velocidade + atraso" equals "$(words order.json)" "um 8.5 9; dois 9 9.5; ja 9.75 9.75; tres 10 10.5"
}

case_untimed() {
  assert "palavra sem tempo: roda" retime notime.json notime-out.json
  assert "palavra sem tempo: estimada pelas vizinhas" equals "$(words notime-out.json)" "um 0 1; 5 1 1.5; tres 3 4"
}

case_join() {
  assert "EDL com dois vídeos sem --fonte é recusada" fails_with 1 retime t.json x.json --edl "$T_TMP/two.edl.json"
  retime t.json a.json --edl "$T_TMP/two.edl.json" --fonte a >/dev/null
  assert "junção: segundo clipe depois do primeiro" retime t.json ab.json --edl "$T_TMP/two.edl.json" --fonte b --juntar "$T_TMP/a.json"
  assert "junção: palavras dos dois clipes" equals "$(words ab.json)" "um 0 1; dois 1 2; ja 2.5 2.5; tres 3 4; ja 4.5 4.5; tres 5 6"
  assert "junção com clipe sem fala: roda" retime t.json mute.json --edl "$T_TMP/mute.edl.json" --juntar "$T_TMP/a.json"
  assert "junção com clipe sem fala: o tempo por palavra continua" equals "$(words mute.json)" "um 0 1; dois 1 2; ja 2.5 2.5; tres 3 4"
  assert "junção com clipe só de frases: roda" retime phrases.json mixed.json --clipe 5 --juntar "$T_TMP/a.json"
  assert "junção com clipe só de frases: resultado sem tempo por palavra" grep -q '"word_timestamps": false' "$T_TMP/mixed.json"
}

# Formats a user may bring, the same ones the cutting skill reads: the cut word leaves the phrase too
case_formats() {
  python3 -I - "$T_TMP" <<'PY'
import json, os, sys
d = sys.argv[1]
w = json.load(open(os.path.join(d, 't.json')))['words']
for name, obj in (('list', w), ('words', {'words': w}), ('nested', {'segments': [{'start': 0, 'end': 4, 'text': 'um dois ja tres', 'words': w}]}),
                  ('text', [{'text': x['word'], 'start': x['start'], 'end': x['end']} for x in w])):
    json.dump(obj, open(os.path.join(d, 'f-%s.json' % name), 'w'))
json.dump([{'word': 'a'}], open(os.path.join(d, 'f-none.json'), 'w'))
PY
  local f
  retime t.json f-want.json --edl "$T_TMP/cut.edl.json" >/dev/null
  for f in list words nested text; do
    assert "formato $f: roda" retime "f-$f.json" "f-$f-out.json" --edl "$T_TMP/cut.edl.json"
    assert "formato $f: mesmas palavras do JSON do cache" equals "$(words "f-$f-out.json")" "$(words f-want.json)"
    assert "formato $f: a palavra cortada sai também da frase" equals "$(jq -r '[.segments[].text] | join(" ")' "$T_TMP/f-$f-out.json")" "um ja tres"
    assert "formato $f: continua com tempo por palavra" equals "$(jq -r .word_timestamps "$T_TMP/f-$f-out.json")" true
  done
  assert "nenhum tempo: recusado com ERRO" contains "$(retime f-none.json x.json 2>&1)" "ERRO:"
}

case_refuse() {
  assert "fala depois do fim do vídeo é recusada" fails_with 1 retime t.json late.json --atraso 40
  assert "e nada é gravado" test ! -e "$T_TMP/late.json"
  assert "corte sem fala nenhuma é recusado" fails_with 1 retime t.json none.json --edl "$T_TMP/mute.edl.json"
  cp "$T_TMP/t.json" "$T_TMP/same.json"
  assert "saída igual à entrada é recusada" fails_with 1 retime same.json same.json
}

# Without the command, the skills that change the time and the one that writes the caption lead to the
# script (P-006); the script itself lives in one place only
case_pointers() {
  local f ref='skills/domains/transcription/references/retime.md'
  assert "a referência existe" test -s "$VP_DIR/$ref"
  for f in skills/domains/{cutting,captions,effects,motion-graphics}/SKILL.md commands/new-edit.md; do
    assert "$f aponta para o reajuste dos tempos" grep -qF "\${CLAUDE_PLUGIN_ROOT}/$ref" "$VP_DIR/$f"
  done
  assert "a transcription aponta para o reajuste dos tempos" grep -qF 'references/retime.md' "$VP_DIR/skills/domains/transcription/SKILL.md"
  assert "o script não ficou também no comando" must_fail grep -q '^```python$' "$VP_DIR/commands/new-edit.md"
  assert "a referência tem um script só" equals "$(grep -c '^```python$' "$VP_DIR/$ref" | tr -d ' ')" 1
}

setup
run_cases "cut order untimed join formats refuse pointers" "$@"
