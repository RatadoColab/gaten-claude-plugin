---
name: quality
description: Domain skill of the video-production plugin for image quality, read after video-base. Covers diagnosis before any correction (idet, noise, blur, compression and shake measured, frames looked at), denoise with hqdn3d or nlmeans, sharpening with unsharp or cas, deinterlacing with bwdif only when idet finds interlacing, two-pass stabilization with vidstabdetect and vidstabtransform or deshake with a quality warning, upscale with lanczos and optional AI upscale only with approval, frame rate conversion with fps or minterpolate, and honest limits when nothing is wrong.
---

# quality

Skill da qualidade de imagem. Ler depois da `video-base`: inventário, plano, aprovação, prévia, autoverificação e a pasta `edit/` continuam valendo. A pasta `edit/` fica ao lado do vídeo (`<pasta do vídeo>/edit/`), não na pasta onde o comando roda.

Quatro regras que nunca mudam:

- **Diagnosticar antes de corrigir.** Nenhum filtro entra sem um defeito medido ou visto nos quadros. Filtro aplicado às cegas piora um vídeo bom (borra, cria halo, gasta qualidade na recodificação).
- **Sem defeito, sem arquivo.** Se o diagnóstico não acha defeito, a resposta diz com essas palavras que o vídeo está "sem defeito" de imagem, com os números (modelo em `references/diagnosis.md`), e nenhum vídeo é gerado, nem em `edit/` nem em outra pasta: nada de remux, troca de etiqueta de cor ou de volume como "melhoria". Oferecer o que ele pode pedir se discordar, sem aplicar.
- **Limites honestos.** Nenhum filtro recupera detalhe que não foi gravado: upscale aumenta o tamanho, não a nitidez real; desfoque forte e compressão pesada só melhoram um pouco. Dizer isso antes de prometer.
- **Nada é baixado nem instalado sem aprovação**, nem modelo de upscale por IA nem programa.

## 1. Diagnóstico

Com o `ffprobe` da `video-base` (resolução, fps, codec, `field_order`, taxa de bits), rodar o script de diagnóstico de `references/diagnosis.md` (gravar em `.video-production-tmp/diagnose.py`):

```bash
python3 -I .video-production-tmp/diagnose.py "videos/aula.mp4"
```

Ele mede, sem gravar nada em `edit/`:

- **entrelaçamento** com `idet` no vídeo inteiro;
- **ruído** (diferença entre o quadro e o mesmo quadro com mediana 3×3);
- **borrão** com `blurdetect`;
- **compressão** em bits por pixel (indício: imagem simples, como gravação de tela, também fica baixa);
- **tremido** com `vidstabdetect` numa cópia pequena, só se o filtro existir;

e grava 3 quadros PNG em `.video-production-tmp/quality/`. Ler os quadros como imagem antes de concluir: o número é indício, o quadro confirma. A última linha diz `RESULTADO: SEM DEFEITO`, `A CONFERIR NOS QUADROS: ...` `INCONCLUSIVO` ou `DEFEITOS: ...`; com `não medido`, dizer qual medida faltou, nunca que está sem defeito. Limites e como ler cada medida: `references/diagnosis.md`.

Pedido genérico ("melhore a qualidade"): corrigir só o que o diagnóstico achou. Pedido específico ("estabilize", "tire o ruído"): o diagnóstico confirma e dá o número de antes; se ele não achar o defeito pedido, dizer isso e perguntar antes de aplicar. Se a medida não existe nesta máquina (sem `vidstabdetect`, o tremido não é medido), seguir pelo pedido e pelos quadros, e dizer que não foi medido.

## 2. Ordem da cadeia

Uma cadeia só, nesta ordem, e só com os passos que o diagnóstico pediu:

1. desentrelaçar (`bwdif`);
2. estabilizar (seção 6);
3. reduzir ruído (`hqdn3d` ou `nlmeans`);
4. mudar resolução ou fps (seção 7);
5. nitidez (`unsharp` ou `cas`), sempre por último e nunca antes de tirar o ruído (realça o ruído).

Vídeo entrelaçado: desentrelaçar e diagnosticar de novo o resultado, porque o pente engana a medida de ruído.

Uma codificação só: com estabilização, os outros passos entram no script dela (`--antes` para o `bwdif`, `--depois` para ruído e escala; a nitidez dele fica por último). Codificação: `libx264 -crf 18 -preset medium -pix_fmt yuv420p` com `-fps_mode passthrough` (VFR continua VFR, com os mesmos quadros); áudio copiado quando o MP4 aceita o codec (AAC, MP3, AC-3, Opus), senão AAC 48 kHz; faixa de legenda ou de dados que fica de fora é dita ao usuário. Marcas de cor conforme a `video-base` (seção 6): manter as da origem. Nome: `edit/<base>-<operação>.mp4` (`aula-estabilizado.mp4`, `aula-sem-ruido.mp4`, `aula-qualidade.mp4`).

## 3. Ruído

- **`hqdn3d`**: rápido, espacial e temporal. Leve `hqdn3d=2:1.5:3:2.25`; médio `hqdn3d=4:3:6:4.5`; forte `hqdn3d=8:6:12:9` (começa a borrar e a deixar rastro em movimento).
- **`nlmeans`**: melhor em ruído forte e granulado, muito mais lento (em 1080p, vários segundos por segundo de vídeo). `nlmeans=s=3:p=7:r=9` como ponto de partida; `s` maior tira mais e apaga textura.

