# Formato do JSON de transcrição

Um só formato para todo motor, gravado no cache (`cache.md`, nesta pasta). É o que a `cutting` lê para cortar por palavra (ela aceita `{"words": [...]}`) e o que as legendas usam.

## Esquema

```json
{
  "format": "video-production-transcript", "version": 1,
  "source": "aula.mp4",
  "source_sha256": "<SHA-256 completo, 64 caracteres>",
  "engine": "faster-whisper", "model": "small", "language": "pt",
  "audio_stream": 0, "vad_filter": true, "word_timestamps": true,
  "duration_s": 62.4,
  "segments": [
    {"start": 0.32, "end": 3.10, "text": "Bom dia, hoje vamos falar de cortes."}
  ],
  "words": [
    {"word": "Bom", "start": 0.32, "end": 0.55},
    {"word": "dia,", "start": 0.55, "end": 0.90}
  ]
}
```

- Tempos em **segundos** do arquivo de origem, com até 3 casas, como número (nunca texto).
- `words`: cada palavra com `word` (sem espaço no começo; o `faster-whisper` entrega " dia," e o script tira o espaço), `start` e `end`. Pontuação fica grudada na palavra, como o motor entrega. Campo extra permitido: `probability` (confiança de 0 a 1).
- `segments`: frases com `start`, `end` e `text`. Sempre presentes, mesmo quando há `words`.
- `word_timestamps`: `true` quando `words` tem o tempo de cada palavra; `false` quando só há segmentos (filtro `whisper`, SRT do usuário), e então `words` é `[]`.
- `vad_filter`: se o VAD estava ligado. `false` só quando o motor não teve VAD (avisar o usuário).
- `source_sha256`: confere que o JSON é deste vídeo, mesmo que alguém renomeie o arquivo de cache.
- `audio_stream`: a faixa de áudio transcrita, contando de 0 entre as faixas de áudio (`-map 0:a:N`); `null` para um SRT, que não diz de qual faixa veio.
- `segments` nunca fica vazio no cache: sem nenhuma fala achada, o script não grava nada e diz isso.

Palavras encostadas (o `end` de uma igual ao `start` da outra) são normais: o motor não deixa espaço entre palavras ditas sem pausa.

## Só tempo por segmento

Com `word_timestamps: false`, dizer ao usuário: "esta transcrição tem o tempo de cada frase, não de cada palavra; dá para cortar frases inteiras, não uma palavra no meio da frase". Dividir o tempo da frase pelas palavras (proporcional ao número de letras) dá uma estimativa grosseira: só usar se o usuário aceitar, com a palavra marcada como estimada e conferida com `silencedetect`.

## Script: SRT ou VTT → JSON

Serve para a legenda que o usuário mandou (motor `srt`, modelo `usuario`) e para a saída `format=srt` do filtro `whisper` (motor `ffmpeg-whisper`, modelo do arquivo ggml). Gravar em `.video-production-tmp/srt_to_json.py` e rodar com `python3 .video-production-tmp/srt_to_json.py "aula.mp4" "legenda.srt" pt srt usuario`. Grava em `<pasta do vídeo>/edit/transcripts/<sha12>-<motor>-<modelo>-<idioma>.json` (ou no caminho dado como 6º argumento) e recusa sobrescrever um JSON que já existe; com `--substituir` no fim, troca (caso do cache corrompido). Se a pasta do vídeo não aceita escrita, passar como 6º argumento o mesmo nome em `edit/transcripts/` da pasta do projeto. A legenda é lida como UTF-8; sem isso, como UTF-16 (com marca no começo do arquivo) ou como Windows-1252, com aviso para conferir os acentos, e um texto com caracteres ilegíveis não é gravado.

