# Presets por destino

Conferido em: 2026-12-24

As especificações abaixo foram lidas nas páginas citadas nessa data. As plataformas mudam limites sem aviso: se a data tiver mais de seis meses, dizer isso ao usuário e sugerir conferir a página oficial antes de confiar num limite.

## Fontes

- YouTube, "YouTube recommended upload encoding settings" (support.google.com/youtube/answer/1722171): MP4 sem edit lists e com o `moov` no começo (Fast Start); áudio AAC-LC (ou Opus) a 48 kHz, a 128 kbps em mono, 384 kbps em estéreo e 512 kbps em 5.1; MP4 sem lista de edição ("No Edit Lists", senão o vídeo pode não ser processado direito); H.264 progressivo, High Profile, 2 B-frames seguidos, GOP fechado de metade do fps, CABAC, bitrate variável, 4:2:0; o mesmo fps da gravação (entrelaçado desentrelaçado antes); BT.709 para SDR; bitrates de referência SDR: 1080p 8 Mbps (12 em 50/60 fps), 720p 5 (7,5), 2160p 35–45 (53–68).
- YouTube, "Understand three-minute YouTube Shorts" (answer/15424877): Shorts com até 3 minutos e proporção quadrada ou vertical.
- YouTube, "Add custom thumbnails" (answer/72431): miniatura JPG ou PNG, 16:9 (9:16 nos Shorts), recomendada 3840×2160, largura mínima de 640 px, até 50 MB.
- Sprout Social, guia de especificações de vídeo (atualizado em 2026-12-03; fonte secundária, as plataformas não publicam uma página única): Reels 1080×1920 em 9:16, até 20 minutos no app; TikTok 1080×1920 em 9:16, até 10 minutos gravado no app e 60 minutos enviado; Shorts 1080×1920 (mínimo 720×1280).
- WhatsApp, "How to send media" (whatsapp.com/faq/en/android/23112542): vídeo de até 100 MB a 720p em conexão rápida ou 64 MB a 480p em conexão lenta; como documento, até 2 GB (vai sem recompressão); opção HD não existe para status.

## Tabela

| Preset | Contêiner | Vídeo | Resolução | Áudio | Observações |
|---|---|---|---|---|---|
| `youtube` | MP4 | `libx264` High, CRF 18, `-bf 2`, GOP = fps ÷ 2 | a da origem, até 3840 px no lado maior | AAC 48000 Hz, canais da origem: 128 kbps mono, 384 estéreo, 512 em 5.1 | BT.709, faststart, sem lista de edição; o YouTube recomprime tudo, então CRF 18 sobra qualidade para a recompressão |
| `shorts` | MP4 | `libx264` CRF 20 | 1080×1920 (origem quadrada: 1080×1080) | AAC 192 kbps, 48000 Hz, até estéreo | até 3 min; origem horizontal: reenquadrar antes (skill `effects`) |
| `reels` | MP4 | `libx264` CRF 20 | 1080×1920 | AAC 192 kbps, 48000 Hz | título e legenda longe das bordas de cima e de baixo, onde o app põe botões e texto |
| `tiktok` | MP4 | `libx264` CRF 20 | 1080×1920 | AAC 192 kbps, 48000 Hz | mesmo cuidado com as bordas do Reels |
| `whatsapp` | MP4 | `libx264` CRF 23 | lado maior 1280 px | AAC 128 kbps, 48000 Hz | acima de 100 MB o app recomprime ou recusa: oferecer tamanho-alvo (por exemplo 90MB) ou enviar como documento |
| `apresentacao` | MP4 | `libx264` CRF 20 | até 1920 px | AAC 192 kbps, 48000 Hz | para inserir em slides (PowerPoint, Keynote, Google Slides) |
| `mp4` | MP4 | `libx264` CRF 20 | a da origem (só corrigindo ímpares) | AAC 192 kbps, 48000 Hz | pedido genérico "em MP4" |
| `mestre` | MOV | ProRes 422 HQ (`prores_ks -profile:v 3`), `yuv422p10le` | a da origem | PCM 24 bits (`pcm_s24le`), 48000 Hz | arquivo grande (cerca de 220 Mbps em 1080p30), para guardar ou reeditar |
| `webm` | WebM | VP9 (`libvpx-vp9 -crf 32 -b:v 0`) | até 1920 px | Opus 128 kbps, 48000 Hz | para página web; o Safari antigo não toca |
| `gif` | GIF | paleta própria (`palettegen` + `paletteuse`), 12 fps | até 640 px de largura | sem áudio | só para trechos curtos (até uns 10 s): GIF é muito maior que um MP4 do mesmo trecho |

