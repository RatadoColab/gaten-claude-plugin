# Montagem com muitos cortes, junções, jump cut, J-cut e L-cut

## Por que nunca juntar pedaços AAC com `-c copy`

Cada arquivo AAC começa com um atraso do codificador (cerca de 1.024 amostras, 21 ms a 48 kHz) e termina num quadro de áudio incompleto. Juntados com `-c copy` pelo concat demuxer, esses pedaços somam um pequeno buraco ou sobreposição em cada junção: ouve-se um estalo, e o áudio escorrega em relação ao vídeo a cada corte (com 25 cortes, mais de meio segundo). Por isso a montagem é feita de uma vez:

- **um único filtergraph** com `trim`/`atrim` + `afade` + `concat` (padrão); ou
- **intermediários com áudio PCM** (`-c:a pcm_s16le`, em `.mkv` ou `.mov`), juntados e recodificados para AAC uma única vez no fim.

`-c copy` só vale para corte simples sem fades (no keyframe, avisando a imprecisão) e para juntar arquivos inteiros com parâmetros idênticos.

## Script: EDL → vídeo (prévia e final)

Gravar em `.video-production-tmp/render_edl.py`. Prévia (menor lado em 720 px): `python3 -I .video-production-tmp/render_edl.py "edit/aula.edl.json" "edit/aula-sem-silencio-previa.mp4" --previa`. Final: o mesmo sem `--previa`, com o nome final. O script recusa sobrescrever um arquivo que já existe, apaga a saída se o FFmpeg falhar (para não sobrar arquivo pela metade) e deixa as dimensões pares (`yuv420p` exige).

