# Motores de transcrição

Escolha pela **presença** na máquina, nunca pela versão do FFmpeg. A ordem e o motivo estão na `SKILL.md`, seção 2.

## Detectar

```bash
ffmpeg -hide_banner -filters | awk '$2=="whisper"'
python3 -c "import importlib.util as u; print([m for m in ('faster_whisper','whisperx') if u.find_spec(m)])"
command -v nvidia-smi && nvidia-smi -L
```

- Linha com `whisper` no primeiro comando: o filtro existe (FFmpeg 8.0 ou mais novo, compilado com `--enable-whisper`). Linha vazia: não existe, seja qual for a versão. Não usar `ffmpeg -h filter=whisper` para essa decisão: sem o filtro, ele imprime "Unknown filter" e sai com 0.
- `find_spec` acha o pacote sem importá-lo. Se o usuário usa um ambiente virtual (por exemplo `~/.cache/video-production/venv`), rodar o mesmo comando com o `python3` dele.
- `nvidia-smi -L` lista GPUs NVIDIA: sem ele, ou sem GPU, usar CPU (modelos em `models.md`, nesta pasta). No macOS, o `faster-whisper` roda em CPU.

## Extrair o áudio

Todo motor recebe um WAV mono de 16 kHz, a taxa que o Whisper usa, extraído para a pasta temporária (nunca para `edit/`):

```bash
mkdir -p .video-production-tmp && ffmpeg -n -nostdin -v error -i "aula.mp4" -map 0:a:0 \
  -ac 1 -ar 16000 -c:a pcm_s16le ".video-production-tmp/aula-16k.wav" && echo ok
```

Sem faixa de áudio (`-map 0:a:0` falha com "matches no streams"): não há fala para transcrever. Vídeo com várias faixas de áudio: perguntar qual tem a fala (ou usar a primeira e dizer isso). Apagar o WAV depois de gravar o JSON.

## Há fala?

Sem motor, não dá para saber o que é dito, mas dá para medir se o áudio parece fala antes de pedir um download de centenas de MB. O comando imprime o nível (RMS, em dB) de cada meio segundo da primeira faixa:

```bash
ffmpeg -hide_banner -nostdin -v error -i "aula.mp4" -map 0:a:0 -af \
  "aresample=16000,asetnsamples=n=8000,astats=metadata=1:reset=1,ametadata=mode=print:key=lavfi.astats.Overall.RMS_level:file=-" \
  -f null - | grep -o 'RMS_level=[-0-9.inf]*'
```

- Todas as janelas abaixo de cerca de −60 dB (ou `-inf`): só silêncio. Não há fala.
- Janelas com som que variam menos de 1 dB entre si por vários segundos: sinal constante (tom de teste, zumbido, ruído contínuo). Fala sobe e desce várias vezes por segundo, com pausas curtas.
- Nível variando: pode ser fala ou música; só o motor dirá.

É um indício, não prova: dizer ao usuário o que foi medido ("o áudio é um nível constante de −21 dB de 0 a 4 s e de 6 a 10 s, com silêncio no meio; parece um tom, não fala").

## faster-whisper

Tempo por palavra com `word_timestamps=True`, VAD com `vad_filter=True` (o modelo de VAD Silero vem dentro do pacote; não é download à parte). Gravar em `.video-production-tmp/transcribe_fw.py` e rodar com `python3 .video-production-tmp/transcribe_fw.py "aula.mp4" ".video-production-tmp/aula-16k.wav" pt small cpu`. O script grava no nome do cache (`cache.md`, nesta pasta), recusa sobrescrever um JSON que já existe (`--substituir` no fim para trocar um corrompido) e só grava ao terminar sem erro.

