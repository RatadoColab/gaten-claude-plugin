# Regime dinâmico (ASS para redes)

Legenda de Reels, TikTok e Shorts: poucas palavras por vez, grandes, no meio de baixo da tela.

| Regra | Valor |
|---|---|
| Palavras por evento | 1 a 3 |
| Linhas | 1 (nunca `\N`; `WrapStyle: 2`) |
| Duração mínima do evento | 0,25 s |
| Velocidade | sem limite de CPS (o olho acompanha a fala) |
| Tempo por palavra | obrigatório: sem `words` na transcrição, usar o regime tradicional ou pedir uma transcrição com palavras |

## Estilos

- **pop** (padrão): cada evento entra crescendo de 80% a 100% em 120 ms (`\fscx80\fscy80\t(0,120,\fscx100\fscy100)`) e a palavra dita fica amarela (`\k`).
- **destaque**: sem animação de tamanho; a palavra dita fica amarela (`\k`).
- **karaokê**: a cor enche a palavra enquanto ela é dita (`\kf`).

Como funcionam as tags: `{\k34}palavra` dura 34 centésimos; antes desse tempo a palavra tem a `SecondaryColour` (branco), depois a `PrimaryColour` (amarelo). `\t(início,fim,tags)` anima as tags nesse intervalo, em milissegundos a partir do começo do evento. `\fscx`/`\fscy` são a escala em %.

## Agrupamento

Novo evento quando: já há 3 palavras, o texto passaria de 16 caracteres (vertical) ou 28 (horizontal), há pausa de 0,3 s ou mais, ou a palavra anterior termina em pontuação. Evento curto demais é estendido até 0,25 s; se o próximo começaria antes, ele começa depois (sem sobreposição); no fim do vídeo, o evento curto toma o tempo do anterior (que continua com 0,25 s ou mais) ou se junta a ele, se o resultado ainda tiver até 3 palavras.

## Script: transcrição → ASS dinâmico

Gravar em `.video-production-tmp/ass_dynamic.py`. `--largura` e `--altura` são as do **quadro onde a legenda é desenhada**: as da saída depois de `scale`, `crop` e `pad` (num 1920×1080 reenquadrado para o Reels, 1080×1920), nunca as da origem; sem reenquadrar, as do `ffprobe` com a rotação aplicada (`video-base`). Daí saem `PlayResX`/`PlayResY`, o tamanho da letra e as margens de 9:16. Recusa sobrescrever e sai com 1 se algum evento ficar abaixo de 0,25 s ou passar de 3 palavras (ou de 16/28 caracteres); reprovado, grava em `.video-production-tmp/<nome>.rejeitado`, nunca no nome final de `edit/`.

```bash
python3 -I .video-production-tmp/ass_dynamic.py "edit/transcripts/abc123-faster-whisper-small-pt.json" \
  "edit/aula.ass" --largura 1080 --altura 1920 --duracao 31.2 --estilo pop
```

