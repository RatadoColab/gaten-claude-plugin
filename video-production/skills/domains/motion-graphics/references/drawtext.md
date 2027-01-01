# drawtext e o script de títulos

## O que o filtro precisa

- `fontfile=<arquivo .ttf ou .otf>`: sempre o arquivo. Com `font=<nome>` o fontconfig troca uma fonte ausente por outra sem erro. Achar o arquivo: `fc-match -f '%{family}|%{file}' 'Inter:bold'` (conferir se a família devolvida é a pedida); no macOS, `/System/Library/Fonts/Supplemental/`; no Windows, `C:/Windows/Fonts/`.
- `textfile=<arquivo UTF-8>` com `expansion=none`: o texto não passa pelos dois níveis de escape do filtergraph. Com `text=`, seguir `escaping.md` da skill `captions`.
- `y_align=baseline`: o `y` é a linha de base, e "Aula" e "Ação" ficam alinhadas. Sem isso, o `y` é o topo da letra mais alta e cada linha fica numa altura.
- `alpha`, `x` e `y` aceitam expressão com `t`; `enable='between(t,A,B)'` liga e desliga.
- Uma instância de `drawtext` por linha, para centralizar cada uma (`x=(w-text_w)/2`).
- Cor: o filtro converte em BT.601 (`pillow.md`, nesta pasta). Branco, preto e cinza não mudam.
- Fonte sem o caractere: o filtro desenha um quadradinho, sem erro.

Título simples à mão, com easing cúbico (entrada em 0,5 s, saída em 4,1 s):

```bash
ffmpeg -n -i "videos/aula.mp4" -vf "drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf:textfile=.video-production-tmp/titulo.txt:expansion=none:fontsize=h*0.1:fontcolor=white:borderw=6:y_align=baseline:x=(w-text_w)/2:y='h/2+50*pow(1-clip((t-0.5)/0.6,0,1),3)':alpha='(1-pow(1-clip((t-0.5)/0.6,0,1),3))*(1-pow(clip((t-4.1)/0.4,0,1),3))':enable='between(t,0.5,4.5)',format=yuv420p" \
  -c:v libx264 -crf 18 -c:a copy ".video-production-tmp/motion-graphics/aula-titulo.mp4"
```

## Script: título ou abertura, com drawtext ou Pillow

Gravar em `.video-production-tmp/titulo.py`. Os dois motores usam o mesmo cálculo de linhas, tamanho e tempos, então o resultado é quase o mesmo.

- `titulo`: uma passada, `-fps_mode passthrough` (um VFR continua VFR), áudio copiado quando o contêiner aceita. O vídeo inteiro é recodificado (`libx264 -crf 18`).
- `--fps`, só na `abertura`: o fps de destino que o inventário mediu, quando a origem é VFR (`30`, `29.97` ou `30000/1001`). Sem ele, o script lê o cabeçalho, que pode errar numa gravação de tela. Com ele, se a tela fica parada no fim, o último quadro se repete até o som acabar. Não usar se uma etapa anterior já deixou o vídeo em fps constante.
- `abertura`: `--duracao` é a do cartão, com a dissolução de 0,5 s no fim; o texto fica parado até ela e some junto com o cartão. O cartão termina no primeiro quadro do vídeo parado, e o vídeo começa logo em seguida: não há salto nem fala perdida. A saída tem fps constante (o padrão mais próximo da média) e áudio AAC 48 kHz, com silêncio no cartão.
- O traço de destaque é uma cor pequena com a transparência animada no `geq` (cresce do centro) e entra com `overlay`, também no motor `drawtext`.
- `--previa`: menor lado em 720. No `titulo`, de 1 s antes a 1 s depois do texto; na `abertura`, o cartão e 3 s de vídeo. Os nomes dos quadros da prévia seguem o tempo dela, não o do vídeo inteiro.
- Origem HDR é recusada (converter antes com a skill `color`); pixel não quadrado vira quadrado; 10 bits viram 8, com nota; gravação de tela em RGB sai em YUV com a marca BT.709.
- Quebra de linha escolhida: uma quebra de verdade no argumento (`--texto $'Aula 1\nIntrodução'` no bash). A sequência `\n` escrita no texto é desenhada como está.
- Conferência antes de entregar: dimensões, duração e diferença entre o quadro com o texto e o mesmo quadro sem ele, na faixa do título e na do subtítulo. No cartão de cor lisa, texto com contraste menor que 3:1 é recusado antes do render.
- Título e subtítulo que juntos passam da altura do quadro diminuem até caber; se não couberem no menor tamanho legível, o script para.

