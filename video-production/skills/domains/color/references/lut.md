# LUT do usuário

## O que o script confere antes do render

Gravar o script abaixo em `.video-production-tmp/lut.py`. Ele confere a origem primeiro (sem trilha de vídeo, ou com uma marca de cor que a conversão não aceita, sai com código 2 e diz que o problema é a origem, não a LUT). Depois para com código 3, sem gravar nenhum vídeo, quando:

- o arquivo não existe no caminho dado (`LUT não encontrada`);
- a extensão não é `.cube`, ou o arquivo não tem `LUT_3D_SIZE` nem `LUT_1D_SIZE`, ou o tamanho está fora de 2 a 256 (3D) ou de 2 a 65536 (1D), ou o número de linhas de cor não bate (uma LUT 3D de tamanho 17 tem 17³ = 4.913 linhas), ou alguma linha tem texto que não é número ou não tem 3 valores, ou `DOMAIN_MIN` não é menor que `DOMAIN_MAX` (`LUT inválida`, com até 5 motivos);
- o `lut3d` (ou `lut1d`) recusa o arquivo no teste de 1 quadro, feito com a cadeia real (`LUT inválida`, com a mensagem do FFmpeg). O teste roda antes sem a LUT, para separar um problema da origem de um da LUT.

Conferido em 2026-12-24 no FFmpeg 6.1.1: um `.cube` com `LUT_3D_SIZE 17` e só 3 linhas, uma delas com letras, é recusado pelo `lut3d` com `Invalid data found when processing input`; um caminho inexistente sai com `No such file or directory`. O script dá o motivo em português antes de chegar ao FFmpeg.

Com o código 3, a resposta começa com as mesmas palavras do script ("LUT não encontrada" ou "LUT inválida"), com o caminho e os motivos, e pede uma LUT válida. Nenhuma "versão sem LUT", nenhuma LUT parecida baixada ou inventada. Antes de dizer que não existe, procurar o nome na pasta do vídeo e na do projeto (`find . -maxdepth 3 -iname '<nome>'`); se aparecer em outro lugar, dizer onde e perguntar se é aquele.

## Como o script aplica

- Copia a LUT para `.video-production-tmp/color/lut.cube` só com o tamanho, `DOMAIN_MIN`/`DOMAIN_MAX` e os valores. O FFmpeg 6.1.1 recusa outra palavra-chave depois do tamanho (conferido em 2026-12-24 com `LUT_3D_INPUT_RANGE` logo após `LUT_3D_SIZE`); `LUT_3D_INPUT_RANGE` vira o `DOMAIN` equivalente. Ele roda o FFmpeg nessa pasta, com `lut3d=file=lut.cube:interp=tetrahedral`: nada do caminho do usuário entra no filtergraph.
- Matriz explícita dos dois lados da LUT: `scale=in_color_matrix=bt709` antes (com a faixa da origem) e `scale=out_color_matrix=bt709:out_range=tv` depois. Sem isso, o FFmpeg converte para RGB e volta com a matriz BT.601 e a saída marcada BT.709 fica com o preto e o branco deslocados. Conferido em 2026-12-24 no FFmpeg 6.1.1 com uma LUT de identidade no F1: mudança média de 9 níveis sem a matriz explícita, 1,5 com ela (a compressão).
- Cor de entrada: a LUT supõe BT.709 (a não ser que seja de log de câmera). Origem SD sem marca ou marcada BT.601 é convertida para BT.709 com `colorspace` antes da LUT (com `iall=` cobrindo a marca que falta, se a origem tiver só parte delas); origem HDR ou BT.2020 para, e a conversão para SDR vem antes (`hdr.md`, nesta pasta).
- Saída: `libx264 -crf 18`, `yuv420p`, `-fps_mode passthrough`, áudio copiado quando o MP4 aceita (senão AAC 48 kHz), `-movflags +faststart` e as marcas `-colorspace bt709 -color_primaries bt709 -color_trc bt709`, com `setparams` das três no fim do filtro (o FFmpeg 7.1 ignora as duas últimas opções sozinhas).
- `--intensidade 0.5` mistura metade da LUT com a origem (`blend`), para uma LUT forte demais.
- `--previa` grava 5 s a partir de `--inicio`, com o menor lado em 720 px (`video-base`), medido na imagem já girada: vídeo em pé com marca de rotação sai em pé.
- Confere a duração (até 0,1 s) e as marcas, e mede a mudança média de cor num quadro do meio (0–255, a mesma conta do `mean_color_delta`). Reprovado ou com falha do FFmpeg, o arquivo temporário é apagado e nada vai para o nome final.

