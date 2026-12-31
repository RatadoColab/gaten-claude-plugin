---
name: color
description: Domain skill of the video-production plugin for color, read after video-base. Covers measuring before correcting, basic correction with eq, curves, colorbalance and colortemperature, ASC CDL (slope, offset, power, saturation) as the way to reason about a grade, the user's .cube LUT with lut3d (missing or invalid file means a warning and no render), skin tones, color space conversion with zscale or colorspace, HDR to SDR with tonemap, matching several clips, and BT.709 tags on the output.
---

# color

Skill da cor. Ler depois da `video-base`: inventário, plano, aprovação, prévia, autoverificação e a pasta `edit/` continuam valendo. A pasta `edit/` fica ao lado do vídeo (`<pasta do vídeo>/edit/`), não na pasta onde o comando roda.

Regras que nunca mudam:

- **Medir antes de corrigir.** Nenhuma correção sem os números de antes (script de `references/basic.md`) e os quadros lidos como imagem. Depois, medir de novo e comparar.
- **LUT ausente ou inválida: aviso e nenhum render.** Não criar vídeo, nem prévia, nem "versão sem LUT" no lugar. Dizer qual arquivo, o que está errado e o que o usuário pode mandar. Nada de inventar uma LUT parecida.
- **O arquivo de origem nunca muda**, e a LUT do usuário também não: o script trabalha com uma cópia.
- **Nada é instalado nem baixado sem aprovação**, nem LUT "de exemplo" da internet.

## 1. Medir

Gravar o script de `references/basic.md` em `.video-production-tmp/measure.py` e rodar:

```bash
python3 -I .video-production-tmp/measure.py "videos/aula.mp4"
```

Ele dá, em 5 quadros e na média: luma mínima, média e máxima (0–255), saturação, médias de R, G e B, porcentagem estourada e esmagada, e uma linha de indícios (escuro, claro, pouco contraste, dominante de cor, pouca saturação). Os números são indício; o quadro confirma. Uma dominante só é defeito se um branco ou cinza da cena estiver colorido: pôr do sol e luz de vela são quentes de propósito.

## 2. Correção básica

Uma cadeia só, nesta ordem, e só com o que a medida pediu:

1. **balanço de branco** com `colortemperature=temperature=<K>` (6500 é neutro; menor esquenta, maior esfria) ou `colorbalance` por faixa (`rs`, `gs`, `bs` nas sombras, `rm`… nos meios, `rh`… nas altas, de −1 a 1);
2. **exposição e contraste** com `eq=brightness=<-1 a 1>:contrast=<0 a 2>:gamma=<0,1 a 10>` ou `curves` (pontos `x/y` de 0 a 1, por exemplo `curves=master='0/0 0.25/0.20 0.75/0.82 1/1'` para um S suave);
3. **saturação** com `eq=saturation=<0 a 3>` (1 = igual).

`eq` trabalha em YUV e não precisa de nada. `colortemperature`, `colorbalance`, `curves` e `lutrgb` trabalham em RGB: a cadeia vai entre `scale=in_color_matrix=bt709:in_range=tv,format=gbrp,` e `,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p`, senão o FFmpeg converte em BT.601 e o filtro vê outra cor (origem HD; SD passa antes pela conversão da seção 6).

Passos pequenos: `brightness` ±0,05, `contrast` 1,05–1,15, `saturation` 1,1–1,2, `colortemperature` ±500 K. Correção grande demais estoura as altas e deixa a pele laranja. Valores, exemplos e como ler cada medida: `references/basic.md`.

## 3. CDL como raciocínio

O ASC CDL descreve uma correção em quatro números por canal, e é a forma de pensar o plano antes de escolher o filtro:

- **slope** (ganho): multiplica; mexe mais nas altas. `slope` 1,1 no vermelho = vermelho 10% mais forte nas partes claras.
- **offset**: soma; levanta ou abaixa tudo por igual, mais visível nas sombras.
- **power** (gama): curva os meios-tons sem mexer no preto e no branco.
- **saturação**: depois dos três, para todos os canais.

saída = (entrada × slope + offset) ^ power. No plano, dizer a correção nesses termos ("slope 1,05 no azul para tirar o amarelo das altas") e depois o filtro que faz isso (`colorbalance` nas altas, `curves` por canal). Quando o usuário mandar valores de CDL, aplicar com `lutrgb` (fórmula em `references/basic.md`).

## 4. LUT do usuário

Gravar o script de `references/lut.md` em `.video-production-tmp/lut.py`. Ele confere a LUT antes de qualquer render (arquivo existe, `.cube`, `LUT_3D_SIZE` ou `LUT_1D_SIZE`, número de linhas certo, só números, domínio válido) e testa um quadro com `lut3d`:

```bash
python3 -I .video-production-tmp/lut.py "videos/aula.mp4" "luts/filme.cube" --so-conferir
python3 -I .video-production-tmp/lut.py "videos/aula.mp4" "luts/filme.cube" "videos/edit/aula-lut-previa.mp4" --previa
python3 -I .video-production-tmp/lut.py "videos/aula.mp4" "luts/filme.cube" "videos/edit/aula-lut.mp4"
```