```python
# Uso: python3 -I ass_dynamic.py <transcrição.json> <saída.ass> --largura W --altura H --duracao S
#        [--estilo pop|destaque|karaoke] [--palavras 3] [--fonte "DejaVu Sans"] [--substituir]
import json, os, re, sys, tempfile
def opt(name, default=None):
    if name in sys.argv:
        i = sys.argv.index(name)
        if i + 1 >= len(sys.argv): sys.exit('ERRO: %s pede um valor' % name)
        v = sys.argv[i + 1]; del sys.argv[i:i + 2]; return v
    return default
W, H = int(opt('--largura', 0)), int(opt('--altura', 0))
dur = float(opt('--duracao', 0))
if not (W and H and dur): sys.exit('ERRO: --largura e --altura do quadro onde a legenda é desenhada (depois de scale/crop/pad) e --duracao')
style, maxw, font = opt('--estilo', 'pop'), int(opt('--palavras', '3')), opt('--fonte', 'DejaVu Sans')
replace = '--substituir' in sys.argv and not sys.argv.remove('--substituir')
if style not in ('pop', 'destaque', 'karaoke') or not 1 <= maxw <= 3: sys.exit('ERRO: estilo pop|destaque|karaoke e de 1 a 3 palavras')
src, out = sys.argv[1:3]
if os.path.exists(out) and not replace: sys.exit('ERRO: %s já existe; escolher outro nome (-2, -3...) ou passar --substituir' % out)
data = json.load(open(src, encoding='utf-8'))
if not (data.get('word_timestamps') and data.get('words')):
    sys.exit('ERRO: o regime dinâmico precisa do tempo de cada palavra; esta transcrição só tem frases')
vertical = H > W
maxc = 16 if vertical else 28            # caracteres por evento (1 linha)
MIN = 0.25
def esc(t):  # ASS: \ ganha um separador invisível (U+2060); { } viram \{ \}
    return t.replace('\\', '\\\u2060').replace('{', '\\{').replace('}', '\\}')
# quebra de linha dentro da palavra criaria outra linha no ASS: todo espaço vira um só
words = [(' '.join(w['word'].split()), float(w['start']), float(w['end'])) for w in data['words'] if w['word'].strip()]
groups, cur = [], []
for w in words:
    if cur:
        text = ' '.join(x[0] for x in cur + [w])
        if len(cur) >= maxw or len(text) > maxc or w[1] - cur[-1][2] >= 0.3 or re.search(r'[.,!?;:…]$', cur[-1][0]):
            groups.append(cur); cur = []
    cur.append(w)
groups.append(cur)
ev = []
for g in groups:
    st = max(g[0][1], ev[-1][1] if ev else 0.0)
    en = min(max(g[-1][2], st + MIN), dur)
    if en - st < MIN and ev:  # sem espaço no fim do vídeo: encurtar o anterior ou juntar, se couber
        falta = MIN - (en - st)
        if ev[-1][1] - ev[-1][0] - falta >= MIN:
            ev[-1][1] -= falta; st -= falta
        elif len(ev[-1][2]) + len(g) <= maxw and len(' '.join(x[0] for x in ev[-1][2] + g)) <= maxc:
            ev[-1][2].extend(g); ev[-1][1] = en; continue
    ev.append([st, en, list(g)])
def cs(x): return max(1, int(round(x * 100)))
def t(x):
    c = int(round(x * 100)); return '%d:%02d:%02d.%02d' % (c // 360000, c // 6000 % 60, c // 100 % 60, c % 100)
lines = []
for st, en, g in ev:
    parts = []
    for j, (word, a, b) in enumerate(g):
        nxt = g[j + 1][1] if j + 1 < len(g) else en
        k = '\\kf' if style == 'karaoke' else '\\k'
        parts.append('{%s%d}%s' % (k, cs(max(nxt, a) - max(a, st)), esc(word)))
    pre = '{\\fscx80\\fscy80\\t(0,120,\\fscx100\\fscy100)}' if style == 'pop' else ''
    lines.append('Dialogue: 0,%s,%s,Din,,0,0,0,,%s%s' % (t(st), t(en), pre, ' '.join(parts)))
size = round(min(H * 0.045, W * 0.075)) if vertical else round(H * 0.07)
mv, ml = (round(H * 0.30), round(W * 0.12)) if vertical else (round(H * 0.08), round(W * 0.08))
prim, sec = '&H0000FFFF', '&H00FFFFFF'  # amarelo depois de dita, branco antes
head = ('[Script Info]\nScriptType: v4.00+\nPlayResX: %d\nPlayResY: %d\nWrapStyle: 2\nScaledBorderAndShadow: yes\n\n'
        '[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, '
        'Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding\n'
        'Style: Din,%s,%d,%s,%s,&H00000000,&H80000000,-1,0,0,0,100,100,0,0,1,%d,0,2,%d,%d,%d,1\n\n'
        '[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n') % (
        W, H, font, size, prim, sec, max(2, size // 14), ml, ml, mv)
short = [k for k, (s, e, _) in enumerate(ev, 1) if e - s < MIN - 1e-6]
many = [k for k, (_, _, g) in enumerate(ev, 1) if len(g) > maxw or (len(g) > 1 and len(' '.join(x[0] for x in g)) > maxc)]
print('%d eventos de 1 a %d palavras; menor duração %.2f s; estilo %s; fonte %s %d px; margem inferior %d px; quadro %dx%d' % (
    len(ev), max(len(g) for _, _, g in ev), min(e - s for s, e, _ in ev), style, font, size, mv, W, H))
if short: print('PROBLEMA: eventos com menos de %.2f s: %s' % (MIN, short))
if many: print('PROBLEMA: eventos com mais de %d palavras ou %d caracteres: %s' % (maxw, maxc, many))
ok = not short and not many
if not ok: out = os.path.join('.video-production-tmp', os.path.basename(out) + '.rejeitado')  # nunca no nome final de edit/
d = os.path.dirname(os.path.abspath(out))
try:
    if os.path.islink('.video-production-tmp') and not ok: sys.exit('ERRO: .video-production-tmp é um link para outra pasta: nada foi gravado; avisar o usuário')
    os.makedirs(d, exist_ok=True); fd, tmp = tempfile.mkstemp(dir=d, suffix='.tmp')
except OSError as exc:
    sys.exit('ERRO: sem escrita em %s (%s); usar ./edit/ na pasta do projeto e avisar o usuário' % (d, exc))
with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as fh: fh.write(head + '\n'.join(lines) + '\n')
os.replace(tmp, out)
print(('gravado: ' if ok else 'REPROVADO, gravado fora de edit/: ') + out)
sys.exit(0 if ok else 1)
```

Fonte: o script escreve o nome da família (`--fonte`, padrão `DejaVu Sans`). A família tem de existir na máquina ou em `fontsdir`; conferir na queima (`SKILL.md`, seção 6).
