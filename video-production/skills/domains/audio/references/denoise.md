# Redução de ruído de fala

Diagnóstico antes: medir o chão de ruído e o nível da fala, e ouvir pelos números, já que não dá para ouvir.

```bash
ffmpeg -nostdin -hide_banner -nostats -i "./aula.mp4" -map 0:a:0 \
  -af "astats=measure_overall=Noise_floor+RMS_level:measure_perchannel=none" -f null - 2>&1 | grep -E "Noise floor|RMS level"
```

Chão de ruído a menos de 20 dB do nível médio (RMS) indica ruído audível. Em trechos sem fala (`silencedetect`, `cutting`), o nível que sobra é o ruído.

## Ordem dos filtros

1. `highpass=f=80` (fala masculina grave: `f=60`): tira ronco, vento e vibração abaixo da voz.
2. Redução de ruído:
   - **`arnndn`** (rede neural, melhor em ruído que muda): precisa de um **arquivo de modelo** (`.rnnn`, por exemplo os do projeto rnnoise-models). Usar só se o arquivo existe na máquina (`find ~/.cache/video-production/models -name '*.rnnn'`, ou um que o usuário indicou): `arnndn=m='<caminho do modelo>'`, caminho entre aspas simples como manda a `video-base`. O filtro estar na lista não basta: sem o modelo ele não roda.
   - **`afftdn`** (sem arquivo, sempre disponível): `afftdn=nr=12:nf=-30` (reduz 12 dB num chão de ruído estimado em -30 dB). Ruído constante (ventilador, chiado): `tn=1` para acompanhar o ruído. Começar com `nr=10` a `12`; acima de 20 a voz fica "metálica".
3. Compressor para fala, se o volume varia muito: `acompressor=threshold=-20dB:ratio=3:attack=5:release=100`.
4. Normalização só se foi pedida (`loudness.md`, nesta pasta): o `--filtros` do script recebe a cadeia acima. Pedido só de ruído mantém o volume:

```bash
ffmpeg -nostdin -n -i "./aula.mp4" -map "0:v?" -map 0:a:0 -map "0:s?" -c:v copy -c:s mov_text \
  -af "highpass=f=80,afftdn=nr=12:nf=-30" -ar 48000 -c:a aac -b:a 192k -movflags +faststart "edit/aula-sem-ruido.mp4"
```

Som mono: `-b:a 160k` no lugar de `192k` (a 192, o FFmpeg 9.1 trava quando o som mono vem depois de silêncio).

`-c:s mov_text`: o MP4 não aceita SRT nem ASS copiados. Legenda em imagem (`hdmv_pgs_subtitle`, `dvd_subtitle`) não converte: tirar o `-map "0:s?"` e avisar. Saída em MKV: `-c:s copy`.

## Sem modelo do `arnndn`

Não baixar modelo sem aprovação (o download é tratado como instalação, D-12): usar `afftdn` e dizer ao usuário que o `arnndn` ficou de fora porque não há modelo nesta máquina. Oferecer, para ele escolher: mandar um arquivo `.rnnn` que já tenha, ou aprovar o download do modelo de uso geral (ruído e voz gerais) do repositório `github.com/GregorR/rnnoise-models`, pasta `marathon-prescription-2018-08-29` (conferido em 2026-12-23), para `~/.cache/video-production/models/`. O tamanho do arquivo não foi conferido: ver na página antes de pedir o sim, e dizer o tamanho na pergunta. Não chamar `arnndn` sem o arquivo, nem `ffmpeg -h filter=arnndn`.

## Conferir

Depois, medir o mesmo `astats` no arquivo final: o chão de ruído deve cair e o nível da fala ficar parecido. Dizer os números antes e depois, e que a avaliação de ouvido (voz natural, sem artefato) fica com o usuário.