```python
# Uso: python3 srt_to_json.py <vídeo> <legenda.srt|.vtt> <idioma> <motor> <modelo> [<saída.json>] [--vad] [--substituir]
import hashlib, html, json, os, re, subprocess, sys, tempfile
flags = {'--vad', '--substituir'}
args = [a for a in sys.argv[1:] if a not in flags]
vad, replace = '--vad' in sys.argv[1:], '--substituir' in sys.argv[1:]
video, sub, lang, engine, model = args[:5]
h = hashlib.sha256()
with open(video, 'rb') as fh:
    for block in iter(lambda: fh.read(1 << 20), b''):
        h.update(block)
full = h.hexdigest()
out = os.path.abspath(args[5]) if len(args) > 5 else os.path.join(
    os.path.dirname(os.path.abspath(video)), 'edit', 'transcripts', '%s-%s-%s-%s.json' % (full[:12], engine, model, lang))
if os.path.exists(out) and not replace:
    sys.exit('ERRO: %s já existe (use --substituir só se ele estiver corrompido)' % out)
raw, text = open(sub, 'rb').read(), None
for enc in ('utf-16',) if raw[:2] in (b'\xff\xfe', b'\xfe\xff') else ('utf-8-sig', 'cp1252'):
    try:
        text = raw.decode(enc); break
    except UnicodeDecodeError:
        continue
if text is None:
    sys.exit('ERRO: não consegui ler a legenda; peça o arquivo em UTF-8')
if enc == 'cp1252':
    print('AVISO: a legenda não é UTF-8; lida como %s (Windows). Confira os acentos no texto.' % enc)
text = text.replace('\r\n', '\n').replace('\r', '\n')
TS = r'(?:(\d+):)?(\d{1,2}):(\d{2})[,.](\d{1,3})'
def sec(m, i):
    hh, mm, ss, ms = m.group(i), m.group(i + 1), m.group(i + 2), m.group(i + 3)
    return round(int(hh or 0) * 3600 + int(mm) * 60 + int(ss) + int(ms.ljust(3, '0')) / 1000.0, 3)
segs = []
for block in re.split(r'\n\s*\n', text):
    lines = block.strip().split('\n')
    for i, line in enumerate(lines):
        m = re.match(TS + r'\s*-->\s*' + TS, line.strip())
        if m:
            body = ' '.join(lines[i + 1:])
            body = re.sub(r'<[^>]*>|\{\\[^}]*\}', '', body).replace('\\N', ' ')
            body = html.unescape(re.sub(r'\s+', ' ', body)).strip()
            if body:
                segs.append({'start': sec(m, 1), 'end': sec(m, 5), 'text': body})
            break
if not segs:
    sys.exit('ERRO: nenhum evento com tempo em %s' % sub)
if any('\ufffd' in s['text'] for s in segs):
    sys.exit('ERRO: a legenda tem caracteres ilegíveis; peça o arquivo em UTF-8')
segs.sort(key=lambda s: s['start'])
p = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0',
                    os.path.abspath(video)], capture_output=True, text=True)
dur = round(float(p.stdout.strip()), 3) if p.returncode == 0 and p.stdout.strip() else None
data = {'format': 'video-production-transcript', 'version': 1, 'source': os.path.basename(video),
        'source_sha256': full, 'engine': engine, 'model': model, 'language': lang,
        'audio_stream': None, 'vad_filter': vad, 'word_timestamps': False,
        'duration_s': dur, 'segments': segs, 'words': []}
os.makedirs(os.path.dirname(out), exist_ok=True)
fd, tmp = tempfile.mkstemp(dir=os.path.dirname(out), prefix='.tmp-', suffix='.json')
try:
    with os.fdopen(fd, 'w', encoding='utf-8') as fh:
        json.dump(data, fh, ensure_ascii=False, indent=1)
    os.chmod(tmp, 0o644); os.replace(tmp, out)
except BaseException:
    os.unlink(tmp); raise
print('gravado %s: %d segmentos, só tempo por segmento' % (out, len(segs)))
```

Para a saída do filtro `whisper` com o VAD ligado, acrescentar `--vad`, para o JSON registrar `vad_filter: true`. Depois de converter, conferir: o último `end` não passa de `duration_s`, e nenhum segmento tem `end` menor que `start`.

## Ler o JSON em outra skill

- Palavras: `json.load(...)["words"]`, cada uma com `word`, `start`, `end`.
- Frases: `["segments"]`, cada uma com `start`, `end`, `text`.
- Antes de cortar por palavra, conferir `word_timestamps` (seção "Só tempo por segmento").
