# Loudness: alvos, duas passadas e medição

## Alvos por destino

Conferidos em 2026-12-23 (podcast: guia da Auphonic de 2020-06-09, com as recomendações do Google Assistant e o −3 LU do EBU Tech 3344 para mono duplicado).

| Destino | Loudness integrado | Pico verdadeiro |
|---|---|---|
| Redes (Instagram, TikTok, Reels, Shorts) e YouTube | -14 LUFS | mirado em -1,5 dBTP |
| Podcast estéreo | -16 LUFS | mirado em -1,5 dBTP |
| Podcast mono | -19 LUFS | mirado em -1,5 dBTP |
| TV e broadcast (EBU R128) | -23 LUFS | mirado em -1,5 dBTP |

O pico é **mirado** em -1,5 dBTP porque a codificação em AAC sobe o pico alguns décimos; o arquivo final é **aceito até -1,0 dBTP**, medido nele mesmo. O alvo do loudness tem tolerância de ±1 LU no arquivo final.

Destino que o usuário não disse: perguntar, ou usar -14 LUFS (redes) dizendo isso.

## Por que duas passadas

O `loudnorm` numa passada só trabalha no modo dinâmico: comprime e solta o volume ao longo do vídeo e erra o alvo nos primeiros segundos. Em duas passadas:

1. medir (`print_format=json`): `input_i`, `input_tp`, `input_lra`, `input_thresh` e `target_offset`;
2. aplicar com `measured_I`, `measured_TP`, `measured_LRA`, `measured_thresh`, `offset` e `linear=true` (ganho único, sem mexer na dinâmica).

O `loudnorm` volta sozinho ao modo dinâmico, sem erro, quando o ganho linear não cabe no pico pedido, quando o LRA medido passa do `LRA` pedido ou quando `measured_LRA` é 0 (o FFmpeg 6.1 lê 0 como "não medido": num tom constante do F4 isso deu modo dinâmico com todos os outros valores medidos, conferido em 2026-12-23). O script passa `measured_LRA` de pelo menos 0,1, sobe o `LRA` para acima do medido, lê o `Normalization Type` da segunda passada (`print_format=summary`) e avisa quando foi dinâmico: então a dinâmica foi comprimida, e isso vai para a resposta.

## `-ar 48000` depois do filtro

O `loudnorm` trabalha a 192 kHz e entrega 192 kHz (conferido no FFmpeg 6.1 em 2026-12-23: sem `-ar`, um WAV saiu com 192000 Hz). Sempre `-ar 48000` na saída, depois do `-af`.

## Saltos no tempo do áudio

No FFmpeg 6.1, a saída do `loudnorm` codificada em AAC num MP4 ganhou um salto de 0,116 s no tempo do áudio (de 7,104 s para 7,220 s num vídeo de 10 s): o áudio fica 0,1 s mais longo que o vídeo e sai de sincronia depois do salto (conferido em 2026-12-23; em WAV e em PCM no MOV o salto não aparece). `aresample=48000,asetpts=N/SR/TB+STARTPTS` logo depois do `loudnorm` refaz os tempos pela contagem de amostras e tira o salto. O script faz isso e confere, no arquivo final, o maior salto entre pacotes de áudio (até 0,005 s) e o começo e o fim do áudio em relação à imagem, que têm de ser os da origem (até 0,05 s).

## Script: normalização em duas passadas

Gravar em `.video-production-tmp/loudnorm_2pass.py`. Copia o vídeo e as legendas (`-c:v copy`, `-c:s copy`), codifica o áudio em AAC a 48 kHz (192 kb/s; mono, 160), refaz os tempos do áudio depois do `loudnorm` e confere taxa e sincronia, grava em `.video-production-tmp/` e só move para a saída quando tudo passa (reprovado, fica em `.video-production-tmp/<nome>.rejeitado`), recusa sobrescrever e recusa a saída igual à origem. Sem faixa de áudio, para com a mensagem. Com mais de uma faixa de áudio, só a faixa de `--faixa` entra na saída, e o script avisa (dizer ao usuário). Se o pico depois do AAC passar de -1,0 dBTP, refaz uma vez com o alvo do loudness baixado pelo excesso do pico (no modo linear o ganho é fixo, então mirar o pico mais baixo não muda nada); se o loudness sair do ±1 LU, o resultado é `PROBLEMA` e o usuário escolhe entre o loudness um pouco abaixo e um limitador. `--filtros` acrescenta filtros antes do `loudnorm` (passa-alta, redução de ruído, compressor), que entram nas duas passadas.

