# Motores de transcrição

Escolha pela **presença** na máquina, nunca pela versão do FFmpeg. A ordem e o motivo estão na `SKILL.md`, seção 2.

## Detectar

```bash
ffmpeg -hide_banner -filters | awk '$2=="whisper"'
python3 -I -c "import os, site, sys, importlib.util as u; sys.path += [p for p in [site.getusersitepackages()] + os.environ.get('PYTHONPATH', '').split(os.pathsep) if os.path.isabs(p)]; print([m for m in ('faster_whisper','whisperx') if u.find_spec(m)])"
command -v nvidia-smi && nvidia-smi -L
```

- Linha com `whisper` no primeiro comando: o filtro existe (FFmpeg 8.0 ou mais novo, compilado com `--enable-whisper`). Linha vazia: não existe, seja qual for a versão. Não usar `ffmpeg -h filter=whisper` para essa decisão: sem o filtro, ele imprime "Unknown filter" e sai com 0.
- `find_spec` acha o pacote sem importá-lo. Se existe o ambiente virtual do plugin (`~/.cache/video-production/venv/bin/python`; no Windows, `venv/Scripts/python.exe`; é onde `models.md` manda instalar), rodar o mesmo comando também com esse `python` e, se o pacote estiver lá, rodar os scripts com ele. Se o usuário usa outro ambiente virtual, conferir com o `python` dele.
- `nvidia-smi -L` lista GPUs NVIDIA: sem ele, ou sem GPU, usar CPU (modelos em `models.md`, nesta pasta). No macOS, o `faster-whisper` roda em CPU.

## Extrair o áudio

Todo motor recebe um WAV mono de 16 kHz, a taxa que o Whisper usa, extraído para a pasta temporária (nunca para `edit/`):

```bash
mkdir -p .video-production-tmp && rm -f ".video-production-tmp/aula-16k.wav" && ffmpeg -n -nostdin -v error \
  -i "./aula.mp4" -map 0:a:0 -af "aresample=16000:async=1:first_pts=0" -ac 1 -ar 16000 -c:a pcm_s16le ".video-production-tmp/aula-16k.wav" && echo ok
```

O `aresample` com `first_pts=0` guarda o atraso de um áudio que começa depois da imagem; sem ele, todas as palavras sairiam adiantadas. O `rm -f` antes é obrigatório: com `-n`, o FFmpeg não regrava um WAV que sobrou de outra execução e mesmo assim sai com 0, e o texto de um áudio antigo iria para o cache do vídeo novo. O `./` antes do nome evita que um nome com `:` (`aula: parte 1.mp4`) seja lido como protocolo; com caminho absoluto, não precisa. Sem faixa de áudio (`-map 0:a:0` falha com "matches no streams"): não há fala para transcrever. Vídeo com várias faixas de áudio: perguntar qual tem a fala (ou usar a primeira e dizer isso), usar `-map 0:a:N` e passar `--faixa N` ao script. Apagar o WAV depois de gravar o JSON.

## Há fala?

Sem motor, não dá para saber o que é dito, mas dá para medir se o áudio parece fala antes de pedir um download de centenas de MB. O comando imprime o nível (RMS, em dB) de cada meio segundo da primeira faixa, sem os graves: um zumbido de rede elétrica, comum em gravação de tela, segura o nível e faz a fala parecer um sinal constante.

```bash
ffmpeg -hide_banner -nostdin -v error -i "./aula.mp4" -map 0:a:0 -af \
  "highpass=f=200,highpass=f=200,aresample=16000,asetnsamples=n=8000,astats=metadata=1:reset=1,ametadata=mode=print:key=lavfi.astats.Overall.RMS_level:file=-" \
  -f null - | grep -o 'RMS_level=[-0-9.inf]*'
```

