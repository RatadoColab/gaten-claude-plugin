# Remoção de silêncio — scripts e casos

Valores padrão (D-14 da spec do plugin): `silencedetect=noise=-35dB:d=0.5`, respiro de 0,15 s (cerca de 0,10 s depois da fala que termina e pelo menos 0,05 s antes da fala que volta), pausas menores que 0,50 s intactas e `afade` de 30 ms em cada junção. O respiro (as constantes `ANTES` e `DEPOIS` do script) é fixo; para outro respiro, mudar as duas constantes e dizer isso no plano. O usuário pode pedir outros valores (limiar, duração mínima, respiro); dizer no plano quais foram usados.

## Como ler o `silencedetect`

O filtro escreve no log (saída de erro), uma linha por evento:

```
[silencedetect @ 0x...] silence_start: 4.49
[silencedetect @ 0x...] silence_end: 4.99002 | silence_duration: 0.500021
```

- `silence_start` sem `silence_end` depois: o silêncio vai até o fim do arquivo.
- `silence_start` negativo ou zero: o arquivo começa em silêncio.
- Números muito pequenos saem em notação científica (`2.08333e-05`) e, acima de 10.000 s (2h47), com uma casa decimal só: o script lê os dois casos, mas num vídeo dessa duração o respiro pode variar 0,05 s.
- Uma pausa de exatamente 0,50 s é detectada com `d=0.5`; uma de 0,49 s não aparece.
- Zumbido grave constante (60 Hz da rede elétrica) acima de −35 dB esconde todas as pausas. Quando não acha nenhuma, o script mede de novo com dois `highpass=f=120` e, se ainda não achar, com dois `highpass=f=200` (zumbido de 120 Hz), só na detecção: o som do vídeo não muda. Ele avisa na última linha e grava na EDL a frequência usada (`medida_sem_graves`: 120 ou 200; 0 é o som inteiro). Zumbido agudo (180 Hz ou mais forte que o normal) e chiado continuam escondendo as pausas.
- O script não distingue zumbido de **música**: um trecho só com baixo ou bumbo também passa por pausa, e cortar ali faz a música pular. Com o aviso, dizer no plano os tempos das pausas e que o som grave pode ser zumbido ou música; com música no vídeo, só cortar se o usuário confirmar esses tempos.
- **Ruído de fundo alto** (ventilador, sala cheia): o ruído passa de −35 dB e nenhuma pausa aparece, ou só algumas. O `silencedetect` compara cada amostra, então o limiar vem do **pico** das pausas, não do nível médio (seção "Ruído de fundo alto", abaixo).
- **Ruído que esconde só parte das pausas**: o script acha algumas, mede de novo sem os graves e, se assim aparecer mais de 1 s de pausa além, imprime `AVISO: ruído de fundo esconde...`. Essa EDL não serve: medir o limiar ("Ruído de fundo alto", abaixo) e refazer. Dizer ao usuário o que foi achado.
- **Trecho curto entre duas pausas** (uma batida, um clique): com as duas cortadas, a imagem do trecho aparece por alguns quadros e pisca. Nenhum trecho fica com menos de 0,5 s: o maior corte vizinho encolhe o que falta, e essa pausa sai com mais de 0,15 s. O script diz quantos na linha `nota:`. Resto de menos de 0,2 s no começo ou no fim do arquivo sai com a pausa.
- **Cena mostrada em silêncio** (o apresentador mostra um objeto sem falar): para o script, é pausa. Com a transcrição ou os quadros indicando isso, dizer no plano quais pausas têm ação na imagem e oferecer mantê-las.
- O nível é medido na faixa de áudio escolhida (`-map 0:a:0`); com mais de uma faixa, perguntar qual é a da fala.

## Ruído de fundo alto

Medir o pico de cada meio segundo (24.000 amostras a 48 kHz), sem reamostrar, porque isso muda o pico:

```bash
ffmpeg -hide_banner -nostdin -v error -i "./aula.mp4" -map 0:a:0 -af \
  "asetnsamples=n=24000,astats=metadata=1:reset=1,ametadata=mode=print:key=lavfi.astats.Overall.Peak_level:file=-" \
  -f null - | grep -o 'Peak_level=[-0-9.inf]*'
```

- As janelas de pausa formam um grupo de picos baixos e parecidos; as de fala ficam acima. O limiar é o maior pico do grupo das pausas mais 2 dB, passado ao script: `silence_edl.py aula.mp4 saída.edl.json -18dB`.
- Pico da fala a menos de 6 dB do limiar: não dá para separar pelo nível. Oferecer a limpeza da `audio` numa cópia só para medir, ou cortar pela transcrição.
- Dizer no plano o limiar usado e que o respiro pode passar de 0,15 s, porque o ruído esconde onde a fala acaba. Conferir 2 ou 3 pausas achadas antes de propor o corte.

