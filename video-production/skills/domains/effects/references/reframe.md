# Reenquadramento, zoom e Ken Burns

## Vertical para Reels, Shorts e TikTok

Destino 9:16 em 1080×1920. De uma origem 16:9 (1920×1080) há duas formas:

| Forma | O que faz | Quando |
|---|---|---|
| `corte` (padrão) | escala até 1920 de altura (3413×1920) e corta 1080 de largura; fica cerca de 32% da imagem | uma pessoa ou um objeto no meio do quadro |
| `desfoque` | a imagem inteira em 1080×608 no meio, sobre uma cópia ampliada, desfocada (`gblur`) e um pouco escurecida | texto nas bordas, duas pessoas lado a lado, tela de computador |

Antes de escolher, extrair 3 quadros da origem (10%, 50% e 90%) para `.video-production-tmp/` e olhar: rosto, texto ou o assunto fora do terço central pede `--centro` (0 = encostado à esquerda, 1 = à direita; 0,3 desloca para quem está à esquerda) ou o fundo desfocado. O corte é fixo: um assunto que anda pelo quadro sai do enquadramento (acompanhar o movimento não está nesta skill; dizer isso e oferecer o fundo desfocado).

Outros formatos com `--formato`: `1:1` (1080×1080), `4:5` (1080×1350, feed do Instagram), `16:9` (1920×1080, de uma origem vertical: o fundo desfocado costuma ficar melhor que o corte). Origem já no formato pedido: o script só muda a escala e avisa; se já estiver em 1080×1920, não há o que reenquadrar.

Faixas pretas em vez de corte ou fundo são da skill `export` (`--encaixar`), só quando o usuário pedir. Legenda depois do reenquadramento: a skill `captions` recebe 1080×1920 como largura e altura.

## Script `reframe.py`

Gravar em `.video-production-tmp/reframe.py`. Uso:

```bash
python3 -I .video-production-tmp/reframe.py "videos/aula.mp4" "videos/edit/aula-vertical-previa.mp4" --previa
python3 -I .video-production-tmp/reframe.py "videos/aula.mp4" "videos/edit/aula-vertical.mp4" --modo desfoque
```

`--previa`: 5 s a partir de `--inicio` (padrão 0) com o lado menor em 720 (720×1280). O final mantém a duração, copia o áudio quando o contêiner aceita (senão AAC 48 kHz), usa `-fps_mode passthrough` e as marcas de cor da origem (nenhuma, se ela não tiver). A rotação do celular já vem aplicada pelo FFmpeg: as dimensões usadas são as exibidas. Saída: `saída:`, dimensões, `pix_fmt`, duração e bytes, linhas `quadro:` (PNG em `edit/verificacao/` a 10%, 50% e 90%), linhas `nota:` (quanto da imagem ficou, faixas que ficaram de fora) e `OK`; dimensões ou duração fora do esperado, `PROBLEMA:` e código 1.

