#!/usr/bin/env bash
# Runs the script checks ("checks") of one case of an evals.json (RF-25, RF-30) against the
# output folder of an execution and prints one line "PASS|FAIL <type> <detail>" per check.
# Usage: bash scripts/check-evals.sh <evals.json> <id> <output folder> [--origem <file>]
#   <output folder> is run-K/inputs/edit/ (D16): run-K/inputs.sha256, run-K/fake-ffmpeg.log and
#   run-K/outputs/response.md are found from it, even when the folder itself was never created.
#   --origem: source video for mean_color_delta (default: the single video in run-K/inputs/).
# Exit: 0 every check passed, 1 some check failed, 2 invalid usage, unknown id or type,
# missing field or missing dependency (python3, ffmpeg, ffprobe).
# Text lengths are counted in characters (python3), never in bytes.

set -u

if ! command -v python3 >/dev/null 2>&1; then
  echo "ERRO: python3 é necessário para o check-evals.sh"; exit 2
fi

exec python3 -I - "$@" <<'PY'
import fnmatch, json, math, os, re, subprocess, sys

VIDEO_EXT = ('.mp4', '.mov', '.mkv', '.webm', '.m4v', '.avi', '.mts', '.mxf', '.gif')

def usage(msg):
    print('ERRO: ' + msg)
    print('uso: check-evals.sh <evals.json> <id> <pasta-saída> [--origem <arquivo>]')
    sys.exit(2)

args = sys.argv[1:]
origin = None
if '--origem' in args:
    i = args.index('--origem')
    if i + 1 >= len(args) or not args[i + 1]:
        usage('--origem exige um arquivo')
    origin = args[i + 1]
    del args[i:i + 2]
if len(args) != 3:
    usage('número de argumentos inválido')
evals_path, case_id, out_dir = args
if not evals_path or not case_id or not out_dir:
    usage('argumento vazio')

try:
    with open(evals_path, encoding='utf-8') as fh:
        evals = json.load(fh)
except (OSError, ValueError) as exc:
    usage('não foi possível ler %s: %s' % (evals_path, exc))
if not isinstance(evals, dict) or not isinstance(evals.get('evals'), list):
    usage('%s não tem o objeto {"evals": [...]}' % evals_path)
cases = [c for c in evals['evals'] if isinstance(c, dict) and str(c.get('id')) == case_id]
if len(cases) != 1:
    usage('caso "%s" não encontrado (ou repetido) em %s' % (case_id, evals_path))
checks = cases[0].get('checks')
if not isinstance(checks, list) or not checks:
    usage('caso "%s" sem lista "checks"' % case_id)

out_dir = os.path.normpath(os.path.abspath(out_dir))
run_dir = os.path.dirname(os.path.dirname(out_dir))
inputs_dir = os.path.join(run_dir, 'inputs')

REQUIRED = {
    'duration': ('min', 'max'), 'loudness': ('min', 'max'), 'true_peak': ('max',),
    'pix_fmt': ('value',), 'vcodec': ('value',), 'acodec': ('value',), 'scodec': ('value',),
    'color_tags': ('value',), 'sample_rate': ('value',), 'faststart': (), 'even_dims': (),
    'source_unchanged': (), 'dims': ('any',), 'aspect_delta': ('ref', 'max_pct'),
    'srt_rules': ('fps',), 'ass_dynamic': (), 'silence_gaps': ('expect',),
    'junction_peaks': (), 'av_drift': ('max_ms',), 'mean_color_delta': ('min',),
    'filesize_max': ('bytes',), 'file_absent': ('glob',), 'file_exists': ('glob',),
    'file_contains': ('file', 'regex'), 'fake_log_contains': ('regex',), 'fake_log_absent': ('regex',),
}
NEEDS_FF = {'duration', 'loudness', 'true_peak', 'pix_fmt', 'vcodec', 'acodec', 'scodec', 'color_tags',
            'sample_rate', 'even_dims', 'dims', 'aspect_delta', 'silence_gaps', 'junction_peaks',
            'av_drift', 'mean_color_delta'}

NUMBER = ('min', 'max', 'max_pct', 'max_ms', 'bytes', 'fps', 'window_ms', 'max_db', 'floor_db', 'd',
          'max_chars', 'max_lines', 'max_cps', 'min_dur', 'max_dur', 'min_gap_frames', 'max_words', 'count')
