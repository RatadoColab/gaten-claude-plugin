# Tempos da transcrição depois de editar

A transcrição tem os tempos do vídeo original. Depois de cortar, juntar, acelerar ou pôr uma abertura, esses tempos não servem mais: a legenda sai adiantada ou atrasada. O script desta página refaz a conta, sem transcrever de novo, e grava um JSON novo com o SHA-256 do vídeo editado. Aceita o JSON do cache e os que o usuário traz (lista de palavras, `{"words": [...]}` ou `{"segments": [{"words": [...]}]}`). O JSON do cache não muda e continua valendo para o original.

## Quando usar

| O que foi feito no vídeo | O que passar |
|---|---|
| corte, silêncios, palavras tiradas | `--edl` com a EDL usada no corte |
| corte simples de um trecho, recodificado, sem EDL | gravar uma EDL com o trecho mantido, em segundos do original: `{"sources": {"v": "aula.mp4"}, "ranges": [{"source": "v", "start": 12.0, "end": 95.5}]}` |
| vídeo inteiro acelerado ou em câmera lenta | `--velocidade` com o fator do `speed.py` (4 = 4 vezes mais rápido) |
| abertura antes do vídeo | `--atraso` com os segundos do cartão |
| vários vídeos numa junção simples | uma vez para cada um, com `--edl`, `--fonte <nome na EDL>` e, a partir do segundo, `--juntar` com o JSON anterior |
| junção com transição | uma vez para cada um, com `--clipe` (começo do clipe no vídeo juntado: `0` no primeiro; nos outros, os tempos da linha `transições:` do `join.py`) e, a partir do segundo, `--juntar` |
| vídeos inteiros juntados sem EDL (concat) | uma vez para cada um, com `--clipe` (soma das durações dos vídeos de antes; `0` no primeiro) e, a partir do segundo, `--juntar` |
| só um trecho acelerado; corte com `-c copy` (começa no keyframe anterior, não no tempo pedido); corte feito pelo `auto-editor`; J-cut ou L-cut | não serve, e a conta sairia errada sem aviso: transcrever o vídeo editado |

Imagem, cor, som, título por cima e formato (vertical, resolução) não mudam os tempos: nesses casos, usar o JSON do cache.

O SRT, o ASS e o `--palavra` do título usam o JSON novo, nunca o do cache. Num título que entra com a palavra falada, o JSON é o do vídeo que recebe o título, ainda sem o atraso da abertura.

## Rodar

Gravar o script em `.video-production-tmp/retime.py`. `--video` é o vídeo já editado, o que vai receber a legenda. A saída fica em `.video-production-tmp/`, não em `edit/transcripts/`.

```bash
python3 -I .video-production-tmp/retime.py "edit/transcripts/<arquivo>.json" ".video-production-tmp/aula-tempos.json" \
  --video "edit/aula-sem-silencio.mp4" --edl "edit/aula.edl.json"
```

Ordem da conta: corte (EDL), começo do clipe na junção, velocidade, atraso. Vale para um vídeo acelerado depois do corte e com a abertura por último. Em várias chamadas com `--juntar`, `--velocidade` e `--atraso` vão iguais em todas.

Palavra cortada sai; palavra partida por uma pausa encurtada continua uma só. O script imprime quantas palavras ficaram e onde começa e termina a fala, e para com `ERRO:` se a última fala passa do fim do vídeo (EDL, velocidade ou atraso errados). `AVISO:` de tempo estimado ou de frase cortada em parte: dizer ao usuário. Conferir a primeira e a última frase da legenda no vídeo editado (`silencedetect` ou o tempo da fala).