```python
# Reenquadramento (skill effects do video-production). Uso:
#   python3 -I reframe.py ORIGEM SAIDA [--formato 9:16|1:1|4:5|16:9] [--modo corte|desfoque]
#                      [--centro 0.5] [--previa] [--inicio S]
# Corte: escala até cobrir o quadro de destino e corta (--centro: 0 = esquerda/topo, 1 = direita/base).
# Desfoque: o vídeo inteiro no meio, sobre uma cópia ampliada e desfocada dele.
# Destino: 1080 no lado menor (9:16 = 1080x1920); --previa: 5 s com o lado menor em 720.
# Escreve primeiro em .video-production-tmp/ e só põe no nome final quando a conferência passa.
import argparse, json, os, re, shutil, subprocess, sys

FORMATS = {'9:16': (1080, 1920), '1:1': (1080, 1080), '4:5': (1080, 1350), '16:9': (1920, 1080)}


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


def rotation(v):
    for sd in v.get('side_data_list') or []:
        if 'rotation' in sd:
            return int(float(sd['rotation'])) % 360
    return int(float((v.get('tags') or {}).get('rotate', 0) or 0)) % 360


def display_dims(v):
    w, h = int(v['width']), int(v['height'])
    sar = v.get('sample_aspect_ratio') or '1:1'
    try:
        a, b = (int(x) for x in sar.split(':'))
        if a > 0 and b > 0 and a != b:
            w = round(w * a / b)
    except ValueError:
        pass
    return (h, w) if rotation(v) in (90, 270) else (w, h)


def even(n):
    return max(2, int(round(n)) // 2 * 2)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('origem')
    ap.add_argument('saida')
    ap.add_argument('--formato', default='9:16', choices=sorted(FORMATS))
    ap.add_argument('--modo', default='corte', choices=['corte', 'desfoque'])
    ap.add_argument('--centro', type=float, default=0.5)
    ap.add_argument('--previa', action='store_true')
    ap.add_argument('--inicio', type=float, default=0.0)
    a = ap.parse_args()
    if os.path.splitext(a.saida)[1].lower() not in ('.mp4', '.mov', '.m4v', '.mkv'):
        die('saída em %s: este script grava H.264 em MP4, MOV ou MKV (WebM e GIF são da skill export)' % (os.path.splitext(a.saida)[1] or 'sem extensão'))
    if not os.path.isfile(a.origem):
        die('origem não encontrada: %s' % a.origem)
    if os.path.lexists(a.saida):
        die('a saída já existe: %s (use outro nome, como -2)' % a.saida)
    if not 0.0 <= a.centro <= 1.0:
        die('--centro vai de 0 a 1')
    a.origem = os.path.abspath(a.origem)  # um nome com ":" não vira protocolo de rede
    info = probe(a.origem)
    vs = [s for s in info['streams'] if s.get('codec_type') == 'video' and not (s.get('disposition') or {}).get('attached_pic')]
    if not vs:
        die('a origem não tem vídeo')
    v = vs[0]
    if v.get('color_transfer') in ('smpte2084', 'arib-std-b67'):
        die('a origem é HDR: converter antes para SDR com a skill color (hdr.md); aqui viraria 8 bits com marca de HDR')
    aus = [s for s in info['streams'] if s.get('codec_type') == 'audio']
    sw, sh = display_dims(v)
    W, H = FORMATS[a.formato]
    if a.previa:
        k = 720 / min(W, H)
        W, H = even(W * k), even(H * k)
    notes = []
    if abs(sw / sh - W / H) < 0.01:
        notes.append('a origem já está em %s: só muda a escala' % a.formato)
    if a.modo == 'corte':
        s = max(W / sw, H / sh)
        cw, ch = even(sw * s), even(sh * s)
        x, y = round((cw - W) * a.centro) // 2 * 2, round((ch - H) * a.centro) // 2 * 2
        vf = 'scale=%d:%d:flags=lanczos,crop=%d:%d:%d:%d,setsar=1,format=yuv420p' % (cw, ch, W, H, x, y)
        kept = min(1.0, (W / s) / sw) * min(1.0, (H / s) / sh)
        notes.append('corte: fica %.0f%% da imagem da origem (largura %d de %d px)' % (kept * 100, round(W / s), sw))
    else:
        s = max(W / sw, H / sh)
        f = min(W / sw, H / sh)
        bw, bh = even(sw * s), even(sh * s)
        fw, fh = even(sw * f), even(sh * f)
        vf = ('split=2[bg][fg];[bg]scale=%d:%d,crop=%d:%d,gblur=sigma=%d,eq=brightness=-0.08[b];'
              '[fg]scale=%d:%d:flags=lanczos[f];[b][f]overlay=(W-w)/2:(H-h)/2,setsar=1,format=yuv420p'
              % (bw, bh, W, H, max(10, W // 36), fw, fh))
        notes.append('desfoque: a imagem inteira em %dx%d no meio, sobre o fundo desfocado' % (fw, fh))
    tmp = workdir()
    ext = os.path.splitext(a.saida)[1].lower() or '.mp4'
    part = os.path.join(tmp, 'reframe-parcial' + ext)
    if os.path.lexists(part):
        os.remove(part)
    cmd = ['ffmpeg', '-nostdin', '-hide_banner', '-v', 'error', '-n'] + (
        ['-ss', str(a.inicio), '-t', '5'] if a.previa else []) + ['-i', a.origem, '-filter_complex',
        '[0:v:0]' + rgb_prefix(v) + vf + '[v]', '-map', '[v]', '-map', '0:a?',
        '-c:v', 'libx264', '-crf', '23' if a.previa else '18', '-preset', 'veryfast' if a.previa else 'medium',
        '-fps_mode', 'passthrough']
    for k in ('color_space', 'color_primaries', 'color_transfer'):
        val = v.get(k)
        if val and val not in ('unknown', 'reserved'):
            cmd += ['-' + {'color_space': 'colorspace', 'color_primaries': 'color_primaries',
                           'color_transfer': 'color_trc'}[k], val]
    if aus and all(s.get('codec_name') in COPIA.get(ext, ()) for s in aus):
        cmd += ['-c:a', 'copy'] if not a.previa else ['-c:a', 'aac', '-ar', '48000']
    elif aus:
        # mono a 160k: a 192k, o AAC do FFmpeg 9.1 trava quando o som vem depois de silêncio
        cmd += ['-c:a', 'aac', '-ar', '48000'] + sum((['-b:a:%d' % i, '160k' if s.get('channels') == 1 else '192k'] for i, s in enumerate(aus)), [])
        notes.append('áudio %s recodificado em AAC 48 kHz' % aus[0].get('codec_name'))
    others = [s for s in info['streams'] if s.get('codec_type') in ('subtitle', 'data')]
    if others:
        notes.append('%d faixa(s) de legenda ou dados da origem ficam de fora' % len(others))
    if ext in ('.mp4', '.mov', '.m4v'):
        cmd += ['-movflags', '+faststart']
    rc, _, err = run(cmd + [part])
    if rc != 0:
        die('ffmpeg falhou: %s' % err.strip()[-800:], 1)
    out = probe(part)
    ov = [s for s in out['streams'] if s.get('codec_type') == 'video'][0]
    od = float(out['format'].get('duration', 0))
    sd = 5.0 if a.previa else float(info['format'].get('duration', 0))
    sd = min(sd, float(info['format'].get('duration', 0)) - a.inicio) if a.previa else sd
    problems = []
    if (int(ov['width']), int(ov['height'])) != (W, H):
        problems.append('dimensões %sx%s, esperado %dx%d' % (ov['width'], ov['height'], W, H))
    if abs(od - sd) > 0.1:
        problems.append('duração %.3f s, origem %.3f s' % (od, sd))
    if problems:
        for p in problems:
            print('PROBLEMA: ' + p)
        print('arquivo de conferência: ' + part)
        sys.exit(1)
    os.makedirs(os.path.dirname(os.path.abspath(a.saida)), exist_ok=True)
    if os.path.lexists(a.saida):
        die('a saída apareceu durante o render: %s' % a.saida)
    shutil.move(part, a.saida)
    print('saída: ' + a.saida)
    print('%sx%s, %s, %.3f s, %d bytes' % (ov['width'], ov['height'], ov.get('pix_fmt'), od, os.path.getsize(a.saida)))
    base = os.path.splitext(os.path.basename(a.saida))[0]
    for q in frames(a.saida, [od * 0.1, od * 0.5, od * 0.9], base):
        print('quadro: ' + q)
    for n in notes:
        print('nota: ' + n)
    print('OK')


if __name__ == '__main__':
    main()
```

