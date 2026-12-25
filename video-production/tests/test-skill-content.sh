#!/usr/bin/env bash
# Checks that the SKILL.md and references/ of a skill hold every required term of its phase spec
# ("Termos obrigatórios", D19), literally, and that the description is in English (D-7).
# The term lists below are copied from the phase specs approved at the gate.
# Usage: bash tests/test-skill-content.sh [skill...]   (no skill: every skill listed here)

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

# Prints the required terms of a skill, one per line
terms() {
  case "$1" in
    video-base) cat <<'EOF'
ffmpeg -version
-filters
-encoders
displaymatrix
-fps_mode cfr
yuv420p
+faststart
bt709
ebur128=peak=true
edit/
transcripts/
-c copy
EOF
    ;;
    cutting) cat <<'EOF'
silencedetect=noise=-35dB:d=0.5
0,15 s
afade
trim
atrim
concat
total_duration_s
ranges
scdet
J-cut
L-cut
-c copy
EOF
    ;;
    transcription) cat <<'EOF'
whisper
faster-whisper
vad_filter
language
word
start
end
transcripts/
small
large-v3-turbo
SRT
EOF
    ;;
    captions) cat <<'EOF'
mov_text
webvtt
42
17
0,83
\k
\t
\N
&amp;
fontsdir
subtitles
ass
EOF
    ;;
    audio) cat <<'EOF'
loudnorm
-ar 48000
-14 LUFS
-16 LUFS
-19 LUFS
-23 LUFS
-1,5 dBTP
afftdn
arnndn
sidechaincompress
ebur128=peak=true
EOF
    ;;
    quality) cat <<'EOF'
hqdn3d
nlmeans
unsharp
cas
bwdif
idet
vidstabdetect
vidstabtransform
deshake
lanczos
minterpolate
EOF
    ;;
    export) cat <<'EOF'
libx264
libx265
libsvtav1
CRF
-movflags +faststart
yuv420p
48000
Conferido em:
h264_nvenc
h264_videotoolbox
× 8 ÷
EOF
    ;;
    color) cat <<'EOF'
eq
curves
colorbalance
colortemperature
slope
offset
power
lut3d
zscale
tonemap
-colorspace bt709
-color_primaries bt709
-color_trc bt709
EOF
    ;;
    effects) cat <<'EOF'
xfade
acrossfade
offset
setpts=PTS-STARTPTS
chromakey
despill
zoompan
atempo
drawbox=t=fill
pixelize
delogo
EOF
    ;;
    motion-graphics) cat <<'EOF'
drawtext
Pillow
overlay
remotion-dev/skills
licença
Manim
easing
1 s
fontfile
EOF
    ;;
    *) return 1 ;;
  esac
}
SKILLS="video-base cutting transcription captions audio quality export color effects motion-graphics"

# Prints the folder of a skill (base/<skill> or domains/<skill>)
skill_dir() {
  local d
  for d in "$2/skills/base/$1" "$2/skills/domains/$1"; do
    [ -f "$d/SKILL.md" ] && { printf '%s\n' "$d"; return 0; }
  done
  return 1
}

# Succeeds when every term of skill $1 is in the SKILL.md or references/*.md under plugin root $2
# Succeeds when term $1 is in the files given after it. A term made only of letters, digits and _
# (a filter name such as cas) must stand as a whole word, so "casos" does not count as "cas";
# any other term (-ar 48000, \k, ebur128=peak=true) is matched as a literal substring.
term_found() {
  local t="$1"; shift
  case "$t" in
    *[!A-Za-z0-9_]*) cat "$@" 2>/dev/null | grep -qF -- "$t" ;;
    *) cat "$@" 2>/dev/null | grep -qE -- "(^|[^[:alnum:]_])$t([^[:alnum:]_]|\$)" ;;
  esac
}

terms_ok() {
  local d t missing=0 list
  d=$(skill_dir "$1" "$2") || { echo "skill não encontrada: $1"; return 1; }
  list=$(terms "$1") || { echo "skill sem lista de termos: $1"; return 1; }
  while IFS= read -r t; do
    [ -n "$t" ] || continue
    if ! term_found "$t" "$d/SKILL.md" "$d"/references/*.md; then
      echo "termo ausente: $t"
      missing=1
    fi
  done <<EOF
$list
EOF
  return "$missing"
}

# Succeeds when the description of the SKILL.md of skill $1 has only ASCII letters (English, D-7)
description_english() {
  local d desc
  d=$(skill_dir "$1" "$2") || return 1
  desc=$(awk 'NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit } /^description:/ { sub(/^description:[[:space:]]*/, ""); print }' "$d/SKILL.md")
  [ -n "$desc" ] || { echo "sem description"; return 1; }
  printf '%s' "$desc" | LC_ALL=C grep -q '[^ -~]' && { echo "description com caracteres fora do ASCII: $desc"; return 1; }
  printf '%s' "$desc" | grep -qiE '(^| )(o|e|de|da|dos|das|para|com|uma|que|não|nao|vídeo|edição|edicao|arquivo|trechos)( |$)' && { echo "description parece português: $desc"; return 1; }
  return 0
}

check_skill() {
  local s="$1" copy
  assert "$s: SKILL.md e references/ com os termos obrigatórios da spec" terms_ok "$s" "$VP_DIR"
  assert "$s: description em inglês" description_english "$s" "$VP_DIR"
  copy=$(mktemp -d "$T_TMP/plugin.XXXXXX")
  cp -R "$VP_DIR/skills" "$copy/"
  local d first
  d=$(skill_dir "$s" "$copy") || return 0
  first=$(terms "$s" | head -n 1)
  for f in "$d/SKILL.md" "$d"/references/*.md; do
    [ -f "$f" ] || continue
    awk -v t="$first" '{ while ((i = index($0, t)) > 0) $0 = substr($0, 1, i - 1) substr($0, i + length(t)); print }' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  done
  assert "$s: cópia sem o termo \"$first\" é reprovada" must_fail terms_ok "$s" "$copy"
  printf -- '---\nname: x\ndescription: Skill base para edição de vídeo.\n---\n' > "$d/SKILL.md"
  assert "$s: description em português é reprovada" must_fail description_english "$s" "$copy"
  printf -- '---\nname: x\ndescription: Corta e junta trechos, confere o resultado e exporta.\n---\n' > "$d/SKILL.md"
  assert "$s: description em português sem acento é reprovada" must_fail description_english "$s" "$copy"
  printf -- '---\nname: x\ndescription: Cuts videos with FFmpeg. Do not use for audio-only files; um, see the docs.\n---\n' > "$d/SKILL.md"
  assert "$s: description em inglês com do e um passa" description_english "$s" "$copy"
  printf -- '---\nname: x\ndescription: Cuts, joins and trims a video with FFmpeg, then checks the result.\n---\n' > "$d/SKILL.md"
  assert "$s: description em inglês com artigo a passa" description_english "$s" "$copy"
}

list="${*:-$SKILLS}"
for s in $list; do
  echo "# $s"
  check_skill "$s"
done

echo "# termo de palavra inteira"
w=$(mktemp -d "$T_TMP/word.XXXXXX")
printf 'Dois casos de teste.\n' > "$w/inside.md"
printf 'Nitidez com `cas=strength=0.4`.\n' > "$w/whole.md"
assert "termo só dentro de outra palavra (cas em casos) é reprovado" must_fail term_found cas "$w/inside.md"
assert "termo como palavra inteira (cas=) passa" term_found cas "$w/whole.md"
assert "termo com espaço ou símbolo é procurado como texto literal" term_found "casos de" "$w/inside.md"
finish
