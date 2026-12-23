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

Quando o ganho linear não cabe no pico pedido, o `loudnorm` volta sozinho ao modo dinâmico: a medição final mostra se o alvo foi atingido.

## `-ar 48000` depois do filtro

O `loudnorm` trabalha a 192 kHz e entrega 192 kHz (conferido no FFmpeg 6.1 em 2026-12-23: sem `-ar`, um WAV saiu com 192000 Hz). Sempre `-ar 48000` na saída, depois do `-af`.

## Saltos no tempo do áudio

No FFmpeg 6.1, a saída do `loudnorm` codificada em AAC num MP4 ganhou um salto de 0,116 s no tempo do áudio (de 7,104 s para 7,220 s num vídeo de 10 s): o áudio fica 0,1 s mais longo que o vídeo e sai de sincronia depois do salto (conferido em 2026-12-23; em WAV e em PCM no MOV o salto não aparece). `aresample=48000,asetpts=N/SR/TB+STARTPTS` logo depois do `loudnorm` refaz os tempos pela contagem de amostras e tira o salto. O script faz isso e confere, no arquivo final, o maior salto entre pacotes de áudio (até 0,005 s) e a duração do áudio contra a do vídeo (até 0,05 s).

## Script: normalização em duas passadas

Gravar em `.video-production-tmp/loudnorm_2pass.py`. Copia o vídeo (`-c:v copy`), codifica o áudio em AAC 192 kb/s a 48 kHz, refaz os tempos do áudio depois do `loudnorm` e confere a sincronia, grava num temporário e só troca de nome no fim, recusa sobrescrever e recusa a saída igual à origem. Se o pico depois do AAC passar de -1,0 dBTP, refaz uma vez mirando 0,5 dB mais baixo. `--filtros` acrescenta filtros antes do `loudnorm` (passa-alta, redução de ruído, compressor), que entram nas duas passadas.

```bash
python3 .video-production-tmp/loudnorm_2pass.py "aula.mp4" "edit/aula-instagram.mp4" --alvo -14
```