Fazer a prévia num trecho de 5 a 10 s antes do vídeo inteiro com `nlmeans`, e dizer o tempo estimado.

## 4. Nitidez

- **`unsharp`**: `unsharp=5:5:0.8:5:5:0.0` (só luma; croma sem nitidez para não colorir as bordas). Acima de 1,5 aparece halo.
- **`cas`** (Contrast Adaptive Sharpen): `cas=strength=0.4`, de 0 a 1; mais suave nas bordas fortes.

Nitidez não desfaz desfoque de lente nem de movimento: deixa as bordas mais marcadas. Com borrão forte medido, dizer isso e aplicar pouco.

## 5. Entrelaçamento

**`bwdif` só quando o `idet` indicar entrelaçamento** (mais da metade dos quadros TFF ou BFF). O campo `field_order` do arquivo pode mentir; vale o `idet`.

```bash
-vf "bwdif=mode=send_frame:parity=auto:deint=all"
```

`send_frame` mantém o fps; `send_field` dobra o fps (movimento mais fluido, arquivo maior), só se o usuário quiser. Vídeo progressivo nunca passa por `bwdif`.

## 6. Estabilização

Duas passadas com **`vidstabdetect`** e **`vidstabtransform`** (libvidstab), quando os dois filtros existem (`ffmpeg -hide_banner -filters | awk '$2=="vidstabdetect"'`):

1. `vidstabdetect` analisa o movimento e grava o arquivo de transformações em `edit/` (`<base>-<extensão>-<id>.trf`, próprio daquele arquivo de origem);
2. `vidstabtransform` lê o `.trf`, suaviza o caminho da câmera e corrige, com zoom automático para esconder as bordas e um `unsharp` leve depois.

Sem esses filtros, **`deshake`** numa passada, e avisar ao usuário que **a qualidade é menor** que a do vidstab (que ficou de fora por falta da libvidstab neste FFmpeg) e que o tremido não pôde ser medido. Usar o script de `references/stabilization.md` (gravar em `.video-production-tmp/stabilize.py`), que escolhe o método pelos filtros, grava o `.trf` em `edit/`, confere os quadros e a duração contra a origem e mede o tremido antes e depois:

```bash
python3 -I .video-production-tmp/stabilize.py "videos/aula.mp4" "videos/edit/aula-estabilizado-previa.mp4" --previa
python3 -I .video-production-tmp/stabilize.py "videos/aula.mp4" "videos/edit/aula-estabilizado.mp4"
python3 -I .video-production-tmp/stabilize.py "videos/aula.mp4" "videos/edit/aula-qualidade.mp4" --depois "hqdn3d=4:3:6:4.5"
```

A estabilização corta as bordas (zoom): dizer quanto da imagem pode sair. Duração e número de quadros iguais aos da origem. Movimento de propósito (panorâmica) fica; só a oscilação sai.

Se o script avisar que sobra tremido acima de 0,5%, ou os quadros mostrarem a imagem inclinada, gravar uma segunda versão com `--suavizar 15 --sem-rotacao` (nome com `-2`) e entregar a de menor tremido medido, dizendo os números das duas e o que ainda sobra. Com `deshake`, entregar o final com o aviso de qualidade menor; se os quadros mostrarem que o tremido não diminuiu, dizer isso claramente e oferecer o FFmpeg com libvidstab (sem instalar). Os números de exemplo das referências não são medidas do vídeo do usuário: nunca citá-los como resultado. Parâmetros, `tripod` e limites: `references/stabilization.md`.

## 7. Upscale e fps

- **Upscale** com `scale=<w>:<h>:flags=lanczos`, ou `zscale=w=<w>:h=<h>:filter=lanczos` quando o `zscale` existir. Não cria detalhe: dizer isso. Dimensões pares.
- **Upscale por IA** (Real-ESRGAN e afins): só como opção, com o aviso do tempo (muito mais lento que o vídeo) e do download do programa e do modelo (nome, tamanho e destino); nada é baixado sem aprovação.
- **fps**: `fps=<n>` repete ou descarta quadros (rápido, sem artefato, movimento igual). `minterpolate=fps=<n>:mi_mode=mci` cria quadros intermediários (lento; deforma bordas em movimento rápido): só com pedido de câmera lenta suave ou fps maior, com prévia.

Detalhes, tamanhos de destino e tempos: `references/upscale.md`.

## 8. Autoverificação e resposta

- Rodar o diagnóstico de novo no arquivo final e comparar com o de antes, item por item, com os números.
- `ffprobe` no final: duração (até 0,05 s da origem), resolução, fps, `pix_fmt`. Estabilização e filtros de imagem não mudam o número de quadros, exceto `fps`, `minterpolate` e `bwdif` com `send_field`.
- Quadros PNG do final em `edit/verificacao/` (seção 7 da `video-base`), nos mesmos pontos do diagnóstico, lidos como imagem e comparados com os de antes.
- Dizer na resposta: o que o diagnóstico achou, o que foi aplicado e por quê, os números antes e depois, cada recurso que ficou de fora (por exemplo, vidstab sem a libvidstab) e o que não foi verificado: a avaliação visual em movimento (rastro, halo, oscilação que sobrou) fica com o usuário.
- O arquivo de origem nunca muda; tudo vai para `edit/`.
