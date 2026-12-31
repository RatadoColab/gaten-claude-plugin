# EDL em JSON — edição por transcrição

A EDL (lista de decisão de edição) registra **o que fica** do vídeo antes de renderizar. É o mesmo formato para remoção de silêncio e para edição por transcrição. É calculada em `.video-production-tmp/<base>.edl.json` e, com o plano aprovado, movida para `edit/<base>.edl.json` (com `-2`, `-3` se o nome já existir).

## Esquema

```json
{
  "sources": {"v": "/projeto/aula.mp4"},
  "ranges": [
    {"source": "v", "start": 0.0, "end": 2.7, "reason": "fala mantida"},
    {"source": "v", "start": 3.26, "end": 10.0, "reason": "fala mantida"}
  ],
  "total_duration_s": 9.44,
  "removido": [{"start": 2.7, "end": 3.26, "reason": "palavra \"teste\" pedida pelo usuário"}]
}
```

- `sources`: apelido → arquivo de origem, com o caminho absoluto (os scripts gravam assim; um caminho relativo é lido a partir da pasta acima da EDL). Assim a EDL funciona também em `./edit/` da pasta do projeto, quando a pasta do vídeo não aceita escrita. Com mais de uma origem, os vídeos precisam ter a mesma resolução, fps e formato de áudio (igualar antes, regras da `video-base`).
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

Gravar em `.video-production-tmp/words_edl.py` e rodar com `python3 -I .video-production-tmp/words_edl.py "aula.mp4" "palavras.json" ".video-production-tmp/aula.edl.json" teste`. Lê o JSON de palavras como lista, como `{"words": [...]}` ou como `{"segments": [{"words": [...]}]}` (formato do faster-whisper e do whisperx). Compara as palavras sem diferença de maiúsculas e sem pontuação, tira **todas** as ocorrências e diz quantas foram; se a palavra não aparece, sai com erro e não grava nada. Recusa sobrescrever uma EDL que já existe. Palavras seguidas que saem juntas viram um corte só, mesmo com espaço entre elas.

```python
# Uso: python3 -I words_edl.py <vídeo> <palavras.json> <saída.edl.json> <palavra> [palavra...]
import json, os, subprocess, sys, unicodedata
src, wpath, out, alvos = os.path.abspath(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4:]
for p in ('.video-production-tmp', os.path.dirname(out)):
    if os.path.islink(p): sys.exit('ERRO: %s é um link para outra pasta: nada foi gravado; avisar o usuário' % p)
if os.path.lexists(out):
    sys.exit('já existe: %s (use -2, -3...)' % out)
def norm(s):
    s = unicodedata.normalize('NFC', s).lower()
    return s.strip(' .,;:!?¡¿"\'()…')
alvos = {norm(a) for a in alvos}
def palavras(caminho):                       # lista, {"words": [...]} ou {"segments": [{"words": [...]}]}
    d = json.load(open(caminho, encoding='utf-8'))
    if isinstance(d, dict) and 'words' in d:
        d = d['words']
    elif isinstance(d, dict) and 'segments' in d:
        d = [w for seg in d['segments'] for w in seg.get('words', [])]
    return [{'word': str(w.get('word', w.get('text', ''))), 'start': float(w['start']), 'end': float(w['end'])}
            for w in d if w.get('start') is not None and w.get('end') is not None]
words = palavras(wpath)
dur = float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', src],
                           capture_output=True, text=True).stdout)
cortes, achadas, anterior = [], 0, False    # [start, end] exatos das palavras que saem
for w in words:
    sai = norm(w['word']) in alvos
    if sai:
        achadas += 1
        if anterior:                         # palavras seguidas que saem viram um corte só
            cortes[-1][1] = w['end']
        else:
            cortes.append([w['start'], w['end']])
    anterior = sai
if not cortes:
    sys.exit('nenhuma ocorrência de %s em %s: nenhuma EDL gravada' % (', '.join(sorted(alvos)), wpath))
ranges, t = [], 0.0
for a, b in cortes:
    if a - t > 0.001:
        ranges.append({'source': 'v', 'start': t, 'end': a, 'reason': 'mantido'})
    t = b
if dur - t > 0.001:
    ranges.append({'source': 'v', 'start': t, 'end': round(dur, 6), 'reason': 'mantido'})
with open(out, 'w', encoding='utf-8') as fh:
    json.dump({'sources': {'v': os.path.abspath(src)}, 'ranges': ranges,
               'total_duration_s': round(sum(r['end'] - r['start'] for r in ranges), 3),
               'removido': [{'start': a, 'end': b} for a, b in cortes]}, fh, ensure_ascii=False, indent=1)
print('%d ocorrência(s), %d corte(s)' % (achadas, len(cortes)))
```

Para cortes que não são uma palavra fixa (frase inteira, vícios de linguagem, "só as partes boas"), escolher os índices das palavras lendo a transcrição, montar os `ranges` com as mesmas regras de limite e mostrar ao usuário o texto que sai antes de renderizar.

## Script: conferir a EDL

Rodar antes de renderizar: `python3 -I .video-production-tmp/check_edl.py ".video-production-tmp/aula.edl.json" "palavras.json"` (mesmos formatos de palavras). Sai 1 se algum limite cai dentro de uma palavra ou se `total_duration_s` não bate com a soma.

```python
# Uso: python3 -I check_edl.py <edl.json> <palavras.json>  -> sai 1 se um limite cai dentro de palavra
import json, sys
def palavras(caminho):                       # lista, {"words": [...]} ou {"segments": [{"words": [...]}]}
    d = json.load(open(caminho, encoding='utf-8'))
    if isinstance(d, dict) and 'words' in d:
        d = d['words']
    elif isinstance(d, dict) and 'segments' in d:
        d = [w for seg in d['segments'] for w in seg.get('words', [])]
    return [{'word': str(w.get('word', w.get('text', ''))), 'start': float(w['start']), 'end': float(w['end'])}
            for w in d if w.get('start') is not None and w.get('end') is not None]
edl = json.load(open(sys.argv[1], encoding='utf-8'))
words = palavras(sys.argv[2])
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
- A palavra pedida aparece mais de uma vez: o script tira todas. Se o pedido não diz "todas", listar as ocorrências com o tempo e perguntar antes (ou, com aprovação prévia, tirar todas e dizer quantas foram).
- A palavra pedida não aparece: dizer isso e não gerar arquivo.
- A frase que fica perde o sentido ("vídeo de teste sobre cortes" sem "teste" vira "vídeo de sobre cortes"): avisar sempre, mostrando a frase como fica, e oferecer tirar também a palavra vizinha ("de teste"). Ler a palavra antes e a depois de cada corte no JSON para perceber isso.
