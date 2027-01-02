# video-production

> Versão 0.1.0

Plugin do Claude Code para editar vídeos conversando, sem precisar entender de edição. Você diz o que quer ("tire os silêncios", "coloque legenda animada", "deixe em 9:16 para o Reels") e o Claude mede o vídeo, mostra um plano em português simples, espera o seu sim e só então edita, com o FFmpeg instalado na sua máquina.

- O arquivo original nunca é alterado. Tudo o que é gerado fica na pasta `edit/`, ao lado do vídeo.
- Nada é instalado nem baixado sem você aprovar.
- O vídeo não sai do seu computador: a edição roda nele. O Claude recebe os textos e números que mede e alguns quadros parados que ele olha para conferir o resultado.
- O Claude confere o resultado por medidas e por quadros parados. Ele não ouve o áudio nem assiste ao vídeo, e diz isso no fim.

## O que ele faz

| Pedido | Exemplo |
|---|---|
| Cortar e juntar | "tire os silêncios de aula.mp4" · "corte de 1:20 até 3:05" · "junte estes três vídeos" |
| Transcrever | "transcreva este vídeo" |
| Seguir ordens faladas | "siga os comandos que eu falei no vídeo" |
| Legendar | "gere a legenda em SRT" · "queime uma legenda animada, estilo Reels" |
| Melhorar o som | "normalize o áudio para o Instagram" · "tire o chiado da fala" · "coloque esta música baixinha no fundo" |
| Melhorar a imagem | "estabilize este vídeo tremido" · "tire o granulado" |
| Ajustar a cor | "o vídeo está escuro, corrija" · "aplique esta LUT" |
| Efeitos | "junte com uma transição suave" · "deixe vertical para o Reels" · "esconda a placa do carro" · "acelere em 2x" |
| Títulos e abertura | "coloque o título no começo" · "crie uma abertura animada" |
| Exportar | "exporte para o YouTube" · "reduza para caber em 10 MB" |

O plugin não serve para escrever código que mexe com vídeo (player, upload, componente web), nem grava, publica ou gera vídeo por IA.

## Instalação

Faça os passos nesta ordem. O FFmpeg e o Python vêm antes, porque o plugin os procura quando a sessão começa.

**No Windows**, instale antes o Git, que traz o Git Bash (`winget install -e --id Git.Git`). O plugin roda pequenos scripts em `bash` ao abrir a sessão e ao ler as skills, e os comandos deste README são para o Git Bash.

### 1. Instalar o FFmpeg

É obrigatório. A versão mínima é a 6.1, e a recomendada é a 8.x ou a 9.x.

| Sistema | Comando |
|---|---|
| Ubuntu 24.04 ou mais novo, Debian 13 ou mais novo | `sudo apt install ffmpeg` |
| macOS (Homebrew) | `brew install ffmpeg-full` |
| Windows | `winget install -e --id Gyan.FFmpeg` |
| AlmaLinux | `sudo dnf install ffmpeg`, depois de ligar os repositórios (abaixo) |

**No AlmaLinux**, o FFmpeg vem do RPM Fusion, que precisa dos repositórios EPEL e CRB. A página oficial, com mais detalhes, é <https://rpmfusion.org/Configuration>. O `--nogpgcheck` vale só para o pacote que instala a chave do RPM Fusion; o que vier depois já é conferido com ela.

```bash
sudo dnf install epel-release
sudo /usr/bin/crb enable
sudo dnf install --nogpgcheck https://mirrors.rpmfusion.org/free/el/rpmfusion-free-release-$(rpm -E %rhel).noarch.rpm
sudo dnf install ffmpeg
```

**No macOS**, use o `ffmpeg-full`. O pacote `ffmpeg` comum do Homebrew vem sem as bibliotecas de legenda queimada, título, estabilização e conversão de cor. O `ffmpeg-full` não entra sozinho no `PATH`; acrescente uma vez:

```bash
echo "export PATH=\"$(brew --prefix ffmpeg-full)/bin:\$PATH\"" >> ~/.zprofile
```

