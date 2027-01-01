# Ocultar dados pessoais

## O que esconde de verdade

| Forma | Esconde? | Quando |
|---|---|---|
| `drawbox=t=fill` (tarja opaca) | sim, por inteiro | texto, números, placas de carro, documentos, telas com e-mail ou senha |
| `pixelize` com blocos grandes | sim, se cada bloco tiver pelo menos 16 px e a área tiver poucos blocos (5 ou menos no lado menor) | rostos, quando uma tarja chama atenção demais |
| `delogo` | **não** | o filtro preenche a área com a média das bordas: sobra o contorno, e em texto grande dá para ler a forma |
| desfoque leve (`boxblur`, `gblur` com raio pequeno) | **não** | texto curto e rosto continuam reconhecíveis, e um desfoque fraco é em parte reversível |
| pixelização com blocos pequenos (4 a 8 px) | **não** | a forma das letras continua visível |

Nunca usar `delogo` nem desfoque leve para dados pessoais, nem se o usuário pedir "um borrãozinho": explicar e oferecer a tarja ou a pixelização forte. `pixelize` está no FFmpeg 6.1 (conferido em 2026-12-24, `ffmpeg -h filter=pixelize`); sem ele, o script reduz a área e amplia com `flags=neighbor`, que dá o mesmo resultado.

## Achar a área

1. Extrair quadros do trecho para `.video-production-tmp/` (início, meio e fim, e mais alguns se a cena muda) e olhar como imagem.
2. Medir a área em pixels da imagem **exibida** (a do `ffprobe` com a rotação aplicada, `video-base`): x e y do canto superior esquerdo, largura e altura. Para conferir, cortar o quadro nessa área (`-vf crop=L:A:X:Y`) e olhar.
3. Pedido só com a posição ("o canto superior esquerdo"): cobrir o que aparece nesse canto, com margem. Se nada aparece, cobrir o canto com uma área proporcional (por exemplo `0,0,25%,15%`) e dizer qual foi.
4. Margem de 12 px em volta (padrão do script), para a compressão não deixar borda do dado.

O dado se move (rosto andando, câmera em movimento): a área fixa não acompanha. Dizer isso; oferecer uma área maior que cubra todo o caminho, áreas por trecho (`--inicio`/`--fim` em chamadas encadeadas sobre o resultado anterior) ou cortar o trecho. Acompanhar o movimento quadro a quadro não está nesta skill.

## Conferência

Depois do final, extrair quadros no começo, no meio e no fim de cada trecho escondido, recortados e ampliados na área (`crop` e `scale=iw*3:-1:flags=neighbor`), e ler como imagem: nada legível, nem um pedaço do dado na margem. Conferir também um quadro logo antes e logo depois do trecho quando `--inicio`/`--fim` foram usados.

O script não copia os metadados nem os capítulos da origem (data, GPS, autor, comentários). O que esta skill não esconde, e a resposta diz: o áudio (nome ou número falado), outras aparições do dado fora dos quadros olhados e reflexos (vidro, óculos).

## Script `hide.py`

Gravar em `.video-production-tmp/hide.py`. Uso:

```bash
python3 -I .video-production-tmp/hide.py "videos/aula.mp4" "videos/edit/aula-oculto-previa.mp4" --area 0,0,140,60 --previa
python3 -I .video-production-tmp/hide.py "videos/aula.mp4" "videos/edit/aula-oculto.mp4" --area 0,0,140,60
python3 -I .video-production-tmp/hide.py "videos/aula.mp4" "videos/edit/aula-rosto.mp4" --area 800,200,240,300 --modo pixel --inicio 4 --fim 9
```

