#!/usr/bin/env bash
# SessionStart hook: counts the video files of the project (3 levels, any letter case) and looks for
# a Remotion project, then emits one factual line with the FFmpeg version, the filters and encoders
# the skills decide on, the optional tools in PATH and the Python packages found without importing
# them (RF-16). Silent when there is no video and no Remotion project, and in /, a drive root and
# $HOME (D-16). Pure bash with find, awk, grep and sed: Linux, macOS (bash 3.2) and Git Bash.
# Writes nothing. FFmpeg and Python run in parallel and are read until a 4 s deadline (timeout: 5 s).

deadline=$((SECONDS + 4))
cr=$(printf '\r')

root="${CLAUDE_PROJECT_DIR:-$PWD}"
[ -n "$root" ] && [ -d "$root" ] || exit 0
# Physical paths: Claude Code reports the project folder with symlinks resolved
root=$(cd "$root" 2>/dev/null && pwd -P) || exit 0
home=$(cd "${HOME:-/nonexistent}" 2>/dev/null && pwd -P)

# Skip the filesystem root, a Git Bash drive root and the home directory
case "$root" in
  /|//|/[A-Za-z]) exit 0 ;;
esac
[ "$root" = "$home" ] && exit 0

# Video files up to 3 levels down (regular files or links), ignoring dependency, build and output
# folders and macOS "._" metadata files. A lowercase .mts is also a TypeScript module, so .mts
# counts only above 256 KiB. Names are never read: each match prints one NUL byte, which are counted.
# The scan starts at "$root/." so a project folder that is itself named build or edit is still scanned.
videos=$(find "$root/." -maxdepth 3 \
  \( -type d \( -name node_modules -o -name .git -o -name vendor -o -name dist -o -name build -o -name edit \) \) -prune \
  -o \( -type f -o -type l \) ! -name '._*' \
     \( -iname '*.mp4' -o -iname '*.mov' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.m4v' \
        -o -iname '*.avi' -o -iname '*.mxf' -o \( -iname '*.mts' -size +256k \) \) -print0 2>/dev/null \
  | tr -dc '\000' | wc -c | tr -d ' ')
videos=${videos:-0}

remotion=não
if [ -f "$root/package.json" ] && grep -qE '"(remotion|@remotion/[A-Za-z0-9._-]+)"[[:space:]]*:' "$root/package.json" 2>/dev/null; then
  remotion=sim
fi

# Nothing to edit: stay silent
if [ "$videos" -eq 0 ] && [ "$remotion" = não ]; then
  exit 0
fi

# Starts a command whose first output line is its own PID, so it can be stopped at the deadline.
# Runs from / with no input, so nothing of the project is executed or written by it.
start() {
  (cd / && exec sh -c 'echo "$$"; exec "$@"' sh "$@" </dev/null 2>/dev/null)
}

# Prints the lines of the command started on fd $1 until it ends or the deadline passes, then
# stops it. A trailing CR (Windows programs) is removed from each line.
drain() {
  local fd="$1" pid="" line left
  left=$((deadline - SECONDS))
  [ "$left" -ge 1 ] || left=1
  IFS= read -t "$left" -r -u "$fd" pid || return 0
  while [ "$SECONDS" -lt "$deadline" ]; do
    left=$((deadline - SECONDS))
    line=""
    if IFS= read -t "$left" -r -u "$fd" line; then
      printf '%s\n' "${line%"$cr"}"
    else
      [ -n "$line" ] && printf '%s\n' "${line%"$cr"}"
      break
    fi
  done
  case "$pid" in
    ''|*[!0-9]*) ;;
    *) [ "$pid" -gt 0 ] && kill "$pid" 2>/dev/null ;;
  esac
  return 0
}

yes_no() { if [ "$1" -eq 0 ]; then printf 'sim'; else printf 'não'; fi; }

# Python candidates: python3, and python for Windows installs where python3 is the Store shortcut.
# On macOS without the Command Line Tools, /usr/bin/python3 only opens an install dialog: skipped.
snippet='import importlib.util as u
print(" ".join("1" if u.find_spec(m) else "0" for m in ("faster_whisper", "whisperx")))'
use_python() {
  local p
  p=$(command -v "$1" 2>/dev/null) || return 1
  if [ "$p" = /usr/bin/python3 ] && [ "$(uname -s 2>/dev/null)" = Darwin ] && ! xcode-select -p >/dev/null 2>&1; then
    return 1
  fi
  return 0
}

have_ffmpeg=0
command -v ffmpeg >/dev/null 2>&1 && have_ffmpeg=1
if [ "$have_ffmpeg" -eq 1 ]; then
  exec 3< <(start ffmpeg -hide_banner -version)
  exec 4< <(start ffmpeg -hide_banner -filters)
  exec 5< <(start ffmpeg -hide_banner -encoders)
fi
have_py3=0; have_py=0
if use_python python3; then
  have_py3=1
  exec 6< <(start python3 -B -c "$snippet")
fi
if use_python python; then
  have_py=1
  exec 7< <(start python -B -c "$snippet")
fi

filters_txt=""
encoders_txt=""
raw=""
if [ "$have_ffmpeg" -eq 1 ]; then
  raw=$(drain 3 | awk 'NR == 1 { print $3 }')
  filter_list=$(drain 4 | awk '{ print $2 }')
  encoder_list=$(drain 5 | awk '{ print $2 }')
  exec 3<&- 4<&- 5<&-
fi
if [ "$have_ffmpeg" -eq 1 ] && [ -n "$raw" ]; then
  case "$raw" in
    *-git-*) version="$raw" ;;
    [nN][0-9]*|[0-9]*) version="${raw#[nN]}"; version="${version%%-*}" ;;
    *) version="$raw" ;;
  esac
  ff="ffmpeg $version"
  for f in whisper subtitles drawtext vidstabdetect zscale; do
    printf '%s\n' "$filter_list" | grep -qx "$f"
    filters_txt="$filters_txt $f=$(yes_no $?)"
  done
  for e in libx265 libsvtav1; do
    printf '%s\n' "$encoder_list" | grep -qx "$e"
    encoders_txt="$encoders_txt $e=$(yes_no $?)"
  done
else
  # Not in PATH, or in PATH but it did not answer: nothing is known about filters and encoders
  if [ "$have_ffmpeg" -eq 1 ]; then ff="ffmpeg não respondeu"; else ff="ffmpeg não encontrado"; fi
  for f in whisper subtitles drawtext vidstabdetect zscale; do filters_txt="$filters_txt $f=?"; done
  for e in libx265 libsvtav1; do encoders_txt="$encoders_txt $e=?"; done
fi

tools_txt=""
for t in auto-editor scenedetect espeak-ng; do
  command -v "$t" >/dev/null 2>&1
  tools_txt="$tools_txt $t=$(yes_no $?)"
done

# First usable answer: python3, then python
py=""
if [ "$have_py3" -eq 1 ]; then
  py=$(drain 6 | head -n 1)
  exec 6<&-
fi
case "$py" in
  "0 0"|"0 1"|"1 0"|"1 1") [ "$have_py" -eq 1 ] && exec 7<&- ;;
  *) if [ "$have_py" -eq 1 ]; then py=$(drain 7 | head -n 1); exec 7<&-; fi ;;
esac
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
