# Cache de transcrição

Transcrever um vídeo leva minutos e pode exigir download. O cache evita repetir o trabalho: um vídeo que não mudou, transcrito com o mesmo motor, modelo e idioma, não é transcrito de novo.

## Nome e lugar

`edit/transcripts/<sha256 de 12 caracteres>-<motor>-<modelo>-<idioma>.json`, na pasta `edit/` ao lado do vídeo (ou em `./edit/` da pasta do projeto, quando a pasta do vídeo não aceita escrita, como manda a `video-base`).

- O hash é do **conteúdo** do vídeo: renomear o arquivo não invalida o cache; recodificar, cortar ou trocar o áudio invalida.
- Motor e modelo têm hífen no nome (`faster-whisper`, `large-v3-turbo`). Por isso o script não separa o nome pelos hífens: ele lê `engine`, `model` e `language` de dentro do JSON e confere que o nome do arquivo é exatamente `<sha12>-<engine>-<model>-<language>.json`.

## Quando reaproveitar

| Situação | O que fazer |
|---|---|
| Mesmo hash e idioma, usuário não pediu motor nem modelo | reaproveitar o melhor JSON achado (com tempo por palavra antes do que só tem segmento) |
| Usuário pediu outro motor ou modelo | procurar só esse nome; se não houver, transcrever (com aprovação de download, se faltar o modelo) |
| Usuário diz que a transcrição está errada | transcrever de novo, com outro modelo se ele quiser, e dizer qual arquivo foi substituído |
| JSON não abre, ou falta campo | tratar como ausente: avisar e transcrever de novo |
| Vídeo com várias faixas de áudio | o JSON registra a faixa em `audio_stream`; procurar com `--faixa N` a faixa que o usuário escolheu. O nome do cache não tem a faixa (formato fixo da spec): guarda uma faixa por vídeo, motor, modelo e idioma. Para outra faixa, o script do motor pede `--substituir`, e a resposta diz que o JSON da faixa anterior foi trocado |
| Vídeo mudou (hash diferente) | o JSON antigo fica onde está (é de outro arquivo); transcrever o novo |

Reaproveitar significa não rodar motor nenhum: nada de extrair áudio, nada de checar o filtro `whisper`, nada de importar `faster_whisper`. Basta ler o JSON.

## Script: procurar no cache

Gravar em `.video-production-tmp/cache_lookup.py` e rodar com `python3 -I .video-production-tmp/cache_lookup.py "aula.mp4" pt` (ou com motor e modelo: `... pt faster-whisper small`; para outra faixa de áudio que não a primeira, `--faixa 1`). Procura em `<pasta do vídeo>/edit/transcripts/` e em `./edit/transcripts/`. Imprime `ACHADO <caminho>` e sai com 0, ou `AUSENTE <sha12>` e sai com 1; JSON que não serve aparece como `IGNORADO <caminho>: <motivo>`.

```python
# Uso: python3 -I cache_lookup.py <vídeo> <idioma> [<motor> <modelo>] [--faixa N]
import glob, hashlib, json, os, sys
argv, track = sys.argv[1:], 0
if '--faixa' in argv:
    i = argv.index('--faixa')
    if i + 1 >= len(argv) or not argv[i + 1].isdigit(): sys.exit('ERRO: --faixa pede um número (0, 1, ...)')
    track = int(argv[i + 1]); del argv[i:i + 2]
video, lang = argv[0], argv[1]
want = argv[2:4] if len(argv) >= 4 else None
h = hashlib.sha256()
with open(video, 'rb') as fh:
    for block in iter(lambda: fh.read(1 << 20), b''):
        h.update(block)
full = h.hexdigest(); sha12 = full[:12]
dirs = []
for d in (os.path.join(os.path.dirname(os.path.abspath(video)), 'edit', 'transcripts'),
          os.path.abspath(os.path.join('edit', 'transcripts'))):
    if d not in dirs:
        dirs.append(d)
found = []
for d in dirs:
    for p in sorted(glob.glob(os.path.join(glob.escape(d), sha12 + '-*-' + lang + '.json'))):
        try:
            with open(p, encoding='utf-8') as fh:
                j = json.load(fh)
            eng, mod, st = j['engine'], j['model'], j.get('audio_stream', 0)
            for ok, why in ((j['language'] == lang, 'idioma diferente'),
                            (isinstance(j['segments'], list) and isinstance(j['words'], list), 'sem segments/words'),
                            (len(j['segments']) > 0, 'transcrição vazia'),
                            (os.path.basename(p) == '%s-%s-%s-%s.json' % (sha12, eng, mod, lang), 'nome não confere'),
                            (j.get('source_sha256', full) == full, 'hash completo diferente'),
                            (st is None or st == track, 'outra faixa de áudio (%s)' % st),
                            (not want or [eng, mod] == want, 'outro motor ou modelo')):
                if not ok:
                    raise ValueError(why)
        except Exception as exc:
            print('IGNORADO %s: %s' % (p, exc)); continue
        found.append((0 if j['words'] else 1, p, eng, mod, len(j['words'])))
if not found:
    print('AUSENTE %s' % sha12); sys.exit(1)
found.sort()
_, p, eng, mod, n = found[0]
print('ACHADO %s (motor %s, modelo %s, %d palavras com tempo)' % (p, eng, mod, n))
```

Um `IGNORADO` por "outro motor ou modelo" ou "outra faixa de áudio" é normal quando o usuário pediu algo específico. Por "transcrição vazia", o JSON não serve (uma transcrição sem nenhum segmento não é cache). Por erro de JSON ou campo ausente, é arquivo corrompido: avisar o usuário.

## Gravar sem deixar JSON pela metade

Todo script que grava o cache (os de `engines.md` e `json-format.md`, nesta pasta) faz o mesmo que a função abaixo: grava num arquivo temporário na mesma pasta e troca o nome no fim com `os.replace`, que é atômico no mesmo disco. Se o motor falhar no meio, o temporário é apagado e o cache antigo (se houver) continua inteiro.

```python
import json, os, tempfile
def save_atomic(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix='.tmp-', suffix='.json')
    try:
        with os.fdopen(fd, 'w', encoding='utf-8') as fh:
            json.dump(data, fh, ensure_ascii=False, indent=1)
        os.chmod(tmp, 0o644)
        os.replace(tmp, path)
    except BaseException:
        os.unlink(tmp); raise
```

Dois pedidos ao mesmo tempo sobre o mesmo vídeo gravam o mesmo nome: o último a terminar fica, e os dois são transcrições válidas do mesmo arquivo. Um temporário `.tmp-*.json` esquecido (máquina desligada no meio) não casa com o padrão do nome e é ignorado; pode ser apagado.