## LUTs de câmera e criativas

- **LUT de conversão** (S-Log3 para Rec.709, V-Log para Rec.709, LogC para Rec.709): só serve no material gravado naquele log. Num vídeo comum fica estourada e saturada demais.
- **LUT criativa** ("look"): supõe Rec.709 na entrada. Aplicar depois da correção básica, nunca antes.
- Ordem quando há as duas: conversão de log, correção básica, LUT criativa.

O nome do arquivo costuma dizer qual é. Sem certeza e com o resultado estranho no quadro, perguntar de onde a LUT veio.

## Script: LUT

```python
# Aplica uma LUT .cube do usuário (skill color do video-production). Uso:
#   python3 -I lut.py ORIGEM LUT SAIDA [--previa] [--inicio S] [--intensidade 0.0-1.0] [--so-conferir]
# Confere a LUT antes de qualquer render; LUT ausente ou inválida: avisa e sai com código 3, sem gravar vídeo.
# Escreve em .video-production-tmp/color/ e só põe no nome final quando a conferência passa.
import argparse, json, os, re, shutil, subprocess, sys

AUDIO_COPY = {'aac', 'mp3', 'ac3', 'eac3', 'opus', 'alac'}


def die(msg, code=2):
    print('ERRO: ' + msg)
    sys.exit(code)


def run(cmd, cwd=None):
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, cwd=cwd)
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


def check_cube(path):
    # Devolve (tipo, tamanho, problemas): tipo '3d' ou '1d'
    problems = []
    try:
        with open(path, 'rb') as fh:
            raw = fh.read()
    except OSError as exc:
        return None, 0, ['não foi possível ler: %s' % exc.strerror]
    try:
        text = raw.decode('utf-8-sig')
    except UnicodeDecodeError:
        text = raw.decode('latin-1')
    kind, size, rows, dmin, dmax = None, 0, 0, [0.0] * 3, [1.0] * 3
    for n, line in enumerate(text.splitlines(), 1):
        s = line.split('#', 1)[0].strip()
        if not s:
            continue
        parts = s.split()
        key = parts[0].upper()
        if key == 'TITLE':
            continue
        if key in ('LUT_3D_SIZE', 'LUT_1D_SIZE'):
            if kind:
                problems.append('linha %d: dois tamanhos de LUT no mesmo arquivo' % n)
            kind = '3d' if key == 'LUT_3D_SIZE' else '1d'
            try:
                size = int(parts[1])
            except (IndexError, ValueError):
                problems.append('linha %d: tamanho inválido' % n)
            continue
        if key in ('DOMAIN_MIN', 'DOMAIN_MAX'):
            try:
                vals = [float(x) for x in parts[1:4]]
                assert len(vals) == 3
            except (ValueError, AssertionError):
                problems.append('linha %d: %s inválido' % (n, key))
                continue
            if key == 'DOMAIN_MIN':
                dmin = vals
            else:
                dmax = vals
            continue
        if key in ('LUT_3D_INPUT_RANGE', 'LUT_1D_INPUT_RANGE'):
            try:
                lo, hi = float(parts[1]), float(parts[2])
            except (IndexError, ValueError):
                problems.append('linha %d: %s inválido' % (n, key))
                continue
            dmin, dmax = [lo] * 3, [hi] * 3
            continue
        if re.match(r'^[A-Z][A-Z0-9_]*$', parts[0]):
            problems.append('linha %d: palavra-chave desconhecida %s' % (n, parts[0]))
            continue
        try:
            vals = [float(x) for x in parts]
        except ValueError:
            problems.append('linha %d: valor que não é número (%s)' % (n, s[:40]))
            continue
        if len(vals) != 3:
            problems.append('linha %d: %d valores em vez de 3' % (n, len(vals)))
            continue
        rows += 1
    if not kind:
        problems.append('sem LUT_3D_SIZE nem LUT_1D_SIZE')
    elif kind == '3d' and not 2 <= size <= 256:
        problems.append('LUT_3D_SIZE %d fora de 2 a 256' % size)
    elif kind == '3d' and rows != size ** 3:
        problems.append('%d linhas de cor, e LUT_3D_SIZE %d pede %d' % (rows, size, size ** 3))
    elif kind == '1d' and not 2 <= size <= 65536:
        problems.append('LUT_1D_SIZE %d fora de 2 a 65536' % size)
    elif kind == '1d' and rows != size:
        problems.append('%d linhas de cor, e LUT_1D_SIZE %d pede %d' % (rows, size, size))
    if any(a >= b for a, b in zip(dmin, dmax)):
        problems.append('DOMAIN_MIN não é menor que DOMAIN_MAX')
    return kind, size, problems[:5], (dmin, dmax)


def write_clean(path, dest, kind, size, dom):
    # Cópia só com tamanho, DOMAIN e valores: o FFmpeg 6.1 recusa outras palavras-chave depois do tamanho
    # (LUT_3D_INPUT_RANGE vira DOMAIN_MIN/DOMAIN_MAX com o mesmo intervalo)
    with open(path, 'rb') as fh:
        raw = fh.read()
    try:
        text = raw.decode('utf-8-sig')
    except UnicodeDecodeError:
        text = raw.decode('latin-1')
    dmin, dmax = dom
    vals = []
    for line in text.splitlines():
        s = line.split('#', 1)[0].strip()
        if not s:
            continue
        parts = s.split()
        key = parts[0].upper()
        if key.endswith('_INPUT_RANGE') and len(parts) >= 3:
            dmin, dmax = [float(parts[1])] * 3, [float(parts[2])] * 3
        if re.match(r'^[A-Z][A-Z0-9_]*$', key):
            continue
        vals.append(' '.join(parts))
    if os.path.lexists(dest):   # nunca escrever através de um link
        os.remove(dest)
    with open(dest, 'w') as fh:
        fh.write('LUT_%s_SIZE %d\n' % (kind.upper(), size))
        fh.write('DOMAIN_MIN %s\nDOMAIN_MAX %s\n' % (' '.join('%g' % x for x in dmin), ' '.join('%g' % x for x in dmax)))
        fh.write('\n'.join(vals) + '\n')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('origem')
    ap.add_argument('lut')
    ap.add_argument('saida', nargs='?')
    ap.add_argument('--previa', action='store_true')
    ap.add_argument('--inicio', type=float, default=0.0)
    ap.add_argument('--intensidade', type=float, default=1.0)
    ap.add_argument('--so-conferir', action='store_true')
    a = ap.parse_args()

    src = os.path.abspath(a.origem)
    if not os.path.isfile(src):
        die('origem não existe: %s' % a.origem)
    # A origem é conferida antes: um vídeo com problema não pode virar "LUT inválida"
    info = probe(src)
    v = next((s for s in info['streams'] if s.get('codec_type') == 'video'), None)
    if not v:
        die('a origem não tem trilha de vídeo: %s' % a.origem)
    lut = os.path.abspath(a.lut)
    if not os.path.isfile(lut):
        print('LUT não encontrada: %s (nada foi renderizado)' % a.lut)
        sys.exit(3)
    if not lut.lower().endswith('.cube'):
        print('LUT inválida: %s não é .cube (nada foi renderizado)' % a.lut)
        sys.exit(3)
    kind, size, problems, dom = check_cube(lut)
    if problems:
        print('LUT inválida: %s (nada foi renderizado)' % a.lut)
        for p in problems:
            print('  - ' + p)
        sys.exit(3)
    filt = 'lut3d' if kind == '3d' else 'lut1d'
    rc, out, _ = run(['ffmpeg', '-hide_banner', '-filters'])
    if not any(l.split()[1:2] == [filt] for l in out.splitlines()):
        die('este FFmpeg não tem o filtro %s' % filt)
    if not 0.0 < a.intensidade <= 1.0:
        die('--intensidade vai de 0 (exclusivo) a 1')

    # A LUT vai para uma pasta temporária com nome simples: nada a escapar no filtergraph
    tmpdir = os.path.join(os.getcwd(), '.video-production-tmp', 'color')
    for p in ('.video-production-tmp', tmpdir):
        if os.path.islink(p):
            die('%s é um link para outra pasta: nada foi gravado; avisar o usuário' % p)
    os.makedirs(tmpdir, exist_ok=True)
    write_clean(lut, os.path.join(tmpdir, 'lut.cube'), kind, size, dom)
    lutf = '%s=file=lut.cube:interp=tetrahedral' % filt if kind == '3d' else '%s=file=lut.cube' % filt
    # Matriz explícita na entrada e na saída da LUT: sem isso o FFmpeg lê e grava em BT.601 e a cor desloca
    is_rgb = v.get('color_space') == 'gbr' or str(v.get('pix_fmt')).startswith(('gbr', 'rgb', 'bgr'))
    def entry(pre, rng):   # origem já em RGB entra direto: não há matriz a desfazer
        return '[0:v:0]format=gbrp,' if is_rgb else '[0:v:0]%sscale=in_color_matrix=bt709:in_range=%s,format=gbrp,' % (pre, rng)
    def build(pre, rng):
        head = entry(pre, rng)
        if a.intensidade < 1:
            return head + 'split[a][b];[b]%s[l];[a][l]blend=all_expr=A*(1-%g)+B*%g,' % (lutf, a.intensidade, a.intensidade)
        return head + '%s,' % lutf
    post = 'scale=w=trunc(iw/2)*2:h=trunc(ih/2)*2:out_color_matrix=bt709:out_range=tv,'
    aud = next((s for s in info['streams'] if s.get('codec_type') == 'audio'), None)
    w, h = int(v['width']), int(v['height'])
    dur = float(info['format'].get('duration') or 0)
    tags = [t for t in (v.get('color_space'), v.get('color_primaries'), v.get('color_transfer')) if t and t != 'unknown']
    notes = []
    if any(t.startswith('bt2020') or t in ('smpte2084', 'arib-std-b67') for t in tags):
        die('origem HDR ou BT.2020 (%s): converter para SDR antes da LUT (references/hdr.md)' % '/'.join(tags))
    # FFmpeg 7.1 ignores the output -color* options when the frames carry no tags
    SETPARAMS = 'setparams=range=tv:colorspace=bt709:color_primaries=bt709:color_trc=bt709'
    pre = ''
    if is_rgb:
        notes.append('origem em RGB: a LUT é aplicada direto, e a saída sai em BT.709')
    elif not tags and not (w >= 1280 or h > 576):
        pre = 'colorspace=all=bt709:iall=%s:fast=1,' % ('bt601-6-525' if h in (480, 486) else 'bt601-6-625')
        notes.append('origem SD sem marca: lida como BT.601 e convertida para BT.709 antes da LUT')
    elif tags and not all(t == 'bt709' for t in tags):
        # iall cobre a marca que falta (sem isso o filtro para em 'unknown'); as marcas presentes valem
        base = 'bt601-6-525' if v.get('color_space') == 'smpte170m' or h in (480, 486) else 'bt601-6-625'
        opts = ['iall=' + base]
        for key, opt in (('color_space', 'ispace'), ('color_primaries', 'iprimaries'), ('color_transfer', 'itrc')):
            if v.get(key) and v.get(key) != 'unknown':
                opts.append('%s=%s' % (opt, v[key]))
        pre = 'colorspace=all=bt709:%s:fast=1,' % ':'.join(opts)
        notes.append('origem marcada %s: convertida para BT.709 antes da LUT' % '/'.join(tags))
    elif not tags:
        notes.append('origem HD sem marca: lida como BT.709 (o que o player supõe) e marcada BT.709 na saída')
    if v.get('color_range') == 'pc' and not is_rgb:
        notes.append('origem em faixa cheia (pc): saída em faixa limitada (tv), com a conversão')
    rng = 'pc' if v.get('color_range') == 'pc' else 'tv'
    chain = build(pre, rng)

    # Teste de 1 quadro antes do render, com a cadeia real: primeiro sem a LUT (a origem e a conversão
    # passam?), depois com ela. Assim só a LUT é chamada de inválida.
    def one_frame(ch):
        return run(['ffmpeg', '-v', 'error', '-nostdin', '-i', src, '-frames:v', '1', '-filter_complex',
                    ch + post + 'format=yuv420p[v]', '-map', '[v]', '-f', 'null', '-'], cwd=tmpdir)
    rc, _, err = one_frame(entry(pre, rng))
    if rc != 0:
        die('a origem não passou pela conversão de cor (a LUT não chegou a ser usada): %s'
            % (err.strip().splitlines() or ['sem mensagem'])[-1][:200])
    rc, _, err = one_frame(chain)
    if rc != 0:
        print('LUT inválida: o FFmpeg recusou %s (nada foi renderizado)' % a.lut)
        print('  - ' + (err.strip().splitlines() or ['sem mensagem'])[-1][:200])
        sys.exit(3)
    print('LUT OK: %s %s com tamanho %d' % (os.path.basename(lut), kind.upper(), size))
    if a.so_conferir:
        return
    if not a.saida:
        die('falta a saída')
    out_f = os.path.abspath(a.saida)
    if out_f == src:
        die('a saída não pode ser a origem')
    if os.path.lexists(out_f):
        die('a saída já existe (use -2, -3...): %s' % a.saida)
    os.makedirs(os.path.dirname(out_f), exist_ok=True)

    if a.previa and min(w, h) > 720:
        # Prévia com o menor lado em 720 px (video-base), ainda em RGB
        # Expressão sobre a imagem já girada pelo FFmpeg: vale para vídeo em pé com marca de rotação
        chain += "scale='if(lte(iw,ih),720,-2)':'if(lte(iw,ih),-2,720)',"
        notes.append('prévia reduzida para o menor lado em 720 px')
    chain += post + 'format=yuv420p,' + SETPARAMS + '[v]'
    seg = ['-ss', '%.3f' % a.inicio, '-t', '5'] if a.previa else []
    if a.previa:
        dur = max(0.0, min(5.0, dur - a.inicio))
    ext = os.path.splitext(out_f)[1].lower()
    tmp = os.path.join(tmpdir, 'saida-%d%s' % (os.getpid(), ext))
    cmd = ['ffmpeg', '-nostdin', '-hide_banner', '-v', 'error', '-n'] + seg + ['-i', src, '-filter_complex', chain,
           '-map', '[v]', '-c:v', 'libx264', '-crf', '18', '-preset', 'medium', '-fps_mode', 'passthrough',
           '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv']
    if aud:
        abr = '160k' if aud.get('channels') == 1 else '192k'   # mono a 160k: a 192k, o AAC do FFmpeg 9.1 trava quando o som vem depois de silêncio
        cmd += ['-map', '0:a:0'] + (['-c:a', 'copy'] if aud.get('codec_name') in AUDIO_COPY else ['-c:a', 'aac', '-b:a', abr, '-ar', '48000'])
    cmd += ['-movflags', '+faststart', tmp]
    rc, _, err = run(cmd, cwd=tmpdir)
    if rc != 0:
        if os.path.exists(tmp):
            os.remove(tmp)
        die('ffmpeg falhou: %s' % err.strip()[-800:], 1)
    o = probe(tmp)
    ov = next(s for s in o['streams'] if s.get('codec_type') == 'video')
    odur = float(o['format'].get('duration') or 0)
    problems = []
    if abs(odur - dur) > 0.1:
        problems.append('duração %.3f s (esperado %.3f s)' % (odur, dur))
    if not all(ov.get(k) == 'bt709' for k in ('color_space', 'color_primaries', 'color_transfer')):
        problems.append('marcas de cor diferentes de bt709')
    # Mudança média de cor (0-255) num quadro do meio, para dizer ao usuário quanto a LUT mexeu
    t = (dur / 2) if dur else 0
    def frame(f, src_side=False):
        vf = 'scale=160:90' + (':in_color_matrix=bt709' if src_side and not tags and not pre else '')
        p = subprocess.run(['ffmpeg', '-v', 'error', '-ss', '%.3f' % t, '-i', f, '-frames:v', '1', '-vf', vf,
                            '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-'], stdout=subprocess.PIPE)
        return bytearray(p.stdout)
    fa = frame(tmp)
    fb = bytearray()
    if not a.previa:
        fb = frame(src, True)
    if len(fa) == len(fb) and fa:
        delta = sum(abs(x - y) for x, y in zip(fa, fb)) / float(len(fa))
        notes.append('mudança média de cor no quadro do meio: %.1f em 0-255' % delta)
    print('saída: %s (%s %dx%d, %.3f s)' % (a.saida, ov.get('codec_name'), ov.get('width'), ov.get('height'), odur))
    for n in notes:
        print('nota: ' + n)
    if problems:
        os.remove(tmp)
        for p in problems:
            print('PROBLEMA: ' + p)
        sys.exit(1)
    shutil.move(tmp, out_f)
    print('OK')


if __name__ == '__main__':
    main()
```