- A primeira janela não conta: o filtro dos graves ainda está se acomodando.
- Nenhuma linha impressa: o comando falhou (rodar de novo sem o `grep` para ver o erro). Não é silêncio.
- Todas as janelas abaixo de cerca de −60 dB (ou `-inf`): não há fala. Para saber se é silêncio ou só um som grave, repetir sem os dois `highpass`: se o nível subir, dizer que há um zumbido grave, não silêncio.
- Janelas com som que variam menos de 1 dB entre si por vários segundos: sinal constante (tom de teste, resto de zumbido, ruído contínuo). Só vale se o arquivo inteiro for assim: um nível constante, com ou sem trechos de silêncio (ou de resto de zumbido) também constantes. Janelas constantes num trecho e nível variando em outro podem ser pausa e fala. Fala sobe e desce várias vezes por segundo, com pausas curtas.
- Nível variando: pode ser fala ou música; só o motor dirá.

É um indício, não prova: dizer ao usuário o que foi medido ("o áudio é um nível constante de −21 dB de 0 a 4 s e de 6 a 10 s, com silêncio no meio; parece um tom, não fala").

## faster-whisper

Tempo por palavra com `word_timestamps=True`, VAD com `vad_filter=True` (o modelo de VAD Silero vem dentro do pacote; não é download à parte). Gravar em `.video-production-tmp/transcribe_fw.py` e rodar com `python3 -I .video-production-tmp/transcribe_fw.py "aula.mp4" ".video-production-tmp/aula-16k.wav" pt small cpu`. O script grava no nome do cache (`cache.md`, nesta pasta), recusa sobrescrever um JSON que já existe (`--substituir` para trocar um corrompido) e só grava ao terminar sem erro. Ele escolhe a pasta antes de carregar o modelo: `edit/transcripts/` ao lado do vídeo ou, se ali não dá para escrever, `./edit/transcripts/` da pasta do projeto (avisar o usuário). Sem nenhuma fala achada, não grava nada e diz `SEM FALA`.

