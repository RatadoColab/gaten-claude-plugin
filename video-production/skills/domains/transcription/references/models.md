# Modelos e downloads

Modelo de transcrição é tratado como instalação: nada é baixado sem o sim do usuário, que vê **nome, tamanho aproximado e destino** antes. A aprovação do plano de edição não cobre download, nem a instalação de pacote Python.

## Padrões

| Motor | Situação | Modelo | Tamanho aproximado | Destino |
|---|---|---|---|---|
| `faster-whisper` | CPU (padrão) | `small` | cerca de 490 MB | cache do Hugging Face (`~/.cache/huggingface/hub/`, ou `HF_HOME`) |
| `faster-whisper` | GPU NVIDIA | `large-v3-turbo` | cerca de 1,6 GB | cache do Hugging Face |
| filtro `whisper` | CPU | `ggml-small.bin` | cerca de 490 MB | `~/.cache/video-production/models/` |
| filtro `whisper` | GPU | `ggml-large-v3-turbo.bin` | cerca de 1,6 GB | `~/.cache/video-production/models/` |
| filtro `whisper` | VAD | `ggml-silero-v5.1.2.bin` | cerca de 1 MB | `~/.cache/video-production/models/` |
| `whisperx` | alinhamento | wav2vec2 do idioma | de 300 MB a 1,3 GB, conforme o idioma | cache do PyTorch ou do Hugging Face |

O `small` do `faster-whisper` tem 486 MB na página do modelo (`Systran/faster-whisper-small`, conferida em 2026-12-23). Os demais tamanhos são aproximados: o tamanho exato aparece na página do modelo ou na barra do download. Dizer "cerca de", nunca um número exato que não foi conferido.

Escolha do tamanho:

- `small`: bom para fala clara em português, roda em CPU em tempo próximo do tempo do vídeo (varia com a máquina).
- `large-v3-turbo`: mais preciso com sotaque, ruído e termos técnicos; em CPU fica várias vezes mais lento. Oferecer em CPU só se o usuário pedir mais precisão.
- `medium` e `large-v3` existem; o `large-v3-turbo` costuma ser a melhor troca entre precisão e tempo.

## GPU

Detectar sem instalar nada: `command -v nvidia-smi && nvidia-smi -L`. Com o `faster-whisper` já instalado, `python3 -c "import ctranslate2; print(ctranslate2.get_cuda_device_count())"` confirma que ele vê a GPU. Sem GPU NVIDIA (inclusive no Mac), CPU com `compute_type="int8"`.

## Pacotes Python

- `faster-whisper`: `python3 -m pip install faster-whisper` (traz `ctranslate2`, `av`, `onnxruntime` e `tokenizers`; algumas centenas de MB, conforme o sistema; o `pip` mostra o tamanho ao baixar).
- No Ubuntu 24.04 e no Debian 12 ou mais novo, o `pip` do sistema recusa instalar fora de um ambiente virtual ("externally-managed-environment"). Oferecer um ambiente próprio: `python3 -m venv ~/.cache/video-production/venv` e `~/.cache/video-production/venv/bin/python -m pip install faster-whisper`; depois, rodar os scripts com esse `python`. Nunca usar `--break-system-packages`.
- `whisperx`: `python3 -m pip install whisperx` traz o PyTorch (vários GB). Dizer isso antes.

## Pergunta ao usuário

Uma pergunta com tudo o que ele precisa para decidir, e nenhum download antes do sim. O comando de instalação é o do ambiente virtual sempre que o sistema recusa o `pip` global (Ubuntu 24.04, Debian 12 ou mais novo; na dúvida, o ambiente virtual funciona em todo sistema). Modelo:

> Este computador não tem um motor de transcrição. Para transcrever aqui, eu precisaria:
> 1. instalar o pacote `faster-whisper` (algumas centenas de MB) num ambiente Python só do plugin: `python3 -m venv ~/.cache/video-production/venv` e `~/.cache/video-production/venv/bin/python -m pip install faster-whisper`;
> 2. baixar o modelo `small` (cerca de 490 MB) para `~/.cache/huggingface/hub/`.
> Posso fazer isso? Se você já tem uma legenda deste vídeo (SRT ou VTT), pode me mandar e eu uso o tempo das frases dela, sem instalar nada.

Para o filtro `whisper` (FFmpeg 8 ou mais novo com o filtro), o download do modelo ggml é um comando para o usuário aprovar, com o destino padrão:

```bash
mkdir -p ~/.cache/video-production/models && curl -L --fail -o ~/.cache/video-production/models/ggml-small.bin \
  https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small.bin
```

Depois do download, conferir que o arquivo existe e tem o tamanho esperado (`ls -l`), antes de usar.