- Saída `LUT não encontrada` ou `LUT inválida` (código 3): **parar**. Nenhum vídeo é gravado, nem em `edit/` nem em outra pasta. A resposta começa com essas mesmas palavras ("LUT não encontrada: `filme.cube`", "LUT inválida: `filme.cube`"), diz onde procurou ou os motivos que o script listou, e pede o arquivo certo. Procurar o nome também na pasta do vídeo e na do projeto antes de dizer que não existe; se achar em outro lugar, dizer onde e perguntar se é aquele.
- LUT certa: prévia de 5 s (o script já reduz para o menor lado em 720 px), quadros lidos como imagem, depois o final. `--intensidade 0.5` mistura metade da LUT com a origem, quando o efeito for forte demais.
- A LUT espera uma entrada (em geral BT.709; LUT de câmera espera log, como S-Log3 ou V-Log). LUT de log num vídeo comum fica lavada ou estourada: perguntar de onde a LUT veio quando o resultado parecer errado. Detalhes: `references/lut.md`.

O script lê a origem com a matriz BT.709 explícita e grava em BT.709 dos dois lados da LUT; sem isso, o FFmpeg lê e grava em BT.601 por padrão e o preto e o branco saem deslocados (conferido em 2026-12-24: uma LUT de identidade mudava 9 níveis em média; com a matriz explícita, 1,5). O script não põe o caminho da LUT no filtergraph: copia para `.video-production-tmp/color/lut.cube` e roda o FFmpeg nessa pasta, então espaço, acento, apóstrofo e dois-pontos no nome não quebram nada.

## 5. Tom de pele

A pele fica numa faixa estreita de matiz, quase igual em todas as etnias (o que muda é a luminância). Conferir num quadro com rosto, ampliado: pele laranja ou magenta é o primeiro sinal de correção errada. Corrigir a cena inteira pelo balanço de branco antes de mexer na pele; se a pele ainda destoar, `colorbalance` nos meios-tons em passos de 0,02 a 0,05. Saturação acima de 1,2 quase sempre deixa a pele laranja.

## 6. Conversão de espaço de cor e HDR

Decidir pela lista de filtros (D-11):

```bash
ffmpeg -hide_banner -filters | awk '$2=="zscale" || $2=="colorspace" || $2=="tonemap"'
```

- **BT.601 para BT.709** (vídeo antigo, SD): `colorspace=all=bt709:iall=bt601-6-625` (ou `bt601-6-525` para 480 linhas). Com `zscale`: `zscale=min=470bg:pin=bt470bg:tin=601:m=709:p=709:t=709` (as três de entrada precisam vir juntas, senão o `zscale` não acha o caminho).
- **HDR para SDR** (`smpte2084` ou `arib-std-b67` com `bt2020`): só com `zscale` e `tonemap`, na cadeia de `references/hdr.md` (linear, conversão de primárias, `tonemap=hable`, volta para BT.709). Sem `zscale`, o `colorspace` não converte HDR: dizer que o recurso ficou de fora e mostrar como conseguir um FFmpeg com `zimg` (a `video-base` mostra; nada é instalado sem aprovação).
- Origem marcada só em parte (por exemplo `smpte170m` sem primárias): `colorspace` com `iall=` mais as marcas presentes (`ispace=smpte170m`), senão o filtro para em `unknown`.
- Nunca só trocar a etiqueta: marca diferente sem converter muda as cores no player.

## 7. Vários clipes

Para que clipes de câmeras ou horários diferentes combinem: medir todos, escolher um de referência (o que o usuário preferir, ou o mais neutro), e corrigir os outros na direção dele, começando pelo balanço de branco e pela luma média. Comparar os quadros lado a lado (`hstack`) antes de exportar. Não perseguir números idênticos: luz diferente continua diferente.

## 8. Saída, autoverificação e resposta

- Saída em `edit/<base>-<operação>.mp4` (`aula-lut.mp4`, `aula-cor.mp4`), `libx264 -crf 18`, `yuv420p`, `-fps_mode passthrough`, áudio copiado quando o MP4 aceita, e as três marcas: `,setparams=colorspace=bt709:color_primaries=bt709:color_trc=bt709` no fim do filtro, mais `-colorspace bt709 -color_primaries bt709 -color_trc bt709` (o FFmpeg 7.1 ignora as duas últimas quando usadas sozinhas). A cor foi mexida de propósito, então a marca entra mesmo numa origem sem marca (exceção à regra de corte da `video-base`). Origem SD ou marcada BT.601 passa antes pela conversão da seção 6: marcar BT.709 sem converter muda a cor no player.
- Medir de novo o final e comparar com a medida de antes; a linha `nota:` do script da LUT dá a mudança média de cor.
- Quadros PNG do final em `edit/verificacao/`, nos mesmos pontos da medida, lidos como imagem e comparados com os da origem.
- Dizer na resposta: o que a medida achou, o que foi aplicado (em termos de CDL e de filtro), os números antes e depois, cada recurso que ficou de fora e o que não foi verificado: como a cor fica na tela do usuário (monitor sem calibração mostra diferente) e em movimento.
