# Transições entre clipes (`xfade` e `acrossfade`)

## Por que igualar antes

O `xfade` mistura dois vídeos quadro a quadro, então as duas entradas precisam ter a mesma resolução, o mesmo formato de pixel, o mesmo fps e a mesma timebase. Diferença de tamanho, timebase ou fps para o FFmpeg na montagem do filtergraph (conferido no FFmpeg 6.1):

- resolução: `First input link main parameters (size 1920x1080) do not match the corresponding second input link xfade parameters (size 1080x1920)`;
- timebase: `First input link main timebase (1/15360) do not match the corresponding second input link xfade timebase (1/30000)`, comum entre arquivos de câmeras ou programas diferentes;
- fps: `First input link main frame rate (30/1) do not match the corresponding second input link xfade frame rate (25/1)`.

O formato de pixel diferente o FFmpeg converte sozinho, mas sem controle da matriz: igualar antes.

Cadeia de cada entrada, nesta ordem: `fps=<fps de destino>:start_time=0` (um só para todas, regra da `video-base`; o `start_time=0` guarda o atraso entre som e imagem, que um `setpts=PTS-STARTPTS` apagaria), ajuste de tamanho (`scale` + `pad`, ou corte, ou fundo desfocado), `setsar=1`, `format=yuv420p`, `settb=AVTB`. O `setpts` nunca vem depois do `fps`: no FFmpeg 7.1 ele apaga a taxa, e o `xfade` para com `The inputs needs to be a constant frame rate`. No áudio: `aresample=48000`, `aformat` com o mesmo layout de canais (estéreo se alguma entrada for estéreo), `atrim` na duração do vídeo do clipe e `apad` até ela, `asetpts=PTS-STARTPTS`. Clipe com pixel não quadrado (SAR diferente de 1, como 1440×1080 com SAR 4:3 em HDV) passa primeiro para pixels quadrados no tamanho exibido (`scale=1920:1080,setsar=1`), senão entra espremido. Clipe sem áudio entra com `anullsrc` da mesma duração; sem isso, o `acrossfade` não tem o que misturar.

## O `offset`

`offset` é o instante da saída em que a transição começa, contado a partir do primeiro clipe:

offset(k) = d1 + d2 + … + dk − k × t (soma das durações anteriores, menos as transições anteriores, menos a duração desta; t = duração da transição)

| Clipes | Transição | Offsets | Duração final |
|---|---|---|---|
| 10 s + 10 s | 1 s | 9 | 19 s |
| 10 s + 10 s + 10 s | 1 s | 9, 18 | 28 s |
| 12 s + 5 s + 8 s | 0,5 s | 11,5; 16 | 24 s |

Usar a duração do **vídeo** de cada clipe (a do `ffprobe` no fluxo de vídeo), não a do contêiner: o áudio AAC costuma ter alguns milissegundos a mais, e o erro se acumula a cada transição.

O `acrossfade=d=<t>` sobrepõe os últimos t segundos de um áudio com os primeiros do outro, o mesmo intervalo do `xfade`. `c1=tri:c2=tri` (curva linear) soa natural na fala; `c1=exp:c2=exp` para música.

## Transições

`fade` (mistura simples) é o padrão. Outras comuns: `dissolve`, `fadeblack` e `fadewhite` (passam pelo preto ou pelo branco), `wipeleft`/`wiperight`, `slideleft`/`slideright`, `circleopen`, `smoothleft`, `zoomin`. A lista completa da máquina sai de `ffmpeg -h filter=xfade` (opção `transition`); o script recusa nome que não está lá. `xfade` existe desde o FFmpeg 4.3; com o mínimo do plugin (6.1), sempre há.

- Duração entre 0,5 e 1 s. Mais de 2 s parece erro.
- Cada clipe precisa ser mais longo que a transição; o do meio, mais longo que as duas que o tocam.
- Corte seco (sem transição) é da skill `cutting`, quando estiver no router.

## Proporções diferentes

Um clipe horizontal (1920×1080) e um vertical (1080×1920) não cabem no mesmo quadro sem decidir:

- `--encaixe barras` (padrão): o clipe que destoa entra inteiro, com faixas pretas;
- `--encaixe desfoque`: entra inteiro, sobre uma cópia ampliada e desfocada dele;
- `--encaixe corte`: preenche o quadro, perdendo as bordas.

O formato de destino é o do primeiro clipe, ou `--formato 1080x1920` se o destino for vertical. Dizer no plano qual ficou e como o outro entra.

## Script `join.py`

Gravar em `.video-production-tmp/join.py`. Uso:

```bash
python3 -I .video-production-tmp/join.py "videos/edit/final-previa.mp4" "videos/a.mp4" "videos/b.mp4" --previa
python3 -I .video-production-tmp/join.py "videos/edit/final.mp4" "videos/a.mp4" "videos/b.mp4" --duracao 1
```

