#!/usr/bin/env bash
# SessionStart hook: counts the video files of the project (3 levels, any letter case) and looks for
# a Remotion project, then emits one factual line with the FFmpeg version, the filters and encoders
# the skills decide on, the optional tools in PATH and the Python packages found without importing
# them (RF-16). Silent when there is no video and no Remotion project, and in / and $HOME (D-16).
# Pure bash with find, awk, grep and sed: Linux, macOS (bash 3.2) and Git Bash. Writes nothing.

root="${CLAUDE_PROJECT_DIR:-$PWD}"
[ -n "$root" ] && [ -d "$root" ] || exit 0
root=$(cd "$root" 2>/dev/null && pwd) || exit 0
home=$(cd "${HOME:-/nonexistent}" 2>/dev/null && pwd)

# Skip the filesystem root and the home directory to avoid scanning unrelated trees
if [ "$root" = "/" ] || [ "$root" = "$home" ]; then
  exit 0
fi

# Video files up to 3 levels down, ignoring dependency, build and output folders. Names are never
# read: each match prints one NUL byte, which are counted (names with newlines count once)
videos=$(find "$root" -maxdepth 3 \
  \( -type d \( -name node_modules -o -name .git -o -name vendor -o -name dist -o -name build -o -name edit \) \) -prune \
  -o -type f \( -iname '*.mp4' -o -iname '*.mov' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.m4v' \
     -o -iname '*.avi' -o -iname '*.mts' -o -iname '*.mxf' \) -print0 2>/dev/null | tr -dc '\000' | wc -c | tr -d ' ')
videos=${videos:-0}

remotion=não
if [ -f "$root/package.json" ] && grep -qE '"(remotion|@remotion/[A-Za-z0-9._-]+)"[[:space:]]*:' "$root/package.json" 2>/dev/null; then
  remotion=sim
fi

# Nothing to edit: stay silent
if [ "$videos" -eq 0 ] && [ "$remotion" = não ]; then
  exit 0
fi

yes_no() { if [ "$1" -eq 0 ]; then printf 'sim'; else printf 'não'; fi; }

filters_txt=""
encoders_txt=""
if command -v ffmpeg >/dev/null 2>&1; then
  raw=$(ffmpeg -hide_banner -version 2>/dev/null </dev/null | awk 'NR == 1 { print $3 }')
  case "$raw" in
    [nN][0-9]*|[0-9]*) version="${raw#[nN]}"; version="${version%%-*}" ;;
    '') version="?" ;;
    *) version="$raw" ;;
  esac
  ff="ffmpeg $version"
  filter_list=$(ffmpeg -hide_banner -filters 2>/dev/null </dev/null | awk '{ print $2 }')
  encoder_list=$(ffmpeg -hide_banner -encoders 2>/dev/null </dev/null | awk '{ print $2 }')
  for f in whisper subtitles drawtext vidstabdetect zscale; do
    printf '%s\n' "$filter_list" | grep -qx "$f"
    filters_txt="$filters_txt $f=$(yes_no $?)"
  done
  for e in libx265 libsvtav1; do
    printf '%s\n' "$encoder_list" | grep -qx "$e"
    encoders_txt="$encoders_txt $e=$(yes_no $?)"
  done
else
  ff="ffmpeg não encontrado"
  for f in whisper subtitles drawtext vidstabdetect zscale; do filters_txt="$filters_txt $f=?"; done
  for e in libx265 libsvtav1; do encoders_txt="$encoders_txt $e=?"; done
fi

tools_txt=""
for t in auto-editor scenedetect espeak-ng; do
  command -v "$t" >/dev/null 2>&1
  tools_txt="$tools_txt $t=$(yes_no $?)"
done

# Python packages by importlib.util.find_spec (nothing imported). A python3 that hangs or fails
# (the Microsoft Store shortcut on Windows) counts as absent: its answer is read with a 2 s limit
# (macOS has no timeout command) and the process is then stopped. Its output goes to a pipe of its
# own, so a hung child process cannot hold the hook open.
py=""
if command -v python3 >/dev/null 2>&1; then
  exec 3< <(sh -c 'echo "$$"; exec python3 -c "$1"' sh 'import importlib.util as u
print(" ".join("1" if u.find_spec(m) else "0" for m in ("faster_whisper", "whisperx")))' </dev/null 2>/dev/null)
  pypid=""
  read -t 2 -r pypid <&3
  read -t 2 -r py <&3 || py=""
  exec 3<&-
  case "$pypid" in
    ''|*[!0-9]*) ;;
    *) [ "$pypid" -gt 0 ] && kill "$pypid" 2>/dev/null ;;
  esac
fi
case "$py" in
  "1 1") fw=sim; wx=sim ;;
  "1 0") fw=sim; wx=não ;;
  "0 1") fw=não; wx=sim ;;
  *) fw=não; wx=não ;;
esac

msg="video-production: $videos vídeo(s); $ff; filtros:$filters_txt; encoders:$encoders_txt; ferramentas:$tools_txt; python: faster_whisper=$fw whisperx=$wx; remotion=$remotion"

# JSON string escape (the version comes from the ffmpeg binary); control characters are dropped
json_escape() {
  printf '%s' "$1" | tr -d '\000-\037' | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' "$(json_escape "$msg")"
exit 0
