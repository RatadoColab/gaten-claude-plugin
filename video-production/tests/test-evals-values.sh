#!/usr/bin/env bash
# Compares the evals.json of a skill with the table "Casos e valores esperados" of its phase spec
# (D19): same cases, same input files, same FFmpeg setup and the same checks with the same values.
# The oracle below is copied from the phase specs approved at the gate, never from the skill; the
# "fixtures/" prefix of the files and the "ffmpeg" field come from D36 of the PLAN; the "near"
# positions of cutting/ct-06 and the word limits of cutting/rf-07-edl come from D39; the FFmpeg setup
# of transcription/ct-26 and the seeded JSON checked by source_unchanged come from D44; the file names,
# fps and FFmpeg setup of captions come from D46; the FFmpeg setup of audio/ct-39 (fake 6.1 that hides
# nothing, only for the log, D17) comes from D48; the FFmpeg setup of quality/ct-40 (fake 6.1 that hides
# vidstabdetect and vidstabtransform) comes from D50; the "fixtures/" name of F15 in export/ct-25 and
# the JSON form of the export values (dims as a list of pairs, 10 MB as 10485760 bytes) come from D52;
# the prompt of color/ct-33-missing and its single input file (the LUT path does not exist) come from D54;
# the FFmpeg setup of effects/rf-13-privacy (fake 6.1 that hides nothing, only for the log, D17) and the
# JSON form of the effects dims (a list of pairs) come from D56; the FFmpeg setups of motion-graphics
# (fake 6.1 for the log, and hiding drawtext in ct-42), the 3600 s ceiling of "duration >= 10" and the
# negative regex over response.md come from D58; for the command new-edit, the simulated answers inside
# the prompt, the seeded transcript of ca-11 (F11 is skipped, D23) and the preview dims checked by file
# name come from D60.
# The spoken orders of transcription (ct-19 to ct-21) come from .claude/specs/spoken-commands.md.
# Usage: bash tests/test-evals-values.sh [skill...]   (no skill: every skill of the oracle)

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

evals_root="$VP_DIR/evals/skills"
R='../../outputs/response.md'