## Script: pausas → EDL

Gravar em `.video-production-tmp/silence_edl.py` (pasta de trabalho, apagada no fim) e rodar com `python3 -I .video-production-tmp/silence_edl.py "aula.mp4" ".video-production-tmp/aula.edl.json"`. A EDL fica em `.video-production-tmp/` até o plano ser aprovado e então vai para `edit/aula.edl.json` (`mv -n`; com `-2`, `-3` se o nome já existir). O script recusa sobrescrever, só grava quando termina sem erro, guarda o caminho absoluto do vídeo em `sources` e não grava nada quando sobraria menos de 0,5 s de som. Os trechos saem em quadros inteiros (o mesmo número de quadros no vídeo e no áudio). O lado da fala que volta é arredondado para trás, para nunca sobrar menos de 0,05 s antes dela; o lado da fala que termina absorve o arredondamento, para o respiro total ficar a até meio quadro de 0,15 s (a 30 fps, entre 0,133 e 0,167 s; depois da fala ficam de 0,05 a 0,12 s, nunca menos de 0,05 s). Pausas de até 0,15 s ficam como estão (com um mínimo menor que 0,5 s pedido pelo usuário).

Abaixo de 20 fps, meio quadro passa de 0,025 s: o respiro pode ficar mais longe de 0,15 s (a 10 fps, até 0,05 s). Dizer ao usuário o valor medido.

