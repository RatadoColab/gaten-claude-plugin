# Upscale, IA e fps

## Upscale com filtro

Aumentar a resolução não recupera detalhe: o filtro calcula pixels novos entre os que existem. O resultado fica maior e um pouco mais suave que um vídeo gravado naquela resolução. Dizer isso antes, com o motivo pelo qual o usuário quer a resolução maior (plataforma que exige 1080p, tela grande, montagem com outros clipes em 4K).

- **`scale` com `lanczos`** (sempre disponível):

  ```bash
  -vf "scale=1920:1080:flags=lanczos"
  ```

- **`zscale` com `lanczos`**, quando o filtro existir (`ffmpeg -hide_banner -filters | awk '$2=="zscale"'`, libzimg): mesma família de interpolação, com controle de cor mais preciso. Termina com `format=yuv420p`:

  ```bash
  -vf "zscale=w=1920:h=1080:filter=lanczos,format=yuv420p"
  ```

Regras:

- Manter a proporção: `scale=-2:1080` calcula a largura par. Proporção diferente do destino: perguntar se corta, põe barras ou reenquadra (reenquadramento é da skill `effects`, quando estiver no router).
- Upscale de no máximo 2× por eixo com filtro; acima disso o amaciamento aparece muito. Dizer isso se o pedido for maior (por exemplo, 480p para 4K).
- Um `unsharp` leve depois do upscale (`unsharp=5:5:0.5:5:5:0.0`) compensa parte do amaciamento; só depois de olhar a prévia.
- Downscale (reduzir) também usa `lanczos`; aí não há perda percebida.

Conferido em 2026-12-23 no FFmpeg 6.1.1: `scale=1280:720:flags=lanczos` e `zscale=w=1280:h=720:filter=lanczos,format=yuv420p` sobre 640×360 saem com 1280×720.

## Upscale por IA (opcional)

Programas como Real-ESRGAN e afins inventam detalhe plausível a partir de um modelo treinado. O resultado pode ficar mais nítido, mas também pode criar textura que não existia (rostos e textos alterados). Tratar como instalação (D-12):

- só oferecer, nunca instalar nem baixar sem aprovação;
- dizer ao usuário o nome do programa e do modelo, o tamanho aproximado do download e o destino, antes de qualquer coisa;
- avisar o tempo: sem placa de vídeo, vários segundos por quadro (um vídeo de 1 minuto a 30 fps tem 1.800 quadros); com placa de vídeo, ainda bem mais lento que o filtro;
- avisar que o resultado precisa ser conferido em rostos e textos.

Sem aprovação, seguir com o `lanczos` e dizer que a opção por IA existe.

## fps

- **`fps=<n>`**: repete ou descarta quadros para chegar na taxa pedida. Rápido, sem artefato; o movimento continua com a fluidez da origem. Serve para padronizar a taxa (30 → 25 para TV, VFR → CFR; a `video-base` trata o VFR antes de juntar).

  ```bash
  -vf "fps=30"
  ```

- **`minterpolate`**: cria quadros intermediários estimando o movimento. Serve para câmera lenta suave ou para subir de 24/30 para 60 fps.

  ```bash
  -vf "minterpolate=fps=60:mi_mode=mci:mc_mode=aobmc:vsbmc=1"
  ```

  É lento: no FFmpeg 6.1.1, conferido em 2026-12-23, 2 s de 1280×720 de 24 para 60 fps levaram cerca de 21 s (cerca de 10 s por segundo de vídeo; em 1080p, bem mais). Deforma bordas em movimento rápido, cruzamentos e cortes de cena (quadro "derretido"). Fazer a prévia num trecho de 5 s, dizer o tempo estimado do vídeo inteiro e só seguir com a aprovação.

- Mudar o fps muda o número de quadros, mas não a duração: conferir a duração do final contra a origem (até 0,05 s) e o `r_frame_rate` pedido.
- Câmera lenta (mudar a velocidade) é da skill `effects`, quando estiver no router: `minterpolate` só suaviza o resultado.
