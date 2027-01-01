# Velocidade: acelerar e câmera lenta

## Imagem e som juntos

- Imagem: `setpts=PTS/F` (F = 4 deixa 4 vezes mais rápido; F = 0,5 deixa na metade da velocidade). Depois, `fps=<fps da origem>`: acelerando, descarta os quadros a mais; desacelerando, repete quadros. Sem o `fps`, a saída de um 30 fps a 4× fica com timestamps de 120 fps.
- Som: `atempo=F` muda a velocidade sem mudar o tom da voz. A faixa do filtro é de 0,5 a 100 (conferido no FFmpeg 6.1 com `ffmpeg -h filter=atempo`; versões antigas iam só até 2). Acima de 2, o `atempo` pula amostras em vez de misturá-las; abaixo de 0,5, recusa. Por isso a cadeia é sempre de elos entre 0,5 e 2:

| Fator | Cadeia de `atempo` | 10 s viram |
|---|---|---|
| 4× | `atempo=2,atempo=2` | 2,5 s |
| 3× | `atempo=2,atempo=1.5` | 3,33 s |
| 1,5× | `atempo=1.5` | 6,67 s |
| 0,5× | `atempo=0.5` | 20 s |
| 0,25× | `atempo=0.5,atempo=0.5` | 40 s |
| 0,3× | `atempo=0.5,atempo=0.6` | 33,3 s |

- Voz aguda de propósito (efeito "esquilo"): `asetrate=48000*F,aresample=48000` no lugar do `atempo`; só se o usuário pedir.
- Sem som (`--sem-audio`): o áudio sai fora. Com música, acelerar a música junto quase nunca é o que se quer: perguntar se tira o som, mantém a música na velocidade normal (cortada na nova duração) ou acelera junto.

## Só um trecho

`--inicio` e `--fim` mudam só esse trecho; antes e depois ficam iguais. O script corta as três partes com `trim`/`atrim`, zera o tempo com `setpts=PTS-STARTPTS` e `asetpts=PTS-STARTPTS`, muda a do meio e junta tudo com `concat` num filtergraph só (nada de pedaços em AAC juntados com `-c copy`, regra da `video-base`).

## Câmera lenta

Repetir quadros dá movimento aos saltos. Para suavizar, `minterpolate` (skill `quality`) depois desta skill, no mesmo encode quando der; ele cria quadros intermediários e pode deixar artefatos em movimentos rápidos. Vídeo gravado em alta taxa (120 ou 240 fps) desacelera sem repetir: `setpts=PTS*4` e `fps=30` usam os quadros que já existem.

## Script `speed.py`

Gravar em `.video-production-tmp/speed.py`. Uso:

```bash
python3 -I .video-production-tmp/speed.py "videos/aula.mp4" "videos/edit/aula-4x-previa.mp4" 4 --previa
python3 -I .video-production-tmp/speed.py "videos/aula.mp4" "videos/edit/aula-4x.mp4" 4
python3 -I .video-production-tmp/speed.py "videos/aula.mp4" "videos/edit/aula-lento.mp4" 0.5 --inicio 3 --fim 5
```

`--previa` faz o vídeo inteiro com o lado menor em 720 (o resultado acelerado já é curto; para câmera lenta longa, usar `--inicio`/`--fim` num trecho). O áudio de cada parte é cortado (ou completado com silêncio) na duração do vídeo dela, para som e imagem terminarem juntos. Saída: `saída:`, a duração do vídeo e do áudio, a da origem e a esperada, linhas `quadro:` (PNG em `edit/verificacao/` a 10%, 50% e 90%), a linha com o `setpts`, o `fps` e a cadeia de `atempo` (citar essa cadeia na resposta), notas e `OK`. Saída em MP4, MOV ou MKV (no MKV, a duração vem do contêiner). Vídeo a mais de 0,1 s da duração esperada, ou áudio a mais de 0,05 s do vídeo: `PROBLEMA:` e código 1.