`--area X,Y,L,A` em pixels ou em % (`0,0,25%,15%`), uma ou mais vezes. `--modo caixa` (padrão) usa `drawbox=t=fill` na cor `--cor` (preto); `--modo pixel` usa `pixelize` só dentro da área, com blocos de `--bloco` px (padrão: lado menor da área ÷ 5, no mínimo 16; o script recusa um `--bloco` menor que esse padrão, uma `--cor` transparente, `invert` ou sorteada (`random`, `bikeshed`) e uma `--margem` negativa, porque o dado continuaria visível). `--previa`: 5 s a partir de `--inicio`, com o lado menor em 720, e a área ligada nos mesmos instantes do final (o tempo do filtro na prévia começa em `--inicio`). Saída em MP4, MOV ou MKV. O áudio é copiado quando o contêiner aceita. Saída: `saída:`, duração e bytes, uma linha `área:` por área (com a margem já somada e cortada na borda da imagem: dizer essa área ao usuário), linhas `quadro:` com os PNG de conferência que o script grava em `edit/verificacao/` (a área recortada e ampliada 3× no começo, no meio e no fim do trecho, e um quadro inteiro no meio), notas e `OK`. Com `--inicio`/`--fim`, um quadro logo antes e um logo depois ficam em `.video-production-tmp/effects/`, porque neles o dado pode aparecer: olhar e apagar. Ler esses PNG como imagem antes de responder.

Conferido em 2026-12-24 (FFmpeg 6.1.1) no F1: tarja no relógio do canto superior esquerdo (área 0,0,104,40 com a margem de 12 px → 116×52, a margem cortada na borda da imagem) e pixelização em duas áreas entre 2 e 8 s, as duas ilegíveis nos quadros ampliados.

