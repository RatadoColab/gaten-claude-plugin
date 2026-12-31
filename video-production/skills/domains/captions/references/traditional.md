# Regime tradicional (SRT e VTT)

Limites (guia de legendas da Netflix para português do Brasil e requisitos gerais, conferidos em 2026-12-23):

| Regra | Valor |
|---|---|
| Caracteres por linha | no máximo 42; 28 com `--ass` em vídeo vertical ou quadrado |
| Linhas por evento | no máximo 2 |
| Velocidade de leitura | no máximo 17 CPS (13 CPS para público infantil, com `--cps 13`) |
| Duração do evento | de 0,83 s (5/6 de segundo) a 7 s |
| Intervalo entre eventos | pelo menos 2 quadros (a 30 fps, 67 ms) |

**CPS** = caracteres do evento ÷ duração em segundos. Conta letras, espaços e pontuação de todas as linhas, **sem** a quebra de linha. Exemplo: 34 caracteres em 2,0 s dá 17,0 CPS (passa); em 1,9 s dá 17,9 CPS (não passa).

## Como o texto vira evento

1. Juntar palavras até o fim da frase (`.`, `?`, `!`) ou até uma pausa de 0,5 s ou mais.
2. Frase que não cabe em 2 linhas de 42: dividir na última vírgula; sem vírgula, no limite.
3. Quebra de linha: só com mais de 42 caracteres; no espaço que deixa as duas linhas mais parecidas, de preferência depois de vírgula. Uma frase de 42 fica numa linha; uma de 43, em duas.
4. Tempo: começa no início da primeira palavra e termina no fim da última, nunca a menos de 2 quadros do próximo evento. Se a velocidade passa de 17 CPS ou a duração fica abaixo de 0,83 s, **estender** o fim (até 2 quadros antes do próximo evento, ou até o fim do vídeo); se não der, adiantar o começo; se ainda não der, atrasar o começo do próximo em até 0,5 s, quando ele continua cabendo; por último, **juntar** com o evento vizinho quando o resultado cabe nos limites (inclusive o de 7 s).
5. Se nada disso resolve, o script avisa (`PROBLEMA:`): condensar o texto (como fazem os legendadores) e mostrar ao usuário a troca, ou dividir o evento de outro jeito. Nunca entregar um SRT que não passa na conferência sem dizer qual evento e por quê.

Sem tempo por palavra (só frases, ou o SRT do usuário), o script divide o tempo da frase pelas letras para achar os pontos de divisão; o começo e o fim de cada frase continuam os da transcrição.

## Script: transcrição → SRT (e VTT)

Gravar em `.video-production-tmp/srt_from_json.py`. A taxa de quadros e a duração vêm do `ffprobe` do vídeo. Recusa sobrescrever (D-15); grava de forma atômica; sai com 0 quando todos os eventos passam e com 1 quando algum não passa, listando o problema. Reprovado, grava em `.video-production-tmp/<nome>.rejeitado` e nunca no nome final de `edit/`. Com `--ass`, grava também o ASS que se queima, com estilo, margens e `PlayResX`/`PlayResY` do quadro final: `--largura` e `--altura` são as do quadro onde a legenda é desenhada (depois de `scale`, `crop` e `pad`), não as da origem. Com `--conferir <legenda.srt|.vtt>`, só confere uma legenda pronta (a do usuário, antes de queimar): aceita o VTT sem as horas, lê Windows-1252 com aviso e reprova o arquivo em que nenhum tempo foi lido.

```bash
python3 -I .video-production-tmp/srt_from_json.py "edit/transcripts/abc123-faster-whisper-small-pt.json" \
  "edit/aula.srt" --fps 30 --duracao 62.4 --vtt "edit/aula.vtt" --ass "edit/aula.ass" --largura 1920 --altura 1080
```

