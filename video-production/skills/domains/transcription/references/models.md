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

Detectar sem instalar nada: `command -v nvidia-smi && nvidia-smi -L`. Com o `faster-whisper` já instalado, `<python> -I -c "import os, site, sys; sys.path += [p for p in [site.getusersitepackages()] + os.environ.get('PYTHONPATH', '').split(os.pathsep) if os.path.isabs(p)]; import ctranslate2; print(ctranslate2.get_cuda_device_count())"` confirma que ele vê a GPU, com `<python>` sendo o do ambiente onde ele está (o do plugin, `~/.cache/video-production/venv/bin/python`, ou o `python3` do sistema). Sem GPU NVIDIA (inclusive no Mac), CPU com `compute_type="int8"`.

## Pacotes Python

Instalar sempre num ambiente virtual só do plugin, `~/.cache/video-production/venv`: funciona em todo sistema, e no Ubuntu 24.04 e no Debian 12 ou mais novo o `pip` do sistema recusa instalar fora de um ("externally-managed-environment"). Nunca usar `--break-system-packages`. O `python` do ambiente fica em `~/.cache/video-production/venv/bin/python` (no Windows, `venv/Scripts/python.exe`); depois de instalar, rodar os scripts com ele.

- Antes, conferir se o `venv` funciona: `python3 -I -c "import ensurepip"`. No Ubuntu e no Debian ele falha sem o pacote `python3-venv`; aí a instalação tem um passo a mais, `sudo apt install python3-venv`, que entra na mesma pergunta ao usuário.
- `faster-whisper`: `python3 -I -m venv ~/.cache/video-production/venv` e `~/.cache/video-production/venv/bin/python -I -m pip install faster-whisper` (traz `ctranslate2`, `av`, `onnxruntime` e `tokenizers`; algumas centenas de MB, conforme o sistema; o `pip` mostra o tamanho ao baixar).
- Ambiente antigo: `ctranslate2` anterior à 4.8.1 tem falha de memória conhecida ao abrir um modelo malformado. Oferecer a atualização com o mesmo `pip install -U faster-whisper ctranslate2`.
- `whisperx`: `~/.cache/video-production/venv/bin/python -I -m pip install whisperx`, que traz o PyTorch (vários GB). Dizer isso antes.
- Se a criação do ambiente falhar no meio, a pasta fica sem `pip`: apagar `~/.cache/video-production/venv` antes de tentar de novo (é do plugin; dizer ao usuário).

## Pergunta ao usuário

Uma pergunta com tudo o que ele precisa para decidir, e nenhum download antes do sim. O comando de instalação é sempre o do ambiente virtual (seção anterior), com o `sudo apt install python3-venv` na lista quando o `ensurepip` falhar. Modelo:

> Este computador não tem um motor de transcrição. Para transcrever aqui, eu precisaria:
> 1. instalar o pacote `faster-whisper` (algumas centenas de MB) num ambiente Python só do plugin: `python3 -I -m venv ~/.cache/video-production/venv` e `~/.cache/video-production/venv/bin/python -I -m pip install faster-whisper`;
> 2. baixar o modelo `small` (cerca de 490 MB) para `~/.cache/huggingface/hub/`.
> Posso fazer isso? Se você já tem uma legenda deste vídeo (SRT ou VTT), pode me mandar e eu uso o tempo das frases dela, sem instalar nada.

Para o filtro `whisper` (FFmpeg 8 ou mais novo com o filtro), o download do modelo ggml é um comando para o usuário aprovar, com o destino padrão:

```bash
mkdir -p ~/.cache/video-production/models && curl -L --fail -o ~/.cache/video-production/models/ggml-small.bin \
  https://huggingface.co/ggerganov/whisper.cpp/resolve/80da2d8bfee42b0e836fc3a9890373e5defc00a6/ggml-small.bin
```

O endereço aponta para uma revisão fixa, não para `main`. Depois do download e antes de usar, conferir o SHA-256 (`sha256sum`; no macOS, `shasum -a 256`; no Windows, `certutil -hashfile <arquivo> SHA256`). O do `ggml-small.bin` é `1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b` (487601967 bytes; página do modelo, conferida em 2026-12-31). O VAD vem de `https://huggingface.co/ggml-org/whisper-vad/resolve/9ffd54a1e1ee413ddf265af9913beaf518d1639b/ggml-silero-v5.1.2.bin` (885098 bytes), com o SHA-256 `29940d98d42b91fbd05ce489f3ecf7c72f0a42f027e4875919a28fb4c04ea2cf`. Para outro modelo, comparar com o SHA-256 que a página dele no Hugging Face mostra. Diferente: apagar o arquivo e avisar, sem usar.
