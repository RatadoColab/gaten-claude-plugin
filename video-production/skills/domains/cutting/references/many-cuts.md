# Montagem com muitos cortes, junções, jump cut, J-cut e L-cut

## Por que nunca juntar pedaços AAC com `-c copy`

Cada arquivo AAC começa com um atraso do codificador (cerca de 1.024 amostras, 21 ms a 48 kHz) e termina num quadro de áudio incompleto. Juntados com `-c copy` pelo concat demuxer, esses pedaços somam um pequeno buraco ou sobreposição em cada junção: ouve-se um estalo, e o áudio escorrega em relação ao vídeo a cada corte (com 25 cortes, mais de meio segundo). Por isso a montagem é feita de uma vez:

- **um único filtergraph** com `trim`/`atrim` + `afade` + `concat` (padrão); ou
- **intermediários com áudio PCM** (`-c:a pcm_s16le`, em `.mkv` ou `.mov`), juntados e recodificados para AAC uma única vez no fim.

`-c copy` só vale para corte simples sem fades (no keyframe, avisando a imprecisão) e para juntar arquivos inteiros com parâmetros idênticos.

## Script: EDL → vídeo (prévia e final)

Gravar em `.video-production-tmp/render_edl.py`. Prévia (menor lado em 720 px): `python3 .video-production-tmp/render_edl.py "edit/aula.edl.json" "edit/aula-sem-silencio-previa.mp4" --previa`. Final: o mesmo sem `--previa`, com o nome final. O script recusa sobrescrever um arquivo que já existe.

```python
# Uso: python3 render_edl.py <edl.json> <saída.mp4> [--previa]
import json, os, subprocess, sys
edl_path, out = sys.argv[1], sys.argv[2]
previa = '--previa' in sys.argv[3:]
if os.path.exists(out):
    sys.exit('já existe: %s (escolha outro nome, -2, -3...)' % out)
edl = json.load(open(edl_path, encoding='utf-8'))
base = os.path.dirname(os.path.dirname(os.path.abspath(edl_path)))  # pasta do vídeo
nomes = list(edl['sources'])
cmd = ['ffmpeg', '-nostdin', '-hide_banner', '-n']
fps = {}
for k in nomes:
    src = os.path.join(base, edl['sources'][k])
    cmd += ['-i', src]
    r = subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'v:0', '-show_entries',
                        'stream=avg_frame_rate', '-of', 'csv=p=0', src], capture_output=True, text=True)
    n, d = r.stdout.strip().split('/')
    fps[k] = int(n) / int(d)
partes, pares, F = [], '', 0.03
for i, r in enumerate(edl['ranges']):
    k = r['source']; j = nomes.index(k); a, b = float(r['start']), float(r['end'])
    fa, fb = round(a * fps[k]), round(b * fps[k])
    fade = min(F, (b - a) / 2)
    partes.append('[%d:v]trim=start_frame=%d:end_frame=%d,setpts=PTS-STARTPTS[v%d]' % (j, fa, fb, i))
    partes.append('[%d:a]atrim=start=%.6f:end=%.6f,asetpts=PTS-STARTPTS,afade=t=in:d=%.3f,'
                  'afade=t=out:st=%.6f:d=%.3f[a%d]' % (j, a, b, fade, b - a - fade, fade, i))
    pares += '[v%d][a%d]' % (i, i)
escala = ",scale='if(gt(iw,ih),-2,720)':'if(gt(iw,ih),720,-2)'" if previa else ''
g = ';'.join(partes) + ';%sconcat=n=%d:v=1:a=1[vc][a];[vc]format=yuv420p%s[v]' % (pares, len(edl['ranges']), escala)
cmd += ['-filter_complex', g, '-map', '[v]', '-map', '[a]', '-c:v', 'libx264', '-crf', '20',
        '-c:a', 'aac', '-ar', '48000', '-movflags', '+faststart', out]
sys.exit(subprocess.run(cmd).returncode)
```

O que ele faz, para quem montar à mão:

- vídeo de cada trecho com `trim=start_frame=..:end_frame=..` (quadros inteiros) e `setpts=PTS-STARTPTS`;
- áudio com `atrim=start=..:end=..` (tempo exato), `asetpts=PTS-STARTPTS` e `afade` de entrada e de saída de 30 ms (menos, se o trecho for muito curto);
- todos os pares `[vN][aN]` num único `concat=n=N:v=1:a=1`;
- os argumentos vão em lista para o FFmpeg (nada passa pelo shell, então espaço, acento, apóstrofo e dois-pontos no nome não precisam de escape).

Origem VFR: normalizar para CFR antes (regra da `video-base`); o script usa a taxa média do vídeo. Mais de uma origem: igualar resolução, fps, `pix_fmt` e áudio antes, ou o `concat` falha.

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