```python
# Uso: python3 -I silence_edl.py <vídeo> <saída.edl.json> [ruído=-35dB] [mínimo=0.5]
import json, math, os, re, subprocess, sys
src, out = os.path.abspath(sys.argv[1]), sys.argv[2]   # absoluto: um nome com ":" não vira protocolo de rede
ruido = sys.argv[3] if len(sys.argv) > 3 else '-35dB'
minimo = float(sys.argv[4]) if len(sys.argv) > 4 else 0.5
ANTES, DEPOIS = 0.05, 0.10   # respiro de 0,15 s: pelo menos 0,05 s antes da fala que volta
for p in ('.video-production-tmp', os.path.dirname(out)):
    if os.path.islink(p): sys.exit('ERRO: %s é um link para outra pasta: nada foi gravado; avisar o usuário' % p)
if os.path.lexists(out):
    sys.exit('já existe: %s (use -2, -3...)' % out)
info = json.loads(subprocess.run(['ffprobe', '-v', 'error', '-of', 'json', '-show_entries',
                                  'format=duration:stream=codec_type,avg_frame_rate,r_frame_rate:stream_disposition=attached_pic',
                                  src], capture_output=True, text=True).stdout or '{}')
vids = [s for s in info.get('streams', []) if s['codec_type'] == 'video'
        and not s.get('disposition', {}).get('attached_pic')]
if not vids or not any(s['codec_type'] == 'audio' for s in info['streams']):
    sys.exit('precisa de uma faixa de vídeo e uma de áudio: %s' % src)
taxa = vids[0]['avg_frame_rate'] if vids[0]['avg_frame_rate'] != '0/0' else vids[0]['r_frame_rate']
n, d = taxa.split('/'); fps = int(n) / int(d)
dur = float(info['format']['duration'])
def detectar(antes=''):
    return subprocess.run(['ffmpeg', '-hide_banner', '-nostdin', '-i', src, '-map', '0:a:0', '-af',
                           antes + 'silencedetect=noise=%s:d=%s' % (ruido, minimo), '-f', 'null', '-'],
                          capture_output=True, text=True).stderr
# só as linhas do próprio filtro: uma etiqueta do vídeo, impressa no mesmo log, não vira pausa
inicio, fim_de = (r'(?m)^\[[^\]\n]*silencedetect[^\]\n]*\] silence_%s: ' % x for x in ('start', 'end'))
log, graves, filtro = detectar(), 0, ''
for hz in (120, 200):                             # som grave contínuo esconde as pausas: medir sem ele
    if re.search(inicio, log): break
    filtro = 'highpass=f=%d,highpass=f=%d,' % (hz, hz)
    log = detectar(filtro)
    if re.search(inicio, log): graves = hz
num = r'([-+]?[\d.]+(?:[eE][-+]?\d+)?)'
def pausas(x):                                    # [(começo, fim)] das pausas de um log
    a, b = ([float(v) for v in re.findall(p + num, x)] for p in (inicio, fim_de))
    return list(zip([max(0.0, v) for v in a], b + [dur]))
def novas(hz):                                    # segundos de pausa que só aparecem sem os graves
    return sum(e - i for i, e in pausas(detectar('highpass=f=%d,highpass=f=%d,' % (hz, hz)))
               if not any(i < y and x < e for x, y in pausas(log)))
oculto = 0.0 if graves else max(novas(120), novas(200))
ini = [max(0.0, float(x)) for x in re.findall(inicio + num, log)]
fim = [float(x) for x in re.findall(fim_de + num, log)] + [dur]
cortes = []                                       # trechos em quadros inteiros
for s, e in zip(ini, fim):
    if e >= dur - 0.01:                           # pausa no fim: corta até o fim
        a = 0.0 if s <= 0.01 else math.ceil((s + DEPOIS) * fps - 1e-6) / fps
        cortes.append((a, dur)); continue
    fb = math.floor((e - ANTES) * fps + 1e-6)     # pelo menos 0,05 s antes da fala que volta
    if s <= 0.01:                                 # pausa no começo: corta desde 0
        cortes.append((0.0, fb / fps)); continue
    fa = fb - round((e - s - ANTES - DEPOIS) * fps)          # respiro total perto de 0,15 s
    fa = max(fa, math.ceil((s + ANTES) * fps - 1e-6))        # e pelo menos 0,05 s depois da fala
    if fa < fb:
        cortes.append((fa / fps, fb / fps))
if cortes and dur - cortes[-1][1] < 0.2: cortes[-1] = (cortes[-1][0], dur)   # resto na borda em que não cabe palavra
if cortes and cortes[0][0] < 0.2: cortes[0] = (0.0, cortes[0][1])
som = dur - sum(b - a for a, b in cortes)         # antes de alongar: silêncio com um clique é só silêncio
achadas, alongados = len(cortes), 0
while som >= 0.5:                                 # trecho de menos de 0,5 s faz a imagem piscar: o maior corte vizinho encolhe
    bordas = [(0.0, 0.0)] + cortes + [(dur, dur)]
    i = next((i for i in range(len(bordas) - 1) if 0.001 < bordas[i + 1][0] - bordas[i][1] < 0.5 - 0.5 / fps), None)
    if i is None or not cortes: break
    k = max([k for k in (i - 1, i) if 0 <= k < len(cortes)], key=lambda k: cortes[k][1] - cortes[k][0])
    falta = math.ceil((0.5 - bordas[i + 1][0] + bordas[i][1]) * fps - 1e-6) / fps
    a, b = cortes[k]
    a, b = (a + falta, b) if k == i else (a, b - falta)
    cortes[k:k + 1] = [(a, b)] if b - a > 0.101 else []; alongados += 1
ranges, t = [], 0.0
for a, b in cortes:
    if a - t > 0.001:
        ranges.append({'source': 'v', 'start': round(t, 6), 'end': round(a, 6), 'reason': 'fala'})
    t = max(t, b)
if dur - t > 0.001:
    ranges.append({'source': 'v', 'start': round(t, 6), 'end': round(dur, 6), 'reason': 'fala'})
total = round(sum(r['end'] - r['start'] for r in ranges), 3)
if som < 0.5:
    pico = re.findall(r'max_volume: (\S+ dB)', subprocess.run(['ffmpeg', '-hide_banner', '-nostdin', '-i', src, '-map', '0:a:0',
                     '-af', (filtro if graves else '') + 'atrim=start=0.3,volumedetect', '-f', 'null', '-'], capture_output=True, text=True).stderr)
    sys.exit('%s (pico%s de %s): sobrariam %.3f s de som; nenhuma EDL gravada' % (
        'só som grave contínuo' if graves else 'só silêncio', ' sem os graves' if graves else '', pico[-1] if pico else '?', som))
with open(out, 'w', encoding='utf-8') as fh:
    json.dump({'sources': {'v': os.path.abspath(src)}, 'ranges': ranges, 'total_duration_s': total,
               'pausas_encurtadas': len(cortes), 'pausas_mantidas': achadas - len(cortes), 'medida_sem_graves': graves, 'fps': round(fps, 3)}, fh, ensure_ascii=False, indent=1)
print('%d trechos, %d pausas encurtadas, %.3f s%s' % (len(ranges), len(cortes), total,
      '; AVISO: som grave contínuo (zumbido ou música), pausas medidas sem os graves (%d Hz)' % graves if graves else ''))
if alongados: print('nota: %d corte(s) encolheram para nenhum trecho ficar com menos de 0,5 s (a imagem piscaria); %d pausa(s) ficaram inteiras' % (alongados, achadas - len(cortes)))
if oculto > 1.0: print('AVISO: ruído de fundo esconde cerca de %.1f s de pausas: medir o limiar (seção "Ruído de fundo alto") e refazer a EDL antes de propor o corte' % oculto)
```