Nos outros presets, o áudio mono usa metade do bitrate da tabela (96 kbps em vez de 192).

## Lista de edição do MP4

O FFmpeg grava no MP4 uma lista de edição curta que esconde o atraso dos B-frames (2 quadros) e o enchimento do começo do AAC (1.024 amostras, 21 ms). O YouTube pede MP4 sem ela. No preset `youtube`, o script grava sem lista (`-use_editlist 0`) e com `-movflags +faststart+negative_cts_offsets`, que deixa o primeiro quadro em 0 s; o enchimento do AAC passa a tocar, e o áudio fica até 21 ms atrás do vídeo (imperceptível; o atraso de áudio só incomoda acima de uns 100 ms). Conferido no FFmpeg 6.1.1 em 2026-12-24: sem `negative_cts_offsets`, o vídeo começaria em 0,067 s. Nos outros presets a lista fica, porque os players a respeitam e ela mantém a sincronia exata. O envio de um arquivo assim ao YouTube não foi testado aqui.

Destino que não está na tabela (LinkedIn, X, Vimeo, TV): usar `mp4` e dizer que não há preset conferido para esse destino.

## Script: exportação

Gravar em `.video-production-tmp/export.py`. Os caminhos entram como argumentos (nada de caminho dentro do filtergraph), então nomes com espaço, acento, apóstrofo e dois-pontos funcionam sem escape. Opções:

- `--destino`: um dos presets acima. A extensão da saída tem de ser a do contêiner (`.mp4`, `.mov`, `.webm`, `.gif`).
- `--fps N`: o fps de destino que o inventário mediu (`30`, `29.97` ou `30000/1001`). Usar quando a origem que entra aqui é VFR: sem ele, o script lê o cabeçalho, que numa gravação de tela pode dizer 60 com 28 de verdade. Se a tela fica parada no fim, o último quadro se repete até o som acabar. Não usar quando uma etapa anterior já deixou o vídeo em fps constante. O GIF sai sempre a 12 fps.
- `--previa`: só 5 s a partir de `--inicio` (padrão 0), com as mesmas escolhas do final, na resolução do final; com `--tamanho`, o bitrate e a resolução são os do final (calculados pela duração inteira), e a prévia não precisa caber no alvo.
- `--tamanho 10MB`: tamanho-alvo em duas passadas (`target-size.md`, nesta pasta).
- `--codec h265|av1`, `--crf N`: troca o codec ou a qualidade (`codecs.md`, nesta pasta).
- `--hw`: tenta um encoder de hardware que passe num teste de 1 quadro; senão, `libx264`.
- `--acrescentar`: dimensões ímpares ganham 1 px (`pad`) em vez de perder 1 px (`crop`).
- `--encaixar`: origem horizontal (ou quadrada no Reels e no TikTok) num destino 9:16 ganha faixas pretas (só se o usuário quiser).
- `--manter-resolucao`: no tamanho-alvo, não reduz a resolução.

Saída: uma linha `saída:`, uma linha com codec, dimensões, `pix_fmt`, áudio, duração e bytes, as linhas `nota:` (entre elas o bitrate de áudio medido e, no tamanho-alvo, o SSIM contra a origem) e `OK`. Com problema na conferência, linhas `PROBLEMA:` e código 1; tamanho inviável, código 3; erro de uso, código 2.

