# Remoção de silêncio — scripts e casos

Valores padrão (D-14 da spec do plugin): `silencedetect=noise=-35dB:d=0.5`, respiro de 0,15 s (0,10 s depois da fala que termina e 0,05 s antes da fala que volta), pausas menores que 0,50 s intactas e `afade` de 30 ms em cada junção. O usuário pode pedir outros valores (limiar, duração mínima, respiro); dizer no plano quais foram usados.

## Como ler o `silencedetect`

O filtro escreve no log (saída de erro), uma linha por evento:

```
[silencedetect @ 0x...] silence_start: 4.49
[silencedetect @ 0x...] silence_end: 4.99002 | silence_duration: 0.500021
```

- `silence_start` sem `silence_end` depois: o silêncio vai até o fim do arquivo.
- `silence_start` negativo ou zero: o arquivo começa em silêncio.
- Uma pausa de exatamente 0,50 s é detectada com `d=0.5`; uma de 0,49 s não aparece.
- O nível é medido na faixa de áudio escolhida (`-map 0:a:0`); com mais de uma faixa, perguntar qual é a da fala.

## Script: pausas → EDL

Gravar em `.video-production-tmp/silence_edl.py` (pasta de trabalho, apagada no fim) e rodar com `python3 .video-production-tmp/silence_edl.py "aula.mp4" > "edit/aula.edl.json"`. Os trechos saem em quadros inteiros (o mesmo número de quadros no vídeo e no áudio). O lado da fala que volta é arredondado para trás, para nunca sobrar menos de 0,05 s antes dela (a 30 fps, de 0,05 a 0,083 s); o lado da fala que termina se ajusta para o respiro total ficar a até meio quadro de 0,15 s (a 30 fps, entre 0,133 s e 0,167 s).

```python
# Uso: python3 silence_edl.py <vídeo> [ruído=-35dB] [mínimo=0.5]  -> EDL em JSON na saída padrão
import json, math, os, re, subprocess, sys
src = sys.argv[1]
ruido = sys.argv[2] if len(sys.argv) > 2 else '-35dB'
minimo = float(sys.argv[3]) if len(sys.argv) > 3 else 0.5
ANTES, DEPOIS = 0.05, 0.10   # respiro: 0,05 s antes da fala que volta, 0,10 s depois da que termina
log = subprocess.run(['ffmpeg', '-hide_banner', '-nostdin', '-i', src, '-map', '0:a:0', '-af',
                      'silencedetect=noise=%s:d=%s' % (ruido, minimo), '-f', 'null', '-'],
                     capture_output=True, text=True).stderr
info = json.loads(subprocess.run(['ffprobe', '-v', 'error', '-of', 'json', '-show_entries',
                                  'format=duration:stream=codec_type,avg_frame_rate', src],
                                 capture_output=True, text=True).stdout)
dur = float(info['format']['duration'])
n, d = [s for s in info['streams'] if s['codec_type'] == 'video'][0]['avg_frame_rate'].split('/')
fps = int(n) / int(d)
ini = [max(0.0, float(x)) for x in re.findall(r'silence_start: (-?[\d.]+)', log)]
fim = [float(x) for x in re.findall(r'silence_end: ([\d.]+)', log)] + [dur]
cortes = []                                       # trechos em quadros inteiros
for s, e in zip(ini, fim):
    if e >= dur - 0.01:                           # pausa no fim: corta até o fim
        a = 0.0 if s <= 0.01 else math.ceil((s + DEPOIS) * fps - 1e-6) / fps
        cortes.append((a, dur)); continue
    fb = math.floor((e - ANTES) * fps + 1e-6)     # pelo menos 0,05 s antes da fala que volta
    if s <= 0.01:                                 # pausa no começo: corta desde 0
        cortes.append((0.0, fb / fps)); continue
    fa = fb - round((e - s - ANTES - DEPOIS) * fps)   # respiro total a até meio quadro de 0,15 s
    cortes.append((fa / fps, fb / fps))
ranges, t = [], 0.0
for a, b in cortes:
    if a - t > 0.001:
        ranges.append({'source': 'v', 'start': round(t, 6), 'end': round(a, 6), 'reason': 'fala'})
    t = b
if dur - t > 0.001:
    ranges.append({'source': 'v', 'start': round(t, 6), 'end': round(dur, 6), 'reason': 'fala'})
total = round(sum(r['end'] - r['start'] for r in ranges), 3)
json.dump({'sources': {'v': os.path.basename(src)}, 'ranges': ranges, 'total_duration_s': total,
           'pausas_encurtadas': len(cortes)}, sys.stdout, ensure_ascii=False, indent=1)
```

Sem Python: ler as linhas do `silencedetect`, fazer a mesma conta à mão (para cada pausa, cortar até o quadro que fica pelo menos 0,05 s antes de `silence_end` e começar o corte o número de quadros antes que deixa o respiro total mais perto de 0,15 s) e escrever a EDL e o filtergraph diretamente.

O vídeo precisa ter fps constante (CFR). Origem VFR: normalizar antes para um intermediário CFR (regra da `video-base`) e detectar as pausas no intermediário.

## Depois da EDL

1. Ler `ranges`, `total_duration_s` e `pausas_encurtadas`. Dizer ao usuário quantas pausas serão encurtadas e a duração final prevista (por exemplo: "1 pausa de 2,0 s vira 0,15 s; o vídeo passa de 10,0 s para 8,13 s").
2. Prévia e final com o script de montagem (`references/many-cuts.md`): `edit/aula-sem-silencio-previa.mp4` e `edit/aula-sem-silencio.mp4`.
3. Conferir no final: duração (`ffprobe`) igual a `total_duration_s` ± 1 quadro; pausas com `silencedetect=noise=-35dB:d=0.1`, cada pausa encurtada com 0,15 s ± 0,02 s e as menores que 0,50 s com a duração original; diferença entre áudio e vídeo de no máximo 40 ms.

## Casos que não geram arquivo

| Situação | Como saber | O que dizer |
|---|---|---|
| Vídeo só de silêncio | `ranges` vazio, ou soma menor que 0,5 s; o `silencedetect` cobre o arquivo inteiro | "O vídeo inteiro é silêncio (nenhum som acima de −35 dB): removendo os silêncios não sobraria conteúdo. Não gerei nenhum arquivo." Pico `-inf` ou perto de −90 dB (`volumedetect`) é silêncio digital: baixar o limiar não adianta. Pico entre −60 e −35 dB: oferecer um limiar mais baixo, porque pode haver fala baixa. |
| Nenhuma pausa de 0,50 s ou mais | `pausas_encurtadas` igual a 0 | Dizer que não há pausa longa para remover; oferecer outro valor mínimo. |
| Sem faixa de áudio | `ffprobe` sem `codec_type=audio` | A remoção de silêncio não se aplica; oferecer corte por cena (`scdet`). |

Nesses casos não há prévia, não há vídeo em `edit/` e o plano não segue para o render.

## auto-editor (opcional)

Usar só se já estiver instalado (`command -v auto-editor`) e o usuário preferir; nunca instalar sem aprovação. Saída sempre explícita em `edit/` (`-o "edit/aula-sem-silencio.mp4"`). As opções de limiar e margem mudaram entre versões: conferir com `auto-editor --help` e ajustar para os mesmos valores (−35 dB, pausa mínima de 0,5 s, margem de 0,10 s depois da fala e 0,05 s antes). Depois, a mesma verificação do final. Na dúvida, o caminho do FFmpeg acima dá os valores exatos.