```python
# Uso: python3 loudnorm_2pass.py <vídeo> <saída> --alvo -14 [--pico -1.5] [--lra 11] [--faixa 0] [--filtros "highpass=f=80,afftdn"]
# Duas passadas do loudnorm (medir, depois aplicar em modo linear), -ar 48000 depois do filtro, vídeo copiado,
# áudio AAC; mede o arquivo final com ebur128=peak=true e confere o alvo (±1 LU) e o pico (≤ -1,0 dBTP).
import json, os, re, subprocess, sys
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
if os.path.exists(out): sys.exit('ERRO: %s já existe; escolher outro nome (-2, -3...)' % out)
if os.path.abspath(src) == os.path.abspath(out): sys.exit('ERRO: a saída não pode ser o arquivo de origem')
src_a = src if os.path.isabs(src) else os.path.join('.', src)  # nome com - ou : não vira opção nem protocolo
def run(cmd):
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return p.returncode, p.stderr.decode('utf-8', 'replace')
chain = (pre + ',' if pre else '')
rc, err = run(['ffmpeg', '-nostdin', '-hide_banner', '-nostats', '-i', src_a, '-map', '0:a:%d' % track,
               '-af', chain + 'loudnorm=I=%g:TP=%g:LRA=%g:print_format=json' % (target, peak, lra), '-f', 'null', '-'])
m = re.search(r'\{[^{}]*"input_i"[^{}]*\}', err)
if rc != 0 or not m: sys.exit('ERRO: a primeira passada falhou:\n' + err[-800:])
me = json.loads(m.group(0))
print('passada 1: %s LUFS, pico %s dBTP, LRA %s LU' % (me['input_i'], me['input_tp'], me['input_lra']))
if float(me['input_i']) < -70: sys.exit('ERRO: áudio sem som medível (%s LUFS); nada a normalizar' % me['input_i'])
def second(pk):
    ln = ('loudnorm=I=%g:TP=%g:LRA=%g:measured_I=%s:measured_TP=%s:measured_LRA=%s:measured_thresh=%s:offset=%s:linear=true'
          % (target, pk, lra, me['input_i'], me['input_tp'], me['input_lra'], me['input_thresh'], me['target_offset']))
    d = os.path.dirname(os.path.abspath(out)); os.makedirs(d, exist_ok=True)
    tmp = os.path.join(d, '.tmp-' + os.path.basename(out))
    if os.path.exists(tmp): os.remove(tmp)
    cmd = ['ffmpeg', '-nostdin', '-hide_banner', '-nostats', '-n', '-i', src_a, '-map', '0:v?', '-map', '0:a:%d' % track,
           '-c:v', 'copy', '-af', chain + ln + ',aresample=48000,asetpts=N/SR/TB+STARTPTS', '-ar', '48000', '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', tmp]
    rc, err = run(cmd)
    if rc != 0: sys.exit('ERRO: a segunda passada falhou:\n' + err[-800:])
    rc, err = run(['ffmpeg', '-nostdin', '-hide_banner', '-nostats', '-i', tmp, '-map', '0:a:0', '-af', 'ebur128=peak=true', '-f', 'null', '-'])
    summ = err[err.rfind('Summary:'):]
    i = float(re.search(r'I:\s*(-?[\d.]+) LUFS', summ).group(1)); tp = float(re.search(r'Peak:\s*(-?[\d.]+|-inf) dBFS', summ).group(1))
    return tmp, i, tp
tmp, i, tp = second(peak)
if tp > -1.0:  # o AAC passou do limite: mirar mais baixo uma vez
    print('pico de %.1f dBTP depois do AAC; refazendo com o pico mirado em %.1f' % (tp, peak - 0.5)); os.remove(tmp)
    tmp, i, tp = second(peak - 0.5)
def audio_gaps(f):  # o loudnorm entrega tempos com saltos; o asetpts acima refaz, e aqui se confere
    p = subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'a:0', '-show_entries', 'packet=pts_time,duration_time',
                        '-of', 'csv=p=0', f], stdout=subprocess.PIPE).stdout.decode().split()
    rows = [tuple(float(x) for x in r.split(',')[:2]) for r in p if r.count(',') >= 1 and 'N/A' not in r]
    return max((b[0] - a[0] - a[1] for a, b in zip(rows, rows[1:])), default=0.0)
def stream_dur(f, kind):
    p = subprocess.run(['ffprobe', '-v', 'error', '-select_streams', kind, '-show_entries', 'stream=duration', '-of', 'csv=p=0', f],
                       stdout=subprocess.PIPE).stdout.decode().split()
    return float(p[0]) if p and p[0] != 'N/A' else None
gap, da, dv = audio_gaps(tmp), stream_dur(tmp, 'a:0'), stream_dur(tmp, 'v:0')
os.replace(tmp, out)
sync = gap <= 0.005 and (dv is None or da is None or abs(da - dv) <= 0.05)
print('sincronia: maior salto no áudio %.3f s; áudio %s s, vídeo %s s' % (gap, da, dv))
ok = abs(i - target) <= 1.0 and tp <= -1.0 and sync
print('final (ebur128=peak=true): %.1f LUFS (alvo %g), pico %.1f dBTP (aceito até -1,0), 48000 Hz -> %s' % (i, target, tp, out))
print('OK' if ok else 'PROBLEMA: fora do alvo, do pico ou da sincronia; não entregar sem dizer ao usuário')
sys.exit(0 if ok else 1)
```

## Medir o arquivo final

Sempre no arquivo final, nunca na prévia nem no intermediário:

```bash
ffmpeg -nostdin -hide_banner -nostats -i "edit/aula-instagram.mp4" -map 0:a:0 -af ebur128=peak=true -f null - 2>&1 | sed -n '/Summary:/,$p'
```

Ler `I:` (loudness integrado, LUFS) e, em `True peak`, `Peak:` (dBTP). Conferir também `ffprobe -select_streams a -show_entries stream=sample_rate` = 48000. Dizer ao usuário os três números e o alvo do destino.