```python
# Exportação por destino (skill export do video-production). Uso:
#   python3 -I export.py ORIGEM SAIDA --destino youtube [--tamanho 10MB] [--previa] [--codec h264|h265|av1]
#                     [--fps N] [--crf N] [--hw] [--encaixar] [--acrescentar] [--manter-resolucao]
# Destinos: youtube, shorts, reels, tiktok, whatsapp, apresentacao, mp4, mestre, webm, gif.
# Escreve primeiro em .video-production-tmp/ e só põe no nome final quando a conferência passa.
import argparse, json, os, re, shutil, subprocess, sys

VERTICAL = {'shorts', 'reels', 'tiktok'}
PRESETS = {  # destino: (lado maior máximo, crf h264, áudio kbps, contêiner)
    'youtube': (3840, 18, 384, 'mp4'), 'shorts': (1920, 20, 192, 'mp4'), 'reels': (1920, 20, 192, 'mp4'),
    'tiktok': (1920, 20, 192, 'mp4'), 'whatsapp': (1280, 23, 128, 'mp4'), 'apresentacao': (1920, 20, 192, 'mp4'),
    'mp4': (None, 20, 192, 'mp4'), 'mestre': (None, None, None, 'mov'), 'webm': (1920, 32, 128, 'webm'),
    'gif': (640, None, None, 'gif'),
}
CRF = {'h264': 20, 'h265': 28, 'av1': 30}
LADDER = [2160, 1440, 1080, 720, 540, 480, 360]
STD_FPS = [23.976, 24, 25, 29.97, 30, 50, 59.94, 60]
FPS_EXATO = {23.976: '24000/1001', 29.97: '30000/1001', 59.94: '60000/1001'}


def die(msg, code=2):
    print('ERRO: ' + msg)
    sys.exit(code)


def run(cmd, quiet=True):
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if p.returncode != 0 and not quiet:
        print(p.stderr.decode('utf-8', 'replace')[-1500:])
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


def frac(s):
    try:
        a, b = s.split('/')
        return float(a) / float(b) if float(b) else 0.0
    except (ValueError, AttributeError):
        return 0.0


def last_packet(f):
    # Fim do último pacote de vídeo ou de som, em segundos, contado do começo do arquivo
    rc, out, _ = run(['ffprobe', '-v', 'error', '-show_entries', 'packet=codec_type,pts_time,duration_time:format=start_time', '-of', 'json', f])
    d = json.loads(out) if rc == 0 and out.strip() else {}
    ends = [float(p['pts_time']) + float(p.get('duration_time') or 0) for p in d.get('packets', [])
            if p.get('codec_type') in ('video', 'audio') and p.get('pts_time')]
    return max(ends) - float(d.get('format', {}).get('start_time') or 0) if ends else 0.0


def parse_fps(s):
    x = frac(s if '/' in s else s.replace(',', '.') + '/1')
    best = min(STD_FPS, key=lambda r: abs(r - x))
    if not abs(best - x) <= 0.005:   # também recusa nan
        die('--fps %s: usar o destino do inventário, um destes: %s' % (s, ', '.join('%g' % r for r in STD_FPS)))
    return best


def parse_size(s):
    m = re.fullmatch(r'\s*([0-9]+(?:[.,][0-9]+)?)\s*(kb|mb|gb|k|m|g)?\s*', s.lower())
    if not m:
        die('tamanho inválido: %s (exemplo: 10MB)' % s)
    n = float(m.group(1).replace(',', '.'))
    unit = (m.group(2) or 'mb')[0]
    # 1 MB = 1.000.000 bytes: o arquivo cabe no limite contado em MB e em MiB
    return int(n * {'k': 1e3, 'm': 1e6, 'g': 1e9}[unit])


def encoders():
    rc, out, _ = run(['ffmpeg', '-hide_banner', '-encoders'])
    return {l.split()[1] for l in out.splitlines()[1:] if len(l.split()) > 1 and len(l.split()[0]) == 6}


def hw_encoder():
    # Listado não quer dizer que funciona (sem placa, o h264_nvenc aparece e falha): testar 1 quadro
    have = encoders()
    for enc, extra in (('h264_videotoolbox', []), ('h264_nvenc', []), ('h264_qsv', [])):
        if enc in have:
            rc, _, _ = run(['ffmpeg', '-v', 'error', '-f', 'lavfi', '-i', 'color=s=256x256:d=0.1', '-frames:v', '1',
                            '-c:v', enc] + extra + ['-f', 'null', '-'])
            if rc == 0:
                return enc
    return None


def even(n):
    return int(n) // 2 * 2


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('origem')
    ap.add_argument('saida')
    ap.add_argument('--destino', required=True, choices=sorted(PRESETS))
    ap.add_argument('--tamanho')
    ap.add_argument('--previa', action='store_true')
    ap.add_argument('--inicio', type=float, default=0.0)
    ap.add_argument('--codec', choices=['h264', 'h265', 'av1'], default='h264')
    ap.add_argument('--fps')
    ap.add_argument('--crf', type=float)
    ap.add_argument('--hw', action='store_true')
    ap.add_argument('--encaixar', action='store_true')
    ap.add_argument('--acrescentar', action='store_true')
    ap.add_argument('--manter-resolucao', action='store_true')
    a = ap.parse_args()

    src, out = os.path.abspath(a.origem), os.path.abspath(a.saida)
    if not os.path.isfile(src):
        die('origem não existe: %s' % a.origem)
    if src == out:
        die('a saída não pode ser a origem')
    if os.path.lexists(out):
        die('a saída já existe (use -2, -3...): %s' % a.saida)
    outdir = os.path.dirname(out)
    try:
        os.makedirs(outdir, exist_ok=True)
    except OSError:
        pass
    if not os.access(outdir, os.W_OK):
        die('pasta sem permissão de escrita: %s; usar ./edit/ na pasta do projeto e avisar' % outdir)
    max_side, crf264, abr, cont = PRESETS[a.destino]
    YT_AUDIO = {1: 128, 2: 384, 6: 512}  # kbps por canais, recomendação do YouTube
    ext = os.path.splitext(out)[1].lower().lstrip('.')
    if ext != cont:
        die('destino %s pede .%s (saída: .%s)' % (a.destino, cont, ext))
    if a.hw and (a.codec != 'h264' or cont != 'mp4'):
        die('--hw só com H.264 em MP4: para H.265 ou AV1, tirar o --hw (codificação em software)')
    if a.tamanho and (a.codec != 'h264' or a.hw or cont != 'mp4'):
        die('tamanho-alvo só com H.264 em software (libx264) e MP4, em duas passadas')

    info = probe(src)
    v = next((s for s in info['streams'] if s.get('codec_type') == 'video'), None)
    aud = next((s for s in info['streams'] if s.get('codec_type') == 'audio'), None)
    if v is None:
        die('origem sem vídeo')
    chans = int(aud.get('channels') or 2) if aud else 0
    if aud and abr:
        if a.destino == 'youtube':
            abr = YT_AUDIO.get(chans, 384)
        elif chans == 1:
            abr = abr // 2
    is_rgb = v.get('color_space') == 'gbr' or str(v.get('pix_fmt')).startswith(('gbr', 'rgb', 'bgr'))
    full_range = v.get('color_range') == 'pc' or str(v.get('pix_fmt')).startswith('yuvj')
    others = [s for s in info['streams'] if s.get('codec_type') not in ('video', 'audio')]
    extra_audio = len([s for s in info['streams'] if s.get('codec_type') == 'audio']) - (1 if aud else 0)
    dur = float(info['format'].get('duration') or v.get('duration') or 0)
    w, h = int(v['width']), int(v['height'])
    rot = 0
    for sd in v.get('side_data_list', []):
        if 'rotation' in sd:
            rot = int(sd['rotation'])
    if abs(rot) % 180 == 90:
        w, h = h, w
    avg, rfr = frac(v.get('avg_frame_rate')), frac(v.get('r_frame_rate'))
    vfr = avg > 0 and rfr > 0 and abs(avg - rfr) / rfr > 0.01
    fps = min(STD_FPS, key=lambda x: abs(x - (avg or rfr or 30)))
    fps_cab = fps
    if a.fps:   # taxa medida quadro a quadro no inventário: vale mais que o cabeçalho
        fps, vfr = parse_fps(a.fps), True
    if any(s.get('codec_type') not in ('video', 'audio') for s in info['streams']):
        fim = last_packet(src)   # legenda ou dados que passam do fim não contam na duração
        if fim and dur > fim + 0.1:
            dur = fim
    full = dur
    if a.previa and full and a.inicio >= full:
        die('--inicio %.3f está depois do fim do vídeo (%.3f s)' % (a.inicio, full))
    if a.previa:
        dur = max(0.0, min(5.0, dur - a.inicio))
    notes, vf = [], []

    # Cor: decidir antes de escalar (D52)
    tags = (v.get('color_space'), v.get('color_primaries'), v.get('color_transfer'))
    known = [t for t in tags if t and t != 'unknown']
    tag709 = cont in ('mp4', 'mov', 'webm')
    if cont == 'gif':
        pass
    elif any(t in ('smpte2084', 'arib-std-b67', 'bt2020nc', 'bt2020c', 'bt2020') for t in known):
        die('origem HDR ou BT.2020 (%s): converter para SDR é da skill color (tonemap), não da exportação' % '/'.join(known))
    elif is_rgb:
        notes.append('origem em RGB: convertida para BT.709')
    elif not known:
        if w >= 1280 or h > 576:
            notes.append('origem sem marca de cor em HD: marcada BT.709 sem converter (o player já lê HD sem marca como BT.709)')
        else:
            ntsc = h in (480, 486) or (h != 576 and fps_cab in (23.976, 29.97, 59.94, 30, 60))
            vf.append('colorspace=all=bt709:iall=%s:fast=1' % ('bt601-6-525' if ntsc else 'bt601-6-625'))
            notes.append('origem SD sem marca: cor convertida de BT.601 para BT.709')
    elif all(t == 'bt709' for t in known):
        pass
    elif any(t in ('bt470bg', 'smpte170m') for t in known):
        vf.append('colorspace=all=bt709:iall=%s:fast=1' % ('bt601-6-625' if 'bt470bg' in known else 'bt601-6-525'))
        notes.append('cor convertida de %s (BT.601) para BT.709' % '/'.join(known))
    else:
        die('marca de cor %s: converter é da skill color, não da exportação' % '/'.join(known))

    # Dimensões
    tw, th = w, h
    if a.destino == 'shorts' and w == h and not a.encaixar:
        tw, th = 1080, 1080  # o Shorts aceita quadrado
        vf.append('scale=1080:1080:flags=lanczos')
    elif a.destino in VERTICAL:
        if h <= w and not a.encaixar:
            die('origem não vertical (%dx%d): reenquadrar para 9:16 é da skill effects; ou --encaixar (faixas pretas)' % (w, h))
        tw, th = 1080, 1920
        vf.append('scale=1080:1920:force_original_aspect_ratio=decrease:flags=lanczos')
        vf.append('pad=1080:1920:(ow-iw)/2:(oh-ih)/2')
        if abs((w / h) / (1080 / 1920) - 1) > 0.01:
            notes.append('proporção diferente de 9:16: faixas pretas para caber em 1080x1920')
    else:
        if max_side and max(w, h) > max_side:
            k = max_side / float(max(w, h))
            tw, th = even(w * k), even(h * k)
        if a.tamanho and not a.manter_resolucao:
            pass  # decidido abaixo, com o bitrate
        tw, th = even(tw), even(th)
        if (tw, th) != (w, h) and a.acrescentar and (tw, th) == (even(w), even(h)):
            tw, th = w + w % 2, h + h % 2
            vf.append('pad=%d:%d:0:0' % (tw, th))
            lados = ' e '.join(x for x in ('1 coluna preta à direita' if w % 2 else '', '1 linha preta embaixo' if h % 2 else '') if x)
            notes.append('dimensões ímpares %dx%d: acrescentado %s para %dx%d; proporção muda %.3f%%' % (
                w, h, lados, tw, th, abs((tw / th) / (w / h) - 1) * 100))
        elif (tw, th) != (w, h):
            if tw >= w - 1 and th >= h - 1 and tw <= w and th <= h:
                vf.append('crop=%d:%d:0:0' % (tw, th))
                lados = ' e '.join(x for x in ('1 coluna à direita' if w % 2 else '', '1 linha embaixo' if h % 2 else '') if x)
                notes.append('dimensões ímpares %dx%d: cortado %s para %dx%d; proporção muda %.3f%%' % (
                    w, h, lados, tw, th, abs((tw / th) / (w / h) - 1) * 100))
            else:
                vf.append('scale=%d:%d:flags=lanczos' % (tw, th))

    # Tamanho-alvo: bitrate = tamanho × 8 ÷ duração − áudio, com 3% de margem do contêiner
    vbr = None
    if a.tamanho:
        target = parse_size(a.tamanho)
        if dur <= 0:
            die('duração desconhecida: não dá para calcular o bitrate')
        abr = 128 if aud else 0
        total = target * 8 / full / 1000.0 * 0.97  # na prévia, o bitrate do final (duração inteira)
        if aud and total - abr < 300:
            abr = 64
        vbr = total - abr
        if vbr < 80:
            die('inviável: %s em %.1f s deixa %.0f kbps para o vídeo; pedir um tamanho maior ou um trecho menor' % (a.tamanho, full, vbr), 3)
        if not a.manter_resolucao and a.destino not in VERTICAL:
            fr = fps if vfr else (avg or fps)
            short = min(tw, th)
            # Primeiro a resolução do preset; desce na escada só se o bitrate não sustenta
            sizes = [(tw, th)] + [(even(tw * hh / float(short)), even(th * hh / float(short))) for hh in LADDER if hh < short]
            cw, ch = sizes[-1]
            for cw, ch in sizes:
                if vbr * 1000 / (cw * ch * fr) >= 0.04:
                    break
            if (cw, ch) != (tw, th):
                vf = [x for x in vf if not x.startswith(('scale=', 'crop='))]
                vf.append('scale=%d:%d:flags=lanczos' % (cw, ch))
                notes.append('resolução reduzida para %dx%d para caber em %s (%.0f kbps de vídeo)' % (cw, ch, a.tamanho, vbr))
                tw, th = cw, ch
        notes.append('alvo %d bytes: vídeo %.0f kbps, áudio %d kbps' % (target, vbr, abr))

    tmpdir = os.path.join(os.getcwd(), '.video-production-tmp', 'export')
    for p in ('.video-production-tmp', tmpdir):
        if os.path.islink(p):
            die('%s é um link para outra pasta: nada foi gravado; avisar o usuário' % p)
    os.makedirs(tmpdir, exist_ok=True)
    tmp = os.path.join(tmpdir, 'saida-%d.%s' % (os.getpid(), cont))
    inp = ['-ss', '%.3f' % a.inicio, '-t', '%.3f' % dur] if a.previa else []
    base = ['ffmpeg', '-nostdin', '-hide_banner', '-v', 'error', '-n'] + inp + ['-i', src]

    if cont == 'gif':
        g = ','.join(vf + ['fps=12', 'scale=%d:-2:flags=lanczos' % min(640, tw)])
        cmd = base + ['-filter_complex', '[0:v:0]%s,split[a][b];[a]palettegen=stats_mode=diff[p];'
                      '[b][p]paletteuse=dither=bayer:bayer_scale=3' % g, '-an', tmp]
        passes = [cmd]
    else:
        vcodec = []
        pix = 'yuv420p'
        if cont == 'mov':  # mestre: ProRes 422 HQ, PCM 24 bits
            vcodec = ['-c:v', 'prores_ks', '-profile:v', '3', '-vendor', 'apl0']
            pix = 'yuv422p10le'
        elif cont == 'webm':
            vcodec = ['-c:v', 'libvpx-vp9', '-crf', str(int(a.crf if a.crf is not None else crf264)), '-b:v', '0', '-row-mt', '1']
        elif a.hw:
            enc = hw_encoder()
            if not enc:
                notes.append('nenhum encoder de hardware funcionou nesta máquina: libx264 em software')
            else:
                q = str(int(a.crf if a.crf is not None else 21))
                vcodec = {'h264_nvenc': ['-c:v', 'h264_nvenc', '-preset', 'p5', '-rc', 'vbr', '-cq', q, '-b:v', '0'],
                          'h264_videotoolbox': ['-c:v', 'h264_videotoolbox', '-q:v', '60'],
                          'h264_qsv': ['-c:v', 'h264_qsv', '-global_quality', q]}[enc]
                notes.append('encoder de hardware %s (mais rápido, arquivo maior na mesma qualidade)' % enc)
        if not vcodec:
            q = a.crf if a.crf is not None else (crf264 if a.codec == 'h264' else CRF[a.codec])
            if a.codec == 'h264':
                vcodec = ['-c:v', 'libx264', '-preset', 'medium', '-profile:v', 'high']
                vcodec += ['-b:v', '%dk' % vbr] if vbr else ['-crf', '%g' % q]
            elif a.codec == 'h265':
                vcodec = ['-c:v', 'libx265', '-preset', 'medium', '-crf', '%g' % q, '-tag:v', 'hvc1']
            else:
                vcodec = ['-c:v', 'libsvtav1', '-preset', '8', '-crf', '%g' % q]
            if a.codec == 'h264':
                gop = max(1, int(round((fps if vfr else (avg or fps)) / 2)))
                vcodec += ['-bf', '2', '-g', str(gop), '-keyint_min', str(gop)]
        if tag709 and full_range and not is_rgb:
            # celular grava em faixa cheia (yuvj420p): só o format não converte, e a saída seria reprovada
            vf.append('scale=out_range=tv')
            notes.append('faixa de cor cheia convertida para limitada')
        if tag709 and is_rgb:
            # RGB sources are converted with the BT.709 matrix, matching the tag set below
            vf.append('scale=out_color_matrix=bt709:out_range=tv')
        late = max(0.0, float(v.get('start_time') or 0) - float(info['format'].get('start_time') or 0))
        if a.destino == 'youtube' and late - (a.inicio if a.previa else 0) > 0.04:   # sem lista de edição, o atraso da imagem sumiria
            rate = FPS_EXATO.get(fps, '%g' % fps) if vfr else v.get('avg_frame_rate')
            vf.append('fps=%s:start_time=0' % (rate if frac(rate) else '%g' % fps))
        chain = vf + ['format=' + pix]
        if tag709:  # FFmpeg 7.1 ignores -color_primaries and -color_trc: the frames carry the tags
            chain.append('setparams=range=tv:colorspace=bt709:color_primaries=bt709:color_trc=bt709')
        to_cfr = vfr and (a.fps or cont != 'mov')
        if to_cfr:   # uma duração falsa no cabeçalho faria o último quadro se repetir por horas
            fim = last_packet(src)
            if fim and full > fim + 1.0:
                die('o cabeçalho diz %.1f s, mas o último quadro ou som está em %.1f s: arquivo cortado ou adulterado; '
                    'refazer o contêiner antes (ffmpeg -n -i ORIGEM -c copy COPIA.mkv)' % (full, fim))
        if to_cfr:   # tela parada no fim: o último quadro se repete até o fim do som
            chain += ['fps=' + FPS_EXATO.get(fps, '%g' % fps), 'tpad=stop=-1:stop_mode=clone']
        vmap = ['-map', '0:v:0', '-vf', ','.join(chain)] + vcodec
        if a.previa and not to_cfr:   # os quadros repetidos no começo passariam dos 5 s
            vmap += ['-t', '%.3f' % dur]
        if to_cfr:
            vmap += ['-fps_mode', 'cfr', '-r', FPS_EXATO.get(fps, '%g' % fps), '-t', '%.3f' % dur]
            notes.append('VFR convertido para CFR a %g fps%s' % (fps, ' (taxa medida no inventário)' if a.fps else ''))
        if tag709:
            vmap += ['-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709']
        amap = []
        if aud:
            amap = ['-map', '0:a:0']
            if cont == 'mov':
                amap += ['-c:a', 'pcm_s24le', '-ar', '48000']
            elif cont == 'webm':
                amap += ['-c:a', 'libopus', '-b:a', '%dk' % abr, '-ar', '48000']
            else:
                ch = int(aud.get('channels') or 2)
                if a.destino != 'youtube':
                    ch = min(2, ch)
                amap += ['-c:a', 'aac', '-b:a', '%dk' % abr, '-ar', '48000', '-ac', str(ch)]
        tail = ['-map_metadata', '-1', '-map_chapters', '-1']
        if a.destino == 'youtube':
            # O YouTube pede MP4 sem lista de edição: offsets negativos mantêm o vídeo começando em 0
            tail += ['-movflags', '+faststart+negative_cts_offsets', '-use_editlist', '0']
            if aud:   # som que começa depois da imagem: o silêncio entra no lugar do atraso
                amap += ['-af', 'aresample=48000:async=1:first_pts=0']
            notes.append('MP4 sem lista de edição (recomendação do YouTube); o áudio fica até 21 ms atrás do vídeo')
        elif cont in ('mp4', 'mov'):
            tail += ['-movflags', '+faststart']
        if vbr:
            log = os.path.join(tmpdir, 'duas-passadas-%d' % os.getpid())
            passes = [base + vmap + ['-pass', '1', '-passlogfile', log, '-an', '-f', 'null', '-'],
                      base + vmap + amap + tail + ['-pass', '2', '-passlogfile', log, tmp]]
        else:
            passes = [base + vmap + amap + tail + [tmp]]

    for i, cmd in enumerate(passes):
        rc, _, err = run(cmd)
        if rc != 0:
            die('ffmpeg falhou (passada %d): %s' % (i + 1, err.strip()[-800:]), 1)
    if vbr:  # passou do alvo: refazer a segunda passada com 5% a menos, até 2 vezes
        for _ in range(0 if a.previa else 2):
            if os.path.getsize(tmp) <= target:
                break
            vbr *= 0.95
            os.remove(tmp)
            cmd = [('%dk' % vbr) if (j and passes[1][j - 1] == '-b:v') else x for j, x in enumerate(passes[1])]
            rc, _, err = run(cmd)
            if rc != 0:
                die('ffmpeg falhou ao refazer: %s' % err.strip()[-800:], 1)
            notes.append('segunda passada refeita com %.0f kbps' % vbr)
        for f in os.listdir(tmpdir):
            if f.startswith(os.path.basename(log)):
                os.remove(os.path.join(tmpdir, f))

    # Conferência
    problems = []
    o = probe(tmp)
    ov = next((s for s in o['streams'] if s.get('codec_type') == 'video'), {})
    oa = next((s for s in o['streams'] if s.get('codec_type') == 'audio'), None)
    odur = float(o['format'].get('duration') or 0)
    ow, oh = int(ov.get('width', 0)), int(ov.get('height', 0))
    if abs(odur - dur) > 0.1:
        problems.append('duração %.3f s (origem %.3f s)' % (odur, dur))
    if a.fps and oa and ov.get('duration') and oa.get('duration') and abs(float(ov['duration']) - float(oa['duration'])) > 0.1:
        problems.append('imagem com %.3f s e som com %.3f s' % (float(ov['duration']), float(oa['duration'])))
    if cont != 'gif':
        if ow % 2 or oh % 2:
            problems.append('dimensões ímpares %dx%d' % (ow, oh))
        if cont == 'mp4' and ov.get('pix_fmt') != 'yuv420p':
            problems.append('pix_fmt %s' % ov.get('pix_fmt'))
        if tag709 and not all(ov.get(k) == 'bt709' for k in ('color_space', 'color_primaries', 'color_transfer')):
            problems.append('marcas de cor diferentes de bt709')
        if aud and (oa is None or int(oa.get('sample_rate', 0)) != 48000):
            problems.append('áudio ausente ou fora de 48 kHz')
        if cont in ('mp4', 'mov'):
            with open(tmp, 'rb') as fh:
                data = fh.read(1 << 20)
            mo, md = data.find(b'moov'), data.find(b'mdat')
            if mo < 0 or (0 <= md < mo):
                problems.append('moov depois do mdat (sem faststart)')
            if a.destino == 'youtube' and b'elst' in data[mo:md if md > mo else None]:
                problems.append('lista de edição presente')
    if vbr and not a.previa and os.path.getsize(tmp) > target:
        problems.append('%d bytes, acima do alvo de %d' % (os.path.getsize(tmp), target))
    size = os.path.getsize(tmp)
    if vbr and not problems:
        # As duas sem marca de matriz: com marcas diferentes o FFmpeg converteria uma delas e o SSIM cairia sem perda nenhuma
        rc, _, err = run(['ffmpeg', '-nostdin', '-hide_banner', '-i', tmp] + inp + ['-i', src, '-lavfi',
                          '[1:v:0]%s,scale=%d:%d:flags=lanczos,format=yuv420p,setparams=colorspace=unknown[r];[0:v:0]format=yuv420p,setparams=colorspace=unknown[o];[o][r]ssim' % (
                              ','.join(vf + (['fps=' + FPS_EXATO.get(fps, '%g' % fps)] if vfr else [])) or 'null', ow, oh),
                          '-f', 'null', '-'])
        m = re.findall(r'SSIM .*All:([0-9.]+)', err)   # a última: as etiquetas do vídeo vêm antes no log
        if m:
            notes.append('SSIM %.3f contra a origem na mesma resolução (1 = igual; abaixo de 0,95 a perda costuma aparecer)' % float(m[-1]))
    if abr and oa is not None and oa.get('bit_rate'):
        notes.append('áudio medido: %d kbps (pedido %d kbps; um tom ou silêncio gasta menos que o pedido)' % (int(oa['bit_rate']) // 1000, abr))
    print('saída: %s' % a.saida)
    print('vídeo: %s %dx%d %s; áudio: %s %s Hz; duração %.3f s; %d bytes' % (
        ov.get('codec_name'), ow, oh, ov.get('pix_fmt'), oa.get('codec_name') if oa else 'nenhum',
        oa.get('sample_rate') if oa else '-', odur, size))
    if others or extra_audio:
        notes.append('%d faixa(s) de legenda ou dados e %d faixa(s) de áudio extra ficaram de fora' % (len(others), extra_audio))
    if not aud:
        notes.append('origem sem áudio: saída sem áudio')
    for n in notes:
        print('nota: ' + n)
    if problems:
        rej = tmp + '.rejeitado'
        os.replace(tmp, rej)
        for p in problems:
            print('PROBLEMA: ' + p)
        print('arquivo reprovado em %s' % rej)
        sys.exit(1)
    shutil.move(tmp, out)
    print('OK')


if __name__ == '__main__':
    main()
```