```python
# Uso: python3 -I transcribe_fw.py <vídeo> <áudio.wav> <idioma> <modelo> <cpu|cuda> [--faixa N] [--substituir]
import hashlib, json, os, sys, tempfile
args, replace, track, argv = [], False, 0, sys.argv[1:]
while argv:
    a = argv.pop(0)
    if a == '--substituir': replace = True
    elif a == '--faixa':
        if not argv or not argv[0].isdigit(): sys.exit('ERRO: --faixa pede um número (0, 1, ...)')
        track = int(argv.pop(0))
    else: args.append(a)
video, wav, lang, model, device = args[:5]
# o faster-whisper abre uma pasta com esse nome antes de procurar no cache: seria um modelo posto no projeto
if not os.path.isabs(model) and os.path.lexists(model):
    sys.exit('ERRO: existe "%s" nesta pasta, e o motor o abriria como modelo; avisar o usuário e rodar de outra pasta' % model)
h = hashlib.sha256()
with open(video, 'rb') as fh:
    for block in iter(lambda: fh.read(1 << 20), b''):
        h.update(block)
full = h.hexdigest()
name = '%s-faster-whisper-%s-%s.json' % (full[:12], model, lang)
dirs = [os.path.join(os.path.dirname(os.path.abspath(video)), 'edit', 'transcripts'),
        os.path.abspath(os.path.join('edit', 'transcripts'))]
for d in dirs:
    p = os.path.join(d, name)
    if os.path.exists(p) and not replace:
        try:
            st = json.load(open(p, encoding='utf-8')).get('audio_stream', 0)
        except Exception:
            st = '?'
        if st == track:
            sys.exit('ERRO: %s já existe; reaproveite o cache (ou --substituir se estiver corrompido)' % p)
        sys.exit('ERRO: %s é da faixa %s; o cache guarda uma faixa por vídeo, motor, modelo e idioma. '
                 'Para a faixa %d, rode com --substituir (o JSON da faixa %s será trocado) e diga isso ao usuário'
                 % (p, st, track, st))
def writable(d):  # sem criar nada: sobe até a primeira pasta que existe
    while not os.path.isdir(d):
        if os.path.exists(d): return False
        d = os.path.dirname(d)
    return os.access(d, os.W_OK)
out_dir = next((d for d in dirs if writable(d)), None)  # pasta do vídeo primeiro; senão ./edit/ (video-base)
if out_dir is None:
    sys.exit('ERRO: nenhuma pasta edit/transcripts/ aceita escrita')
if out_dir != dirs[0]:
    print('AVISO: sem escrita ao lado do vídeo; o JSON vai para %s' % out_dir)
import site
# o -I esconde o que o usuário instalou com pip --user ou pôs no PYTHONPATH: volta logo depois da biblioteca padrão;
# num ambiente virtual, só no fim, para um pacote antigo de fora não passar na frente dos do ambiente
at = len(sys.path) if sys.prefix != sys.base_prefix else next((i for i, p in enumerate(sys.path) if p.endswith(('site-packages', 'dist-packages'))), len(sys.path))
sys.path[at:at] = [p for p in os.environ.get('PYTHONPATH', '').split(os.pathsep) + [site.getusersitepackages()] if os.path.isabs(p)]
import wave
import numpy as np
from faster_whisper import WhisperModel
# o motor recebe as amostras já decodificadas: abrindo o arquivo ele mesmo, falha com o PyAV 19
with wave.open(wav, 'rb') as wf:
    if (wf.getframerate(), wf.getnchannels(), wf.getsampwidth()) != (16000, 1, 2):
        sys.exit('ERRO: o áudio precisa ser WAV de 16 kHz, mono, 16 bits (extrair como acima)')
    audio = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
m = WhisperModel(model, device=device, compute_type='int8' if device == 'cpu' else 'float16')
try: heard, prob = m.detect_language(audio, vad_filter=True)[:2]   # com language=, o transcribe só repete o pedido
except Exception: heard, prob = '?', 0.0
segs_it, info = m.transcribe(audio, language=lang, vad_filter=True, word_timestamps=True)
segs, words = [], []
for s in segs_it:
    segs.append({'start': round(s.start, 3), 'end': round(s.end, 3), 'text': s.text.strip()})
    for w in (s.words or []):
        words.append({'word': w.word.strip(), 'start': round(w.start, 3), 'end': round(w.end, 3),
                      'probability': round(w.probability, 3)})
if not segs:
    sys.exit('SEM FALA: o motor não achou fala (VAD ligado); nada foi gravado no cache')
data = {'format': 'video-production-transcript', 'version': 1, 'source': os.path.basename(video),
        'source_sha256': full, 'engine': 'faster-whisper', 'model': model, 'language': lang,
        'audio_stream': track, 'vad_filter': True, 'word_timestamps': bool(words),
        'duration_s': round(info.duration, 3), 'segments': segs, 'words': words}
os.makedirs(out_dir, exist_ok=True)
out = os.path.join(out_dir, name)
fd, tmp = tempfile.mkstemp(dir=out_dir, prefix='.tmp-', suffix='.json')
try:
    with os.fdopen(fd, 'w', encoding='utf-8') as fh:
        json.dump(data, fh, ensure_ascii=False, indent=1)
    os.chmod(tmp, 0o644); os.replace(tmp, out)
except BaseException:
    os.unlink(tmp); raise
print('gravado %s: %d segmentos, %d palavras (idioma ouvido: %s, %.0f%%)' % (out, len(segs), len(words), heard, 100 * prob))
if heard != '?' and heard.split('-')[0] != lang.split('-')[0].lower() and prob >= 0.5:
    print('AVISO: a fala parece estar em "%s", e a transcrição foi pedida em "%s": confirmar com o usuário' % (heard, lang))
```