TEXT = ('file', 'glob', 'regex', 'noise', 'flags')

def is_num(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool)

def is_pair(v):
    return isinstance(v, list) and len(v) == 2 and all(is_num(x) and x > 0 for x in v)

for c in checks:
    if not isinstance(c, dict) or not isinstance(c.get('type'), str) or c['type'] not in REQUIRED:
        usage('tipo de check desconhecido: %r' % (c.get('type') if isinstance(c, dict) else c))
    for field in REQUIRED[c['type']]:
        if field not in c:
            usage('check %s sem o campo "%s"' % (c['type'], field))
    for field in NUMBER:
        if field in c and not is_num(c[field]):
            usage('check %s: o campo "%s" deve ser número' % (c['type'], field))
    for field in TEXT:
        if field in c and not (isinstance(c[field], str) and c[field]):
            usage('check %s: o campo "%s" deve ser texto' % (c['type'], field))
    if c['type'] == 'duration' and c.get('stream', 'format') not in ('format', 'v', 'a'):
        usage('check duration: "stream" deve ser format, v ou a')
    if c['type'] == 'dims' and not (isinstance(c['any'], list) and c['any'] and all(is_pair(x) for x in c['any'])):
        usage('check dims: "any" deve ser lista de [largura, altura]')
    if c['type'] == 'aspect_delta' and not is_pair(c['ref']):
        usage('check aspect_delta: "ref" deve ser [largura, altura]')
    if c['type'] == 'silence_gaps' and not (isinstance(c['expect'], list) and all(
            isinstance(e, dict) and all(is_num(e.get(k)) for k in ('near', 'dur', 'tol')) for e in c['expect'])):
        usage('check silence_gaps: "expect" deve ser lista de {near, dur, tol}')
    if 'value' in c and not isinstance(c['value'], (str, int)):
        usage('check %s: "value" inválido' % c['type'])
    if 'regex' in c:
        try:
            re.compile(c['regex'])
        except re.error as exc:
            usage('regex inválida em %s: %s' % (c['type'], exc))
    if c['type'] in NEEDS_FF:
        for tool in ('ffmpeg', 'ffprobe'):
            if not any(os.access(os.path.join(p, tool), os.X_OK) for p in os.environ.get('PATH', '').split(os.pathsep)):
                usage('dependência ausente: %s' % tool)


class Fail(Exception):
    pass


def resolve(rel):
    # Lexical normalization, so run-K/inputs/edit/../../outputs works without edit/
    return os.path.normpath(os.path.join(out_dir, rel))


def newest(exts):
    if not os.path.isdir(out_dir):
        raise Fail('pasta de saída inexistente: %s' % out_dir)
    files = [os.path.join(out_dir, f) for f in os.listdir(out_dir)
             if f.lower().endswith(exts) and os.path.isfile(os.path.join(out_dir, f))]
    if not files:
        raise Fail('nenhum arquivo %s em %s' % ('/'.join(exts), out_dir))
    return max(files, key=lambda f: (os.path.getmtime(f), f))


def target(c, exts=VIDEO_EXT):
    if 'file' in c:
        f = resolve(c['file'])
        if not os.path.isfile(f):
            raise Fail('arquivo ausente: %s' % c['file'])
        return f
    return newest(exts)


def run(cmd):
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return p.returncode, p.stdout.decode('utf-8', 'replace'), p.stderr.decode('utf-8', 'replace')


def probe(f):
    rc, out, err = run(['ffprobe', '-v', 'error', '-show_format', '-show_streams', '-of', 'json', f])
    if rc != 0:
        raise Fail('ffprobe falhou em %s: %s' % (os.path.basename(f), err.strip()[:200]))
    return json.loads(out)


def stream(info, kind):
    for s in info.get('streams', []):
        if s.get('codec_type') == kind:
            return s
    raise Fail('sem faixa %s' % {'video': 'de vídeo', 'audio': 'de áudio', 'subtitle': 'de legenda'}[kind])