```python
# Ocultação de dados pessoais (skill effects do video-production). Uso:
#   python3 -I hide.py ORIGEM SAIDA --area X,Y,L,A [--area ...] [--modo caixa|pixel] [--bloco N]
#                   [--inicio S --fim S] [--margem 12] [--cor black] [--previa]
# --area em pixels da imagem exibida ou em % (X e L da largura, Y e A da altura): "0,0,25%,15%".
# caixa: drawbox=t=fill (cobre por inteiro; o melhor para texto, números, placas e documentos).
# pixel: pixelize só dentro da área, com blocos grandes (padrão: o lado menor da área ÷ 5, nunca
# menos que isso nem que 16 px); sem o filtro pixelize, reduz e amplia com flags=neighbor (mesmo efeito).
# Nunca delogo nem desfoque leve: os dois deixam o conteúdo reconstruível ou legível.
import argparse, json, math, os, re, shutil, subprocess, sys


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


RGB709 = ('scale=out_color_matrix=bt709:out_range=tv,format=yuv444p,'
          'setparams=colorspace=bt709:color_primaries=bt709:color_trc=bt709,')
COPIA = {'.mp4': {'aac', 'mp3', 'ac3', 'eac3', 'opus', 'alac', 'flac'}, '.mov': {'aac', 'mp3', 'ac3', 'alac'},
         '.m4v': {'aac', 'ac3', 'alac'}}   # áudio que cada contêiner aceita copiado; o resto vira AAC


def rgb_prefix(v):
    # Origem em RGB (gravação de tela sem perda): entra convertida em YUV BT.709, com a marca certa
    if v.get('color_space') != 'gbr' and not re.match('gbr|rgb|bgr|[a0]rgb|[a0]bgr|pal8', str(v.get('pix_fmt'))):
        return ''
    v.update(color_space='bt709', color_primaries='bt709', color_transfer='bt709')
    return RGB709


def workdir():
    # Pasta de trabalho; um link posto no projeto levaria a gravação para fora dele
    d = os.path.join('.video-production-tmp', 'effects')
    for p in (os.path.dirname(d), d):
        if os.path.islink(p):
            die('%s é um link para outra pasta: nada foi gravado; avisar o usuário' % p)
    os.makedirs(d, exist_ok=True)
    return d


def frames(video, times, base, crop=None, out_dir=None):
    # Quadros PNG de conferência em <pasta do vídeo>/verificacao/ (ou out_dir), nomes fixos; devolve os caminhos
    out_dir = out_dir or os.path.join(os.path.dirname(os.path.abspath(video)), 'verificacao')
    os.makedirs(out_dir, exist_ok=True)
    paths = []
    for t in times:
        p = os.path.join(out_dir, '%s-%.2fs%s.png' % (base, t, '-area' if crop else ''))
        vf = ['-vf', 'crop=%d:%d:%d:%d,scale=iw*3:-1:flags=neighbor' % crop] if crop else []
        q = os.path.join(workdir(), 'quadro-%d.png' % os.getpid())  # um % no nome final viraria contador no FFmpeg
        rc, _, _ = run(['ffmpeg', '-nostdin', '-v', 'error', '-y', '-ss', '%.3f' % max(0.0, t), '-i', os.path.abspath(video)]
                       + vf + ['-frames:v', '1', q])
        if rc == 0 and os.path.exists(q):
            if os.path.lexists(p):   # um link com esse nome levaria a gravação para outro arquivo
                os.remove(p)
            shutil.move(q, p)
            paths.append(p)
    return paths


def has_filter(name):
    rc, out, _ = run(['ffmpeg', '-hide_banner', '-filters'])
    return any(len(l.split()) > 1 and l.split()[1] == name for l in out.splitlines())


def value(s, ref):
    s = s.strip()
    try:
        return float(s[:-1].replace(',', '.')) * ref / 100.0 if s.endswith('%') else float(s)
    except ValueError:
        die('valor inválido na área: %s' % s)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('origem')
    ap.add_argument('saida')
    ap.add_argument('--area', action='append', required=True)
    ap.add_argument('--modo', default='caixa', choices=['caixa', 'pixel'])
    ap.add_argument('--bloco', type=int)
    ap.add_argument('--inicio', type=float)
    ap.add_argument('--fim', type=float)
    ap.add_argument('--margem', type=int, default=12)
    ap.add_argument('--cor', default='black')
    ap.add_argument('--previa', action='store_true')
    a = ap.parse_args()
    # opções que deixariam o dado à vista com a mensagem de OK
    if not re.fullmatch(r'(#|0x)?[0-9A-Fa-f]{6}|[A-Za-z]+', a.cor) or a.cor.lower() in ('invert', 'random', 'bikeshed'):
        die('--cor %s: só cor opaca, pelo nome em inglês ou "#RRGGBB" (transparência, invert e cor sorteada deixam o dado visível)' % a.cor)
    if a.margem < 0:
        die('--margem não pode ser negativa: a área ficaria menor que a pedida')
    if os.path.splitext(a.saida)[1].lower() not in ('.mp4', '.mov', '.m4v', '.mkv'):
        die('saída em %s: este script grava H.264 em MP4, MOV ou MKV (WebM e GIF são da skill export)' % (os.path.splitext(a.saida)[1] or 'sem extensão'))
    if not os.path.isfile(a.origem):
        die('origem não encontrada: %s' % a.origem)
    if os.path.lexists(a.saida):
        die('a saída já existe: %s (use outro nome, como -2)' % a.saida)
    a.origem = os.path.abspath(a.origem)  # um nome com ":" não vira protocolo de rede
    info = probe(a.origem)
    vs = [s for s in info['streams'] if s.get('codec_type') == 'video' and not (s.get('disposition') or {}).get('attached_pic')]
    if not vs:
        die('a origem não tem vídeo')
    v = vs[0]
    if v.get('color_transfer') in ('smpte2084', 'arib-std-b67'):
        die('a origem é HDR: converter antes para SDR com a skill color (hdr.md); aqui viraria 8 bits com marca de HDR')
    W, H = int(v['width']), int(v['height'])
    rot = next((int(float(sd['rotation'])) % 360 for sd in v.get('side_data_list') or [] if 'rotation' in sd), 0)
    if rot in (90, 270):
        W, H = H, W
    D = float(info['format']['duration'])
    t0 = a.inicio if a.inicio is not None else 0.0
    t1 = a.fim if a.fim is not None else D
    if not 0 <= t0 < t1 <= D + 0.001:
        die('trecho inválido: %.3f a %.3f s (vídeo com %.3f s)' % (t0, t1, D))
    # na prévia, o vídeo começa em t0 (-ss antes do -i): o tempo do filtro conta a partir dali
    e0, e1 = (0.0, t1 - t0) if a.previa else (t0, t1)
    enable = '' if (t0 <= 0 and t1 >= D) else ":enable='between(t,%.3f,%.3f)'" % (e0, e1)
    pre = rgb_prefix(v)
    boxes = []
    for spec in a.area:
        p = spec.replace(';', ',').split(',') if spec.count(',') == 3 else spec.split(':')
        if len(p) != 4:
            die('área no jeito X,Y,L,A (pixels ou %%): %s' % spec)
        x, y, w, h = value(p[0], W), value(p[1], H), value(p[2], W), value(p[3], H)
        # margem nos quatro lados, cortada na borda da imagem (nunca somada duas vezes do mesmo lado)
        x0, y0 = max(0, int(x - a.margem)) // 2 * 2, max(0, int(y - a.margem)) // 2 * 2
        x1, y1 = min(W, int(math.ceil(x + w + a.margem))), min(H, int(math.ceil(y + h + a.margem)))
        x, y, w, h = x0, y0, x1 - x0, y1 - y0
        w, h = w + w % 2 if x0 + w + w % 2 <= W else w - w % 2, h + h % 2 if y0 + h + h % 2 <= H else h - h % 2
        if w < 2 or h < 2:
            die('área fora da imagem: %s' % spec)
        boxes.append((x, y, w, h))
    if a.modo == 'caixa':
        chain = ','.join('drawbox=x=%d:y=%d:w=%d:h=%d:color=%s@1.0:t=fill%s' % (x, y, w, h, a.cor, enable)
                         for x, y, w, h in boxes)
        graph = '[0:v:0]%s%s,format=yuv420p[vo]' % (pre, chain)
    else:
        pix = has_filter('pixelize')
        n = len(boxes)
        parts = ['[0:v:0]%ssplit=%d[base]%s' % (pre, n + 1, ''.join('[c%d]' % i for i in range(n)))]
        prev = 'base'
        for i, (x, y, w, h) in enumerate(boxes):
            least = max(16, min(w, h) // 5)
            b = a.bloco or least
            if b < least:
                die('--bloco %d: pequeno demais para esta área, o conteúdo continuaria reconhecível; use %d ou mais, ou --modo caixa' % (b, least))
            if pix:
                eff = 'pixelize=w=%d:h=%d' % (b, b)
            else:
                eff = 'scale=%d:%d:flags=area,scale=%d:%d:flags=neighbor' % (max(1, w // b), max(1, h // b), w, h)
            parts.append('[c%d]crop=%d:%d:%d:%d,%s[p%d]' % (i, w, h, x, y, eff, i))
            parts.append('[%s][p%d]overlay=%d:%d%s[o%d]' % (prev, i, x, y, enable, i))
            prev = 'o%d' % i
        parts.append('[%s]format=yuv420p[vo]' % prev)
        graph = ';'.join(parts)
    if a.previa:
        graph = graph[:-len('[vo]')] + (',scale=-2:720' if W >= H else ',scale=720:-2') + '[vo]'
    cmd = ['ffmpeg', '-nostdin', '-hide_banner', '-v', 'error', '-n']
    if a.previa:
        cmd += ['-ss', '%.3f' % max(0.0, t0), '-t', '5']
    cmd += ['-i', a.origem, '-filter_complex', graph, '-map', '[vo]', '-map', '0:a?',
            '-map_metadata', '-1', '-map_chapters', '-1',   # GPS, autor e comentários da origem não passam
            '-c:v', 'libx264', '-crf', '23' if a.previa else '18', '-preset', 'veryfast' if a.previa else 'medium',
            '-fps_mode', 'passthrough']
    if a.previa:
        cmd += ['-c:a', 'aac', '-ar', '48000']
    elif all(s.get('codec_name') in COPIA.get(os.path.splitext(a.saida)[1].lower(), ())
             for s in info['streams'] if s.get('codec_type') == 'audio'):
        cmd += ['-c:a', 'copy']
    else:
        # mono a 160k: a 192k, o AAC do FFmpeg 9.1 trava quando o som vem depois de silêncio
        aus = [s for s in info['streams'] if s.get('codec_type') == 'audio']
        cmd += ['-c:a', 'aac', '-ar', '48000'] + sum((['-b:a:%d' % i, '160k' if s.get('channels') == 1 else '192k'] for i, s in enumerate(aus)), [])
    for k, o in (('color_space', '-colorspace'), ('color_primaries', '-color_primaries'), ('color_transfer', '-color_trc')):
        if v.get(k) and v[k] not in ('unknown', 'reserved'):
            cmd += [o, v[k]]
    ext = os.path.splitext(a.saida)[1].lower() or '.mp4'
    if ext in ('.mp4', '.mov', '.m4v'):
        cmd += ['-movflags', '+faststart']
    tmp = workdir()
    part = os.path.join(tmp, 'hide-parcial' + ext)
    if os.path.lexists(part):
        os.remove(part)
    rc, _, err = run(cmd + [part])
    if rc != 0:
        die('ffmpeg falhou: %s' % err.strip()[-800:], 1)
    od = float(probe(part)['format']['duration'])
    exp = min(5.0, D - max(0.0, t0)) if a.previa else D
    if abs(od - exp) > 0.1:
        print('PROBLEMA: duração %.3f s, esperado %.3f s' % (od, exp))
        print('arquivo de conferência: ' + part)
        sys.exit(1)
    os.makedirs(os.path.dirname(os.path.abspath(a.saida)), exist_ok=True)
    if os.path.lexists(a.saida):
        die('a saída apareceu durante o render: %s' % a.saida)
    shutil.move(part, a.saida)
    print('saída: ' + a.saida)
    print('%.3f s, %d bytes' % (od, os.path.getsize(a.saida)))
    for x, y, w, h in boxes:
        print('área: x=%d y=%d largura=%d altura=%d (%s, de %.3f a %.3f s; margem de %d px dentro da imagem)'
              % (x, y, w, h, a.modo, t0, t1, a.margem))
    base = os.path.splitext(os.path.basename(a.saida))[0]
    w0, w1 = (0.0, min(5.0, t1 - t0)) if a.previa else (t0, t1)
    times = [w0 + 0.1, (w0 + w1) / 2, max(w0, w1 - 0.1)]
    for i, (x, y, w, h) in enumerate(boxes):
        cx, cy, cw, ch = (x, y, w, h) if not a.previa else (0, 0, 0, 0)
        if a.previa:
            k = 720 / min(W, H)
            cx, cy, cw, ch = int(x * k) // 2 * 2, int(y * k) // 2 * 2, max(2, int(w * k) // 2 * 2), max(2, int(h * k) // 2 * 2)
        for q in frames(a.saida, times, base + ('-%d' % (i + 1) if len(boxes) > 1 else ''), (cw, ch, cx, cy)):
            print('quadro: ' + q)
    edges = [t for t in ((t0 - 0.2) if t0 > 0.2 else None, (t1 + 0.2) if t1 < D - 0.2 else None) if t is not None]
    for q in frames(a.saida, [(w0 + w1) / 2], base):
        print('quadro: ' + q)
    if edges and not a.previa:   # antes e depois do trecho o dado aparece: esses quadros não vão para edit/
        for q in frames(a.saida, edges, base, out_dir=tmp):
            print('quadro fora do trecho (o dado pode aparecer; apagar depois de olhar): ' + q)
    if a.modo == 'pixel' and not has_filter('pixelize'):
        print('nota: sem o filtro pixelize neste FFmpeg; pixelização feita com scale (mesmo efeito)')
    print('OK')


if __name__ == '__main__':
    main()
```