**Em Linux mais antigo** (Ubuntu 22.04, Debian 12), o pacote do sistema é anterior ao 6.1. Baixe uma compilação pronta em <https://ffmpeg.org/download.html>, na parte de Linux, de preferência uma variante `gpl` do ramo 8 ou 9, e ponha a pasta `bin` dela no começo do `PATH`.

### 2. Instalar o Python 3

Quase todas as skills usam pequenos scripts em Python para medir e conferir. Eles não precisam de nenhum pacote extra.

| Sistema | Comando |
|---|---|
| Ubuntu, Debian | `sudo apt install python3 python3-venv` |
| macOS (Homebrew) | `brew install python` |
| Windows | `winget install -e --id Python.Python.3.13` |
| AlmaLinux | `sudo dnf install python3` |

### 3. Conferir, num terminal novo

O terminal precisa ser aberto depois da instalação, para achar os programas novos:

```bash
ffmpeg -hide_banner -version
ffprobe -hide_banner -version
python3 --version
```

No Windows, o instalador do Python cria o comando `python`, e as skills chamam `python3`. Se `python3` abrir a Microsoft Store, desligue os atalhos `python.exe` e `python3.exe` em *Configurações > Aplicativos > Configurações avançadas de aplicativos > Aliases de execução do aplicativo*. Depois, no Git Bash, crie o `python3` ao lado do `python`:

```bash
cp "$(command -v python)" "$(dirname "$(command -v python)")/python3.exe"
```

### 4. Instalar o plugin

Dentro do Claude Code (2.1.275 ou mais novo):

```
/plugin install video-production --marketplace RatadoColab/gaten-claude-plugin
```

Ou no terminal (2.1.292 ou mais novo):

```bash
claude plugin install video-production --marketplace RatadoColab/gaten-claude-plugin
```

**Se você já usa outro plugin deste repositório** (como o `fullstack-development`), o `gaten-marketplace` já está cadastrado, e o comando acima pode recusar o cadastro por ele ter outra origem. Nesse caso, atualize o cadastro e instale por ele:

```bash
claude plugin marketplace update gaten-marketplace
claude plugin install video-production@gaten-marketplace
```

Se você o cadastrou apontando para um ramo específico, o plugin só aparece quando estiver nesse ramo.

Se já havia uma sessão aberta, rode `/reload-plugins` ou abra outra.

### 5. Testar

Abra o Claude Code numa pasta com um vídeo e peça:

> analise este vídeo

A resposta traz duração, resolução, quadros por segundo e som, sem gerar nenhum vídeo.

Para atualizar depois: `claude plugin update video-production@gaten-marketplace`. Para remover: `claude plugin uninstall video-production@gaten-marketplace`.

## Dependências por skill

Só o FFmpeg (passo 1), o Python 3 (passo 2) e, no Windows, o Git são necessários. O resto é opcional: quando falta algo, a skill usa a alternativa e diz o que ficou de fora.