```bash
python3 -I .video-production-tmp/loudnorm_2pass.py "./aula.mp4" "edit/aula-instagram.mp4" --alvo -14
```

```python
# Uso: python3 -I loudnorm_2pass.py <vídeo> <saída> --alvo -14 [--pico -1.5] [--lra 11] [--faixa 0] [--filtros "highpass=f=80,afftdn"]
# Duas passadas do loudnorm (medir, depois aplicar em modo linear), -ar 48000 depois do filtro, tempos do áudio
# refeitos, vídeo e legendas copiados, áudio AAC; mede o arquivo final com ebur128=peak=true e confere o alvo
# (±1 LU), o pico (≤ -1,0 dBTP), a taxa (48000 Hz) e a sincronia. Reprovado: fica em .video-production-tmp/.
import json, math, os, re, shutil, subprocess, sys
def opt(name, default=None):
    if name in sys.argv:
        i = sys.argv.index(name)
        if i + 1 >= len(sys.argv): sys.exit('ERRO: %s pede um valor' % name)
        v = sys.argv[i + 1]; del sys.argv[i:i + 2]; return v
    return default
target, peak, lra = float(opt('--alvo', 'nan')), float(opt('--pico', '-1.5')), float(opt('--lra', '11'))
track, pre = int(opt('--faixa', '0')), opt('--filtros', '')
if target != target: sys.exit('ERRO: --alvo é obrigatório (-14 redes, -16/-19 podcast, -23 TV)')
src, out = sys.argv[1:3]
if os.path.lexists(out): sys.exit('ERRO: %s já existe; escolher outro nome (-2, -3...)' % out)
if os.path.abspath(src) == os.path.abspath(out): sys.exit('ERRO: a saída não pode ser o arquivo de origem')
src_a = src if os.path.isabs(src) else os.path.join('.', src)  # nome com - ou : não vira opção nem protocolo
def run(cmd):
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return p.returncode, p.stdout.decode('utf-8', 'replace'), p.stderr.decode('utf-8', 'replace')
def probe(f, sel, entries):
    return run(['ffprobe', '-v', 'error', '-select_streams', sel, '-show_entries', entries, '-of', 'csv=p=0', f])[1].split()
def streams(f, sel):  # em JSON: no MPEG-TS, a saída em csv repete cada faixa
    return json.loads(run(['ffprobe', '-v', 'error', '-select_streams', sel, '-show_entries', 'stream=codec_name,duration', '-of', 'json', f])[1] or '{}').get('streams', [])
n_audio = len(streams(src_a, 'a'))
if n_audio == 0: sys.exit('ERRO: o vídeo não tem faixa de áudio; nada a normalizar')
if track >= n_audio: sys.exit('ERRO: --faixa %d não existe (o vídeo tem %d faixa(s) de áudio)' % (track, n_audio))
if n_audio > 1: print('AVISO: o vídeo tem %d faixas de áudio; só a faixa %d entra na saída (dizer isso ao usuário)' % (n_audio, track))
def ends(f, sel):  # começo e fim da faixa pelos pacotes; None se faltar tempo em algum (AVI)
    rows = [r.split(',') for r in probe(f, sel, 'packet=pts_time,duration_time')]
    ts = [(float(r[0]), float(r[1]) if len(r) > 1 and r[1] not in ('', 'N/A') else 0.0) for r in rows if r[0] not in ('', 'N/A')]
    return (min(t for t, _ in ts), max(t + d for t, d in ts)) if ts and len(ts) == len(rows) else None
def offsets(f, a):  # quanto o som começa e termina depois da imagem
    v, s = ends(f, 'v:0'), ends(f, a)
    return (s[0] - v[0], s[1] - v[1]) if v and s else None
# Legenda: o MP4 só aceita texto como mov_text; legenda em imagem (PGS, DVD) fica de fora
subs, sub_maps, sub_codec = [s.get('codec_name') for s in streams(src_a, 's')], [], 'copy'
if os.path.splitext(out)[1].lower() in ('.mp4', '.mov', '.m4v'):
    sub_codec = 'mov_text'
    keep = [n for n, c in enumerate(subs) if c in ('mov_text', 'subrip', 'ass', 'ssa', 'webvtt', 'text')]
    if len(keep) < len(subs): print('AVISO: %d faixa(s) de legenda em imagem ficam de fora: o MP4 não aceita (dizer ao usuário)' % (len(subs) - len(keep)))
else: keep = range(len(subs))
for n in keep: sub_maps += ['-map', '0:s:%d' % n]
chain = (pre + ',' if pre else '')
rc, _, err = run(['ffmpeg', '-nostdin', '-hide_banner', '-nostats', '-i', src_a, '-map', '0:a:%d' % track,
                  '-af', chain + 'loudnorm=I=%g:TP=%g:LRA=%g:print_format=json' % (target, peak, lra), '-f', 'null', '-'])
# O FFmpeg imprime antes as etiquetas do vídeo, que podem imitar a medida: vale a última, e só números chegam ao filtro
m = re.findall(r'\{[^{}]*"input_i"[^{}]*\}', err)
if rc != 0 or not m: sys.exit('ERRO: a primeira passada falhou:\n' + err[-800:])
# Canais depois dos --filtros, lidos na saída da 1ª passada.
# mono a 160k: a 192k, o AAC do FFmpeg 9.1 trava quando o som vem depois de silêncio
pcm = re.findall(r'^\s*Stream #0:0\S*: Audio: pcm_\w+[^\n]*? Hz, ([^,\n]+)', err, re.M)
abr = '160k' if pcm and pcm[-1] in ('mono', '1 channels') else '192k'
try: me = {k: float(json.loads(m[-1])[k]) for k in ('input_i', 'input_tp', 'input_lra', 'input_thresh', 'target_offset')}
except (ValueError, KeyError, TypeError): sys.exit('ERRO: medida da primeira passada ilegível')
print('passada 1: %s LUFS, pico %s dBTP, LRA %s LU' % (me['input_i'], me['input_tp'], me['input_lra']))
if me['input_i'] < -70: sys.exit('ERRO: áudio sem som medível (%s LUFS); nada a normalizar' % me['input_i'])
if not all(math.isfinite(x) for x in me.values()): sys.exit('ERRO: medida da primeira passada sem valor finito')
lra = min(50.0, max(lra, math.ceil(me['input_lra']) + 1))  # LRA abaixo do medido força o modo dinâmico
# measured_LRA=0 conta como "não medido" e também força o dinâmico (FFmpeg 6.1): usar pelo menos 0,1
tmpdir = '.video-production-tmp'
if os.path.islink(tmpdir): sys.exit('ERRO: %s é um link para outra pasta: nada foi gravado; avisar o usuário' % tmpdir)
os.makedirs(tmpdir, exist_ok=True)
tmp = os.path.join(tmpdir, 'loudnorm-' + os.path.basename(out))
if os.path.abspath(tmp) == os.path.abspath(src): sys.exit('ERRO: nome temporário igual ao da origem')
def second(i_target):
    ln = ('loudnorm=I=%g:TP=%g:LRA=%g:measured_I=%.2f:measured_TP=%.2f:measured_LRA=%.2f:measured_thresh=%.2f:offset=%.2f'
          ':linear=true:print_format=summary' % (i_target, peak, lra, me['input_i'], me['input_tp'], max(me['input_lra'], 0.1),
                                                 me['input_thresh'], me['target_offset']))
    if os.path.lexists(tmp): os.remove(tmp)
    cmd = ['ffmpeg', '-nostdin', '-hide_banner', '-nostats', '-n', '-i', src_a, '-map', '0:v?', '-map', '0:a:%d' % track,
           *sub_maps, '-c:v', 'copy', '-c:s', sub_codec, '-af', chain + ln + ',aresample=48000,asetpts=N/SR/TB+STARTPTS',
           '-ar', '48000', '-c:a', 'aac', '-b:a', abr, '-movflags', '+faststart', tmp]
    rc, _, err = run(cmd)
    if rc != 0:
        if os.path.exists(tmp): os.remove(tmp)
        sys.exit('ERRO: a segunda passada falhou:\n' + err[-800:])
    mode = re.findall(r'Normalization Type:\s*(\w+)', err)
    rc, _, err = run(['ffmpeg', '-nostdin', '-hide_banner', '-nostats', '-i', tmp, '-map', '0:a:0', '-af', 'ebur128=peak=true', '-f', 'null', '-'])
    summ = err[err.rfind('Summary:'):]
    mi, mp = re.search(r'I:\s*(-?[\d.]+|-inf) LUFS', summ), re.search(r'Peak:\s*(-?[\d.]+|-inf) dBFS', summ)
    if not (mi and mp): sys.exit('ERRO: não foi possível medir o arquivo final:\n' + err[-500:])
    return float(mi.group(1)), float(mp.group(1)), (mode[-1] if mode else '?')
i, tp, mode = second(target)
if tp > -1.0:  # o modo linear aplica um ganho fixo: baixar o alvo pelo excesso do pico, uma vez
    over = tp - peak
    print('pico de %.1f dBTP depois do AAC; refazendo com o alvo %.1f LUFS (%.1f dB abaixo)' % (tp, target - over, over))
    i, tp, mode = second(target - over)
if mode.lower() != 'linear':
    print('AVISO: o loudnorm usou o modo %s (o ganho linear não coube no pico): a dinâmica foi comprimida; dizer isso ao usuário' % mode)
gaps = [r.split(',') for r in probe(tmp, 'a:0', 'packet=pts_time,duration_time') if r.count(',') >= 1 and 'N/A' not in r]
rows = [(float(a), float(b)) for a, b in (g[:2] for g in gaps)]
gap = max((b[0] - a[0] - a[1] for a, b in zip(rows, rows[1:])), default=0.0)
rate = (probe(tmp, 'a:0', 'stream=sample_rate') or ['0'])[0]
da, dv = (probe(tmp, 'a:0', 'stream=duration') or ['N/A'])[0], (probe(tmp, 'v:0', 'stream=duration') or ['N/A'])[0]
o0, o1 = offsets(src_a, 'a:%d' % track), offsets(tmp, 'a:0')   # a origem pode já ter som mais curto ou atrasado: só não pode mudar
if o0 and o1: sync = all(abs(x - y) <= 0.05 for x, y in zip(o0, o1))
else:   # sem tempo em todo pacote: vale a duração de cada faixa, igual entre si ou com a diferença da origem
    s0 = [(streams(src_a, x) or [{}])[0].get('duration') for x in ('a:%d' % track, 'v:0')]
    d0 = float(s0[0]) - float(s0[1]) if all(s0) else 0.0
    sync = 'N/A' in (da, dv) or min(abs(float(da) - float(dv)), abs(float(da) - float(dv) - d0)) <= 0.05
sync = sync and gap <= 0.005
if o0 and abs(o0[1]) > 0.1: print('AVISO: na origem o som termina %.2f s %s da imagem; ficou assim (dizer ao usuário)' % (abs(o0[1]), 'antes' if o0[1] < 0 else 'depois'))
ok = abs(i - target) <= 1.0 and tp <= -1.0 and rate == '48000' and sync
print('sincronia: maior salto no áudio %.3f s; áudio %s s, vídeo %s s' % (gap, da, dv))
print('final (ebur128=peak=true): %.1f LUFS (alvo %g), pico %.1f dBTP (aceito até -1,0), %s Hz, modo %s' % (i, target, tp, rate, mode))
if ok:
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True); shutil.move(tmp, out)
    print('OK -> ' + out)
else:
    rej = os.path.join(tmpdir, os.path.basename(out) + '.rejeitado'); shutil.move(tmp, rej)
    print('PROBLEMA: fora do alvo, do pico, da taxa ou da sincronia; arquivo em %s, não entregar sem dizer ao usuário' % rej)
sys.exit(0 if ok else 1)
```

## Medir o arquivo final

Sempre no arquivo final, nunca na prévia nem no intermediário:

```bash
ffmpeg -nostdin -hide_banner -nostats -i "edit/aula-instagram.mp4" -map 0:a:0 -af ebur128=peak=true -f null - 2>&1 | sed -n '/Summary:/,$p'
```

Ler `I:` (loudness integrado, LUFS) e, em `True peak`, `Peak:` (dBTP). Conferir também `ffprobe -select_streams a -show_entries stream=sample_rate` = 48000. Dizer ao usuário os três números e o alvo do destino.