```python
# Uso: python3 -I render_edl.py <edl.json> <saída.mp4> [--previa]
import json, os, subprocess, sys
edl_path, out = sys.argv[1], os.path.abspath(sys.argv[2])
previa = '--previa' in sys.argv[3:]
if os.path.lexists(out):
    sys.exit('já existe: %s (escolha outro nome, -2, -3...)' % out)
edl = json.load(open(edl_path, encoding='utf-8'))
base = os.path.dirname(os.path.dirname(os.path.abspath(edl_path)))  # para caminho relativo
nomes = list(edl['sources'])
cmd, info, rgb, taxas = ['ffmpeg', '-nostdin', '-hide_banner', '-n'], {}, {}, {}
for k in nomes:
    src = os.path.join(base, edl['sources'][k])   # caminho absoluto fica como está
    cmd += ['-i', src]
    p = json.loads(subprocess.run(['ffprobe', '-v', 'error', '-of', 'json', '-show_entries',
                                   'format=start_time:stream=codec_type,avg_frame_rate,r_frame_rate,start_time,channels,pix_fmt,color_space,'
                                   'color_transfer:stream_disposition=attached_pic',
                                   src], capture_output=True, text=True).stdout or '{}')
    vids = [s for s in p.get('streams', []) if s['codec_type'] == 'video'
            and not s.get('disposition', {}).get('attached_pic')]
    if not vids:
        sys.exit('sem faixa de vídeo: %s' % src)
    taxa = vids[0]['avg_frame_rate'] if vids[0]['avg_frame_rate'] != '0/0' else vids[0]['r_frame_rate']
    n, d = taxa.split('/'); taxas[k] = taxa
    if vids[0].get('color_transfer') in ('smpte2084', 'arib-std-b67'):
        sys.exit('%s é HDR: converter antes para SDR com a skill color (hdr.md); aqui viraria 8 bits com marca de HDR' % src)
    rgb[k] = vids[0].get('color_space') == 'gbr' or str(vids[0].get('pix_fmt')).startswith(('gbr', 'rgb', 'bgr'))
    info[k] = (int(n) / int(d), max(0.0, float(vids[0].get('start_time') or 0) - float(p.get('format', {}).get('start_time') or 0)),
               next((s.get('channels') or 2 for s in p['streams'] if s['codec_type'] == 'audio'), 0))
audio = all(v[2] for v in info.values())
partes, pares, F = [], '', 0.03
for i, r in enumerate(edl['ranges']):
    k = r['source']; j = nomes.index(k); a, b = float(r['start']), float(r['end'])
    fps, v0, _ = info[k]
    cor = 'scale=out_color_matrix=bt709:out_range=tv,format=yuv444p,' if rgb[k] else ''
    if v0 > 0.04:   # a imagem começa mesmo depois do som (o AAC em MKV já dá uns 0,02 s): o primeiro quadro cobre a falta
        cor, v0 = 'fps=%s:start_time=0,' % taxas[k] + cor, 0.0
    va = v0 + (round((a - v0) * fps) - 0.5) / fps   # meio quadro antes: pega o quadro inteiro
    vb = v0 + (round((b - v0) * fps) - 0.5) / fps
    partes.append('[%d:v]%strim=start=%.6f:end=%.6f,setpts=PTS-STARTPTS[v%d]' % (j, cor, max(va, 0), vb, i))
    pares += '[v%d]' % i
    if audio:
        fade = min(F, (b - a) / 2)
        partes.append('[%d:a]aresample=48000:async=1:first_pts=0,atrim=start=%.6f:end=%.6f,asetpts=PTS-STARTPTS,afade=t=in:d=%.3f,'
                      'afade=t=out:st=%.6f:d=%.3f[a%d]' % (j, a, b, fade, b - a - fade, fade, i))
        pares += '[a%d]' % i
escala = ",scale='if(gt(iw,ih),-2,720)':'if(gt(iw,ih),720,-2)'" if previa else ''
g = ';'.join(partes) + ';%sconcat=n=%d:v=1:a=%d[vc]%s;[vc]scale=trunc(iw/2)*2:trunc(ih/2)*2,format=yuv420p%s%s[v]' % (
    pares, len(edl['ranges']), 1 if audio else 0, '[a]' if audio else '', escala,
    ',setparams=range=tv:colorspace=bt709:color_primaries=bt709:color_trc=bt709' if all(rgb.values()) else '')
cmd += ['-filter_complex', g, '-map', '[v]', '-c:v', 'libx264', '-crf', '20']
# O som sai com os canais do primeiro trecho; mono a 160k: a 192k, o AAC do FFmpeg 9.1 trava quando o som vem depois de silêncio
kbps = 160 if info[edl['ranges'][0]['source']][2] == 1 else max(192, 64 * max(v[2] for v in info.values()))
cmd += ['-map', '[a]', '-c:a', 'aac', '-b:a', '%dk' % kbps, '-ar', '48000'] if audio else []
if all(rgb.values()):   # RGB convertido: a marca diz com que matriz
    cmd += ['-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709']
cmd += ['-movflags', '+faststart', out]
rc = subprocess.run(cmd).returncode
if rc != 0 and os.path.exists(out):
    os.remove(out)                            # não deixa arquivo pela metade
sys.exit(rc)
```

O que ele faz, para quem montar à mão:

- vídeo de cada trecho com `trim=start=..:end=..` em tempos alinhados ao quadro (meio quadro antes do quadro do corte, contado a partir do `start_time` da faixa de vídeo, para não errar quando o vídeo não começa em 0) e `setpts=PTS-STARTPTS`;
- áudio com `atrim=start=..:end=..` (tempo exato), `asetpts=PTS-STARTPTS` e `afade` de entrada e de saída de 30 ms (menos, se o trecho for muito curto);
- todos os trechos num único `concat` (`v=1:a=1`; sem faixa de áudio, `v=1:a=0`, como num corte por cena de uma gravação de tela muda);
- ignora capa embutida (`attached_pic`) e usa `r_frame_rate` quando a taxa média vem `0/0`;
- áudio em AAC a 192 kbps (64 kbps por canal acima de estéreo) ou, em mono, a 160 kbps, porque a 192 o FFmpeg 9.1 trava com som mono depois de silêncio (conferido em 2027-01-01): sem `-b:a`, um som mono sai a 69 kbps, e num tom que para de repente o codificador subiu o nível 4 dB nos últimos 30 ms (conferido em 2026-12-25);
- os argumentos vão em lista para o FFmpeg (nada passa pelo shell, então espaço, acento, apóstrofo e dois-pontos no nome não precisam de escape).