- Se o modelo não está no cache do Hugging Face, o `WhisperModel(...)` **baixa** o modelo. Só rodar o script depois do sim do usuário ao download (`models.md`). Para conferir antes, sem baixar: `WhisperModel(model, local_files_only=True)` falha se o modelo não está no disco.
- Com `cuda`, se der erro de biblioteca CUDA (cuBLAS, cuDNN), rodar o mesmo modelo em `cpu` e avisar que fica bem mais lento. Trocar para o `small` só se ele já estiver no disco (conferir com `local_files_only=True`) ou depois de um novo sim do usuário ao download dele, com tamanho e destino: o sim ao `large-v3-turbo` não cobre o `small`.
- `idioma ouvido` vem de uma detecção à parte, no começo da fala (`detect_language`); `info.language` só repete o idioma pedido. Com o `AVISO:` de outro idioma, confirmar com o usuário antes de usar o texto e, se for o caso, transcrever de novo com o idioma certo.
- O nome do modelo é relativo: uma pasta `small/` no projeto seria aberta como modelo, com texto trocado ou arquivo malicioso. O script recusa; no `whisperx` e no teste com `local_files_only`, rodar de fora da pasta do projeto.

## whisperx

Alternativa com tempo por palavra **alinhado** (um segundo modelo, wav2vec2, ajusta o tempo de cada palavra). Pede dois downloads (o modelo Whisper e o de alinhamento do idioma) e o PyTorch, que é grande: dizer isso ao pedir aprovação. Fluxo: `whisperx.load_model(modelo, device, compute_type=..., language=idioma)`, `model.transcribe(audio, language=idioma)`, depois `whisperx.load_align_model(language_code=idioma, device=device)` e `whisperx.align(...)`. As palavras saem em `segments[*].words` com `word`, `start`, `end`; copiar para o formato de `json-format.md` (nesta pasta), com `engine` `whisperx`. Palavra sem tempo (número, símbolo que o alinhador não reconhece) fica sem `start`: estimar pelo vizinho e marcar, ou avisar.

## Filtro whisper do FFmpeg

Existe a partir do FFmpeg 8.0, só em compilações com whisper.cpp. Precisa de um modelo ggml (`models.md`). Dá tempo **por segmento**, não por palavra. Opções segundo a documentação do FFmpeg 8.1 (consultada em 2026-12-23): `model` (obrigatório, caminho do arquivo ggml), `language` (padrão `auto`: sempre passar o idioma), `queue` (padrão 3 s; 10 a 20 s dá mais precisão), `use_gpu`, `gpu_device`, `destination` (arquivo de saída; **sobrescreve** se existir), `format` (`text`, `srt` ou `json`), `max_len` (tamanho máximo do segmento em caracteres), `vad_model` (modelo de VAD Silero), `vad_threshold`, `vad_min_speech_duration`, `vad_min_silence_duration`. Com o filtro presente, `ffmpeg -h filter=whisper` lista as opções da versão instalada: conferir antes de usar.

```bash
ffmpeg -nostdin -v error -i ".video-production-tmp/aula-16k.wav" -af \
  "whisper=model='/home/ana/.cache/video-production/models/ggml-small.bin':language=pt:queue=15:vad_model='/home/ana/.cache/video-production/models/ggml-silero-v5.1.2.bin':destination='.video-production-tmp/aula.srt':format=srt" \
  -f null -
```

- Caminhos dentro do filtergraph: no Windows, trocar `\` por `/` antes; depois, cada caminho entre aspas simples, como no exemplo, e dentro delas cada `:` vira `\:` (`model='C\:/Users/ana/...'`). A opção do filtro passa por dois níveis de leitura, e um `\:` sem as aspas é consumido no primeiro (o FFmpeg 6.1 recusa `file=a\:b.txt` e aceita `file='a\:b.txt'`, conferido em 2026-12-23). Caminho com apóstrofo: copiar o arquivo (ou link físico, `ln` sem `-s`) para um nome simples em `.video-production-tmp/` e usar esse nome. Espaço e acento funcionam dentro das aspas.
- `destination` vai para `.video-production-tmp/` (o filtro sobrescreve sem perguntar); depois converter o SRT com o script de `json-format.md` (motor `ffmpeg-whisper`, modelo `small`, com `--vad` se usou `vad_model`), que grava no cache.
- Sem `vad_model`, o filtro não tem VAD: avisar que trechos de silêncio podem ganhar texto inventado.
- `format=json` existe, mas o formato de cada linha não é descrito na documentação: preferir `srt`.
