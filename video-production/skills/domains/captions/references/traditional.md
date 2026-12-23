# Regime tradicional (SRT e VTT)

Limites (guia de legendas da Netflix para português do Brasil e requisitos gerais, conferidos em 2026-12-23):

| Regra | Valor |
|---|---|
| Caracteres por linha | no máximo 42 |
| Linhas por evento | no máximo 2 |
| Velocidade de leitura | no máximo 17 CPS (13 CPS para público infantil, com `--cps 13`) |
| Duração do evento | de 0,83 s (5/6 de segundo) a 7 s |
| Intervalo entre eventos | pelo menos 2 quadros (a 30 fps, 67 ms) |

**CPS** = caracteres do evento ÷ duração em segundos. Conta letras, espaços e pontuação de todas as linhas, **sem** a quebra de linha. Exemplo: 34 caracteres em 2,0 s dá 17,0 CPS (passa); em 1,9 s dá 17,9 CPS (não passa).

## Como o texto vira evento

1. Juntar palavras até o fim da frase (`.`, `?`, `!`) ou até uma pausa de 0,5 s ou mais.
2. Frase que não cabe em 2 linhas de 42: dividir na última vírgula; sem vírgula, no limite.
3. Quebra de linha: só com mais de 42 caracteres; no espaço que deixa as duas linhas mais parecidas, de preferência depois de vírgula. Uma frase de 42 fica numa linha; uma de 43, em duas.
4. Tempo: começa no início da primeira palavra e termina no fim da última. Se a velocidade passa de 17 CPS ou a duração fica abaixo de 0,83 s, **estender** o fim (até 2 quadros antes do próximo evento, ou até o fim do vídeo); se não der, adiantar o começo; se ainda não der, **juntar** com o evento vizinho quando o resultado cabe nos limites.
5. Se nada disso resolve, o script avisa (`PROBLEMA:`): condensar o texto (como fazem os legendadores) e mostrar ao usuário a troca, ou dividir o evento de outro jeito. Nunca entregar um SRT que não passa na conferência sem dizer qual evento e por quê.

Sem tempo por palavra (só frases, ou o SRT do usuário), o script divide o tempo da frase pelas letras para achar os pontos de divisão; o começo e o fim de cada frase continuam os da transcrição.

## Script: transcrição → SRT (e VTT)

Gravar em `.video-production-tmp/srt_from_json.py`. A taxa de quadros e a duração vêm do `ffprobe` do vídeo. Recusa sobrescrever (D-15); grava de forma atômica; sai com 0 quando todos os eventos passam e com 1 quando algum não passa, listando o problema. Com `--conferir <legenda.srt>`, só confere uma legenda pronta (a do usuário, antes de queimar).

```bash
python3 .video-production-tmp/srt_from_json.py "edit/transcripts/abc123-faster-whisper-small-pt.json" \
  "edit/aula.srt" --fps 30 --duracao 62.4 --vtt "edit/aula.vtt"
```