## Zoom e Ken Burns

`zoompan` sempre com os três explícitos: `s` (tamanho de saída), `fps` e `d` (quadros gerados por quadro de entrada). Sem eles, a saída sai em 1280×720, 25 fps, e cada quadro de entrada vira 90 quadros.

- **Proporção:** o `zoompan` estica a janela até `s` sem guardar a proporção. Antes dele, cortar a entrada na proporção de `s` (`crop='min(iw,ih*16/9)':'min(ih,iw*9/16)'` para 16:9; para 9:16, `crop='min(iw,ih*9/16)':'min(ih,iw*16/9)'`) e só então ampliar.
- **Num vídeo**: `d=1`, o zoom pela contagem de quadros `in` e **`fps` igual ao da origem** (o `avg_frame_rate` do `ffprobe`): com `d=1`, cada quadro de entrada vira um de saída, e outro `fps` muda a duração da imagem e tira o som de sincronia (60 fps com `fps=30` vira 20 s de imagem para 10 s de som). Origem VFR: fazer antes a passada para CFR (`inventory.md`, na `video-base`) e usar a taxa dela, não a do cabeçalho. Ampliar antes (`scale=3840:2160` para sair em 1920×1080) para o recorte andar em passos menores que um pixel; sem isso, o `zoompan` arredonda `x` e `y` para pixels inteiros e a imagem treme.

```bash
ffmpeg -n -i "videos/aula.mp4" -vf "crop='min(iw,ih*16/9)':'min(ih,iw*9/16)',scale=3840:2160,zoompan=z='min(1+0.001*in,1.3)':d=1:x='iw/2-iw/zoom/2':y='ih/2-ih/zoom/2':s=1920x1080:fps=30,format=yuv420p" \
  -c:v libx264 -crf 18 -c:a copy ".video-production-tmp/effects/aula-zoom.mp4"
```

(`fps=30` porque essa origem tem 30 fps.)

- **Numa foto** (Ken Burns): uma imagem só na entrada (sem `-loop`), `d` = segundos × fps, e o zoom acumulado (`zoom+0.0015` por quadro). 5 s a 30 fps, de uma foto de qualquer proporção:

```bash
ffmpeg -n -i "fotos/foto.jpg" -vf "crop='min(iw,ih*16/9)':'min(ih,iw*9/16)',scale=7680:4320,zoompan=z='min(zoom+0.0015,1.5)':d=150:x='iw/2-iw/zoom/2':y='ih/2-ih/zoom/2':s=1920x1080:fps=30,format=yuv420p" \
  -c:v libx264 -crf 18 ".video-production-tmp/effects/foto-kenburns.mp4"
```

- Sem script, o comando grava em `.video-production-tmp/effects/`; depois de conferir com `ffprobe` (dimensões, duração da imagem igual à do som), mover para `<pasta do vídeo>/edit/` com nome que ainda não existe.
- `scale` com `eval=frame` seguido de `crop` **não** faz zoom centrado no FFmpeg 6.1: o `crop` calcula a posição uma vez só, e o zoom vai para o canto superior esquerdo (conferido em 2026-12-24). Usar o `zoompan`.
- Para o zoom andar em direção a um ponto: trocar `iw/2` e `ih/2` pelas coordenadas do ponto na imagem ampliada.
- Zoom de mais de 1,5× num vídeo de 1080p fica borrado (é ampliação de pixels); dizer isso.

Conferido em 2026-12-24 (FFmpeg 6.1.1): o zoom do F1 manteve 300 quadros e 10 s; um vídeo de 25 fps com `fps=25` manteve 100 quadros e 4 s; uma foto 4:3 (4000×3000) cortada em 16:9 antes saiu sem distorção, com 150 quadros e 5 s.
