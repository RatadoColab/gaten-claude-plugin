# Conversões de espaço de cor e HDR

## Ler as marcas

`ffprobe -v error -select_streams v:0 -read_intervals "%+#1" -show_entries frame=color_space,color_primaries,color_transfer,color_range,pix_fmt -of compact "videos/aula.mp4"`

Ler do quadro (`frame`), não da faixa (`stream`): num vídeo de celular, o MP4 pode dizer `bt709`/`tv` e os quadros serem `bt470bg`/`pc`. O FFmpeg 8 mostra na faixa a marca do MP4, mas processa pela do quadro.

| Marcas | O que é |
|---|---|
| `bt709` nas três | SDR em HD: nada a converter |
| sem marca, HD (largura ≥ 1280 ou altura > 576) | o player supõe BT.709 |
| sem marca, SD; ou `smpte170m`, `bt470bg` | BT.601: converter para BT.709 ao entregar |
| `bt2020nc` + `smpte2084` (PQ) ou `arib-std-b67` (HLG) | HDR: converter para SDR antes de editar a cor ou entregar em SDR |

## Escolha pelo filtro (D-11)

```bash
ffmpeg -hide_banner -filters | awk '$2=="zscale" || $2=="colorspace" || $2=="tonemap" || $2=="libplacebo"'
```

- `zscale` (biblioteca zimg): converte matriz, primárias, transferência e faixa, inclusive PQ e HLG. É o caminho para HDR.
- `colorspace`: converte entre BT.601, BT.709 e BT.2020 em SDR; não lê PQ nem HLG.
- `tonemap`: comprime o brilho do HDR para caber no SDR; trabalha em luz linear e ponto flutuante, por isso vem entre `zscale`s.
- `libplacebo`: faz tudo, mas precisa de Vulkan, que quase nunca existe num servidor ou num computador sem placa. Só com o filtro na lista e um teste de 1 quadro que funcione.

## BT.601 para BT.709

```bash
-vf "colorspace=all=bt709:iall=bt601-6-625:fast=1,format=yuv420p"
-vf "zscale=min=470bg:pin=bt470bg:tin=601:m=709:p=709:t=709,format=yuv420p"
```

`bt601-6-525` em vez de `625` para material de 480 linhas (NTSC); no `zscale`, `min=170m:pin=170m:tin=601`. No `zscale`, as três opções de entrada (`min`, `pin`, `tin`) vão juntas quando a origem não tem marca; conferido em 2026-12-24 no FFmpeg 6.1.1: sem elas, `no path between colorspaces`.

## HDR para SDR

```bash
-vf "zscale=t=linear:npl=100,format=gbrpf32le,zscale=p=bt709,tonemap=tonemap=hable:desat=0,zscale=t=bt709:m=bt709:r=tv,format=yuv420p" \
  -colorspace bt709 -color_primaries bt709 -color_trc bt709
```

1. `zscale=t=linear:npl=100`: tira a curva PQ ou HLG; `npl=100` diz que 100 nits é o branco do SDR.
2. `format=gbrpf32le`: ponto flutuante, para não perder as altas no meio da conta.
3. `zscale=p=bt709`: primárias BT.2020 para BT.709.
4. `tonemap=tonemap=hable:desat=0`: comprime o brilho; `hable` guarda detalhe nas altas; `mobius` fica mais perto do original nos meios; `reinhard` é mais simples. `desat=0` não dessatura as altas.
5. `zscale=t=bt709:m=bt709:r=tv`: volta para a curva e a matriz BT.709, faixa limitada.

Conferido em 2026-12-24 no FFmpeg 6.1.1, num padrão de teste convertido para PQ com BT.2020 a 1.000 nits: a cadeia roda e sai `yuv420p` com as três marcas `bt709` (luma 36 / 135 / 222 no padrão, não no vídeo do usuário). Resultado de tonemap varia muito com o material: prévia de 5 s e quadros lidos como imagem antes do final, e dizer que a aparência é uma aproximação do HDR.

Sem `zscale`: o recurso fica de fora. Dizer isso e mostrar como conseguir um FFmpeg com `zimg` (a `video-base` mostra como instalar; nada é instalado sem aprovação). Nunca só trocar a etiqueta de `smpte2084` para `bt709`: a imagem fica cinza e lavada.

## Faixa (range)

`tv` (limitada, 16–235) é o padrão de vídeo; `pc` (cheia, 0–255) aparece em gravação de tela e de celular. Converter com `zscale=r=tv` ou `scale=in_range=pc:out_range=tv` e marcar `-color_range tv`; trocar só a marca deixa o preto cinza ou esmaga as sombras.