Saída: `saída:`, uma linha com dimensões, fps, `pix_fmt`, duração medida e esperada, a linha `transições:` com os offsets, uma linha `nota: igualados antes do xfade:` com tudo o que foi igualado (resolução e encaixe, fps, `yuv420p`, SAR, timebase, áudio), outras `nota:` (o que mudou em cada clipe, silêncio no lugar do áudio, marcas de cor diferentes), linhas `quadro:` (PNG em `edit/verificacao/` meio segundo antes, no meio e meio segundo depois de cada transição) e `OK`. Repassar a linha `igualados` ao usuário. Duração ou dimensões fora do esperado: `PROBLEMA:` e código 1, com o arquivo de conferência em `.video-production-tmp/effects/`. Erro de uso: código 2.

```python
# Junção com transição (skill effects do video-production). Uso:
#   python3 -I join.py SAIDA ENTRADA1 ENTRADA2 [ENTRADA3 ...] [--transicao fade] [--duracao 1]
#                   [--formato WxH] [--fps N] [--encaixe barras|desfoque|corte] [--previa]
# Antes do xfade, toda entrada vai para a mesma resolução (a da primeira, ou --formato), o mesmo fps
# (o mais comum, arredondado para o padrão), yuv420p, SAR 1 e a mesma timebase; o áudio vai para
# 48 kHz no mesmo layout (entrada sem áudio ganha silêncio) e é cortado na duração do vídeo.
# offset de cada transição = soma das durações anteriores - transições anteriores - duração da transição.
# --previa: o resultado inteiro com o lado menor em 720 e encoder rápido.
import argparse, json, os, re, shutil, subprocess, sys
from collections import Counter

STD_FPS = [23.976, 24, 25, 29.97, 30, 50, 59.94, 60]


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


def frac(s):
    try:
        a, b = s.split('/')
        return float(a) / float(b) if float(b) else 0.0
    except (ValueError, AttributeError):
        return 0.0


def rotation(v):
    for sd in v.get('side_data_list') or []:
        if 'rotation' in sd:
            return int(float(sd['rotation'])) % 360
    return int(float((v.get('tags') or {}).get('rotate', 0) or 0)) % 360


def display_dims(v):
    w, h = int(v['width']), int(v['height'])
    a, _, b = (v.get('sample_aspect_ratio') or '1:1').partition(':')
    if a.isdigit() and b.isdigit() and int(a) > 0 and int(b) > 0:
        w = round(w * int(a) / int(b))
    return (h, w) if rotation(v) in (90, 270) else (w, h)


def even(n):
    return max(2, int(round(n)) // 2 * 2)


def transitions():
    rc, out, _ = run(['ffmpeg', '-hide_banner', '-h', 'filter=xfade'])
    names, inside = set(), False
    for line in out.splitlines():
        if line.strip().startswith('transition'):
            inside = True
            continue
        if inside:
            parts = line.split()
            if len(parts) >= 2 and parts[1].lstrip('-').isdigit():
                if parts[0] != 'custom':
                    names.add(parts[0])
            else:
                break
    return names


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('saida')
    ap.add_argument('entradas', nargs='+')
    ap.add_argument('--transicao', default='fade')
    ap.add_argument('--duracao', type=float, default=1.0)
    ap.add_argument('--formato')
    ap.add_argument('--fps', type=float)
    ap.add_argument('--encaixe', default='barras', choices=['barras', 'desfoque', 'corte'])
    ap.add_argument('--previa', action='store_true')
    a = ap.parse_args()
    if os.path.splitext(a.saida)[1].lower() not in ('.mp4', '.mov', '.m4v', '.mkv'):
        die('saída em %s: este script grava H.264 em MP4, MOV ou MKV (WebM e GIF são da skill export)' % (os.path.splitext(a.saida)[1] or 'sem extensão'))
    if len(a.entradas) < 2:
        die('são precisas 2 ou mais entradas')
    if os.path.lexists(a.saida):
        die('a saída já existe: %s (use outro nome, como -2)' % a.saida)
    names = transitions()
    if not names:
        die('este FFmpeg não tem o filtro xfade (FFmpeg 4.3 ou mais novo)')
    if a.transicao not in names:
        die('transição desconhecida: %s (opções: %s)' % (a.transicao, ', '.join(sorted(names))))
    d = a.duracao
    if d <= 0:
        die('--duracao precisa ser maior que 0 (junção sem transição é da skill cutting)')
    clips = []
    for f in map(os.path.abspath, a.entradas):  # um nome com ":" não vira protocolo de rede
        if not os.path.isfile(f):
            die('entrada não encontrada: %s' % f)
        info = probe(f)
        vs = [s for s in info['streams'] if s.get('codec_type') == 'video' and not (s.get('disposition') or {}).get('attached_pic')]
        if not vs:
            die('sem vídeo: %s' % f)
        v = vs[0]
        aus = [s for s in info['streams'] if s.get('codec_type') == 'audio']
        if v.get('color_transfer') in ('smpte2084', 'arib-std-b67'):
            die('%s é HDR: converter antes para SDR com a skill color (hdr.md); aqui viraria 8 bits com marca de HDR' % f)
        # a imagem pode começar depois do som: a duração conta do começo do arquivo
        late = max(0.0, float(v.get('start_time') or 0) - float(info['format'].get('start_time') or 0))
        dur = frac(v.get('duration', '0') + '/1')
        dur = dur + late if dur else float(info['format'].get('duration', 0))
        fps = frac(v.get('avg_frame_rate')) or frac(v.get('r_frame_rate'))
        clips.append({'pre': rgb_prefix(v), 'f': f, 'v': v, 'dims': display_dims(v), 'dur': dur, 'fps': fps,
                      'ch': max([int(s.get('channels') or 0) for s in aus] or [0]), 'audio': bool(aus),
                      'tags': tuple(v.get(k) or 'unknown' for k in ('color_space', 'color_primaries', 'color_transfer'))})
    for i, c in enumerate(clips):
        need = d * (2 if 0 < i < len(clips) - 1 else 1)
        if c['dur'] <= need:
            die('%s tem %.2f s: curto demais para %s s de transição' % (c['f'], c['dur'], ('2 × %g' % d) if need > d else d))
    if a.formato:
        try:
            W, H = (int(x) for x in a.formato.lower().split('x'))
        except ValueError:
            die('--formato no jeito 1920x1080')
    else:
        W, H = clips[0]['dims']
    W, H = even(W), even(H)
    if a.previa:
        k = 720 / min(W, H)
        W, H = even(W * k), even(H * k)
    fps = a.fps or min(STD_FPS, key=lambda s: abs(s - Counter(round(c['fps'], 2) for c in clips).most_common(1)[0][0]))
    fps_s = {23.976: '24000/1001', 29.97: '30000/1001', 59.94: '60000/1001'}.get(fps, '%g' % fps)
    layout = 'stereo' if any(c['ch'] >= 2 for c in clips) else 'mono'
    notes, parts, cmd = [], [], ['ffmpeg', '-nostdin', '-hide_banner', '-v', 'error', '-n']
    for i, c in enumerate(clips):
        cmd += ['-i', c['f']]
        sw, sh = c['dims']
        cw, ch = (int(c['v']['height']), int(c['v']['width'])) if rotation(c['v']) in (90, 270) else (int(c['v']['width']), int(c['v']['height']))
        # pixel não quadrado (SAR diferente de 1, como 1440x1080 em HDV): primeiro para pixels quadrados no tamanho exibido
        square = '' if (cw, ch) == (sw, sh) else 'scale=%d:%d:flags=lanczos,setsar=1,' % (even(sw), even(sh))
        now = (even(sw), even(sh)) if square else (cw, ch)   # tamanho depois do acerto do pixel
        if now != (W, H) or a.previa:
            if a.encaixe == 'corte':
                s = max(W / sw, H / sh)
                fit = 'scale=%d:%d:flags=lanczos,crop=%d:%d' % (even(sw * s), even(sh * s), W, H)
            elif a.encaixe == 'desfoque':
                s, f = max(W / sw, H / sh), min(W / sw, H / sh)
                fit = ('split=2[b%d][f%d];[b%d]scale=%d:%d,crop=%d:%d,gblur=sigma=%d,eq=brightness=-0.08[bb%d];'
                       '[f%d]scale=%d:%d:flags=lanczos[ff%d];[bb%d][ff%d]overlay=(W-w)/2:(H-h)/2'
                       % (i, i, i, even(sw * s), even(sh * s), W, H, max(10, W // 36), i,
                          i, even(sw * f), even(sh * f), i, i, i))
            else:
                fit = ('scale=%d:%d:force_original_aspect_ratio=decrease:flags=lanczos,pad=%d:%d:(ow-iw)/2:(oh-ih)/2'
                       % (W, H, W, H))
            if (sw, sh) != (W, H) and not a.previa:
                notes.append('%s: %dx%d → %dx%d (%s)' % (os.path.basename(c['f']), sw, sh, W, H, a.encaixe))
        else:
            fit = 'null'
        fit = square + fit
        if abs(c['fps'] - fps) > 0.01:
            notes.append('%s: %.3f fps → %s fps' % (os.path.basename(c['f']), c['fps'], fps_s))
        # start_time=0 e first_pts=0 guardam o atraso de uma faixa em relação à outra; sem setpts depois do fps:
        # no FFmpeg 7.1, ele apaga a taxa constante que o xfade exige
        parts.append('[%d:v:0]%sfps=%s:start_time=0,%s,setsar=1,format=yuv420p,settb=AVTB[v%d]' % (i, c['pre'], fps_s, fit, i))
        if c['audio']:
            parts.append('[%d:a:0]aresample=48000:async=1:first_pts=0,aformat=sample_fmts=fltp:channel_layouts=%s,'
                         'atrim=0:%.6f,apad=whole_dur=%.6f,asetpts=PTS-STARTPTS[a%d]' % (i, layout, c['dur'], c['dur'], i))
        else:
            parts.append('anullsrc=r=48000:cl=%s,atrim=0:%.6f,asetpts=PTS-STARTPTS[a%d]' % (layout, c['dur'], i))
            notes.append('%s não tem áudio: entra silêncio no lugar' % os.path.basename(c['f']))
    total, prev_v, prev_a, offsets = clips[0]['dur'], 'v0', 'a0', []
    for i in range(1, len(clips)):
        off = total - d
        offsets.append(off)
        last = i == len(clips) - 1
        ov, oa = ('vout', 'aout') if last else ('vx%d' % i, 'ax%d' % i)
        parts.append('[%s][v%d]xfade=transition=%s:duration=%g:offset=%.6f%s[%s]'
                     % (prev_v, i, a.transicao, d, off, ',format=yuv420p' if last else '', ov))
        parts.append('[%s][a%d]acrossfade=d=%g:c1=tri:c2=tri[%s]' % (prev_a, i, d, oa))
        total = off + clips[i]['dur']
        prev_v, prev_a = ov, oa
    cmd += ['-filter_complex', ';'.join(parts), '-map', '[vout]', '-map', '[aout]',
            '-c:v', 'libx264', '-crf', '23' if a.previa else '18', '-preset', 'veryfast' if a.previa else 'medium',
            '-c:a', 'aac', '-ar', '48000',
            '-b:a', '160k' if layout == 'mono' else '192k']   # mono a 160k: a 192k, o AAC do FFmpeg 9.1 trava quando o som vem depois de silêncio
    tags = {c['tags'] for c in clips}
    if len(tags) == 1 and 'unknown' not in next(iter(tags)):
        t = next(iter(tags))
        cmd += ['-colorspace', t[0], '-color_primaries', t[1], '-color_trc', t[2]]
    elif len(tags) > 1:
        notes.append('as entradas têm marcas de cor diferentes (%s): saída sem marca; igualar a cor é da skill color'
                     % '; '.join('/'.join(t) for t in sorted(tags)))
    ext = os.path.splitext(a.saida)[1].lower() or '.mp4'
    if ext in ('.mp4', '.mov', '.m4v'):
        cmd += ['-movflags', '+faststart']
    tmp = workdir()
    part = os.path.join(tmp, 'join-parcial' + ext)
    if os.path.lexists(part):
        os.remove(part)
    rc, _, err = run(cmd + [part])
    if rc != 0:
        die('ffmpeg falhou: %s' % err.strip()[-800:], 1)
    out = probe(part)
    ov = [s for s in out['streams'] if s.get('codec_type') == 'video'][0]
    oa = [s for s in out['streams'] if s.get('codec_type') == 'audio']
    od = float(out['format'].get('duration', 0))
    for s in [ov] + oa:  # MKV e WebM não gravam a duração por faixa
        s.setdefault('duration', str(od))
    problems = []
    if (int(ov['width']), int(ov['height'])) != (W, H):
        problems.append('dimensões %sx%s, esperado %dx%d' % (ov['width'], ov['height'], W, H))
    if abs(od - total) > 0.1:
        problems.append('duração %.3f s, esperado %.3f s' % (od, total))
    if oa and abs(frac(oa[0].get('duration', '0') + '/1') - frac(ov.get('duration', '0') + '/1')) > 0.1:
        problems.append('áudio e vídeo com durações diferentes')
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
    print('%sx%s, %s fps, %s, %.3f s (esperado %.3f s), %d bytes' % (ov['width'], ov['height'], fps_s, ov.get('pix_fmt'),
                                                                   od, total, os.path.getsize(a.saida)))
    print('transições: %s de %g s em %s s' % (a.transicao, d, ', '.join('%.3f' % o for o in offsets)))
    print('nota: igualados antes do xfade: %dx%d (%s), %s fps, yuv420p, SAR 1, timebase AVTB, áudio 48 kHz %s'
          % (W, H, a.encaixe, fps_s, layout))
    for n in notes:
        print('nota: ' + n)
    base = os.path.splitext(os.path.basename(a.saida))[0]
    times = []
    for o in offsets:
        times += [max(0.0, o - 0.5), o + d / 2, o + d + 0.5]
    for q in frames(a.saida, times, base):
        print('quadro: ' + q)
    print('OK')


if __name__ == '__main__':
    main()
```