Sem Python: ler as linhas do `silencedetect` (nenhuma pausa: medir de novo com `highpass=f=120,highpass=f=120,` antes dele e, se preciso, com 200), fazer a mesma conta à mão (para cada pausa, cortar até o quadro que fica pelo menos 0,05 s antes de `silence_end` e começar o corte o número de quadros antes que deixa o respiro total mais perto de 0,15 s, sem chegar a menos de 0,05 s de `silence_start`) e escrever a EDL e o filtergraph diretamente.

O vídeo precisa ter fps constante (CFR). Origem VFR (medida pelo inventário da `video-base`, não pelo cabeçalho): normalizar antes para um intermediário CFR e detectar as pausas no intermediário.

## Depois da EDL

1. Ler `ranges`, `total_duration_s` e `pausas_encurtadas`. Dizer ao usuário quantas pausas serão encurtadas e a duração final prevista (por exemplo: "1 pausa de 2,0 s vira 0,15 s; o vídeo passa de 10,0 s para 8,13 s").
2. Com a aprovação, mover a EDL para `edit/` e fazer a prévia e o final com o script de montagem (`many-cuts.md`, nesta pasta): `edit/aula-sem-silencio-previa.mp4` e `edit/aula-sem-silencio.mp4`.
3. Conferir no final: duração (`ffprobe`) igual a `total_duration_s` ± 1 quadro; pausas com `silencedetect=noise=-35dB:d=0.1`, cada pausa encurtada com 0,15 s ± 0,02 s (a 25 fps ou mais; as da linha `nota:` ficam mais longas) e as menores que 0,50 s com a duração original; diferença entre áudio e vídeo de no máximo 40 ms. Com `medida_sem_graves` diferente de 0, medir as pausas do final com os mesmos dois `highpass` (nessa frequência) antes do `silencedetect`. Com outro limiar, medir com ele.
4. Sobrou pausa mais longa que o previsto: dizer o tempo dela e oferecer um corte novo. Outros cortes são outro plano: nenhuma segunda versão sem um novo sim.

## Casos que não geram arquivo

| Situação | Como saber | O que dizer |
|---|---|---|
| Vídeo só de silêncio | o script sai com "só silêncio" e não grava EDL; o `silencedetect` cobre o arquivo inteiro | "O vídeo inteiro é silêncio (nenhum som acima de −35 dB): removendo os silêncios não sobraria conteúdo. Não gerei nenhum arquivo." Pico `-inf` ou perto de −90 dB (`volumedetect`) é silêncio digital: baixar o limiar não adianta. Pico entre −60 e −35 dB: oferecer um limiar mais baixo, porque pode haver fala baixa. |
| Pausas achadas, mas mantidas | `pausas_encurtadas` igual a 0 e `pausas_mantidas` maior que 0 | Dizer que há pausa curta, mas que o corte deixaria um trecho de menos de 0,5 s e a imagem piscaria. Não há o que remover. |
| Nenhuma pausa de 0,50 s ou mais | `pausas_encurtadas` e `pausas_mantidas` iguais a 0 (o script já mediu também sem os graves) | Dizer que não há pausa longa abaixo de −35 dB; oferecer outro valor mínimo ou, com ruído de fundo forte, outro limiar ou a limpeza da skill `audio`. |
| Só som grave, sem nada acima de −35 dB | o script sai com "só som grave contínuo", o pico sem os graves, e não grava EDL | "Tirando o som grave contínuo, nada passa de −35 dB: removendo as pausas não sobraria conteúdo. Não gerei nenhum arquivo." Pico sem os graves entre −60 e −35 dB: pode ser o resto do zumbido ou fala baixa; oferecer um limiar mais baixo, sem afirmar que não há fala. |
| Sem faixa de áudio | `ffprobe` sem `codec_type=audio` (o script para com uma mensagem) | A remoção de silêncio não se aplica; oferecer corte por cena (`scdet`), que o script de montagem aceita sem áudio. |

Nesses casos não há prévia, não há vídeo em `edit/` e o plano não segue para o render.

## auto-editor (opcional)

Usar só se já estiver instalado (`command -v auto-editor`) e o usuário preferir; nunca instalar sem aprovação. Saída sempre explícita em `edit/` (`-o "edit/aula-sem-silencio.mp4"`). As opções de limiar e margem mudaram entre versões: conferir com `auto-editor --help` e ajustar para os mesmos valores (−35 dB, pausa mínima de 0,5 s, margem de 0,10 s depois da fala e 0,05 s antes). Depois, a mesma verificação do final. Na dúvida, o caminho do FFmpeg acima dá os valores exatos.
