#!/usr/bin/env bash
# SessionStart hook: counts the video files of the project (3 levels, any letter case) and looks for
# a Remotion project, then emits one factual line with the FFmpeg version, the filters and encoders
# the skills decide on, the optional tools in PATH and the Python packages found without importing
# them (RF-16). Silent when there is no video and no Remotion project, and in /, a drive root and
# $HOME (D-16). Pure bash with find, awk, grep and sed: Linux, macOS (bash 3.2) and Git Bash.
# Writes nothing. FFmpeg and Python run in parallel; each one is stopped after at most 3 s from the
# start of the hook (at least 1 s), so the line is out in about 4 s at worst (hook timeout: 5 s).

cr=$(printf '\r')

root="${CLAUDE_PROJECT_DIR:-$PWD}"
[ -n "$root" ] && [ -d "$root" ] || exit 0
# Physical paths: Claude Code reports the project folder with symlinks resolved
root=$(cd "$root" 2>/dev/null && pwd -P) || exit 0
home=$(cd "${HOME:-/nonexistent}" 2>/dev/null && pwd -P)

# Skip the filesystem root, a drive root (Git Bash /c, Cygwin /cygdrive/c, WSL /mnt/c) and the
# home directory. A one-letter folder such as /w on Linux or macOS is an ordinary project.
case "$root" in
  /|//) exit 0 ;;
esac
case "$(uname -s 2>/dev/null)" in
  MINGW*|MSYS*|CYGWIN*)
    case "$root" in /[A-Za-z]|/cygdrive/[A-Za-z]) exit 0 ;; esac ;;
  Linux)
    if grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; then
      case "$root" in /mnt/[A-Za-z]) exit 0 ;; esac
    fi ;;
esac
[ "$root" = "$home" ] && exit 0