```python
# Uso: python3 srt_from_json.py <transcrição.json> <saída.srt> --fps N --duracao S [--cps 17] [--vtt <saída.vtt>] [--substituir]
#      python3 srt_from_json.py --conferir <legenda.srt> --fps N [--cps 17]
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
def chars(lines): return sum(len(l) for l in lines)
def check(events):
    probs = []
    for k, (st, en, lines) in enumerate(events, 1):
        d = en - st
        if any(len(l) > LINE for l in lines): probs.append('evento %d: linha com mais de %d caracteres' % (k, LINE))
        if len(lines) > LINES: probs.append('evento %d: %d linhas' % (k, len(lines)))
        if d <= 0 or chars(lines) * 1000.0 / d > cps + 1e-9: probs.append('evento %d: %.2f CPS' % (k, chars(lines) * 1000.0 / max(d, 1)))
        if d < 830 or d > MAX_MS: probs.append('evento %d: %.3f s' % (k, d / 1000.0))
        if k > 1 and st - events[k - 2][1] < math.floor(2000.0 / fps): probs.append('evento %d: intervalo de %d ms' % (k, st - events[k - 2][1]))
    worst = max((chars(l) * 1000.0 / max(e - s, 1) for s, e, l in events), default=0)
    print('%d eventos; maior linha %d; maior CPS %.2f; limite %g CPS, %d quadros de intervalo a %g fps' % (
        len(events), max((len(x) for _, _, l in events for x in l), default=0), worst, cps, 2, fps))
    for p in probs: print('PROBLEMA: ' + p)
    return not probs
def ts(ms, sep): return '%02d:%02d:%02d%s%03d' % (ms // 3600000, ms // 60000 % 60, ms // 1000 % 60, sep, ms % 1000)
def read_srt(path):
    out = []
    for block in re.split(r'\n\s*\n', open(path, encoding='utf-8-sig').read().replace('\r', '').strip()):
        m = re.search(r'(\d+):(\d+):(\d+)[,.](\d+) --> (\d+):(\d+):(\d+)[,.](\d+)', block)
        if not m: continue
        g = [int(x) for x in m.groups()]
        st = ((g[0] * 60 + g[1]) * 60 + g[2]) * 1000 + g[3]; en = ((g[4] * 60 + g[5]) * 60 + g[6]) * 1000 + g[7]
        out.append((st, en, [l for l in block[m.end():].split('\n') if l.strip()]))
    return out
conferir = opt('--conferir')
if conferir: sys.exit(0 if check(read_srt(conferir)) else 1)
vtt_out, replace = opt('--vtt'), flag('--substituir')
dur = opt('--duracao') or sys.exit('ERRO: --duracao é obrigatório (duração do vídeo em segundos)')
dur_ms = int(float(dur) * 1000)
src, out = sys.argv[1:3]
for f in (out, vtt_out):
    if f and os.path.exists(f) and not replace: sys.exit('ERRO: %s já existe; escolher outro nome (-2, -3...) ou passar --substituir' % f)
data = json.load(open(src, encoding='utf-8'))
units = []  # (palavra, início, fim, fim de frase)
if data.get('word_timestamps') and data.get('words'):
    for w in data['words']:
        units.append([w['word'].strip(), float(w['start']), float(w['end']), False])
else:  # só segmentos: tempo da frase dividido pelas letras (estimativa, usada só para agrupar)
    print('AVISO: sem tempo por palavra; divisões dentro de uma frase usam tempo estimado')
    for s in data.get('segments', []):
        ws, t0, t1 = s['text'].split(), float(s['start']), float(s['end'])
        total, acc = sum(len(w) for w in ws) or 1, 0
        for j, w in enumerate(ws):
            a = t0 + (t1 - t0) * acc / total; acc += len(w)
            units.append([w, a, t0 + (t1 - t0) * acc / total, j == len(ws) - 1])
if not units: sys.exit('ERRO: transcrição sem palavras nem frases')
groups, cur = [], []
for u in units:
    if cur:
        text = ' '.join(x[0] for x in cur + [u])
        pause = u[1] - cur[-1][2] >= PAUSE
        sentence = cur[-1][3] or re.search(r'[.?!…]$', cur[-1][0])
        too_long = split_lines(text) is None or u[2] - cur[0][1] > MAX_MS / 1000.0
        if too_long and not pause:  # frase longa: dividir na última vírgula, se houver
            k = max([j for j, x in enumerate(cur[:-1]) if x[0].endswith((',', ';', ':'))] or [-1])
            if k >= 1:
                groups.append(cur[:k + 1]); cur = cur[k + 1:]; too_long = split_lines(' '.join(x[0] for x in cur + [u])) is None
        if pause or too_long or (sentence and len(' '.join(x[0] for x in cur)) >= 12):
            groups.append(cur); cur = []
    cur.append(u)
groups.append(cur)
ev = [[int(round(g[0][1] * 1000)), int(round(g[-1][2] * 1000)), split_lines(' '.join(x[0] for x in g)) or [' '.join(x[0] for x in g)]] for g in groups]
def fit(i):
    st, en, lines = ev[i]
    need = max(MIN_MS, int(math.ceil(chars(lines) * 1000.0 / cps)))
    nxt = ev[i + 1][0] - gap if i + 1 < len(ev) else dur_ms
    prv = ev[i - 1][1] + gap if i > 0 else 0
    if en - st < need: en = max(en, min(st + need, nxt))
    if en - st < need: st = min(st, max(prv, en - need))
    if en - st > MAX_MS: en = st + MAX_MS
    en = min(en, dur_ms)
    ev[i][0], ev[i][1] = st, en
    return en - st >= need
i = 0
while i < len(ev):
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
for i in range(1, len(ev)):  # intervalo mínimo: encurta o fim do anterior
    if ev[i][0] - ev[i - 1][1] < gap: ev[i - 1][1] = ev[i][0] - gap
ok = check(ev)
def save(path, text):
    d = os.path.dirname(os.path.abspath(path)); os.makedirs(d, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=d, suffix='.tmp')
    with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as fh: fh.write(text)
    os.replace(tmp, path)
save(out, ''.join('%d\n%s --> %s\n%s\n\n' % (k, ts(s, ','), ts(e, ','), '\n'.join(l)) for k, (s, e, l) in enumerate(ev, 1)))
if vtt_out:
    esc = lambda t: t.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')
    save(vtt_out, 'WEBVTT\n\n' + ''.join('%s --> %s\n%s\n\n' % (ts(s, '.'), ts(e, '.'), '\n'.join(esc(x) for x in l)) for s, e, l in ev))
print('gravado: %s%s' % (out, (' e ' + vtt_out) if vtt_out else ''))
sys.exit(0 if ok else 1)
```

A linha final do script (`N eventos; maior linha …; maior CPS …`) entra na resposta ao usuário como prova da conferência.