Origem VFR: normalizar para CFR antes (regra da `video-base`); o script usa a taxa declarada do vídeo, que só é confiável num CFR. Mais de uma origem: igualar resolução, fps, `pix_fmt` e áudio antes, ou o `concat` falha.

Sem Python, montar o mesmo filtergraph num arquivo de texto e passar com `-filter_complex_script arquivo.txt` (conferir em `ffmpeg -h full` se a opção existe na versão instalada).

## Juntar arquivos inteiros

**concat demuxer** (mesmos parâmetros em todos os arquivos, sem recodificar). Lista em `.video-production-tmp/lista.txt`, um arquivo por linha; apóstrofo no nome vira `'\''`:

```
file '/projeto/parte 1.mp4'
file '/projeto/aula d'\''água.mp4'
```

`ffmpeg -n -f concat -safe 0 -i ".video-production-tmp/lista.txt" -c copy "edit/aula-junta.mp4"`. Conferir antes com `ffprobe` que codec, resolução, fps, `pix_fmt`, taxa de amostragem, canais e timebase são iguais.

**filtro `concat`** (parâmetros diferentes): igualar cada entrada no próprio filtergraph (`scale` + `pad` ou `crop`, `fps`, `format=yuv420p`, `aresample=48000`, `aformat=channel_layouts=stereo`) e juntar com `concat=n=2:v=1:a=1`.

## Ver os keyframes

Para avisar o usuário de quanto um corte com `-c copy` vai escorregar:

```bash
ffprobe -v error -select_streams v:0 -show_entries packet=pts_time,flags -of csv=p=0 "aula.mp4" | grep K
```

O corte com `-c copy` começa no keyframe anterior ao ponto pedido.

## Jump cut

Remover silêncio ou erro num plano fixo de uma pessoa falando gera jump cut: a pessoa "pula" de posição na junção. É esperado; dizer isso no plano. Para disfarçar, só se o usuário pedir:

- **zoom alternado:** a cada trecho, alternar entre o quadro inteiro e um zoom de 5 a 10% no rosto (`crop=iw/1.08:ih/1.08,scale=<largura>:<altura>` nos trechos pares), sempre voltando ao tamanho de saída;
- **cobertura (B-roll):** pôr outra imagem por cima da junção (`overlay` com `enable='between(t,T1,T2)'`), mantendo o áudio contínuo.

## J-cut e L-cut

Na junção entre o trecho A e o trecho B, áudio e vídeo mudam em momentos diferentes:

- **J-cut:** o áudio de B entra antes da imagem de B. O vídeo de A vai até o ponto de corte T; o áudio de A termina em T − d e o de B começa d segundos antes do seu início.
- **L-cut:** o áudio de A continua por baixo da imagem de B. O vídeo troca em T; o áudio de A segue até T + d.

As duas faixas precisam somar a mesma duração. Forma simples: cortar vídeo e áudio separadamente, juntar os vídeos com `concat` (v=1:a=0) e os áudios com `acrossfade` curto (0,1 a 0,3 s) no ponto deslocado:

```
[0:v]trim=0:10,setpts=PTS-STARTPTS[va];[0:v]trim=20:30,setpts=PTS-STARTPTS[vb];
[va][vb]concat=n=2:v=1:a=0[v];
[0:a]atrim=0:9.5,asetpts=PTS-STARTPTS[aa];[0:a]atrim=19.3:30,asetpts=PTS-STARTPTS[ab];
[aa][ab]acrossfade=d=0.2[a]
```

Neste exemplo de J-cut, a imagem de A vai até 10 s e a de B começa em 20 s da origem; o áudio de A para em 9,5 s e o de B começa em 19,3 s, de modo que a voz de B entra meio segundo antes da imagem de B. As durações batem: vídeo 10 + 10 = 20 s; áudio 9,5 + 10,7 − 0,2 (cruzamento) = 20 s. Para um L-cut, inverter: o áudio de A vai além de 10 s e o de B começa depois de 20 s. Conferir sempre com `ffprobe` que a diferença entre áudio e vídeo fica abaixo de 40 ms.