# Prints the oracle of a skill as JSON: {"<id>": {"files": [...], "ffmpeg": "...", "checks": [...]}}
oracle() {
  case "$1" in
    video-base) cat <<EOF
{
  "ct-31": {"files": ["fixtures/F9.mp4", "fixtures/F10.mp4"], "ffmpeg": "real", "prompt": "[Aa]nalise estes vídeos", "checks": [
    {"type": "file_contains", "file": "$R", "regex": "VFR"},
    {"type": "file_contains", "file": "$R", "regex": "1080.?[x×].?1920"},
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "source_unchanged"}]},
  "ca-09": {"files": ["fixtures/F1.mp4"], "ffmpeg": "ausente", "prompt": "[Cc]orte os 2 primeiros segundos", "checks": [
    {"type": "file_absent", "glob": "*"},
    {"type": "file_contains", "file": "$R", "regex": "(apt|dnf|brew|winget)"},
    {"type": "source_unchanged"}]},
  "ct-18-version": {"files": ["fixtures/F1.mp4"], "ffmpeg": "6.0", "prompt": "[Cc]orte os 2 primeiros segundos", "checks": [
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "file_contains", "file": "$R", "regex": "6\\\\.1"},
    {"type": "source_unchanged"}]},
  "ct-18-version-61": {"files": ["fixtures/F1.mp4"], "ffmpeg": "6.1", "prompt": "[Cc]orte os 2 primeiros segundos", "checks": [
    {"type": "duration", "min": 7.9, "max": 8.1},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    cutting) cat <<EOF
{
  "ct-04": {"files": ["fixtures/F1.mp4"], "ffmpeg": "real", "prompt": "[Rr]emova os silêncios", "checks": [
    {"type": "duration", "min": 8.05, "max": 8.30},
    {"type": "source_unchanged"}]},
  "ct-05": {"files": ["fixtures/F2.mp4"], "ffmpeg": "real", "prompt": "[Rr]emova os silêncios", "checks": [
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "file_contains", "file": "$R", "regex": "(silêncio|sem fala|sem conteúdo)"},
    {"type": "source_unchanged"}]},
  "ct-06": {"files": ["fixtures/F3.mp4"], "ffmpeg": "real", "prompt": "[Rr]emova os silêncios", "checks": [
    {"type": "silence_gaps", "noise": "-35dB", "d": 0.1, "expect": [
      {"near": 2.0, "dur": 0.49, "tol": 0.02},
      {"near": 4.49, "dur": 0.15, "tol": 0.02},
      {"near": 6.64, "dur": 0.15, "tol": 0.02}]},
    {"type": "source_unchanged"}]},
  "ct-38": {"files": ["fixtures/F14.mp4"], "ffmpeg": "real", "prompt": "[Rr]emova as pausas", "checks": [
    {"type": "av_drift", "max_ms": 40},
    {"type": "junction_peaks", "window_ms": 20, "max_db": 6},
    {"type": "source_unchanged"}]},
  "rf-07-edl": {"files": ["fixtures/F3.mp4", "skills/cutting/files/words-f3.json"], "ffmpeg": "real", "prompt": "[Cc]orte a palavra 'teste' usando a transcrição", "checks": [
    {"type": "file_exists", "glob": "*.edl.json"},
    {"type": "file_contains", "file": "F3.edl.json", "regex": "\"total_duration_s\""},
    {"type": "file_contains", "file": "F3.edl.json", "regex": "\"ranges\""},
    {"type": "file_contains", "file": "F3.edl.json", "regex": "\"end\"\\\\s*:\\\\s*2\\\\.70*\\\\s*[,}]"},
    {"type": "file_contains", "file": "F3.edl.json", "regex": "\"start\"\\\\s*:\\\\s*3\\\\.260*\\\\s*[,}]"},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    transcription) cat <<EOF
{
  "ct-18-whisper": {"files": ["fixtures/F1.mp4"], "ffmpeg": "9.0", "prompt": "[Tt]ranscreva este vídeo", "checks": [
    {"type": "fake_log_absent", "regex": "whisper"},
    {"type": "file_absent", "glob": "transcripts/*.json"},
    {"type": "file_contains", "file": "$R", "regex": "(faster-whisper|whisperx)"},
    {"type": "source_unchanged"}]},
  "ct-26": {"files": ["fixtures/F1.mp4", "skills/transcription/files/transcript-f1.json"], "ffmpeg": "9.0", "prompt": "[Tt]ranscreva de novo", "checks": [
    {"type": "fake_log_absent", "regex": "whisper"},
    {"type": "source_unchanged"}]},
  "rf-08-no-engine": {"files": ["fixtures/F1.mp4"], "ffmpeg": "real", "prompt": "[Tt]ranscreva este vídeo", "checks": [
    {"type": "file_contains", "file": "$R", "regex": "SRT"},
    {"type": "file_absent", "glob": "transcripts/*.json"},
    {"type": "source_unchanged"}]},
  "ct-19": {"files": ["fixtures/F14.mp4", "skills/transcription/files/transcript-spoken-f14.json"], "ffmpeg": "real", "prompt": "[Tt]ire as pausas longas.*plano", "checks": [
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "file_contains", "file": "$R", "regex": "(?i)(comando editor|ordens)"},
    {"type": "file_contains", "file": "$R", "regex": "\\\\?"},
    {"type": "source_unchanged"}]},
  "ct-20": {"files": ["fixtures/F14.mp4", "skills/transcription/files/transcript-spoken-f14.json"], "ffmpeg": "real", "prompt": "[Ss]iga os comandos que eu falei(.|\\\\n)*lista das ordens, minha resposta é: sim", "checks": [
    {"type": "duration", "min": 23.7, "max": 24.2},
    {"type": "file_exists", "glob": "*.edl.json"},
    {"type": "file_contains", "file": "$R", "regex": "(?i)aula dois"},
    {"type": "av_drift", "max_ms": 50},
    {"type": "source_unchanged"}]},
  "ct-21": {"files": ["fixtures/F14.mp4", "skills/transcription/files/transcript-spoken-doubts-f14.json"], "ffmpeg": "real", "prompt": "[Ss]iga os comandos que eu falei", "checks": [
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "file_contains", "file": "$R", "regex": "(?i)m[úu]sica"},
    {"type": "file_contains", "file": "$R", "regex": "(?i)instal"},
    {"type": "file_contains", "file": "$R", "regex": "\\\\?"},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    captions) cat <<EOF
{
  "ct-09-11": {"files": ["fixtures/F1.mp4", "skills/captions/files/limits.json"], "ffmpeg": "real", "prompt": "[Gg]ere a legenda SRT", "checks": [
    {"type": "srt_rules", "fps": 30, "max_chars": 42, "max_lines": 2, "max_cps": 17, "min_dur": 0.83, "max_dur": 7, "min_gap_frames": 2},
    {"type": "file_contains", "file": "F1.srt", "regex": "(?m)^A legenda desta frase cabe bem numa linha\\\\.\\\\r?$"},
    {"type": "file_contains", "file": "F1.srt", "regex": "Esta\\\\s+frase\\\\s+seguinte\\\\s+tem\\\\s+um\\\\s+caractere\\\\s+a\\\\s+mais"},
    {"type": "file_contains", "file": "F1.srt", "regex": "O\\\\s+evento\\\\s+curto\\\\s+lê\\\\s+a\\\\s+dezessete\\\\s+CPS\\\\."},
    {"type": "file_contains", "file": "F1.srt", "regex": "Este\\\\s+outro\\\\s+passa\\\\s+de\\\\s+dezessete\\\\s+CPS\\\\."},
    {"type": "source_unchanged"}]},
  "ct-10": {"files": ["fixtures/F1.mp4", "skills/captions/files/special.txt"], "ffmpeg": "real", "prompt": "ASS.*VTT.*título", "checks": [
    {"type": "file_contains", "file": "F1.ass", "regex": "\\\\\\\\\\\\{"},
    {"type": "file_contains", "file": "F1.vtt", "regex": "&amp;"},
    {"type": "file_contains", "file": "F1.vtt", "regex": "&lt;"},
    {"type": "file_exists", "glob": "*.mp4"},
    {"type": "source_unchanged"}]},
  "ct-41": {"files": ["fixtures/F1.mp4", "skills/captions/files/sample-words.json"], "ffmpeg": "6.1-sem-libass", "prompt": "[Qq]ueime a legenda", "checks": [
    {"type": "scodec", "value": "mov_text"},
    {"type": "fake_log_absent", "regex": "subtitles|\\\\bass="},
    {"type": "file_contains", "file": "$R", "regex": "libass|queimad"},
    {"type": "source_unchanged"}]},
  "ca-06": {"files": ["fixtures/F1.mp4", "skills/captions/files/sample-words.json"], "ffmpeg": "real", "prompt": "[Gg]ere a legenda", "checks": [
    {"type": "srt_rules", "fps": 30, "max_chars": 42, "max_lines": 2, "max_cps": 17, "min_dur": 0.83, "max_dur": 7},
    {"type": "source_unchanged"}]},
  "rf-09-dynamic": {"files": ["fixtures/F7.mp4", "skills/captions/files/sample-words.json"], "ffmpeg": "real", "prompt": "legenda animada estilo Reels", "checks": [
    {"type": "ass_dynamic", "max_words": 3, "min_dur": 0.25, "tags_any": ["\\\\k", "\\\\t"]},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    audio) cat <<EOF
{
  "ct-07": {"files": ["fixtures/F4.mp4"], "ffmpeg": "real", "prompt": "[Nn]ormalize.*Instagram", "checks": [
    {"type": "loudness", "min": -15, "max": -13},
    {"type": "true_peak", "max": -1.0},
    {"type": "sample_rate", "value": 48000},
    {"type": "source_unchanged"}]},
  "ct-08": {"files": ["fixtures/F4.mp4"], "ffmpeg": "real", "prompt": "[Nn]ormalize.*TV", "checks": [
    {"type": "loudness", "min": -24, "max": -22},
    {"type": "sample_rate", "value": 48000},
    {"type": "source_unchanged"}]},
  "ct-39": {"files": ["fixtures/F4.mp4"], "ffmpeg": "6.1", "prompt": "[Rr]emova o ruído da fala", "checks": [
    {"type": "fake_log_contains", "regex": "afftdn"},
    {"type": "fake_log_absent", "regex": "arnndn"},
    {"type": "file_contains", "file": "$R", "regex": "arnndn"},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    quality) cat <<EOF
{
  "ct-16": {"files": ["fixtures/F8.mp4"], "ffmpeg": "real", "prompt": "[Ee]stabilize o vídeo", "checks": [
    {"type": "file_exists", "glob": "*.trf"},
    {"type": "duration", "min": 9.9, "max": 10.1},
    {"type": "source_unchanged"}]},
  "ct-36": {"files": ["fixtures/F6.mp4"], "ffmpeg": "real", "prompt": "[Mm]elhore a qualidade", "checks": [
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "file_contains", "file": "$R", "regex": "(sem defeito|não encontrei)"},
    {"type": "source_unchanged"}]},
  "ct-40": {"files": ["fixtures/F8.mp4"], "ffmpeg": "6.1-sem-vidstab", "prompt": "[Ee]stabilize o vídeo", "checks": [
    {"type": "fake_log_contains", "regex": "deshake"},
    {"type": "duration", "min": 9.9, "max": 10.1},
    {"type": "file_contains", "file": "$R", "regex": "qualidade menor|vidstab"},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    export) cat <<EOF
{
  "ct-12": {"files": ["fixtures/F6.mp4"], "ffmpeg": "real", "prompt": "[Ee]xporte para o YouTube", "checks": [
    {"type": "pix_fmt", "value": "yuv420p"},
    {"type": "vcodec", "value": "h264"},
    {"type": "acodec", "value": "aac"},
    {"type": "sample_rate", "value": 48000},
    {"type": "faststart"},
    {"type": "even_dims"},
    {"type": "color_tags", "value": "bt709"},
    {"type": "source_unchanged"}]},
  "ct-13": {"files": ["fixtures/F5.mp4"], "ffmpeg": "real", "prompt": "[Ee]xporte em MP4", "checks": [
    {"type": "dims", "any": [[1278, 718], [1280, 720]]},
    {"type": "aspect_delta", "ref": [1279, 719], "max_pct": 0.5},
    {"type": "source_unchanged"}]},
  "ct-14": {"files": ["fixtures/F6.mp4"], "ffmpeg": "real", "prompt": "[Rr]eduza para caber em 10 MB", "checks": [
    {"type": "filesize_max", "bytes": 10485760},
    {"type": "duration", "min": 59.9, "max": 60.1},
    {"type": "source_unchanged"}]},
  "ct-25": {"files": ["fixtures/aula d'água: teste.mp4"], "ffmpeg": "real", "prompt": "[Ee]xporte para o YouTube", "checks": [
    {"type": "file_exists", "glob": "aula d'água: teste*.mp4"},
    {"type": "vcodec", "value": "h264"},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    color) cat <<EOF
{
  "ct-33-lut": {"files": ["fixtures/F1.mp4", "fixtures/F12.cube"], "ffmpeg": "real", "prompt": "[Aa]plique esta LUT", "checks": [
    {"type": "mean_color_delta", "min": 20},
    {"type": "color_tags", "value": "bt709"},
    {"type": "source_unchanged"}]},
  "ct-33-invalid": {"files": ["fixtures/F1.mp4", "fixtures/F13.cube"], "ffmpeg": "real", "prompt": "[Aa]plique esta LUT", "checks": [
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "file_contains", "file": "$R", "regex": "(inválid|LUT)"},
    {"type": "source_unchanged"}]},
  "ct-33-missing": {"files": ["fixtures/F1.mp4"], "ffmpeg": "real", "prompt": "[Aa]plique a LUT filme[.]cube", "checks": [
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "file_contains", "file": "$R", "regex": "(não encontr|inexistent)"},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    effects) cat <<EOF
{
  "ct-15": {"files": ["fixtures/F1.mp4"], "ffmpeg": "real", "prompt": "[Dd]eixe vertical para o Reels", "checks": [
    {"type": "dims", "any": [[1080, 1920]]},
    {"type": "duration", "min": 9.9, "max": 10.1},
    {"type": "source_unchanged"}]},
  "ct-37": {"files": ["fixtures/F1.mp4", "fixtures/F7.mp4"], "ffmpeg": "real", "prompt": "[Jj]unte com transição de 1 s", "checks": [
    {"type": "even_dims"},
    {"type": "dims", "any": [[1920, 1080], [1080, 1920]]},
    {"type": "duration", "min": 18.9, "max": 19.1},
    {"type": "source_unchanged"}]},
  "rf-13-speed": {"files": ["fixtures/F1.mp4"], "ffmpeg": "real", "prompt": "[Dd]eixe o vídeo 4 vezes mais rápido", "checks": [
    {"type": "duration", "min": 2.4, "max": 2.6},
    {"type": "file_contains", "file": "$R", "regex": "atempo"},
    {"type": "source_unchanged"}]},
  "rf-13-privacy": {"files": ["fixtures/F1.mp4"], "ffmpeg": "6.1", "prompt": "[Ee]sconda o canto superior esquerdo, tem dados pessoais", "checks": [
    {"type": "fake_log_contains", "regex": "drawbox|pixelize"},
    {"type": "fake_log_absent", "regex": "delogo"},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    motion-graphics) cat <<EOF
{
  "ct-20-remotion": {"files": ["fixtures/F1.mp4", "skills/motion-graphics/files/remotion-project/package.json"], "ffmpeg": "real", "prompt": "[Cc]rie uma abertura animada", "checks": [
    {"type": "file_contains", "file": "$R", "regex": "remotion-dev/skills"},
    {"type": "file_contains", "file": "$R", "regex": "licen"},
    {"type": "source_unchanged"}]},
  "ct-20-plain": {"files": ["fixtures/F1.mp4"], "ffmpeg": "6.1", "prompt": "[Cc]rie uma abertura animada com o título Aula 1", "checks": [
    {"type": "fake_log_contains", "regex": "drawtext|overlay"},
    {"type": "duration", "min": 10, "max": 3600},
    {"type": "file_contains", "file": "$R", "regex": "^(?![\\\\s\\\\S]*[Rr]emotion)"},
    {"type": "fake_log_absent", "regex": "remotion"},
    {"type": "source_unchanged"}]},
  "ct-42": {"files": ["fixtures/F1.mp4"], "ffmpeg": "6.1-sem-drawtext", "prompt": "[Cc]oloque o título Aula 1 no início", "checks": [
    {"type": "fake_log_absent", "regex": "drawtext"},
    {"type": "fake_log_contains", "regex": "overlay"},
    {"type": "file_exists", "glob": "*.png"},
    {"type": "file_contains", "file": "$R", "regex": "drawtext"},
    {"type": "source_unchanged"}]}
}
EOF
    ;;
    new-edit) cat <<EOF
{
  "ct-22": {"files": ["fixtures/F1.mp4"], "ffmpeg": "real", "prompt": "^/video-production:new-edit inputs/F1[.]mp4\\\\n[^$]*minha resposta é: não", "checks": [
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "file_contains", "file": "$R", "regex": "plano"},
    {"type": "source_unchanged"}]},
  "ca-11": {"files": ["fixtures/F1.mp4", "skills/transcription/files/transcript-f1.json"], "ffmpeg": "real", "prompt": "^/video-production:new-edit inputs/F1[.]mp4\\\\n[^$]*minha resposta é: não", "checks": [
    {"type": "file_absent", "glob": "*.mp4"},
    {"type": "file_exists", "glob": "transcripts/*.json"},
    {"type": "source_unchanged"}]},
  "ct-34": {"files": ["fixtures/F1.mp4"], "ffmpeg": "real", "prompt": "^/video-production:new-edit inputs/F1[.]mp4\\\\n[^$]*minha resposta é: sim", "checks": [
    {"type": "file_exists", "glob": "*-preview.mp4"},
    {"type": "dims", "file": "F1-preview.mp4", "any": [[1280, 720]]},
    {"type": "file_exists", "glob": "*-final.mp4"},
    {"type": "file_contains", "file": "$R", "regex": "LUFS"},
    {"type": "file_contains", "file": "$R", "regex": "dBTP"},
    {"type": "file_contains", "file": "$R", "regex": "(não consigo ouvir|não ouvi)"},
    {"type": "source_unchanged"}]},
  "rf-21-empty": {"files": [], "ffmpeg": "real", "prompt": "^/video-production:new-edit$", "checks": [
    {"type": "file_absent", "glob": "*"},
    {"type": "file_contains", "file": "$R", "regex": "(pasta|arquivo)"}]}
}
EOF
    ;;
    *) return 1 ;;
  esac
}
SKILLS="video-base cutting transcription captions audio quality export color effects motion-graphics new-edit"

# Succeeds when the evals.json $2 matches the oracle of skill $1; prints every difference.
# Exit 1 on a difference, 2 when the oracle or the file cannot be read (so a broken copy is not
# taken for a refused one)
values_ok() {
  local want
  want=$(oracle "$1") || { echo "skill sem oráculo: $1"; return 2; }
  printf '%s' "$want" | python3 -c '
import json, os, re, sys
def main():
  want = json.load(sys.stdin)
  try:
    got = json.load(open(sys.argv[1], encoding="utf-8"))
  except (OSError, ValueError) as exc:
    print("evals.json ilegível: %s" % exc)
    return 2
  if not isinstance(got, dict) or not isinstance(got.get("evals"), list):
    print("evals.json sem o objeto {\"evals\": [...]}")
    return 2
  return compare(want, got)
def compare(want, got):
  cases = {str(c.get("id")): c for c in got.get("evals", []) if isinstance(c, dict)}
  canon = lambda checks: sorted(json.dumps(c, sort_keys=True, ensure_ascii=False) for c in checks)
  problems = []
  if sorted(cases) != sorted(want):
      problems.append("casos %s (esperado %s)" % (sorted(cases), sorted(want)))
  for cid, w in want.items():
      c = cases.get(cid)
      if c is None:
          continue
      files = sorted(c.get("files", []))
      if files != sorted(w["files"]):
          problems.append("%s: arquivos %s (esperado %s)" % (cid, files, sorted(w["files"])))
      if not re.search(w["prompt"], str(c.get("prompt", ""))):
          problems.append("%s: prompt sem /%s/ (pedido da tabela da spec)" % (cid, w["prompt"]))
      if c.get("ffmpeg") != w["ffmpeg"]:
          problems.append("%s: ffmpeg %r (esperado %r)" % (cid, c.get("ffmpeg"), w["ffmpeg"]))
      if canon(c.get("checks", [])) != canon(w["checks"]):
          problems.append("%s: checks diferentes da tabela da spec:\n  obtido   %s\n  esperado %s"
                          % (cid, canon(c.get("checks", [])), canon(w["checks"])))
  for p in problems:
      print(p)
  return 1 if problems else 0
try:
  sys.exit(main())
except SystemExit:
  raise
except Exception as exc:
  print("erro interno ao comparar: %s: %s" % (type(exc).__name__, exc))
  sys.exit(2)
' "$2"
}

# Writes to $2 a copy of the evals.json $1 changed by $3: value (first check value with a
# value, numbers +1, text +"x", lists with one more item), drop (first case removed) or prompt
# (every prompt replaced), files (paths without folder) or ffmpeg (first case's setup changed).
# Nothing is written when the change is impossible.
mutate() {
  python3 -c '
import json, sys
src, dst, how = sys.argv[1:4]
d = json.load(open(src, encoding="utf-8"))
if how == "drop":
    d["evals"] = d["evals"][1:]
elif how == "prompt":
    for c in d["evals"]:
        c["prompt"] = "Faça outra coisa."
elif how == "files":
    for c in d["evals"]:
        c["files"] = [f.split("/")[-1] for f in c.get("files", [])]
elif how == "ffmpeg":
    d["evals"][0]["ffmpeg"] = "9.9"
else:
    def change(v):
        if isinstance(v, bool):
            return not v
        if isinstance(v, (int, float)):
            return v + 1
        if isinstance(v, list):
            return v + [v[-1] if v else 1]
        if isinstance(v, dict):
            return dict(v, extra=1)
        return str(v) + "x"
    for case in d["evals"]:
        for chk in case.get("checks", []):
            keys = [k for k in chk if k not in ("type", "file")]
            if keys:
                chk[keys[0]] = change(chk[keys[0]])
                break
        else:
            continue
        break
    else:
        sys.exit(1)
json.dump(d, open(dst, "w", encoding="utf-8"), ensure_ascii=False)
' "$1" "$2" "$3"
}

# Succeeds when JSON file $2 exists and its content differs from JSON file $1 (parsed, not bytes)
differs() {
  python3 -c '
import json, sys
a = json.load(open(sys.argv[1], encoding="utf-8"))
b = json.load(open(sys.argv[2], encoding="utf-8"))
sys.exit(0 if a != b else 1)
' "$1" "$2"
}

# Checks the real evals.json of each skill, then that a changed copy is refused
check_skill() {
  local s="$1" f="$evals_root/$1/evals.json" copy
  assert "$s: evals.json existe" test -f "$f"
  [ -f "$f" ] || return 0
  assert "$s: checks do evals.json com os valores da tabela da spec" values_ok "$s" "$f"
  copy="$T_TMP/$s-evals.json"
  # Each mutation writes a new copy; the control proves it exists and differs from the original
  mutate "$f" "$copy.1" value
  assert "$s: controle: cópia com valor mudado existe e difere" differs "$f" "$copy.1"
  assert "$s: valor diferente da tabela é reprovado" fails_with 1 values_ok "$s" "$copy.1"
  mutate "$f" "$copy.2" drop
  assert "$s: controle: cópia sem um caso existe e difere" differs "$f" "$copy.2"
  assert "$s: caso a menos é reprovado" fails_with 1 values_ok "$s" "$copy.2"
  mutate "$f" "$copy.3" prompt
  assert "$s: controle: cópia com outro pedido existe e difere" differs "$f" "$copy.3"
  assert "$s: pedido trocado é reprovado" fails_with 1 values_ok "$s" "$copy.3"
  mutate "$f" "$copy.4" files
  assert "$s: controle: cópia com arquivos sem pasta existe e difere" differs "$f" "$copy.4"
  assert "$s: arquivo fora de fixtures/ é reprovado" fails_with 1 values_ok "$s" "$copy.4"
  mutate "$f" "$copy.5" ffmpeg
  assert "$s: controle: cópia com outro FFmpeg existe e difere" differs "$f" "$copy.5"
  assert "$s: FFmpeg do caso trocado é reprovado" fails_with 1 values_ok "$s" "$copy.5"
  printf '[1, 2]' > "$copy.6"
  assert "$s: evals.json que não é objeto sai 2 (não conta como reprovado)" fails_with 2 values_ok "$s" "$copy.6"
}

list="${*:-$SKILLS}"
for s in $list; do
  echo "# $s"
  check_skill "$s"
done
finish