```python
# Uso: python3 -I retime.py <transcrição.json> <saída.json> --video <vídeo editado> [--edl <edl.json>] [--fonte v]
#        [--clipe 0] [--velocidade 1] [--atraso 0] [--juntar <json já convertido>]
import argparse, hashlib, json, os, subprocess, sys
ap = argparse.ArgumentParser()
ap.add_argument('entrada'); ap.add_argument('saida')
ap.add_argument('--video', required=True); ap.add_argument('--edl'); ap.add_argument('--fonte')
ap.add_argument('--velocidade', type=float, default=1.0); ap.add_argument('--atraso', type=float, default=0.0)
ap.add_argument('--clipe', type=float, default=0.0); ap.add_argument('--juntar')
a = ap.parse_args()
if a.velocidade <= 0: sys.exit('ERRO: --velocidade precisa ser maior que 0')
if os.path.abspath(a.saida) in (os.path.abspath(a.entrada), os.path.abspath(a.video)): sys.exit('ERRO: a saída não pode ser uma das entradas')
data = json.load(open(a.entrada, encoding='utf-8'))
def frases(ws):   # JSON só de palavras: uma frase termina na pontuação ou numa pausa de 0,6 s
    out = []
    for w in ws:
        if not timed(w): continue
        if not out or w['start'] - out[-1]['end'] >= 0.6 or out[-1]['text'].endswith(('.', '!', '?', '…')): out.append({'start': w['start'], 'end': w['end'], 'text': w['word']})
        else: out[-1].update(end=w['end'], text=out[-1]['text'] + ' ' + w['word'])
    return out
def timed(x): return isinstance(x.get('start'), (int, float)) and isinstance(x.get('end'), (int, float))
data = {'words': data} if isinstance(data, list) else data
data['words'] = [dict(w, word=str(w.get('word', w.get('text', ''))).strip()) for w in data.get('words') or [w for s in data.get('segments') or [] for w in s.get('words') or []]]
data['segments'] = data.get('segments') or frases(data['words']); data['word_timestamps'] = bool(data['words'])
if not data['segments']: sys.exit('ERRO: a transcrição não tem palavras nem frases com tempo')
unit = 'words' if data.get('words') else 'segments'; total = len(data[unit])
ranges = [{'source': None, 'start': 0.0, 'end': float('inf')}]
if a.edl:
    edl = json.load(open(a.edl, encoding='utf-8'))
    ranges = edl['ranges']; fontes = list(edl['sources'])
    if not a.fonte and len(fontes) > 1: sys.exit('ERRO: a EDL tem %d vídeos (%s): passar --fonte' % (len(fontes), ', '.join(fontes)))
    if a.fonte and a.fonte not in fontes: sys.exit('ERRO: --fonte %s não está na EDL (%s)' % (a.fonte, ', '.join(fontes)))
    a.fonte = a.fonte or fontes[0]
fora = {tuple(w) for w in edl.get('palavras_tiradas', [])} if a.edl else set()   # spoken_edl.py: uma palavra sem duração na emenda não volta
def convert(items):
    out, base = [], 0.0
    for r in ranges:
        s, e = float(r['start']), float(r['end'])
        for k, it in enumerate(items):
            t0, t1 = float(it['start']), float(it['end'])
            if fora and (' '.join(str(it.get('word', '')).split()), t0, t1) in fora: continue
            lo, hi = max(s, t0), min(e, t1)
            if (a.edl and r['source'] != a.fonte) or hi - lo < min(0.03, (t1 - t0) / 2): continue   # duração 0 passa
            st, en = ((a.clipe + base + x - s) / a.velocidade + a.atraso for x in (lo, hi))
            if out and out[-1][0] == k and st - out[-1][2] < 0.001: out[-1][2] = en   # a mesma palavra dos dois lados do corte
            else: out.append([k, st, en])
        base += e - s
    return out
fala = data.get('words') or []
sem = [k for k, w in enumerate(fala) if not timed(w)]   # o whisperx deixa números e símbolos sem tempo
if sem and len(sem) == len(fala): sys.exit('ERRO: nenhuma palavra da transcrição tem tempo')
for k in sem:   # encostada na anterior, até a próxima com tempo (no máximo 0,5 s)
    antes = fala[k - 1]['end'] if k else None
    depois = next((w['start'] for w in fala[k + 1:] if timed(w)), None)
    if antes is None: antes = max(0.0, depois - 0.5)
    fala[k] = dict(fala[k], start=antes, end=antes if depois is None else max(antes, min(depois, antes + 0.5)))
if sem: print('AVISO: %d palavra(s) sem tempo na transcrição, com o tempo estimado pelas vizinhas: %s' % (len(sem), ', '.join(' '.join(fala[k]['word'].split())[:40] for k in sem[:5])))
words = [dict(data['words'][k], start=round(s, 3), end=round(e, 3)) for k, s, e in convert(data.get('words') or [])]
segments = []
for k, s, e in convert(data['segments']):
    seg = data['segments'][k]; text = seg['text']
    if data.get('words'):   # texto da frase só com as palavras que ficaram
        text = ' '.join(w['word'] for w in words if s - 0.001 <= (w['start'] + w['end']) / 2 <= e + 0.001)
    elif (e - s) * a.velocidade < float(seg['end']) - float(seg['start']) - 0.05:
        print('AVISO: frase cortada em parte, e sem tempo por palavra o texto pode sobrar: %s' % ' '.join(text.split())[:120])
    if text: segments.append({'start': round(s, 3), 'end': round(e, 3), 'text': text})
kept = len(words if unit == 'words' else segments)
if a.juntar:
    j = json.load(open(a.juntar, encoding='utf-8'))
    if (segments and not words) or (j['segments'] and not j['words']):   # um dos dois só tem frases: o resultado também
        words, j['words'], data['word_timestamps'] = [], [], False
    words = sorted(j['words'] + words, key=lambda w: w['start']); segments = sorted(j['segments'] + segments, key=lambda w: w['start'])
if not segments: sys.exit('ERRO: nenhuma fala sobrou depois do corte')
dur = float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', os.path.join('.', a.video) if not os.path.isabs(a.video) else a.video],
                           stdout=subprocess.PIPE).stdout.decode() or 0)
last = max(x['end'] for x in words + segments)
if last > dur + 0.1: sys.exit('ERRO: a última fala termina em %.3f s e o vídeo tem %.3f s: conferir a EDL, a velocidade e o atraso' % (last, dur))
h = hashlib.sha256()
with open(a.video, 'rb') as fh:
    for block in iter(lambda: fh.read(1 << 20), b''): h.update(block)
data.update(source=os.path.basename(a.video), source_sha256=h.hexdigest(), duration_s=round(dur, 3), words=words, segments=segments)
for p in ('.video-production-tmp', os.path.dirname(os.path.dirname(a.saida)), os.path.dirname(a.saida), a.saida):
    if os.path.islink(p): sys.exit('ERRO: %s é um link: nada foi gravado; avisar o usuário' % p)
with open(a.saida, 'w', encoding='utf-8') as fh: json.dump(data, fh, ensure_ascii=False, indent=1)
print('%d de %d %s ficaram; primeira fala em %.3f s, última termina em %.3f s; vídeo %.3f s' % (
    kept, total, 'palavras' if unit == 'words' else 'frases', min(x['start'] for x in segments), last, dur))
```