# Video files up to 3 levels down, ignoring dependency, build and output folders and macOS "._"
# metadata files. A lowercase .mts is also a TypeScript module, so .mts counts only above 256 KiB.
# A link counts only when it leads to a regular file (the size rule applies to that file); dangling
# links and links to folders do not. Names are never read: each match prints one NUL byte (with
# -print0, after its name), and only the NUL bytes are counted. The scan starts at "$root/." so a
# project folder that is itself named build or edit is still scanned.
videos=$(find "$root/." -maxdepth 3 \
  \( -type d \( -name node_modules -o -name .git -o -name vendor -o -name dist -o -name build -o -name edit \) \) -prune \
  -o ! -name '._*' \( \
     \( -type f \( -iname '*.mp4' -o -iname '*.mov' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.m4v' \
        -o -iname '*.avi' -o -iname '*.mxf' -o \( -iname '*.mts' -size +256k \) \) -print0 \) \
     -o \( -type l \( -iname '*.mp4' -o -iname '*.mov' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.m4v' \
        -o -iname '*.avi' -o -iname '*.mxf' -o -iname '*.mts' \) \
        -exec sh -c 'for f; do
          [ -f "$f" ] || continue
          case "$f" in *.[mM][tT][sS]) n=$(wc -c < "$f" | tr -d " "); [ "${n:-0}" -gt 262144 ] || continue ;; esac
          printf "\\000"
        done' sh {} + \) \) 2>/dev/null \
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

# Runs a command in folder $1 with no input and stops it (and its direct children, as a version
# manager shim has) after $2 seconds, then prints rc=N (its exit status) on a line of its own. The output
# is complete only when that line says rc=0. Called inside a process substitution, so it replaces
# that subshell and leaves nothing behind that holds the hook's own output.
probe() {
  local dir="$1" t="$2"
  shift 2
  cd "$dir" 2>/dev/null || cd / || return 0
  exec sh -c '
    t=$1; shift
    "$@" </dev/null 2>/dev/null &
    p=$!
    (sleep "$t"; c=$(pgrep -P "$p"); kill "$p"; [ -n "$c" ] && kill $c) </dev/null >/dev/null 2>&1 &
    w=$!
    wait "$p"; rc=$?
    kill "$w" 2>/dev/null
    echo "rc=$rc"' sh "$t" "$@" 2>/dev/null
}

# Prints the lines that arrive on fd $1 until it ends or the read deadline passes. The probes end by
# themselves before that deadline, so their answers are already waiting when an earlier fd was slow.
drain() {
  local fd="$1" line left late=0
  # Past the deadline, what already waits in the pipe is still read (it was answered in time): 0.1 s
  # per fd, and at most 20 lines. The clock of $SECONDS is in whole seconds and may turn just before
  # this check, so it cannot decide alone. bash 3.2 (macOS) only waits whole seconds: it reads late
  # only within the second of the deadline, to stay inside the 5 s of the hook.
  while :; do
    left=$((read_deadline - SECONDS))
    if [ "$left" -lt 1 ]; then
      late=$((late + 1))
      [ "$late" -le 20 ] || break
      if [ "${BASH_VERSINFO[0]}" -ge 4 ]; then
        left=0.1
      else
        [ "$left" -eq 0 ] || break
        left=1
      fi
    fi
    line=""
    if IFS= read -t "$left" -r -u "$fd" line; then
      printf '%s\n' "${line%"$cr"}"
    else
      [ -n "$line" ] && printf '%s\n' "${line%"$cr"}"
      break
    fi
  done
  return 0
}

# Value of the line "<key>=..." in the drained text $2 (first match)
field() { printf '%s\n' "$2" | awk -v k="$1=" 'index($0, k) == 1 { print substr($0, length(k) + 1); exit }'; }

yes_no() { if [ "$1" -eq 0 ]; then printf 'sim'; else printf 'não'; fi; }

# Python candidates: python3, and python for Windows installs where python3 is the Store shortcut.
# On macOS without the Command Line Tools, /usr/bin/python3 only opens an install dialog: skipped.
# Python runs in the project folder, so a version manager (pyenv, asdf, mise) picks the project's
# own interpreter, but the folder itself is removed from sys.path before any lookup: a types.py or a
# faster_whisper/ folder of the project is neither run nor taken for an installed package.
# PYTHONPATH keeps only its absolute items: an empty or relative one means the current folder, and a
# sitecustomize.py of the project would run when python starts, before the snippet.
if [ -n "${PYTHONPATH:-}" ]; then
  sep=:
  [ "${OS:-}" = Windows_NT ] && sep=';'
  rest="$PYTHONPATH$sep"
  kept=""
  while [ -n "$rest" ]; do
    item=${rest%%"$sep"*}
    rest=${rest#*"$sep"}
    case "$item" in
      /*|[A-Za-z]:[/\\]*) kept="$kept${kept:+$sep}$item" ;;
    esac
  done
  if [ -n "$kept" ]; then export PYTHONPATH="$kept"; else unset PYTHONPATH; fi
fi
snippet='import sys
sys.path[:] = [p for p in sys.path if p not in ("", ".")]
import importlib.util as u
print(" ".join("1" if u.find_spec(m) else "0" for m in ("faster_whisper", "whisperx")))'
use_python() {
  local p
  p=$(command -v "$1" 2>/dev/null) || return 1
  if [ "$p" = /usr/bin/python3 ] && [ "$(uname -s 2>/dev/null)" = Darwin ] && ! xcode-select -p >/dev/null 2>&1; then
    return 1
  fi
  return 0
}

# Each probe may run until 3 s after the start of the hook, and at least 1 s; reading stops 1 s later
wait_s=$((3 - SECONDS))
[ "$wait_s" -ge 1 ] || wait_s=1
read_deadline=$((SECONDS + wait_s + 1))
F_WANT="whisper subtitles drawtext vidstabdetect zscale"
E_WANT="libx265 libsvtav1"
pick='BEGIN { n = split(w, a, " "); for (i = 1; i <= n; i++) want[a[i]] = 1 }
/^rc=/ { print; next } ($2 in want) { print "x=" $2 }'
first='{ sub(/\r$/, "") } /^rc=/ { print; next } !seen { seen = 1; print "x=" $0 }'

have_ffmpeg=0
command -v ffmpeg >/dev/null 2>&1 && have_ffmpeg=1
if [ "$have_ffmpeg" -eq 1 ]; then
  exec 3< <(exec 2>/dev/null 3<&- 4<&- 5<&- 6<&- 7<&-; probe / "$wait_s" ffmpeg -hide_banner -version | awk '/^rc=/ { print; next } !seen { seen = 1; print "x=" $3 }')
  exec 4< <(exec 2>/dev/null 3<&- 4<&- 5<&- 6<&- 7<&-; probe / "$wait_s" ffmpeg -hide_banner -filters | awk -v w="$F_WANT" "$pick")
  exec 5< <(exec 2>/dev/null 3<&- 4<&- 5<&- 6<&- 7<&-; probe / "$wait_s" ffmpeg -hide_banner -encoders | awk -v w="$E_WANT" "$pick")
fi
have_py3=0; have_py=0
if use_python python3; then
  have_py3=1
  exec 6< <(exec 2>/dev/null 3<&- 4<&- 5<&- 6<&- 7<&-; probe "$root" "$wait_s" python3 -B -c "$snippet" | awk "$first")
fi
if use_python python; then
  have_py=1
  exec 7< <(exec 2>/dev/null 3<&- 4<&- 5<&- 6<&- 7<&-; probe "$root" "$wait_s" python -B -c "$snippet" | awk "$first")
fi

filters_txt=""
encoders_txt=""
raw=""
if [ "$have_ffmpeg" -eq 1 ]; then
  out=$(drain 3)
  [ "$(field rc "$out")" = 0 ] && raw=$(field x "$out")
  filter_out=$(drain 4)
  encoder_out=$(drain 5)
  exec 3<&- 4<&- 5<&-
fi
if [ "$have_ffmpeg" -eq 1 ] && [ -n "$raw" ]; then
  case "$raw" in
    *-git-*) version="$raw" ;;
    [nN][0-9]*|[0-9]*) version="${raw#[nN]}"; version="${version%%-*}" ;;
    *) version="$raw" ;;
  esac
  ff="ffmpeg $version"
  # A list that did not come out whole (stopped, or an error) says nothing: ? for each entry
  for f in $F_WANT; do
    if [ "$(field rc "$filter_out")" = 0 ]; then
      printf '%s\n' "$filter_out" | grep -qx "x=$f"
      filters_txt="$filters_txt $f=$(yes_no $?)"
    else
      filters_txt="$filters_txt $f=?"
    fi
  done
  for e in $E_WANT; do
    if [ "$(field rc "$encoder_out")" = 0 ]; then
      printf '%s\n' "$encoder_out" | grep -qx "x=$e"
      encoders_txt="$encoders_txt $e=$(yes_no $?)"
    else
      encoders_txt="$encoders_txt $e=?"
    fi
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

# First usable answer: python3, then python. A probe that is not read is still stopped on time.
py_answer() {
  local out
  out=$(drain "$1")
  [ "$(field rc "$out")" = 0 ] && field x "$out"
}
py=""
if [ "$have_py3" -eq 1 ]; then
  py=$(py_answer 6)
  exec 6<&-
fi
case "$py" in
  "0 0"|"0 1"|"1 0"|"1 1") [ "$have_py" -eq 1 ] && exec 7<&- ;;
  *) if [ "$have_py" -eq 1 ]; then py=$(py_answer 7); exec 7<&-; fi ;;
esac
case "$py" in
  "1 1") fw=sim; wx=sim ;;
  "1 0") fw=sim; wx=não ;;
  "0 1") fw=não; wx=sim ;;
  *) fw=não; wx=não ;;
esac
# The plugin's own virtual environment, where the README installs the engines: only looked at, never run
venv="${HOME:-}/.cache/video-production/venv"
if [ -n "${HOME:-}" ] && [ -d "$venv" ]; then
  for d in "$venv"/lib/python*/site-packages "$venv"/Lib/site-packages; do
    [ -d "$d/faster_whisper" ] && fw=sim
    [ -d "$d/whisperx" ] && wx=sim
  done
fi

msg="video-production: $videos vídeo(s); $ff; filtros:$filters_txt; encoders:$encoders_txt; ferramentas:$tools_txt; python: faster_whisper=$fw whisperx=$wx; remotion=$remotion"

# JSON string escape (the version comes from the ffmpeg binary); control characters are dropped
json_escape() {
  printf '%s' "$1" | tr -d '\000-\037' | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' "$(json_escape "$msg")"
exit 0