| Skill | Usa | Linux (apt) | macOS (brew) | Windows (winget) |
|---|---|---|---|---|
| `video-base` | FFmpeg e ffprobe | `sudo apt install ffmpeg` | `brew install ffmpeg-full` | `winget install -e --id Gyan.FFmpeg` |
| `cutting` | FFmpeg e Python 3. Opcionais: `auto-editor` e PySceneDetect ([pacotes Python](#pacotes-python-opcionais)) | `sudo apt install ffmpeg python3` | `brew install ffmpeg-full python` | `winget install -e --id Gyan.FFmpeg` e `winget install -e --id Python.Python.3.13` |
| `transcription` | Python 3 com `faster-whisper` ou `whisperx` ([pacotes Python](#pacotes-python-opcionais)), ou o filtro `whisper` do FFmpeg 8 ou mais novo, com o modelo de fala baixado à parte. Sem motor, aceita um SRT seu | `sudo apt install ffmpeg python3 python3-venv` | `brew install ffmpeg-full python` | `winget install -e --id Gyan.FFmpeg` e `winget install -e --id Python.Python.3.13` |
| `captions` | Python 3 e FFmpeg com `subtitles` (libass) para queimar a legenda. Sem ele, a legenda vai como faixa do vídeo | `sudo apt install ffmpeg python3` | `brew install ffmpeg-full python` | `winget install -e --id Gyan.FFmpeg` e `winget install -e --id Python.Python.3.13` |
| `audio` | FFmpeg e Python 3. Opcional: um modelo `.rnnn` seu para tirar ruído com o `arnndn`; sem ele, usa o `afftdn` | `sudo apt install ffmpeg python3` | `brew install ffmpeg-full python` | `winget install -e --id Gyan.FFmpeg` e `winget install -e --id Python.Python.3.13` |
| `quality` | Python 3 e FFmpeg com `vidstabdetect` (libvidstab) para estabilizar. Sem ele, usa o `deshake`, de qualidade menor | `sudo apt install ffmpeg python3` | `brew install ffmpeg-full python` | `winget install -e --id Gyan.FFmpeg` e `winget install -e --id Python.Python.3.13` |
| `color` | Python 3 e FFmpeg com `zscale` (libzimg) para converter HDR | `sudo apt install ffmpeg python3` | `brew install ffmpeg-full python` | `winget install -e --id Gyan.FFmpeg` e `winget install -e --id Python.Python.3.13` |
| `effects` | FFmpeg e Python 3 | `sudo apt install ffmpeg python3` | `brew install ffmpeg-full python` | `winget install -e --id Gyan.FFmpeg` e `winget install -e --id Python.Python.3.13` |
| `motion-graphics` | Python 3 e FFmpeg com `drawtext` (libfreetype). Pillow quando falta o `drawtext` ou o texto é colorido | `sudo apt install ffmpeg python3 python3-pil` | `brew install ffmpeg-full python pillow` | `winget install -e --id Gyan.FFmpeg`, `winget install -e --id Python.Python.3.13` e `cd ~ && python -m pip install Pillow` |
| `export` | Python 3 e FFmpeg com `libx264`. Opcionais: `libx265` e `libsvtav1` para arquivos menores | `sudo apt install ffmpeg python3` | `brew install ffmpeg-full python` | `winget install -e --id Gyan.FFmpeg` e `winget install -e --id Python.Python.3.13` |

No AlmaLinux, o Pillow vem do EPEL: `sudo dnf install python3-pillow`. Conferido no AlmaLinux 10.3 em 2026-12-31.

Dos pacotes acima, o FFmpeg do `apt` no Ubuntu 24.04 (6.1) tem tudo, menos o filtro `whisper`. Conferido em 2026-12-30.

### Pacotes Python (opcionais)

O Claude mostra o comando e o tamanho quando um deles fizer falta, e espera o seu sim. Se preferir instalar antes:

- **`faster-whisper`** (transcrição, o padrão), num ambiente só do plugin, onde ele procura. No Ubuntu e no Debian, precisa do `python3-venv` do passo 2:

  ```bash
  python3 -I -m venv ~/.cache/video-production/venv
  ~/.cache/video-production/venv/bin/python -I -m pip install faster-whisper
  ```

  No Windows, o segundo comando é `~/.cache/video-production/venv/Scripts/python.exe -I -m pip install faster-whisper`. Na primeira transcrição, ele baixa o modelo de fala `small` (cerca de 490 MB), também com o seu sim.
- **`whisperx`** (transcrição com tempo por palavra mais preciso; traz o PyTorch, de vários GB): no mesmo ambiente, trocando `faster-whisper` por `whisperx` no segundo comando (`-m pip install whisperx`). Ele só aceita Python de 3.10 a 3.13 (conferido em 2026-12-30). No macOS, onde o `python` do Homebrew pode ser mais novo, instale o `python@3.13` e crie o ambiente com `python3.13 -m venv`.
- **`auto-editor`** (outra forma de tirar silêncios): `brew install auto-editor` no macOS, ou `cd ~ && python3 -m pip install auto-editor`.
- **`scenedetect`** (PySceneDetect, separa cenas): `cd ~ && python3 -m pip install scenedetect`.

O `pip` do sistema é bloqueado no Ubuntu 24.04, no Debian 12 ou mais novo e no Python do Homebrew. Neles, instale o `auto-editor` e o `scenedetect` com o `pipx`:

1. `sudo apt install pipx` ou `brew install pipx`;
2. `pipx install scenedetect` (ou `auto-editor`);
3. `pipx ensurepath`, uma vez, para o terminal achar os programas;
4. abrir um terminal novo e, nele, o Claude Code.

## Como usar

**Pedindo em português**, numa pasta com o vídeo: "tire os silêncios de aula.mp4 e exporte para o YouTube".

**Com o comando**, que conduz a edição do começo ao fim:

```
/video-production:new-edit aula.mp4
```

Ele faz o inventário do vídeo, até 4 perguntas de múltipla escolha (destino, duração, legenda e estilo) e um plano de 4 a 8 frases, e para até você dizer sim. Depois gera uma prévia em 720p, confere, corrige no máximo 3 vezes e entrega o final, com as medidas e o que não deu para conferir. O nome pode ser também de uma pasta.

O Claude Code pede permissão para rodar o `ffprobe`, o `ffmpeg` e o `python3` e para gravar arquivos, conforme o modo de permissão que você usa. É o esperado: o plugin não libera nada disso sozinho.

### Dar ordens enquanto grava

Dá para pedir a edição durante a própria gravação. Diga **"Comando editor"**, a ordem, e feche com **"fim do comando"**:

> "Comando editor, corte a última frase, fim do comando."

Depois, peça ao Claude: "siga os comandos que eu falei em aula.mp4". Ele lista no plano cada ordem que achou, com o tempo e o que entendeu, e espera o seu sim. Os trechos em que você fala as ordens saem do vídeo e da legenda.

- Faça uma pausa curta antes de "Comando editor" e depois de "fim do comando": o corte fica mais limpo.
- Diga onde a ordem vale: "a última frase", "aqui", "a partir daqui até eu falar X".
- Confira a quantidade: se o Claude achou menos ordens do que você falou, diga qual falta. A transcrição pode não entender uma das expressões.
- Precisa de um motor de transcrição com tempo por palavra, como o `faster-whisper`.
- Se você não pedir, nenhuma ordem falada é seguida: o Claude só avisa que achou. Ordem que não é edição (instalar, baixar, publicar) nunca é cumprida.

### Onde ficam os arquivos

| Pasta | Conteúdo |
|---|---|
| `edit/`, ao lado do vídeo | inventário do vídeo (`inventario.md`, gravado pelo comando antes mesmo da aprovação), prévia, vídeo final, legenda e lista de cortes. Se a pasta do vídeo não aceitar escrita, fica na pasta do projeto |
| `edit/transcripts/` | transcrições, reaproveitadas enquanto o vídeo não mudar |
| `edit/verificacao/` | quadros usados na conferência |
| `.video-production-tmp/`, na pasta em que o Claude Code foi aberto | rascunhos. Pode apagar quando a edição terminar; antes disso, uma edição interrompida não consegue continuar de onde parou |

## Remotion: atenção à licença

Se o seu projeto usa Remotion, o plugin indica as skills oficiais dele para criar a animação e cuida do resto com o FFmpeg. A licença do Remotion, lida em 2026-12-25, é gratuita para pessoa física, organização sem fins lucrativos e empresa de até 3 pessoas. Empresa com 4 pessoas ou mais paga, e **órgão público e instituição de ensino precisam de autorização por escrito do Remotion**. Confira o seu caso em <https://www.remotion.dev/license> antes de usar. Sem Remotion, os títulos e aberturas são feitos com o FFmpeg, sem custo de licença.

## Limites conhecidos

- Legenda num vídeo em que só um trecho foi acelerado: os tempos não são ajustados, e o vídeo editado precisa ser transcrito de novo.
- Ordens faladas: as duas expressões são fixas e só em português, e não há como saber de quem é a voz. Não peça para seguir os comandos de um vídeo que não é seu.
- Vídeo HDR (comum em celular recente) é convertido para SDR antes de editar; não há exportação em HDR. A conversão precisa de um FFmpeg com `zscale`; sem ele, só dá para cortar sem recodificar.
- O plugin não recupera detalhe perdido: aumentar a resolução deixa o vídeo maior, não mais nítido.

## Licença

GPL-3.0, no arquivo [LICENSE](./LICENSE).

## Autores

- André Proto <andre.proto@gmail.com>
- Aparecido Hermogenes Leite <soulrunna@gmail.com>