```python
# Uso: python3 -I srt_from_json.py <transcrição.json> <saída.srt> --fps N --duracao S [--cps 17] [--vtt <saída.vtt>]
#        [--ass <saída.ass> --largura W --altura H] [--substituir]
#      python3 -I srt_from_json.py --conferir <legenda.srt|.vtt> --fps N [--cps 17]
import json, math, os, re, sys, tempfile
LINE, LINES, MIN_MS, MAX_MS, PAUSE = 42, 2, 834, 7000, 0.5
def opt(name, default=None):
    if name in sys.argv:
        i = sys.argv.index(name)
        if i + 1 >= len(sys.argv): sys.exit('ERRO: %s pede um valor' % name)
        v = sys.argv[i + 1]; del sys.argv[i:i + 2]; return v
    return default
def flag(name):
    if name in sys.argv: sys.argv.remove(name); return True
    return False
fps = float(opt('--fps') or 0) or sys.exit('ERRO: --fps é obrigatório (taxa do vídeo, ffprobe)')
cps = float(opt('--cps', '17'))
W, H = int(opt('--largura', 0)), int(opt('--altura', 0))
if '--ass' in sys.argv and W and H >= W: LINE = 28  # em pé ou quadrado: linha de 42 só caberia com letra miúda
gap = math.ceil(2000.0 / fps)  # 2 quadros, em ms
def split_lines(text):
    if len(text) <= LINE: return [text]
    best = None
    for m in re.finditer(' ', text):
        a, b = text[:m.start()], text[m.end():]
        if len(a) > LINE or len(b) > LINE: continue
        score = abs(len(a) - len(b)) - (6 if re.search(r'[,;:]$', a) else 0)
        if best is None or score < best[0]: best = (score, [a, b])
    return best[1] if best else None
def chars(lines): return sum(len(l) for l in lines)  # sem a quebra de linha
def check(events):
    probs = []
    for k, (st, en, lines) in enumerate(events, 1):
        d = en - st
        if any(len(l) > LINE for l in lines): probs.append('evento %d: linha com mais de %d caracteres' % (k, LINE))
        if len(lines) > LINES: probs.append('evento %d: %d linhas' % (k, len(lines)))
        if d <= 0 or chars(lines) * 1000.0 / d > cps + 1e-9: probs.append('evento %d: %.2f CPS' % (k, chars(lines) * 1000.0 / max(d, 1)))
        if d < 830 or d > MAX_MS: probs.append('evento %d: %.3f s' % (k, d / 1000.0))
        if k > 1 and st - events[k - 2][1] < math.floor(2000.0 / fps): probs.append('evento %d: intervalo de %d ms' % (k, st - events[k - 2][1]))
    if not events: probs.append('nenhum evento lido')
    worst = max((chars(l) * 1000.0 / max(e - s, 1) for s, e, l in events), default=0)
    print('%d eventos; maior linha %d; maior CPS %.2f; limite %g CPS, %d quadros de intervalo a %g fps' % (
        len(events), max((len(x) for _, _, l in events for x in l), default=0), worst, cps, 2, fps))
    for p in probs: print('PROBLEMA: ' + p)
    return not probs
def ts(ms, sep): return '%02d:%02d:%02d%s%03d' % (ms // 3600000, ms // 60000 % 60, ms // 1000 % 60, sep, ms % 1000)
def read_text(path):  # UTF-8 (com ou sem marca), senão Windows-1252 com aviso
    raw = open(path, 'rb').read()
    try: return raw.decode('utf-8-sig')
    except UnicodeDecodeError:
        print('AVISO: %s não é UTF-8; lido como Windows-1252. Conferir os acentos.' % path)
        return raw.decode('cp1252', 'replace')
TIME = r'(?:(\d+):)?(\d+):(\d+)[,.](\d+)'
def read_subs(path):
    out, bad = [], 0
    for block in re.split(r'\n\s*\n', read_text(path).replace('\r', '').strip()):
        m = re.search(TIME + r'\s*-->\s*' + TIME, block)
        if not m:
            bad += '-->' in block; continue
        g = [int(x or 0) for x in m.groups()]
        ms = lambda h, mi, s, f: ((h * 60 + mi) * 60 + s) * 1000 + f
        # o resto da linha do tempo são ajustes do VTT (align:start position:0%), não texto
        lines = [re.sub(r'<[^>]+>', '', l) for l in block[m.end():].split('\n')[1:] if l.strip()]
        out.append((ms(*g[:4]), ms(*g[4:]), lines))
    if bad: print('PROBLEMA: %d bloco(s) com --> sem tempo legível' % bad)
    return out, bad
conferir = opt('--conferir')
if conferir:
    events, bad = read_subs(conferir)
    sys.exit(0 if check(events) and not bad else 1)
vtt_out, ass_out, replace = opt('--vtt'), opt('--ass'), flag('--substituir')
if ass_out and not (W and H): sys.exit('ERRO: --ass pede --largura e --altura do quadro onde a legenda é desenhada')
dur = opt('--duracao') or sys.exit('ERRO: --duracao é obrigatório (duração do vídeo em segundos)')
dur_ms = int(float(dur) * 1000)
src, out = sys.argv[1:3]
for f in (out, vtt_out, ass_out):
    if f and os.path.exists(f) and not replace: sys.exit('ERRO: %s já existe; escolher outro nome (-2, -3...) ou passar --substituir' % f)
data = json.load(open(src, encoding='utf-8'))
units = []  # (palavra, início, fim, fim de frase)
if data.get('word_timestamps') and data.get('words'):
    for w in data['words']:
        if not w['word'].strip(): continue
        # quebra de linha dentro da palavra criaria outro evento na legenda: todo espaço vira um só
        units.append([' '.join(w['word'].split()), float(w['start']), float(w['end']), False])
else:  # só segmentos: tempo da frase dividido pelas letras (estimativa, usada só para agrupar)
    print('AVISO: sem tempo por palavra; divisões dentro de uma frase usam tempo estimado')
    for s in data.get('segments', []):
        ws, t0, t1 = s['text'].split(), float(s['start']), float(s['end'])
        total, acc = sum(len(w) for w in ws) or 1, 0
        for j, w in enumerate(ws):
            a = t0 + (t1 - t0) * acc / total; acc += len(w)
            units.append([w, a, t0 + (t1 - t0) * acc / total, j == len(ws) - 1])
if not units: sys.exit('ERRO: transcrição sem palavras nem frases')
def too_long(group):
    return split_lines(' '.join(x[0] for x in group)) is None or group[-1][2] - group[0][1] > MAX_MS / 1000.0
groups, cur = [], []
for u in units:
    if cur:
        pause = u[1] - cur[-1][2] >= PAUSE
        sentence = cur[-1][3] or re.search(r'[.?!…]$', cur[-1][0])
        long_ = too_long(cur + [u])
        if long_ and not pause:  # frase longa: dividir na última vírgula, se houver
            k = max([j for j, x in enumerate(cur[:-1]) if x[0].endswith((',', ';', ':'))] or [-1])
            if k >= 1:
                groups.append(cur[:k + 1]); cur = cur[k + 1:]; long_ = too_long(cur + [u])
        if pause or long_ or (sentence and len(' '.join(x[0] for x in cur)) >= 12):
            groups.append(cur); cur = []
    cur.append(u)
groups.append(cur)
ev = [[int(round(g[0][1] * 1000)), int(round(g[-1][2] * 1000)), split_lines(' '.join(x[0] for x in g)) or [' '.join(x[0] for x in g)]] for g in groups]
def fit(i):  # o fim nunca passa de 2 quadros antes do próximo; estende ou adianta só o necessário
    st, en, lines = ev[i]
    need = max(MIN_MS, int(math.ceil(chars(lines) * 1000.0 / cps)))
    nxt = ev[i + 1][0] - gap if i + 1 < len(ev) else dur_ms
    prv = ev[i - 1][1] + gap if i > 0 else 0
    en = min(en, nxt)
    if en - st < need: en = max(en, min(st + need, nxt))
    if en - st < need: st = min(st, max(prv, en - need))
    if en - st > MAX_MS: en = st + MAX_MS
    ev[i][0], ev[i][1] = st, en
    return need <= en - st <= MAX_MS
i = 0
while i < len(ev):
    if not fit(i) and i + 1 < len(ev):  # atrasar o próximo até 0,5 s, se ele ainda couber
        st, en, lines = ev[i]
        deficit = max(MIN_MS, int(math.ceil(chars(lines) * 1000.0 / cps))) - (en - st)
        if 0 < deficit <= 500 and ev[i + 1][0] + deficit < ev[i + 1][1]:
            ev[i + 1][0] += deficit
            if fit(i): i += 1; continue
            ev[i + 1][0] -= deficit
    if not fit(i):
        for j in (i, i - 1):  # juntar com o vizinho quando cabe nos limites
            if 0 <= j < len(ev) - 1:
                lines = split_lines(' '.join(ev[j][2] + ev[j + 1][2]))
                if lines and ev[j + 1][1] - ev[j][0] <= MAX_MS:
                    ev[j:j + 2] = [[ev[j][0], ev[j + 1][1], lines]]; i = max(j - 1, 0); break
        else:
            i += 1
        continue
    i += 1
ok = check(ev)
def save(path, text):
    if not ok:  # reprovado: nunca no nome final de edit/
        path = os.path.join('.video-production-tmp', os.path.basename(path) + '.rejeitado')
    d = os.path.dirname(os.path.abspath(path))
    try:
        if os.path.islink('.video-production-tmp') and not ok: sys.exit('ERRO: .video-production-tmp é um link para outra pasta: nada foi gravado; avisar o usuário')
        os.makedirs(d, exist_ok=True); fd, tmp = tempfile.mkstemp(dir=d, suffix='.tmp')
    except OSError as exc:
        sys.exit('ERRO: sem escrita em %s (%s); usar ./edit/ na pasta do projeto e avisar o usuário' % (d, exc))
    with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as fh: fh.write(text)
    os.replace(tmp, path); return path
def ass_esc(t): return t.replace('\\', '\\\u2060').replace('{', '\\{').replace('}', '\\}')
def t_ass(ms): c = int(round(ms / 10.0)); return '%d:%02d:%02d.%02d' % (c // 360000, c // 6000 % 60, c // 100 % 60, c % 100)
written = [save(out, ''.join('%d\n%s --> %s\n%s\n\n' % (k, ts(s, ','), ts(e, ','), '\n'.join(l)) for k, (s, e, l) in enumerate(ev, 1)))]
if vtt_out:
    esc = lambda t: t.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')
    written.append(save(vtt_out, 'WEBVTT\n\n' + ''.join('%s --> %s\n%s\n\n' % (ts(s, '.'), ts(e, '.'), '\n'.join(esc(x) for x in l)) for s, e, l in ev)))
if ass_out:  # o que se queima: estilo, margens e PlayRes do quadro final
    size = round(H * (0.04 if H > W else 0.055)); mv = round(H * (0.30 if H > W else 0.06)); ml = round(W * (0.12 if H > W else 0.08))
    # largura da DejaVu Sans em partes do corpo, por tipo de letra; o corpo do ASS conta a altura da linha (1,164)
    larg = lambda t: sum(0.36 if c in "iljtfrI.,;:!'| " else 1.0 if c in 'mwMW@%…—' else 0.77 if c.isupper() else 0.64 for c in t) / 1.164
    maior = max((larg(x) for _, _, l in ev for x in l), default=0)
    if maior: size = min(size, int((W - 2 * ml) / maior))  # a linha mais longa cabe entre as margens
    head = ('[Script Info]\nScriptType: v4.00+\nPlayResX: %d\nPlayResY: %d\nWrapStyle: 2\nScaledBorderAndShadow: yes\n\n'
            '[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, '
            'Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding\n'
            'Style: Default,DejaVu Sans,%d,&H00FFFFFF,&H00FFFFFF,&H00000000,&H80000000,0,0,0,0,100,100,0,0,1,%d,0,2,%d,%d,%d,1\n\n'
            '[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n') % (W, H, size, max(2, size // 14), ml, ml, mv)
    written.append(save(ass_out, head + ''.join('Dialogue: 0,%s,%s,Default,,0,0,0,,%s\n' % (t_ass(s), t_ass(e), '\\N'.join(ass_esc(x) for x in l)) for s, e, l in ev)))
print(('gravado: ' if ok else 'REPROVADO, gravado fora de edit/: ') + ', '.join(written))
sys.exit(0 if ok else 1)
```

A linha final do script (`N eventos; maior linha …; maior CPS …`) entra na resposta ao usuário como prova da conferência.