```python
# Título e abertura animados (skill motion-graphics do video-production). Uso:
#   python3 -I titulo.py ORIGEM SAIDA --texto "Aula 1" [--subtitulo "..."] [--modo titulo|abertura]
#     [--motor auto|drawtext|pillow] [--fonte ARQUIVO|FAMILIA] [--cor "#FFFFFF"] [--posicao centro|alto|inferior]
#     [--inicio S | --palavra P --transcricao JSON] [--duracao 4] [--fundo "#RRGGBB"|quadro]
#     [--destaque "#RRGGBB"|nao] [--fps N] [--previa]
# titulo: o texto entra sobre o vídeo; a duração não muda e o áudio é copiado quando dá.
# abertura: um cartão de --duracao segundos antes do vídeo (fundo: uma cor, ou o primeiro quadro desfocado),
# com um traço de destaque sob o título, que se dissolve no primeiro quadro; o cartão é mudo e o vídeo começa inteiro depois dele.
# Movimento sempre com easing cúbico; texto parado pelo menos 1 s. O texto nunca entra no filtergraph.
import argparse, json, os, shutil, site, subprocess, sys, unicodedata
# o -I esconde o que o usuário instalou com pip --user ou pôs no PYTHONPATH: volta logo depois da biblioteca padrão
at = next((i for i, p in enumerate(sys.path) if p.endswith(('site-packages', 'dist-packages'))), len(sys.path))
sys.path[at:at] = [p for p in os.environ.get('PYTHONPATH', '').split(os.pathsep) + [site.getusersitepackages()] if os.path.isabs(p)]
try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:
    Image = None

ENTRADA, SAIDA, ATRASO, DISSOLVE = 0.6, 0.4, 0.15, 0.5   # segundos
COPIA = {'.mp4': {'aac', 'mp3', 'ac3', 'eac3', 'opus', 'alac', 'flac'}, '.mov': {'aac', 'mp3', 'ac3', 'alac'},
         '.m4v': {'aac', 'ac3', 'alac'}}   # áudio que cada contêiner aceita copiado; o resto vira AAC
STD_FPS = ['24000/1001', '24', '25', '30000/1001', '30', '50', '60000/1001', '60']
FAMILIAS = ['Inter', 'Montserrat', 'Poppins', 'Roboto', 'Open Sans', 'Noto Sans', 'Liberation Sans', 'DejaVu Sans']
FONTES = ['/System/Library/Fonts/Supplemental/Arial Bold.ttf', 'C:/Windows/Fonts/arialbd.ttf',
          '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf']
TMP = os.path.join('.video-production-tmp', 'motion-graphics', str(os.getpid()))  # uma pasta por execução


def die(msg, code=2):
    print('ERRO: ' + msg)
    sys.exit(code)


def run(cmd):
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return p.returncode, p.stdout.decode('utf-8', 'replace'), p.stderr.decode('utf-8', 'replace')


def probe(f):
    rc, out, err = run(['ffprobe', '-v', 'error', '-show_format', '-show_streams', '-of', 'json', f])
    if rc != 0:
        die('ffprobe falhou em %s: %s' % (f, err.strip()[-300:]))
    info = json.loads(out)
    # Cor: valem as marcas do quadro, que os filtros usam; num celular, as do MP4 podem ser outras (o FFmpeg 8 mostra estas)
    out = run(['ffprobe', '-v', 'error', '-select_streams', 'V:0', '-read_intervals', '%+#1', '-show_entries',
               'frame=stream_index,color_range,color_space,color_primaries,color_transfer', '-of', 'json', f])[1]
    for q in (json.loads(out or '{}').get('frames') or [])[:1]:
        for s in info['streams']:
            if s.get('index') == q.get('stream_index'):
                s.update({k: x for k, x in q.items() if k.startswith('color_') and x != 'unknown'})
    return info


def num(x, default=0.0):
    try:
        return float(x)
    except (TypeError, ValueError):
        return default


def frac(s):
    a, _, b = str(s or '0').partition('/')
    return num(a) / num(b, 1.0) if num(b or 1) else 0.0


def last_packet(f):
    # Fim do último pacote de vídeo ou de som, em segundos: um cabeçalho com duração falsa não vale
    _, out, _ = run(['ffprobe', '-v', 'error', '-show_entries', 'packet=codec_type,pts_time,duration_time:format=start_time', '-of', 'json', f])
    d = json.loads(out or '{}')
    ends = [num(p.get('pts_time')) + num(p.get('duration_time')) for p in d.get('packets', [])
            if p.get('codec_type') in ('video', 'audio') and p.get('pts_time')]
    return max(ends) - num(d.get('format', {}).get('start_time')) if ends else 0.0


def track_end(f, info, st):
    # Fim da faixa em segundos, contado do começo do arquivo. MKV e WebM não têm duração por faixa:
    # vale a etiqueta DURATION e, sem ela, o último pacote
    base = num(info['format'].get('start_time'))
    if num(st.get('duration')):
        return max(0.0, num(st.get('start_time')) - base) + num(st['duration'])
    tag = next((x for k, x in (st.get('tags') or {}).items() if k.upper().startswith('DURATION')), '')
    h, m, sec = ([num(x) for x in tag.split(':')] + [0.0] * 3)[:3] if tag.count(':') == 2 else (0.0, 0.0, 0.0)
    if h or m or sec:
        return h * 3600 + m * 60 + sec
    _, out, _ = run(['ffprobe', '-v', 'error', '-select_streams', str(st['index']), '-show_entries', 'packet=pts_time,duration_time', '-of', 'csv=p=0', f])
    ends = [num(l.split(',')[0]) + num((l.split(',') + ['0'])[1]) for l in out.splitlines() if l.strip()]
    return max(ends) - base if ends else num(info['format'].get('duration'))


def even(n):
    return max(2, int(round(n)) // 2 * 2)


def has_filter(name):
    rc, out, _ = run(['ffmpeg', '-hide_banner', '-filters'])
    return any(len(l.split()) > 1 and l.split()[1] == name for l in out.splitlines())


def fc_font(want):
    # (família, arquivo, índice) que o fontconfig entrega; índice diferente de 0 = fonte variável ou coleção
    fc = shutil.which('fc-match')
    if not fc:
        return None
    rc, out, _ = run([fc, '-f', '%{family}|%{index}|%{file}', want])
    fam, idx, path = (out.split('|', 2) + ['', ''])[:3]
    return (fam, int(num(idx)), path) if rc == 0 and os.path.isfile(path) else None


def fonts(asked):
    # Fontes possíveis, em ordem. Pedida pelo usuário: só ela, e nunca a que o fontconfig poria no lugar
    if asked and os.path.isfile(asked):
        return [asked]
    if asked:
        got = fc_font(asked)
        if not got:
            die('fonte não encontrada: %s (passar o caminho do arquivo .ttf ou .otf)' % asked)
        if asked.split(':')[0].strip().lower() not in [x.strip().lower() for x in got[0].split(',')]:
            die('a fonte "%s" não está instalada (o sistema trocaria por %s); escolher outra ou passar o arquivo .ttf/.otf' % (asked, got[0]))
        return [got[2]]
    found = [f[2] for n in FAMILIAS for f in [fc_font(n + ':bold')]
             if f and f[1] == 0 and n.lower() in [x.strip().lower() for x in f[0].split(',')]]
    found += [p for p in FONTES if os.path.isfile(p) and p not in found]
    return found or die('nenhuma fonte encontrada; passar --fonte com o arquivo .ttf ou .otf')


def missing_glyphs(font, text):
    # Caractere que a fonte não tem sai igual ao desenho de "glifo ausente" (o quadradinho)
    f = ImageFont.truetype(font, 40)
    shape = lambda c: (f.getbbox(c), bytes(f.getmask(c)))
    void = [shape(c) for c in ('\U0010FFFE', '\uFFFE')]
    return sorted({c for c in text if not c.isspace() and shape(c) in void})


def width(text, font, size):
    if Image:
        return ImageFont.truetype(font, size).getlength(text)
    return sum(0.80 if c.isupper() or c in 'mwMW@%' else 0.64 for c in text) * size


def wrap(text, font, size, limit):
    lines = []
    for block in text.split('\n'):
        cur = ''
        for w in block.split():
            if cur and width(cur + ' ' + w, font, size) > limit:
                lines.append(cur)
                cur = w
            else:
                cur = (cur + ' ' + w).strip()
        if cur:
            lines.append(cur)
    return lines


def fit(text, font, size, limit, floor):
    while size >= floor:
        lines = wrap(text, font, size, limit)
        if len(lines) <= 3 and all(width(l, font, size) <= limit for l in lines):
            return lines, size
        size = int(size * 0.92)
    die('texto longo demais para um título (3 linhas no menor tamanho legível): encurtar ou usar --subtitulo')


def word_time(path, word):
    norm = lambda s: ''.join(c for c in unicodedata.normalize('NFD', s.lower()) if c.isalnum())
    try:
        with open(path, encoding='utf-8-sig') as fh:
            words = json.load(fh).get('words') or []
    except (OSError, ValueError, AttributeError) as exc:
        die('transcrição ilegível: %s' % exc)
    for w in words:   # o whisperx deixa palavras sem start: essas não servem
        if norm(str(w.get('word', ''))) == norm(word) and norm(word) and isinstance(w.get('start'), (int, float)):
            return float(w['start'])
    die('a palavra "%s" não está na transcrição (ou ela não tem tempo por palavra)' % word)


def esc(t):  # valor de opção: nível da opção (\ ' :) e depois o do filtergraph (\ ' , ; [ ])
    lv = lambda s, chars: ''.join('\\' + c if c in chars else c for c in s)
    return lv(lv(t, "\\':"), "\\',;[]")


def frames(video, times, base):
    out_dir = os.path.join(os.path.dirname(os.path.abspath(video)), 'verificacao')
    os.makedirs(out_dir, exist_ok=True)
    for t in times:
        p, q = os.path.join(out_dir, '%s-%.2fs.png' % (base, t)), os.path.join(TMP, 'quadro.png')   # um % no nome vira contador no FFmpeg
        rc, _, _ = run(['ffmpeg', '-nostdin', '-v', 'error', '-y', '-ss', '%.3f' % max(0.0, t), '-i', video, '-frames:v', '1', q])
        if rc == 0 and os.path.exists(q):
            if os.path.lexists(p):
                os.remove(p)
            shutil.move(q, p)
            print('quadro: ' + p)


def text_visible(video, t, ref, tref, area, size):
    # Maior diferença de brilho, na faixa do texto, entre o quadro com o texto e o mesmo quadro sem ele
    y, h = area
    prep = 'scale=%d:%d,setsar=1,crop=iw:%d:0:%d,format=gray' % (size + (h, y))
    rc, out, _ = run(['ffmpeg', '-nostdin', '-v', 'error', '-ss', '%.3f' % t, '-i', video, '-ss', '%.3f' % tref, '-i', ref,
                      '-filter_complex', '[0:v:0]%s[a];[1:v:0]%s[b];[a][b]blend=all_mode=difference,signalstats,metadata=print:file=-' % (prep, prep),
                      '-frames:v', '1', '-f', 'null', '-'])
    top = [l.split('=')[1] for l in out.splitlines() if 'signalstats.YMAX=' in l]
    return rc == 0 and bool(top) and num(top[0]) >= 40


def contrast(c1, c2):   # razão de contraste da WCAG, de 1 a 21
    lum = lambda c: sum(k * (x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for k, x in zip((0.2126, 0.7152, 0.0722), [v / 255.0 for v in c]))
    a, b = sorted((lum(c1), lum(c2)))
    return (b + 0.05) / (a + 0.05)


def layer_png(path, lines, font, size, step, color, border, shadow, edge):
    # PNG transparente do bloco; devolve (largura, altura, distância do topo à primeira linha de base)
    f = ImageFont.truetype(font, size)
    asc, desc = f.getmetrics()
    pad = border + shadow + 4
    w = even(max(f.getlength(l) for l in lines) + 2 * pad + 2)
    h = even(asc + desc + step * (len(lines) - 1) + 2 * pad + 2)
    out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    parts = [(shadow, border, (0, 0, 0), 0.6)] if shadow else []
    parts += [(0, border, edge, 1.0)] if border else []
    for dx, stroke, rgb, op in parts + [(0, 0, color, 1.0)]:
        mask = Image.new('L', (w, h), 0)
        d = ImageDraw.Draw(mask)
        for i, l in enumerate(lines):
            d.text((w / 2 + dx, pad + asc + step * i + dx), l, font=f, fill=255, anchor='ms', stroke_width=stroke)
        part = Image.new('RGBA', (w, h), rgb + (0,))
        part.putalpha(mask.point(lambda v: int(v * op)))
        out = Image.alpha_composite(out, part)
    out.save(path)
    return w, h, pad + asc


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('origem')
    ap.add_argument('saida')
    ap.add_argument('--texto', required=True)
    ap.add_argument('--subtitulo', default='')
    ap.add_argument('--modo', default='titulo', choices=['titulo', 'abertura'])
    ap.add_argument('--motor', default='auto', choices=['auto', 'drawtext', 'pillow'])
    ap.add_argument('--fonte')
    ap.add_argument('--cor', default='#FFFFFF')
    ap.add_argument('--posicao', default='centro', choices=['centro', 'alto', 'inferior'])
    ap.add_argument('--inicio', type=float)
    ap.add_argument('--palavra')
    ap.add_argument('--transcricao')
    ap.add_argument('--duracao', type=float, default=4.0)
    ap.add_argument('--fundo', default='#141C2E')
    ap.add_argument('--destaque', default='#F5B84A')
    ap.add_argument('--fps')
    ap.add_argument('--previa', action='store_true')
    a = ap.parse_args()
    notes = []

    def rgb(s, name):
        h = s.lstrip('#')
        if len(h) != 6 or any(c not in '0123456789abcdefABCDEF' for c in h):
            die('%s: cor no formato "#RRGGBB"' % name)
        return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

    color = rgb(a.cor, '--cor')
    back = None if a.fundo == 'quadro' else rgb(a.fundo, '--fundo')
    if a.modo == 'abertura' and back and contrast(color, back) < 3:
        die('o texto %s quase não aparece no fundo %s (contraste %.1f:1, mínimo 3:1): trocar --cor ou --fundo' % (a.cor, a.fundo, contrast(color, back)))
    accent = rgb(a.destaque, '--destaque') if a.modo == 'abertura' and a.destaque != 'nao' else None
    d0 = ATRASO if accent else 0.0   # o traço entra primeiro, depois o título
    ext = os.path.splitext(a.saida)[1].lower()
    if ext not in ('.mp4', '.mov', '.m4v', '.mkv'):
        die('saída em %s: este script grava H.264 em MP4, MOV ou MKV (WebM e GIF são da skill export)' % (ext or 'sem extensão'))
    if not os.path.isfile(a.origem):
        die('origem não encontrada: %s' % a.origem)
    if os.path.lexists(a.saida):
        die('a saída já existe: %s (use outro nome, como -2)' % a.saida)
    if not a.texto.strip():
        die('--texto vazio')
    # na abertura, o texto não sai sozinho: ele some junto com o cartão, na dissolução
    leave = DISSOLVE if a.modo == 'abertura' else SAIDA
    minimum = 0.2 * (a.modo == 'abertura') + ENTRADA + d0 + (ATRASO if a.subtitulo else 0) + 1.0 + leave
    if a.duracao < minimum:
        die('--duracao %.2f s é curta: com entrada, saída e 1 s de texto parado, o mínimo é %.2f s' % (a.duracao, minimum))

    a.origem = os.path.abspath(a.origem)  # um nome com ":" não vira protocolo de rede
    info = probe(a.origem)
    vs = [s for s in info['streams'] if s.get('codec_type') == 'video' and not (s.get('disposition') or {}).get('attached_pic')]
    aus = [s for s in info['streams'] if s.get('codec_type') == 'audio']
    if not vs:
        die('a origem não tem vídeo')
    v = vs[0]
    if v.get('color_transfer') in ('smpte2084', 'arib-std-b67'):
        die('a origem é HDR: converter antes para SDR com a skill color, e então pôr o título')
    rot = next((int(num(sd['rotation'])) % 360 for sd in v.get('side_data_list') or [] if 'rotation' in sd), 0)
    W, H = int(v['width']), int(v['height'])
    x, _, y = (v.get('sample_aspect_ratio') or '1:1').partition(':')
    if num(x) > 0 and num(y) > 0 and num(x) != num(y):
        W = W * num(x) / num(y)
        notes.append('pixel não quadrado (SAR %s:%s) convertido para pixels quadrados' % (x, y))
    if rot in (90, 270):
        W, H = H, W
    if a.previa:
        k = 720.0 / min(W, H)
        W, H = W * k, H * k
    W, H = even(W), even(H)
    total = track_end(a.origem, info, v)
    if 'yuv420p' != v.get('pix_fmt'):
        notes.append('formato de pixel %s passa para yuv420p (8 bits)' % v.get('pix_fmt'))
    # Matriz de cor da origem: o PNG e a cor de fundo entram com ela
    space = v.get('color_space')
    is_rgb = space == 'gbr' or str(v.get('pix_fmt')).startswith(('gbr', 'rgb', 'bgr'))
    if is_rgb:   # gravação de tela em RGB: a saída é YUV BT.709, com a marca certa
        space = 'bt709'
        v.update({k: 'bt709' for k in ('color_space', 'color_primaries', 'color_transfer') if k == 'color_space' or v.get(k) in (None, 'unknown')})
    hd = min(int(v['width']), int(v['height'])) >= 720
    matrix = 'bt601' if space in ('smpte170m', 'bt470bg') or (space in (None, 'unknown') and not hd) else 'bt709'

    # Motor
    draw = a.motor != 'pillow' and has_filter('drawtext')
    if a.motor == 'drawtext' and not draw:
        die('este FFmpeg não tem o filtro drawtext; usar --motor pillow')
    if a.motor == 'pillow' and not Image:
        die('o Pillow não está instalado; pedir a aprovação do usuário para o comando do sistema dele (Ubuntu e Debian: sudo apt install python3-pil; macOS: brew install pillow; Windows: cd ~ && python -m pip install Pillow)')
    if a.motor == 'auto':
        if not draw and not Image:
            die('este FFmpeg não tem o filtro drawtext e o Pillow não está instalado; pedir a aprovação do usuário para o comando do sistema dele (Ubuntu e Debian: sudo apt install python3-pil; macOS: brew install pillow; Windows: cd ~ && python -m pip install Pillow)')
        if not draw:
            notes.append('este FFmpeg não tem o filtro drawtext: o título virou uma imagem PNG (Pillow) aplicada com overlay')
        elif len(set(color)) > 1 and Image:
            draw = False
            notes.append('texto colorido: PNG do Pillow com overlay, porque o drawtext converte a cor em BT.601')
    text = unicodedata.normalize('NFC', a.texto.strip())
    sub = unicodedata.normalize('NFC', a.subtitulo.strip())
    options = fonts(a.fonte)
    font = options[0]
    if Image:
        lost = {f: missing_glyphs(f, text + sub) for f in options}
        font = next((f for f in options if not lost[f]), None)
        if not font:
            die('nenhuma fonte disponível tem: %s (tirar do texto ou passar outra com --fonte)' % ' '.join(lost[options[0]]))
    else:
        notes.append('sem Pillow: a largura do texto foi estimada e os caracteres da fonte não foram conferidos; olhar os quadros')

    notes.append('fonte: ' + os.path.basename(font))

    # Blocos: título e subtítulo, com a linha de base de cada linha
    side, limit = min(W, H), W * 0.84
    big, room = side * (0.19 if a.modo == 'abertura' else 0.12), H * (0.70 if a.posicao == 'inferior' else 0.84)
    while True:
        lines, size = fit(text, font, int(big), limit, side * 0.04)
        blocks = [[lines, size, int(size * 1.2), d0]]
        gap = int(size * 0.6) if accent else 0   # espaço do traço, abaixo do título
        if sub:
            l2, s2 = fit(sub, font, int(max(side * 0.04, min(size * 0.5, side * 0.055))), limit, side * 0.028)
            blocks.append([l2, s2, int(s2 * 1.25), d0 + ATRASO])
        height = sum(b[2] * len(b[0]) for b in blocks) + gap
        if height <= room:
            break
        big = size * 0.92   # título e subtítulo juntos não cabem na altura: reduzir o título
    top = max(H * 0.05, {'centro': (H - height) / 2, 'alto': H * 0.10, 'inferior': H * 0.80 - height}[a.posicao])

    # Tempos
    if a.palavra or a.transcricao:
        if not (a.palavra and a.transcricao) or a.inicio is not None:
            die('--palavra e --transcricao vão juntas, e sem --inicio')
        if a.modo == 'abertura':
            die('--palavra é do modo titulo: a abertura fica antes da fala')
        w0 = word_time(a.transcricao, a.palavra)
        a.inicio = max(0.0, w0 - 0.1)
        notes.append('entrada em %.2f s, 0,1 s antes da palavra "%s" (%.2f s)' % (a.inicio, a.palavra, w0))
    rate = min(STD_FPS, key=lambda r: abs(frac(r) - (frac(v.get('avg_frame_rate')) or 30)))
    if a.fps:   # taxa medida quadro a quadro no inventário: vale mais que o cabeçalho
        if a.modo != 'abertura':
            die('--fps é do modo abertura: o título mantém os quadros da origem')
        try:
            want = frac(a.fps.replace(',', '.'))
        except ValueError:
            want = 0
        rate = min(STD_FPS, key=lambda r: abs(frac(r) - want))
        if not abs(frac(rate) - want) <= 0.005:   # também recusa nan
            die('--fps %s: usar o destino do inventário, um destes: %s' % (a.fps, ', '.join(STD_FPS)))
    hold = ''
    if a.modo == 'abertura':   # tela parada no fim: o som pode ir além do último quadro, que então se repete
        real = last_packet(a.origem)
        if real and total > real + 1.0:
            die('o cabeçalho diz %.1f s, mas o último quadro ou som está em %.1f s: arquivo cortado ou adulterado' % (total, real))
        som = track_end(a.origem, info, aus[0]) if aus else 0.0
        if real:
            som = min(som, real)
        if a.fps or som > total + 0.05:
            total, hold = max(total, som), ',tpad=stop=-1:stop_mode=clone'
    seek, clip = 0.0, total
    if a.modo == 'abertura':
        if a.inicio is not None:
            die('--inicio é do modo titulo')
        n = int(round(a.duracao * frac(rate)))
        card = n / frac(rate)
        t0, t1 = 0.2, card - DISSOLVE
        if a.previa:
            clip = min(3.0, total)
        expected = card + clip
        if a.fps:
            notes.append('fps constante em %s na saída (taxa medida no inventário)' % rate)
        elif abs(frac(rate) - frac(v.get('avg_frame_rate'))) > 0.01 or v.get('avg_frame_rate') != v.get('r_frame_rate'):
            notes.append('fps constante em %s na saída (a origem tem média de %.3f)' % (rate, frac(v.get('avg_frame_rate'))))
    else:
        start = a.inicio if a.inicio is not None else min(0.3, max(0.0, total - a.duracao))
        if start < 0 or start + a.duracao > total + 0.05:
            die('o título vai de %.2f a %.2f s, e o vídeo tem %.2f s' % (start, start + a.duracao, total))
        if a.previa:
            seek = max(0.0, start - 1.0)
            clip = min(total, start + a.duracao + 1.0) - seek
        t0, t1 = start - seek, start - seek + a.duracao - SAIDA
        expected = clip
    for p in ('.video-production-tmp', os.path.dirname(TMP), TMP):
        if os.path.islink(p):
            die('%s é um link para outra pasta: nada foi gravado; avisar o usuário' % p)
    os.makedirs(TMP, exist_ok=True)
    base = os.path.splitext(os.path.basename(a.saida))[0]
    pngs, inputs, chain = [], [], ''
    slide = round(side * 0.05)

    def ease_in(d, t='t'):   # cúbico, desacelerando: 0 -> 1
        return '(1-pow(1-clip((%s-%.3f)/%.3f,0,1),3))' % (t, t0 + d, ENTRADA)

    def ease_out(t='t'):     # saída, acelerando: 1 -> 0
        return '1' if a.modo == 'abertura' else '(1-pow(clip((%s-%.3f)/%.3f,0,1),3))' % (t, t1, SAIDA)

    # O PNG entra com a mesma marca e a mesma faixa da origem, senão o overlay converte as cores do vídeo inteiro
    full = v.get('color_range') == 'pc' and not is_rgb
    known = lambda k: v.get(k) not in (None, 'unknown')
    same = ''.join([',setparams=range=pc' if full else '' if known('color_range') else ',setparams=range=unknown',
                    '' if known('color_space') else ',setparams=colorspace=unknown'])
    first = 2 if a.modo == 'abertura' else 1
    cur = '[base]'
    edge = (0, 0, 0) if color[0] * 0.2126 + color[1] * 0.7152 + color[2] * 0.0722 >= 100 else (255, 255, 255)   # contorno que contrasta
    y0 = top
    if accent:
        lw = even(min(limit, max(width(l, font, blocks[0][1]) for l in blocks[0][0])))
        lh = even(max(4, side * 0.007))
        ly = top + blocks[0][2] * len(blocks[0][0]) + gap * 0.4
        chain += ("color=c=0x%02X%02X%02X:s=%dx%d:r=%s:d=%.3f,format=gbrp,scale=out_color_matrix=%s:out_range=%s,format=yuva420p%s,"
                  "setpts=PTS-STARTPTS+%.3f/TB,geq=lum='lum(X,Y)':cb='cb(X,Y)':cr='cr(X,Y)':a='255*lte(abs(X-W/2),W/2*%s)*%s'[ln];"
                  "[base][ln]overlay=x=(W-w)/2:y=%d:eof_action=pass[l0];"
                  % (accent + (lw, lh, rate, t1 + leave - t0, matrix, 'pc' if full else 'tv', same, t0, ease_in(0, 'T'), ease_out('T'), ly)))
        cur = '[l0]'
    for i, (lines, size, step, delay) in enumerate(blocks):
        border = 0 if a.modo == 'abertura' else max(2, size // 18)
        shadow = 0 if a.modo == 'abertura' and back else max(1, size // 24)   # cartão liso não precisa de sombra
        if draw:
            cmds = []
            for j, l in enumerate(lines):
                tf = os.path.join(TMP, 'linha-%d-%d.txt' % (i, j)).replace('\\', '/')
                with open(tf, 'w', encoding='utf-8', newline='') as fh:
                    fh.write(l)
                cmds.append("drawtext=fontfile=%s:textfile=%s:expansion=none:fontsize=%d:fontcolor=0x%02X%02X%02X:borderw=%d:"
                            "bordercolor=0x%02X%02X%02X:shadowx=%d:shadowy=%d:shadowcolor=black@0.6:y_align=baseline:x=(w-text_w)/2:"
                            "y='%.1f+%d*(1-%s)':alpha='%s*%s':enable='between(t,%.3f,%.3f)'"
                            % ((esc(font.replace('\\', '/')), tf, size) + color + (border,) + edge + (shadow, shadow,
                               y0 + size * 0.95 + step * j, slide, ease_in(delay), ease_in(delay), ease_out(), t0 + delay, t1 + leave)))
            chain += '%s%s[t%d];' % (cur, ','.join(cmds), i)
        else:
            png = os.path.join(TMP, 'texto-%d.png' % i)
            pw, ph, bl = layer_png(png, lines, font, size, step, color, border, shadow, edge)
            pngs.append(png)
            inputs += ['-loop', '1', '-framerate', rate, '-t', '%.3f' % (t1 + leave - t0 - delay), '-i', png]
            chain += ("[%d:v]scale=out_color_matrix=%s:out_range=%s,format=yuva420p%s,setpts=PTS-STARTPTS+%.3f/TB,"
                      "geq=lum='lum(X,Y)':cb='cb(X,Y)':cr='cr(X,Y)':a='alpha(X,Y)*%s*%s'[p%d];"
                      "%s[p%d]overlay=x=(W-w)/2:y='%.1f+%d*(1-%s)':eof_action=pass[t%d];"
                      % (first + i, matrix, 'pc' if full else 'tv', same, t0 + delay, ease_in(delay, 'T'), ease_out('T'), i,
                         cur, i, y0 + size * 0.95 - bl, slide, ease_in(delay), i))
        cur = '[t%d]' % i
        y0 += step * len(lines) + (gap if i == 0 else 0)

    square = 'scale=%d:%d:flags=lanczos%s,setsar=1,format=yuv420p' % (W, H, ':out_color_matrix=bt709:out_range=tv' if is_rgb else '')
    if is_rgb:   # FFmpeg 7.1 ignores -color_primaries and -color_trc: the frames carry the tags
        square += ',setparams=colorspace=bt709:color_primaries=bt709:color_trc=bt709'
    part = os.path.join(TMP, 'parcial' + ext)
    if os.path.exists(part):
        os.remove(part)
    cmd = ['ffmpeg', '-nostdin', '-hide_banner', '-v', 'error', '-n']
    if a.modo == 'abertura':
        nd = int(round(DISSOLVE * frac(rate)))
        # loop antes do fps: com o fps na frente, um quadro só não chega ao loop (FFmpeg 6.1)
        still = '[1:v:0]trim=end_frame=1,setpts=0,%s,loop=loop=%d:size=1,setpts=N/(%s*TB),fps=%s' % (square, n - 1, rate, rate)
        if back:
            graph = still + ',trim=end_frame=%d[still];' % nd
            graph += ('color=c=0x%02X%02X%02X:s=%dx%d:r=%s,trim=end_frame=%d,format=gbrp,scale=out_color_matrix=%s:out_range=tv,'
                      'setsar=1,format=yuv420p,settb=1/(%s)[base];' % (back + (W, H, rate, n, matrix, rate)))
        else:
            graph = still + ',split=2[s][b];[s]trim=end_frame=%d[still];[b]gblur=sigma=%d,eq=brightness=-0.25:contrast=0.55:saturation=0.8[base];' % (nd, max(10, side // 30))
        graph += chain + '%s[still]xfade=transition=fade:duration=%.4f:offset=%.4f,setsar=1,format=yuv420p[card];' % (cur, nd / frac(rate), (n - nd) / frac(rate))
        graph += '[0:v:0]fps=%s:start_time=0%s,trim=end=%.4f,%s[main];' % (rate, hold, clip, square)
        cmd += ['-i', a.origem, '-t', '1', '-i', a.origem] + inputs
        if aus:
            cl = {1: 'mono', 2: 'stereo'}.get(int(aus[0].get('channels', 2)), 'stereo')
            graph += ('anullsrc=r=48000:cl=%s,atrim=end=%.6f[sil];[0:a:0]aresample=48000:async=1:first_pts=0,'
                      'aformat=sample_fmts=fltp:channel_layouts=%s,apad,atrim=end=%.6f[snd];[card][sil][main][snd]concat=n=2:v=1:a=1[v][a]' % (cl, card, cl, clip))
        else:
            graph += '[card][main]concat=n=2:v=1:a=0[v]'
        # The card is untagged and comes first in concat: the source tags are set again on the output
        keys = (('color_space', 'colorspace'), ('color_primaries', 'color_primaries'), ('color_transfer', 'color_trc'))
        mark = ':'.join('%s=%s' % (o, v[k]) for k, o in keys if v.get(k) and v[k] not in ('unknown', 'reserved'))
        if mark:
            graph = graph.replace('[v]', '[vc]') + ';[vc]setparams=%s[v]' % mark
        # mono a 160k: a 192k, o AAC do FFmpeg 9.1 trava quando o som vem depois de silêncio
        cmd += ['-filter_complex', graph, '-map', '[v]'] + (['-map', '[a]', '-c:a', 'aac', '-b:a', '160k' if cl == 'mono' else '192k'] if aus else [])
        if aus:
            notes.append('áudio recodificado em AAC 48 kHz, com %.2f s de silêncio no cartão' % card)
        if len(aus) > 1:
            notes.append('%d faixas de áudio: só a primeira entrou' % len(aus))
    else:
        cmd += (['-ss', '%.3f' % seek, '-t', '%.3f' % clip] if a.previa else []) + ['-i', a.origem] + inputs
        graph = '[0:v:0]%s[base];%s%sformat=yuv420p[v]' % (square, chain, cur)
        cmd += ['-filter_complex', graph, '-map', '[v]', '-map', '0:a?', '-fps_mode', 'passthrough']
        if aus and not a.previa and all(s.get('codec_name') in COPIA.get(ext, ()) for s in aus):
            cmd += ['-c:a', 'copy']
        elif aus:
            cmd += ['-c:a', 'aac', '-ar', '48000'] + sum((['-b:a:%d' % i, '160k' if s.get('channels') == 1 else '192k'] for i, s in enumerate(aus)), [])
            if not a.previa:
                notes.append('áudio %s recodificado em AAC 48 kHz' % aus[0].get('codec_name'))
    others = [s for s in info['streams'] if s.get('codec_type') in ('subtitle', 'data')]
    if others:
        notes.append('%d faixa(s) de legenda ou dados da origem ficam de fora' % len(others))
    cmd += ['-c:v', 'libx264', '-crf', '23' if a.previa else '18', '-preset', 'veryfast' if a.previa else 'medium']
    for key, o in (('color_space', 'colorspace'), ('color_primaries', 'color_primaries'), ('color_transfer', 'color_trc')):
        if v.get(key) and v[key] not in ('unknown', 'reserved'):
            cmd += ['-' + o, v[key]]
    if ext != '.mkv':
        cmd += ['-movflags', '+faststart']
    rc, _, err = run(cmd + [part])
    if rc != 0:
        die('ffmpeg falhou: %s' % err.strip()[-800:], 1)

    out = probe(part)
    ov = [s for s in out['streams'] if s.get('codec_type') == 'video'][0]
    oa = [s for s in out['streams'] if s.get('codec_type') == 'audio']
    od = track_end(part, out, ov)
    problems = []
    if (int(ov['width']), int(ov['height'])) != (W, H):
        problems.append('dimensões %sx%s, esperado %dx%d' % (ov['width'], ov['height'], W, H))
    if abs(od - expected) > 0.1:
        problems.append('duração %.3f s, esperado %.3f s' % (od, expected))
    if a.modo == 'abertura' and oa and abs(track_end(part, out, oa[0]) - od) > 0.05:
        problems.append('áudio com %.3f s e vídeo com %.3f s' % (track_end(part, out, oa[0]), od))
    hold = (t0 + blocks[-1][3] + ENTRADA + t1) / 2
    ref = (part, 0.0) if a.modo == 'abertura' else (a.origem, hold + seek)
    y0 = top
    for i, (lines, size, step, _) in enumerate(blocks):   # uma faixa por bloco, sem o traço
        area = (int(y0) // 2 * 2, even(min(H - int(y0) // 2 * 2, step * len(lines))))
        if not problems and not text_visible(part, hold, ref[0], ref[1], area, (W, H)):
            problems.append('o %s não aparece no quadro de %.2f s' % (('título', 'subtítulo')[i], hold + seek))
        y0 += step * len(lines) + (gap if i == 0 else 0)
    if problems:
        for p in problems:
            print('PROBLEMA: ' + p)
        print('arquivo de conferência: ' + part)
        sys.exit(1)
    folder = os.path.dirname(os.path.abspath(a.saida))
    os.makedirs(folder, exist_ok=True)
    if os.path.lexists(a.saida):
        die('a saída apareceu durante o render: %s' % a.saida)
    shutil.move(part, a.saida)
    print('saída: ' + a.saida)
    for i, p in enumerate([] if a.previa else pngs):
        stem, n_ = os.path.join(folder, base + ('', '-subtitulo')[i]), 1
        q = stem + '.png'
        while os.path.lexists(q):   # nunca por cima de um arquivo que já existe
            n_ += 1
            q = '%s-%d.png' % (stem, n_)
        shutil.move(p, q)
        print('imagem: ' + q)
    print('%sx%s, %s, %.3f s (origem %.3f s), %d bytes' % (ov['width'], ov['height'], ov.get('pix_fmt'), od, total, os.path.getsize(a.saida)))
    d = blocks[-1][3]
    print('motor: %s; texto entra em %.2f s, fica parado de %.2f a %.2f s e some até %.2f s'
          % ('drawtext' if draw else 'Pillow + overlay', t0 + seek, t0 + seek + d + ENTRADA, t1 + seek, t1 + seek + leave))
    times = [t0 + ENTRADA * 0.3, hold, t1 + leave * 0.7]
    times.append(card + 0.1 if a.modo == 'abertura' else min(t1 + leave + 0.2, od - 0.1))
    frames(a.saida, times, base)
    for n_ in notes:
        print('nota: ' + n_)
    shutil.rmtree(TMP, ignore_errors=True)
    print('OK')


if __name__ == '__main__':
    main()
```