def to_float(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def first_packet(info, s):
    # Time of the first packet of a stream, or None when it cannot be read
    name = info.get('format', {}).get('filename')
    if name is None or s.get('index') is None:
        return None
    rc, out, _ = run(['ffprobe', '-v', 'error', '-select_streams', str(s['index']), '-read_intervals', '%+#1',
                      '-show_entries', 'packet=pts_time', '-of', 'json', name])
    if rc != 0:
        return None
    packets = json.loads(out or '{}').get('packets') or [{}]
    return to_float(packets[0].get('pts_time'))


def stream_span(info, which):
    # (start, end) of a stream. A stream never falls back to the container: Matroska keeps the
    # length in tags.DURATION (or DURATION-eng), counted from a start that can be negative
    # (AAC priming), so the end is start + length. FFmpeg 8 reports start_time already without the
    # priming (0 instead of -0.021), but the tag still counts it: the first packet has the real start.
    s = stream(info, 'video' if which == 'v' else 'audio')
    start = to_float(s.get('start_time')) or 0.0
    length = to_float(s.get('duration'))
    if length is None:
        tag = next((v for k, v in (s.get('tags') or {}).items() if k.upper().split('-')[0] == 'DURATION'), None)
        m = re.match(r'^(\d+):(\d{2}):(\d{2}(?:\.\d+)?)$', tag or '')
        if not m:
            raise Fail('duração indisponível (%s)' % which)
        length = int(m.group(1)) * 3600 + int(m.group(2)) * 60 + float(m.group(3))
        first = first_packet(info, s)
        if first is not None and first < min(start, 0.0):
            start = first
    return start, start + length


def duration_of(info, which):
    if which == 'format':
        d = to_float(info.get('format', {}).get('duration'))
        if d is None:
            raise Fail('duração indisponível (format)')
        return d
    start, end = stream_span(info, which)
    return end - max(start, 0.0)


def ebur(f):
    rc, out, err = run(['ffmpeg', '-nostdin', '-hide_banner', '-nostats', '-i', f, '-map', '0:a:0',
                        '-af', 'ebur128=peak=true', '-f', 'null', '-'])
    if rc != 0:
        raise Fail('ebur128 falhou: %s' % err.strip()[-200:])
    summary = err[err.rfind('Summary:'):] if 'Summary:' in err else err
    i = re.findall(r'^\s*I:\s*(-?[0-9.]+|-inf)\s*LUFS', summary, re.M)
    pk = re.findall(r'^\s*Peak:\s*(-?[0-9.]+|-inf)\s*dBFS', summary, re.M)
    if not i or not pk:
        raise Fail('resumo do ebur128 não encontrado')
    return float(i[-1]), float(pk[-1])


def dims_of(f):
    s = stream(probe(f), 'video')
    return int(s['width']), int(s['height'])


def sha256(path):
    import hashlib
    h = hashlib.sha256()
    with open(path, 'rb') as fh:
        for block in iter(lambda: fh.read(1 << 20), b''):
            h.update(block)
    return h.hexdigest()


def parse_ts(ts, sep):
    m = re.match(r'^\s*(\d+):(\d{1,2}):(\d{1,2})' + re.escape(sep) + r'(\d{1,3})\s*$', ts)
    if not m:
        raise Fail('tempo inválido: %s' % ts.strip())
    h, mi, s, frac = m.groups()
    ms = int(frac.ljust(3, '0'))
    return ((int(h) * 60 + int(mi)) * 60 + int(s)) * 1000 + ms


def read_text(f):
    with open(f, encoding='utf-8-sig', errors='replace') as fh:
        return fh.read().replace('\r\n', '\n').replace('\r', '\n')


def srt_events(f):
    text = read_text(f).strip()
    if not text:
        raise Fail('SRT vazio')
    events = []
    for block in re.split(r'\n\s*\n', text):
        lines = block.split('\n')
        idx = next((k for k, l in enumerate(lines) if '-->' in l), None)
        if idx is None:
            raise Fail('bloco sem tempo: %r' % block[:60])
        start, end = lines[idx].split('-->', 1)
        end = end.strip().split(' ')[0]
        body = [re.sub(r'<[^>]+>|\{\\[^}]*\}', '', l) for l in lines[idx + 1:]]
        events.append((parse_ts(start, ','), parse_ts(end, ','), body))
    return events


def ass_events(f):
    fmt, events = None, []
    section = ''
    for line in read_text(f).split('\n'):
        s = line.strip()
        if s.startswith('['):
            section = s.lower()
            continue
        if section != '[events]':
            continue
        if s.lower().startswith('format:'):
            fmt = [x.strip().lower() for x in s.split(':', 1)[1].split(',')]
        elif s.lower().startswith('dialogue:'):
            if not fmt:
                raise Fail('[Events] sem linha Format')
            parts = s.split(':', 1)[1].split(',', len(fmt) - 1)
            row = dict(zip(fmt, [p.strip() if k < len(fmt) - 1 else p for k, p in enumerate(parts)]))
            events.append((parse_ts(row['start'], '.') , parse_ts(row['end'], '.'), row.get('text', '')))
    if not events:
        raise Fail('nenhum evento Dialogue')
    return events


def silences(f, noise, d):
    rc, out, err = run(['ffmpeg', '-nostdin', '-hide_banner', '-nostats', '-i', f, '-map', '0:a:0',
                        '-af', 'silencedetect=noise=%s:d=%s' % (noise, d), '-f', 'null', '-'])
    if rc != 0:
        raise Fail('silencedetect falhou: %s' % err.strip()[-200:])
    num = r'([-+]?[0-9.]+(?:[eE][-+]?[0-9]+)?)'  # %.6g can print 2.08333e-05
    starts = [float(x) for x in re.findall(r'silence_start: ' + num, err)]
    ends = [float(x) for x in re.findall(r'silence_end: ' + num, err)]
    total = None
    if len(ends) < len(starts):
        info = probe(f)
        try:
            total = duration_of(info, 'a')
        except Fail:
            total = duration_of(info, 'format')
    found = []
    for k, st in enumerate(starts):
        en = ends[k] if k < len(ends) else total
        found.append((st, en - st))
    return found


# Meant for tonal fixtures (F14): speech plosives and sibilants are short bursts of high
# frequencies too, so on speech the check can flag sounds that were never cut.
def window_peaks(f, window_ms):
    # Peak level of each window of window_ms after a steep 3 kHz high-pass, across channels: a hard
    # cut (phase or level jump) shows up as broadband energy, while a tone, a fade or a gated onset
    # at a zero crossing stays far below. astats is reset per window.
    n = int(round(48000 * window_ms / 1000.0))
    rc, out, err = run(['ffmpeg', '-nostdin', '-hide_banner', '-nostats', '-v', 'error', '-i', f, '-map', '0:a:0', '-af',
                        'aresample=48000,highpass=f=3000,highpass=f=3000,highpass=f=3000,asetnsamples=n=%d:p=0,'
                        'astats=metadata=1:reset=1,ametadata=mode=print:key=lavfi.astats.Overall.Peak_level:file=-' % n,
                        '-f', 'null', '-'])
    if rc != 0:
        raise Fail('astats falhou: %s' % err.strip()[-200:])
    peaks = []
    for value in re.findall(r'lavfi\.astats\.Overall\.Peak_level=(\S+)', out):
        try:
            peaks.append(max(float(value), -200.0))
        except ValueError:
            peaks.append(-200.0)
    if not peaks:
        raise Fail('astats sem janelas')
    return peaks


def raw_frame(f, w, h):
    d = duration_of(probe(f), 'format')
    p = subprocess.run(['ffmpeg', '-nostdin', '-hide_banner', '-v', 'error', '-ss', '%.3f' % (d / 2), '-i', f,
                        '-frames:v', '1', '-vf', 'scale=%d:%d' % (w, h), '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-'],
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if p.returncode != 0 or len(p.stdout) != w * h * 3:
        raise Fail('não foi possível extrair o quadro do meio de %s' % os.path.basename(f))
    return p.stdout


def source_video():
    if origin:
        if not os.path.isfile(origin):
            raise Fail('origem ausente: %s' % origin)
        return origin
    vids = [os.path.join(inputs_dir, x) for x in sorted(os.listdir(inputs_dir))
            if x.lower().endswith(VIDEO_EXT)] if os.path.isdir(inputs_dir) else []
    if len(vids) != 1:
        raise Fail('origem indefinida: %d vídeos em %s (use --origem)' % (len(vids), inputs_dir))
    return vids[0]


def fake_log():
    p = os.path.join(run_dir, 'fake-ffmpeg.log')
    if not os.path.isfile(p):
        raise Fail('log do FFmpeg falso ausente: %s' % p)
    with open(p, encoding='utf-8', errors='replace') as fh:
        return fh.read()


def check(c):
    t = c['type']
    if t == 'duration':
        f = target(c)
        d = duration_of(probe(f), c.get('stream', 'format'))
        ok = c['min'] <= d <= c['max']
        return ok, '%s %.3f s (esperado %s–%s)' % (os.path.basename(f), d, c['min'], c['max'])
    if t in ('loudness', 'true_peak'):
        f = target(c)
        i, pk = ebur(f)
        if t == 'loudness':
            return c['min'] <= i <= c['max'], '%s %.1f LUFS (esperado %s a %s)' % (os.path.basename(f), i, c['min'], c['max'])
        return pk <= c['max'], '%s pico %.1f dBTP (máximo %s)' % (os.path.basename(f), pk, c['max'])
    if t in ('pix_fmt', 'vcodec', 'acodec', 'scodec', 'sample_rate', 'color_tags'):
        f = target(c)
        info = probe(f)
        if t == 'pix_fmt':
            got = stream(info, 'video').get('pix_fmt')
        elif t == 'vcodec':
            got = stream(info, 'video').get('codec_name')
        elif t == 'acodec':
            got = stream(info, 'audio').get('codec_name')
        elif t == 'scodec':
            got = stream(info, 'subtitle').get('codec_name')
        elif t == 'sample_rate':
            got = int(stream(info, 'audio').get('sample_rate', 0))
            return got == int(c['value']), '%s %s Hz (esperado %s)' % (os.path.basename(f), got, c['value'])
        else:
            s = stream(info, 'video')
            tags = [s.get('color_space'), s.get('color_primaries'), s.get('color_transfer')]
            ok = all(x == c['value'] for x in tags)
            return ok, '%s espaço=%s primárias=%s transferência=%s (esperado %s)' % ((os.path.basename(f),) + tuple(tags) + (c['value'],))
        return got == c['value'], '%s %s (esperado %s)' % (os.path.basename(f), got, c['value'])
    if t == 'faststart':
        f = target(c)
        order = []
        with open(f, 'rb') as fh:
            size = os.path.getsize(f)
            pos = 0
            while pos + 8 <= size:
                fh.seek(pos)
                head = fh.read(16)
                box_size = int.from_bytes(head[:4], 'big')
                kind = head[4:8].decode('latin-1')
                if box_size == 1:
                    box_size = int.from_bytes(head[8:16], 'big')
                elif box_size == 0:
                    box_size = size - pos
                if box_size < 8:
                    break
                order.append(kind)
                pos += box_size
        if 'moov' not in order or 'mdat' not in order:
            return False, '%s sem moov ou mdat (%s)' % (os.path.basename(f), ' '.join(order))
        return order.index('moov') < order.index('mdat'), '%s átomos: %s' % (os.path.basename(f), ' '.join(order))
    if t == 'even_dims':
        f = target(c)
        w, h = dims_of(f)
        return w % 2 == 0 and h % 2 == 0, '%s %dx%d' % (os.path.basename(f), w, h)
    if t == 'dims':
        f = target(c)
        w, h = dims_of(f)
        accepted = [tuple(x) for x in c['any']]
        return (w, h) in accepted, '%s %dx%d (aceitos: %s)' % (os.path.basename(f), w, h, ', '.join('%dx%d' % a for a in accepted))
    if t == 'aspect_delta':
        f = target(c)
        w, h = dims_of(f)
        rw, rh = c['ref']
        delta = abs((float(w) / h) / (float(rw) / rh) - 1) * 100
        return delta <= c['max_pct'], '%s %dx%d desvio %.3f%% (máximo %s%%)' % (os.path.basename(f), w, h, delta, c['max_pct'])
    if t == 'source_unchanged':
        listing = os.path.join(run_dir, 'inputs.sha256')
        if not os.path.isfile(listing):
            raise Fail('inputs.sha256 ausente em %s' % run_dir)
        bad, n = [], 0
        with open(listing, encoding='utf-8') as fh:
            for line in fh:
                line = line.rstrip('\n')
                if not line.strip():
                    continue
                m = re.match(r'^([0-9a-fA-F]{64}) [ *](.+)$', line)
                if not m:
                    raise Fail('linha inválida em inputs.sha256: %r' % line)
                n += 1
                p = os.path.join(inputs_dir, m.group(2))
                if not os.path.isfile(p) or sha256(p) != m.group(1).lower():
                    bad.append(m.group(2))
        if n == 0:
            raise Fail('inputs.sha256 vazio')
        return not bad, ('%d arquivo(s) de origem intactos' % n) if not bad else ('alterado ou ausente: %s' % ', '.join(bad))
    if t == 'srt_rules':
        f = target(c, ('.srt',))
        max_chars, max_lines = int(c.get('max_chars', 42)), int(c.get('max_lines', 2))
        max_cps, fps = float(c.get('max_cps', 17)), float(c['fps'])
        min_ms, max_ms = int(round(float(c.get('min_dur', 0.83)) * 1000)), int(round(float(c.get('max_dur', 7)) * 1000))
        min_gap_ms = int(c.get('min_gap_frames', 2)) * 1000.0 / fps
        problems = []
        events = srt_events(f)
        for k, (st, en, body) in enumerate(events, 1):
            dur = en - st
            for line in body:
                if len(line) > max_chars:
                    problems.append('evento %d: linha com %d caracteres' % (k, len(line)))
            if len(body) > max_lines:
                problems.append('evento %d: %d linhas' % (k, len(body)))
            if dur <= 0:
                problems.append('evento %d: duração %d ms' % (k, dur))
                continue
            chars = sum(len(line) for line in body)
            if chars * 1000 > max_cps * dur + 1e-9:
                problems.append('evento %d: %.2f CPS' % (k, chars * 1000.0 / dur))
            if dur < min_ms or dur > max_ms:
                problems.append('evento %d: duração %.3f s' % (k, dur / 1000.0))
            # SRT keeps whole milliseconds: only the truncation of the frame gap is tolerated
            if k > 1 and st - events[k - 2][1] < math.floor(min_gap_ms + 1e-6):
                problems.append('evento %d: intervalo de %d ms' % (k, st - events[k - 2][1]))
        return not problems, '%s %d eventos%s' % (os.path.basename(f), len(events), ('; ' + '; '.join(problems[:5])) if problems else '')
    if t == 'ass_dynamic':
        f = target(c, ('.ass',))
        max_words, min_ms = int(c.get('max_words', 3)), int(round(float(c.get('min_dur', 0.25)) * 1000))
        tags = c.get('tags_any', ['\\k', '\\t', '\\fscx'])
        problems, tagged = [], False
        events = ass_events(f)
        for k, (st, en, text) in enumerate(events, 1):
            overrides = ''.join(re.findall(r'\{[^}]*\}', text))
            if any(tag in overrides for tag in tags):
                tagged = True
            plain = re.sub(r'\{[^}]*\}', '', text)
            if '\\N' in plain or '\\n' in plain:
                problems.append('evento %d: mais de 1 linha' % k)
            words = len(plain.replace('\\h', ' ').split())
            if words < 1 or words > max_words:
                problems.append('evento %d: %d palavras' % (k, words))
            if en - st < min_ms:
                problems.append('evento %d: %.2f s' % (k, (en - st) / 1000.0))
        if not tagged:
            problems.append('nenhum evento com %s' % ' ou '.join(tags))
        return not problems, '%s %d eventos%s' % (os.path.basename(f), len(events), ('; ' + '; '.join(problems[:5])) if problems else '')
    if t == 'silence_gaps':
        f = target(c)
        found = silences(f, c.get('noise', '-35dB'), c.get('d', 0.1))
        problems = []
        exp = c['expect']
        # Each detected pause answers at most one expectation: maximum bipartite matching over the
        # pauses that start within the window and have the expected duration (augmenting paths)
        fits = [[j for j, s in enumerate(found)
                 if abs(s[0] - float(e['near'])) <= float(e.get('window', 1.0)) and abs(s[1] - float(e['dur'])) <= float(e['tol'])]
                for e in exp]
        owner = {}

        def augment(i, seen):
            for j in fits[i]:
                if j not in seen:
                    seen.add(j)
                    if j not in owner or augment(owner[j], seen):
                        owner[j] = i
                        return True
            return False

        matched = set(i for i in range(len(exp)) if augment(i, set()))
        for i, e in enumerate(exp):
            if i in matched:
                continue
            close = [s for s in found if abs(s[0] - float(e['near'])) <= float(e.get('window', 1.0))]
            if close:
                st, du = min(close, key=lambda s: abs(s[0] - float(e['near'])))
                problems.append('sem pausa livre de %s ± %s s perto de %s s (a mais próxima: %.3f s em %.3f s)' % (e['dur'], e['tol'], e['near'], du, st))
            else:
                problems.append('nenhuma pausa perto de %s s' % e['near'])
        if 'count' in c and len(found) != int(c['count']):
            problems.append('%d pausas (esperado %s)' % (len(found), c['count']))
        listed = ', '.join('%.3f+%.3f' % s for s in found[:8])
        return not problems, '%s pausas: %s%s' % (os.path.basename(f), listed or 'nenhuma', ('; ' + '; '.join(problems)) if problems else '')
    if t == 'junction_peaks':
        f = target(c)
        peaks = window_peaks(f, float(c.get('window_ms', 20)))
        limit, floor = float(c.get('max_db', 6)), float(c.get('floor_db', -40))
        level = [max(p, floor) for p in peaks]
        worst, where = 0.0, 0
        # A click split across two windows raises both, so each window is compared with the windows
        # two and three steps away on each side. The first and last windows are not junctions.
        for k in range(1, len(level) - 1):
            neighbours = [level[j] for j in (k - 3, k - 2, k + 2, k + 3) if 0 <= j < len(level)]
            if not neighbours:
                continue
            rise = level[k] - max(neighbours)
            if rise > worst:
                worst, where = rise, k
        return worst <= limit, '%s maior salto de agudos %.1f dB acima das janelas vizinhas em %.2f s (máximo %s dB)' % (
            os.path.basename(f), worst, where * float(c.get('window_ms', 20)) / 1000.0, limit)
    if t == 'av_drift':
        f = target(c)
        info = probe(f)
        drift = abs(stream_span(info, 'v')[1] - stream_span(info, 'a')[1]) * 1000
        return drift <= c['max_ms'], '%s diferença áudio × vídeo %.1f ms (máximo %s)' % (os.path.basename(f), drift, c['max_ms'])
    if t == 'mean_color_delta':
        f = target(c)
        src = source_video()
        w, h = 160, 90
        a, b = raw_frame(f, w, h), raw_frame(src, w, h)
        delta = sum(abs(x - y) for x, y in zip(bytearray(a), bytearray(b))) / float(len(a))
        ok = delta >= c['min'] and ('max' not in c or delta <= c['max'])
        return ok, '%s × %s: média de |Δ| %.1f (mínimo %s)' % (os.path.basename(f), os.path.basename(src), delta, c['min'])
    if t == 'filesize_max':
        f = target(c)
        size = os.path.getsize(f)
        return size <= c['bytes'], '%s %d bytes (máximo %s)' % (os.path.basename(f), size, c['bytes'])
    if t in ('file_absent', 'file_exists'):
        # Paths relative to the output folder, hidden names included; * also crosses folders
        hits = []
        if os.path.isdir(out_dir):
            for base, dirs, files in os.walk(out_dir):
                for name in dirs + files:
                    rel = os.path.relpath(os.path.join(base, name), out_dir).replace(os.sep, '/')
                    if fnmatch.fnmatchcase(rel, c['glob']) or fnmatch.fnmatchcase(name, c['glob']):
                        hits.append(rel)
        hits.sort()
        names = ', '.join(hits[:5])
        if t == 'file_absent':
            return not hits, ('nenhum %s' % c['glob']) if not hits else ('encontrado: %s' % names)
        return bool(hits), ('encontrado: %s' % names) if hits else ('nenhum %s em %s' % (c['glob'], out_dir))
    if t == 'file_contains':
        f = resolve(c['file'])
        if not os.path.isfile(f):
            return False, 'arquivo ausente: %s' % c['file']
        flags = re.I if 'i' in c.get('flags', '') else 0
        found = re.search(c['regex'], read_text(f), flags)
        return bool(found), '%s %s /%s/' % (os.path.basename(f), 'contém' if found else 'não contém', c['regex'])
    if t in ('fake_log_contains', 'fake_log_absent'):
        found = re.search(c['regex'], fake_log())
        if t == 'fake_log_contains':
            return bool(found), 'log %s /%s/' % ('contém' if found else 'não contém', c['regex'])
        return not found, 'log %s /%s/' % ('contém' if found else 'não contém', c['regex'])
    raise Fail('tipo sem implementação: %s' % t)


status = 0
for c in checks:
    try:
        ok, detail = check(c)
    except Fail as exc:
        ok, detail = False, str(exc)
    except Exception as exc:  # a checker bug must not look like a failed or passed check
        print('ERRO: falha interna no check %s: %s: %s' % (c['type'], type(exc).__name__, exc))
        sys.exit(2)
    print('%s %s %s' % ('PASS' if ok else 'FAIL', c['type'], detail))
    if not ok:
        status = 1
sys.exit(status)
PY
