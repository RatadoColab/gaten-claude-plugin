# EDL em JSON — edição por transcrição

A EDL (lista de decisão de edição) registra **o que fica** do vídeo antes de renderizar. É o mesmo formato para remoção de silêncio e para edição por transcrição. Fica em `edit/<base>.edl.json` (com `-2`, `-3` se o nome já existir).

## Esquema

```json
{
  "sources": {"v": "aula.mp4"},
  "ranges": [
    {"source": "v", "start": 0.0, "end": 2.7, "reason": "fala mantida"},
    {"source": "v", "start": 3.26, "end": 10.0, "reason": "fala mantida"}
  ],
  "total_duration_s": 9.44,
  "removido": [{"start": 2.7, "end": 3.26, "reason": "palavra \"teste\" pedida pelo usuário"}]
}
```

- `sources`: apelido → arquivo de origem, relativo à pasta do vídeo (a EDL fica em `edit/`, um nível abaixo). Com mais de uma origem, os vídeos precisam ter a mesma resolução, fps e formato de áudio (igualar antes, regras da `video-base`).
- `ranges`: trechos **mantidos**, na ordem em que entram no vídeo final. `start` e `end` em segundos do arquivo de origem; `reason` diz por que o trecho fica ou de onde veio.
- `total_duration_s`: soma de `end − start` de todos os `ranges`, com 3 casas.
- Campos extras (como `removido`) são permitidos e ajudam a explicar o corte.

## Limites dos cortes

Palavra `{"word": "teste", "start": 2.70, "end": 3.26}`. O corte nunca cai entre 2,70 e 3,26 de uma palavra mantida:

- Espaço entre palavras (o `end` da anterior menor que o `start` da seguinte): o limite do trecho fica dentro desse espaço.
- Palavras encostadas (`end` de uma igual ao `start` da outra): o limite é **exatamente** esse tempo.
- Copiar os tempos como estão no JSON de palavras (sem arredondar ao quadro). O vídeo é cortado no quadro mais próximo; o áudio, no tempo exato.
- Tirar uma palavra é tirar de `start` a `end` dela; palavras seguidas que saem juntas viram um corte só.

## Script: palavras a tirar → EDL

Gravar em `.video-production-tmp/words_edl.py` e rodar com `python3 .video-production-tmp/words_edl.py "aula.mp4" "palavras.json" teste > "edit/aula.edl.json"`. Compara as palavras sem diferença de maiúsculas e sem pontuação.

```python
# Uso: python3 words_edl.py <vídeo> <palavras.json> <palavra> [palavra...]  -> EDL na saída padrão
import json, os, subprocess, sys, unicodedata
src, wpath, alvos = sys.argv[1], sys.argv[2], sys.argv[3:]
def norm(s):
    s = unicodedata.normalize('NFC', s).lower()
    return s.strip(' .,;:!?¡¿"\'()…')
alvos = {norm(a) for a in alvos}
words = json.load(open(wpath, encoding='utf-8'))['words']
dur = float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', src],
                           capture_output=True, text=True).stdout)
cortes = []                       # [start, end] exatos das palavras que saem (vizinhas se juntam)
for w in words:
    if norm(w['word']) in alvos:
        if cortes and abs(cortes[-1][1] - w['start']) < 1e-6:
            cortes[-1][1] = w['end']
        else:
            cortes.append([w['start'], w['end']])
ranges, t = [], 0.0
for a, b in cortes:
    if a - t > 0.001:
        ranges.append({'source': 'v', 'start': t, 'end': a, 'reason': 'mantido'})
    t = b
if dur - t > 0.001:
    ranges.append({'source': 'v', 'start': t, 'end': round(dur, 6), 'reason': 'mantido'})
json.dump({'sources': {'v': os.path.basename(src)}, 'ranges': ranges,
           'total_duration_s': round(sum(r['end'] - r['start'] for r in ranges), 3),
           'removido': [{'start': a, 'end': b} for a, b in cortes]}, sys.stdout, ensure_ascii=False, indent=1)
```

Para cortes que não são uma palavra fixa (frase inteira, vícios de linguagem, "só as partes boas"), escolher os índices das palavras lendo a transcrição, montar os `ranges` com as mesmas regras de limite e mostrar ao usuário o texto que sai antes de renderizar.

## Script: conferir a EDL

Rodar antes de renderizar: `python3 .video-production-tmp/check_edl.py "edit/aula.edl.json" "palavras.json"`. Sai 1 se algum limite cai dentro de uma palavra ou se `total_duration_s` não bate com a soma.

```python
# Uso: python3 check_edl.py <edl.json> <palavras.json>  -> sai 1 se um limite cai dentro de palavra
import json, sys
edl = json.load(open(sys.argv[1], encoding='utf-8'))
words = json.load(open(sys.argv[2], encoding='utf-8'))['words']
ruins = []
for r in edl['ranges']:
    for t in (float(r['start']), float(r['end'])):
        for w in words:
            if w['start'] + 1e-6 < t < w['end'] - 1e-6:
                ruins.append('%.3f dentro de "%s" (%.3f–%.3f)' % (t, w['word'], w['start'], w['end']))
total = sum(float(r['end']) - float(r['start']) for r in edl['ranges'])
if abs(total - float(edl['total_duration_s'])) > 0.01:
    ruins.append('total_duration_s %.3f, soma dos ranges %.3f' % (float(edl['total_duration_s']), total))
print('\n'.join(ruins) or 'OK: nenhum limite dentro de palavra')
sys.exit(1 if ruins else 0)
```

## Cuidados com a transcrição

- Só tempo por segmento (frase), sem tempo por palavra: avisar que o corte de uma palavra no meio da frase não é seguro; oferecer cortar a frase inteira ou gerar tempo por palavra (skill `transcription`).
- O Whisper pode omitir hesitações e inventar texto em trechos de silêncio: antes de prometer que um "é…" saiu, medir o trecho com `silencedetect=noise=-35dB:d=0.1` e olhar o tempo das palavras vizinhas.
- A palavra pedida aparece mais de uma vez: tirar todas só se o pedido disser; senão, listar as ocorrências com o tempo e perguntar (ou, com aprovação prévia, tirar todas e dizer quantas foram).
- A palavra pedida não aparece: dizer isso e não gerar arquivo.
- A frase que fica perde o sentido ("vídeo de teste sobre cortes" sem "teste" vira "vídeo de sobre cortes"): avisar sempre, mostrando a frase como fica, e oferecer tirar também a palavra vizinha ("de teste"). Ler a palavra antes e a depois de cada corte no JSON para perceber isso.