Conferido em 2026-12-24 (FFmpeg 6.1.1) no F1 de 10 s: 4× deu 2,500 s de vídeo (75 quadros a 30 fps) e 2,500 s de áudio; 0,3× deu 33,333 s; 2× só entre 2 e 6 s deu 8,000 s; 0,5× só entre 2 e 4 s deu 12,000 s.

```python
# Velocidade (skill effects do video-production). Uso:
#   python3 -I speed.py ORIGEM SAIDA FATOR [--inicio S --fim S] [--sem-audio] [--previa]
# FATOR 4 = 4 vezes mais rápido (duração ÷ 4); 0.5 = metade da velocidade (duração × 2).
# Vídeo: setpts=PTS/FATOR e depois fps=<fps da origem> (descarta ou repete quadros; para suavizar a
# câmera lenta, a skill quality tem o minterpolate). Áudio: atempo encadeado, cada elo entre 0,5 e 2
# (acima de 2 o atempo pula amostras; abaixo de 0,5 o FFmpeg recusa), o tom da voz não muda.
# --inicio/--fim: muda só esse trecho; o resto fica igual (três partes juntas num filtergraph só).
import argparse, json, os, re, shutil, subprocess, sys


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


def atempo_chain(f):
    # Decompõe o fator em elos de 0,5 a 2 (4 = 2 × 2; 0,25 = 0,5 × 0,5; 3 = 2 × 1,5)
    links = []
    while f > 2.0 + 1e-9:
        links.append(2.0)
        f /= 2.0
    while f < 0.5 - 1e-9:
        links.append(0.5)
        f /= 0.5
    if abs(f - 1.0) > 1e-9 or not links:
        links.append(f)
    return ','.join('atempo=%s' % ('%.6f' % x).rstrip('0').rstrip('.') for x in links)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('origem')
    ap.add_argument('saida')
    ap.add_argument('fator', type=float)
    ap.add_argument('--inicio', type=float)
    ap.add_argument('--fim', type=float)
    ap.add_argument('--sem-audio', action='store_true')
    ap.add_argument('--previa', action='store_true')
    a = ap.parse_args()
    if os.path.splitext(a.saida)[1].lower() not in ('.mp4', '.mov', '.m4v', '.mkv'):
        die('saída em %s: este script grava H.264 em MP4, MOV ou MKV (WebM e GIF são da skill export)' % (os.path.splitext(a.saida)[1] or 'sem extensão'))
    F = a.fator
    if not 0.05 <= F <= 100:
        die('fator fora da faixa: use de 0.05 a 100')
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
    aud = next((s for s in info['streams'] if s.get('codec_type') == 'audio'), None)
    has_audio = aud is not None and not a.sem_audio
    # mono a 160k: a 192k, o AAC do FFmpeg 9.1 trava quando o som vem depois de silêncio
    abr = '160k' if aud and aud.get('channels') == 1 else '192k'
    D = float(info['format']['duration'])
    fps = v.get('avg_frame_rate') if v.get('avg_frame_rate') not in (None, '0/0') else v.get('r_frame_rate')
    t0 = a.inicio if a.inicio is not None else 0.0
    t1 = a.fim if a.fim is not None else D
    if not 0 <= t0 < t1 <= D + 0.001:
        die('trecho inválido: %.3f a %.3f s (vídeo com %.3f s)' % (t0, t1, D))
    chain = atempo_chain(F)
    segs = [(s, e, k) for s, e, k in ((0, t0, 1.0), (t0, t1, F), (t1, D, 1.0)) if e - s > 0.001]
    parts, pre = [], rgb_prefix(v)
    for i, (s, e, k) in enumerate(segs):
        # o tempo conta do começo da parte, e não do primeiro quadro dela: guarda o atraso entre imagem e som
        vf = 'trim=%.6f:%.6f,setpts=(PTS-%.6f/TB)/%g' % (s, e, s, k)
        parts.append('[0:v:0]%s%s,fps=%s:start_time=0[v%d]' % (pre, vf, fps, i))
        if has_audio:
            af = 'aresample=48000:async=1:first_pts=0,atrim=%.6f:%.6f,asetpts=PTS-STARTPTS' % (s, e) + ('' if k == 1 else ',' + chain)
            # o áudio de cada parte termina junto com o vídeo dela (nem sobra, nem falta)
            parts.append('[0:a:0]%s,apad=whole_dur=%.6f,atrim=0:%.6f[a%d]'
                         % (af, (e - s) / k, (e - s) / k, i))
    n = len(segs)
    if has_audio:
        parts.append(''.join('[v%d][a%d]' % (i, i) for i in range(n)) + 'concat=n=%d:v=1:a=1[v][a]' % n)
    else:
        parts.append(''.join('[v%d]' % i for i in range(n)) + 'concat=n=%d:v=1:a=0[v]' % n)
    expected = sum((e - s) / k for s, e, k in segs)
    if a.previa:
        parts[-1] = parts[-1].replace('[v][a]', '[vv][a]').replace('=0[v]', '=0[vv]')
        rot = next((int(float(sd['rotation'])) % 360 for sd in v.get('side_data_list') or [] if 'rotation' in sd), 0)
        vw, vh = (int(v['height']), int(v['width'])) if rot in (90, 270) else (int(v['width']), int(v['height']))
        parts.append('[vv]scale=-2:720:flags=lanczos,setsar=1[v]' if vw >= vh
                     else '[vv]scale=720:-2:flags=lanczos,setsar=1[v]')
    cmd = ['ffmpeg', '-nostdin', '-hide_banner', '-v', 'error', '-n', '-i', a.origem,
           '-filter_complex', ';'.join(parts), '-map', '[v]'] + (['-map', '[a]'] if has_audio else []) + [
           '-c:v', 'libx264', '-crf', '23' if a.previa else '18', '-preset', 'veryfast' if a.previa else 'medium',
           '-pix_fmt', 'yuv420p'] + (['-c:a', 'aac', '-ar', '48000', '-b:a', abr] if has_audio else [])
    for k, o in (('color_space', '-colorspace'), ('color_primaries', '-color_primaries'), ('color_transfer', '-color_trc')):
        if v.get(k) and v[k] not in ('unknown', 'reserved'):
            cmd += [o, v[k]]
    ext = os.path.splitext(a.saida)[1].lower() or '.mp4'
    if ext in ('.mp4', '.mov', '.m4v'):
        cmd += ['-movflags', '+faststart']
    tmp = workdir()
    part = os.path.join(tmp, 'speed-parcial' + ext)
    if os.path.lexists(part):
        os.remove(part)
    rc, _, err = run(cmd + [part])
    if rc != 0:
        die('ffmpeg falhou: %s' % err.strip()[-800:], 1)
    out = probe(part)
    fd = float(out['format'].get('duration', 0))  # MKV e WebM não gravam a duração por faixa
    vd = [float(x.get('duration') or fd) for x in out['streams'] if x.get('codec_type') == 'video'][0]
    ad = [float(x.get('duration') or fd) for x in out['streams'] if x.get('codec_type') == 'audio']
    od = vd
    problems = []
    if abs(vd - expected) > 0.1:
        problems.append('duração do vídeo %.3f s, esperado %.3f s' % (vd, expected))
    if ad and abs(ad[0] - vd) > 0.05:
        problems.append('áudio com %.3f s e vídeo com %.3f s' % (ad[0], vd))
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
    print('vídeo com %.3f s%s (origem %.3f s, esperado %.3f s), %d bytes'
          % (vd, ', áudio com %.3f s' % ad[0] if ad else '', D, expected, os.path.getsize(a.saida)))
    base = os.path.splitext(os.path.basename(a.saida))[0]
    for q in frames(a.saida, [vd * 0.1, vd * 0.5, vd * 0.9], base):
        print('quadro: ' + q)
    print('vídeo: setpts=PTS/%g e fps=%s; áudio: %s' % (F, fps, chain if has_audio else 'sem áudio'))
    if F < 1:
        print('nota: câmera lenta repete quadros; para suavizar, minterpolate (skill quality)')
    print('OK')


if __name__ == '__main__':
    main()
```