```python
# Uso: python3 transcribe_fw.py <vídeo> <áudio.wav> <idioma> <modelo> <cpu|cuda> [--substituir]
import hashlib, json, os, sys, tempfile
replace = '--substituir' in sys.argv
video, wav, lang, model, device = [a for a in sys.argv[1:] if a != '--substituir'][:5]
h = hashlib.sha256()
with open(video, 'rb') as fh:
    for block in iter(lambda: fh.read(1 << 20), b''):
        h.update(block)
full = h.hexdigest()
out = os.path.join(os.path.dirname(os.path.abspath(video)), 'edit', 'transcripts',
                   '%s-faster-whisper-%s-%s.json' % (full[:12], model, lang))
if os.path.exists(out) and not replace:
    sys.exit('ERRO: %s já existe; reaproveite o cache (ou --substituir se estiver corrompido)' % out)
from faster_whisper import WhisperModel
m = WhisperModel(model, device=device, compute_type='int8' if device == 'cpu' else 'float16')
it, info = m.transcribe(wav, language=lang, vad_filter=True, word_timestamps=True)
segs, words = [], []
for s in it:
    segs.append({'start': round(s.start, 3), 'end': round(s.end, 3), 'text': s.text.strip()})
    for w in (s.words or []):
        words.append({'word': w.word.strip(), 'start': round(w.start, 3), 'end': round(w.end, 3),
                      'probability': round(w.probability, 3)})
data = {'format': 'video-production-transcript', 'version': 1, 'source': os.path.basename(video),
        'source_sha256': full, 'engine': 'faster-whisper', 'model': model, 'language': lang,
        'vad_filter': True, 'word_timestamps': bool(words), 'duration_s': round(info.duration, 3),
        'segments': segs, 'words': words}
os.makedirs(os.path.dirname(out), exist_ok=True)
fd, tmp = tempfile.mkstemp(dir=os.path.dirname(out), prefix='.tmp-', suffix='.json')
with os.fdopen(fd, 'w', encoding='utf-8') as fh:
    json.dump(data, fh, ensure_ascii=False, indent=1)
os.chmod(tmp, 0o644)
os.replace(tmp, out)
print('gravado %s: %d segmentos, %d palavras' % (out, len(segs), len(words)))
```

- Se o modelo não está no cache do Hugging Face, o `WhisperModel(...)` **baixa** o modelo. Só rodar o script depois do sim do usuário ao download (`models.md`). Para conferir antes, sem baixar: `WhisperModel(model, local_files_only=True)` falha se o modelo não está no disco.
- Com `cuda`, se der erro de biblioteca CUDA (cuBLAS, cuDNN), voltar para `cpu` com `small` e avisar que fica mais lento.
- `info.language` e `info.language_probability` dizem o idioma que o modelo ouviu: se for outro, avisar o usuário (o idioma pedido pode estar errado).

## whisperx

Alternativa com tempo por palavra **alinhado** (um segundo modelo, wav2vec2, ajusta o tempo de cada palavra). Pede dois downloads (o modelo Whisper e o de alinhamento do idioma) e o PyTorch, que é grande: dizer isso ao pedir aprovação. Fluxo: `whisperx.load_model(modelo, device, compute_type=..., language=idioma)`, `model.transcribe(audio, language=idioma)`, depois `whisperx.load_align_model(language_code=idioma, device=device)` e `whisperx.align(...)`. As palavras saem em `segments[*].words` com `word`, `start`, `end`; copiar para o formato de `json-format.md` (nesta pasta), com `engine` `whisperx`. Palavra sem tempo (número, símbolo que o alinhador não reconhece) fica sem `start`: estimar pelo vizinho e marcar, ou avisar.

## Filtro whisper do FFmpeg

Existe a partir do FFmpeg 8.0, só em compilações com whisper.cpp. Precisa de um modelo ggml (`models.md`). Dá tempo **por segmento**, não por palavra. Opções segundo a documentação do FFmpeg 8.1 (consultada em 2026-12-23): `model` (obrigatório, caminho do arquivo ggml), `language` (padrão `auto`: sempre passar o idioma), `queue` (padrão 3 s; 10 a 20 s dá mais precisão), `use_gpu`, `gpu_device`, `destination` (arquivo de saída; **sobrescreve** se existir), `format` (`text`, `srt` ou `json`), `max_len` (tamanho máximo do segmento em caracteres), `vad_model` (modelo de VAD Silero), `vad_threshold`, `vad_min_speech_duration`, `vad_min_silence_duration`. Com o filtro presente, `ffmpeg -h filter=whisper` lista as opções da versão instalada: conferir antes de usar.

```bash
ffmpeg -nostdin -v error -i ".video-production-tmp/aula-16k.wav" -af \
  "whisper=model=/home/ana/.cache/video-production/models/ggml-small.bin:language=pt:queue=15:vad_model=/home/ana/.cache/video-production/models/ggml-silero-v5.1.2.bin:destination=.video-production-tmp/aula.srt:format=srt" \
  -f null -
```

- Caminhos dentro do filtergraph: escapar `:` `'` `\` `,` `[` `]` (regra da `video-base`; no Windows, `C\:/...`). Um caminho com espaço ou acento funciona sem escape, mas o comando inteiro fica entre aspas.
- `destination` vai para `.video-production-tmp/` (o filtro sobrescreve sem perguntar); depois converter o SRT com o script de `json-format.md` (motor `ffmpeg-whisper`, modelo `small`, com `--vad` se usou `vad_model`), que grava no cache.
- Sem `vad_model`, o filtro não tem VAD: avisar que trechos de silêncio podem ganhar texto inventado.
- `format=json` existe, mas o formato de cada linha não é descrito na documentação: preferir `srt`.
