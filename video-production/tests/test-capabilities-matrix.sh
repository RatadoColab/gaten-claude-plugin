#!/usr/bin/env bash
# Tests the D-11 feature matrix in skills/base/video-base/references/ffmpeg-capabilities.md: the 8
# features of the spec, each with dependency, detection and alternative, and the key names of each
# row as the spec has them (the oracle is this file, not the skill).
# Usage: bash tests/test-capabilities-matrix.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

matrix="$VP_DIR/skills/base/video-base/references/ffmpeg-capabilities.md"

# Oracle (D-11): feature | words required in "Depende de" | in "Como detectar" | in "Alternativa"
oracle() {
  cat <<'EOF'
Transcrição no FFmpeg|whisper,ggml|-filters,whisper|faster-whisper,whisperx,SRT
Legenda queimada|`subtitles`,`ass`,libass|-filters|mov_text
Títulos e textos|drawtext,libfreetype|-filters|Pillow,overlay
Estabilização|vidstabdetect,vidstabtransform,libvidstab|-filters|deshake
Conversão de cor e HDR→SDR|zscale,libzimg|-filters|colorspace,scale
Ruído de fala por rede neural|arnndn,modelo|-filters,arquivo|afftdn
AV1 / H.265|libsvtav1,libx265|-encoders|libx264
Encoder de hardware|h264_nvenc,h264_qsv,h264_videotoolbox,h264_vaapi|-encoders,1 quadro|libx264
EOF
}

# Succeeds when the matrix file $1 has exactly the 8 rows of the oracle with every cell filled
matrix_ok() {
  oracle | python3 -c '
import sys
path = sys.argv[1]
rows, on = {}, False
for line in open(path, encoding="utf-8"):
    cells = [c.strip() for c in line.strip().strip("|").split("|")] if line.startswith("|") else None
    if cells == ["Recurso", "Depende de", "Como detectar", "Alternativa"]:
        on = True
        continue
    if not on:
        continue
    if cells is None:
        break
    if set(line.strip()) <= set("|-: "):
        continue
    if len(cells) != 4:
        sys.exit("linha com %d colunas: %s" % (len(cells), line.strip()))
    rows[cells[0]] = cells[1:]
want = [l.rstrip("\n").split("|") for l in sys.stdin if l.strip()]
problems = []
if len(rows) != len(want):
    problems.append("%d recursos na matriz (esperado %d)" % (len(rows), len(want)))
for name, dep, det, alt in want:
    if name not in rows:
        problems.append("recurso ausente: %s" % name)
        continue
    for label, cell, words in zip(("Depende de", "Como detectar", "Alternativa"), rows[name], (dep, det, alt)):
        if not cell:
            problems.append("%s: coluna %s vazia" % (name, label))
        for w in words.split(","):
            if w not in cell:
                problems.append("%s: %s sem %r" % (name, label, w))
for p in problems:
    print(p)
sys.exit(1 if problems else 0)
' "$1"
}

case_real() {
  assert "arquivo da matriz existe" test -f "$matrix"
  assert "matriz de D-11 completa: 8 recursos com dependência, detecção e alternativa" matrix_ok "$matrix"
  assert "a skill aponta para a matriz" grep -q 'references/ffmpeg-capabilities.md' "$VP_DIR/skills/base/video-base/SKILL.md"
}

case_broken() {
  local f="$T_TMP/m.md"
  grep -v '^| Estabilização' "$matrix" > "$f"
  assert "matriz sem a linha de estabilização é reprovada" must_fail matrix_ok "$f"
  sed 's/| `afftdn` |$/| |/' "$matrix" > "$f"
  assert "controle: a alteração de teste mudou o arquivo" must_fail cmp -s "$f" "$matrix"
  assert "alternativa vazia é reprovada" must_fail matrix_ok "$f"
  sed 's#`subtitles`/`ass` (libass)#`subtitles` (libass)#' "$matrix" > "$f"
  assert "controle: a remoção de ass mudou o arquivo" must_fail cmp -s "$f" "$matrix"
  assert "legenda sem o filtro ass (só libass) é reprovada" must_fail matrix_ok "$f"
  sed 's/`deshake`/`outro`/' "$matrix" > "$f"
  assert "alternativa diferente da spec é reprovada" must_fail matrix_ok "$f"
  sed 's/ e o arquivo de modelo existe//' "$matrix" > "$f"
  assert "controle: a remoção do arquivo de modelo mudou o arquivo" must_fail cmp -s "$f" "$matrix"
  assert "detecção do ruído sem o arquivo de modelo é reprovada" must_fail matrix_ok "$f"
  { cat "$matrix"; printf '\n'; } | sed '/^| Encoder de hardware/a\
| Recurso extra | x | y | z |' > "$f"
  assert "recurso a mais é reprovado" must_fail matrix_ok "$f"
}

run_cases "real broken" "$@"
