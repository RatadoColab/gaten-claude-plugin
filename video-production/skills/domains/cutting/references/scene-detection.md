# Detecção de cena

## `scdet` (FFmpeg)

O filtro `scdet` compara cada quadro com o anterior e marca mudança de cena quando a pontuação passa do limiar (`threshold`, de 0 a 100, padrão 10). Disponível no FFmpeg 6.1.

```bash
ffmpeg -hide_banner -nostdin -i "aula.mp4" -vf "scdet=threshold=10" -f null - 2>&1 \
  | grep -o 'lavfi.scd.time: [0-9.]*'
```

Cada linha `lavfi.scd.time: 12.4` é um tempo de corte. A linha completa também traz `lavfi.scd.score` (a força da mudança).

Como escolher o limiar:

- 10 (padrão): cortes secos entre planos diferentes.
- 5 a 8: pega também transições mais suaves, com risco de marcar movimento de câmera ou flash.
- 15 a 30: só mudanças fortes.

Com muitos falsos cortes (câmera na mão, luz piscando), subir o limiar ou juntar cortes a menos de 1 s um do outro.

## PySceneDetect (opcional)

Usar só se já estiver instalado (`command -v scenedetect`); nunca instalar sem aprovação. Saída sempre em `edit/`:

```bash
scenedetect -i "aula.mp4" -o "edit/cenas" detect-adaptive list-scenes
```

Gera um CSV com início e fim de cada cena em `edit/cenas/`. Com `split-video`, corta em arquivos separados (também em `edit/cenas/`). Conferir as opções com `scenedetect --help`, porque mudam entre versões.

## Do tempo de cena ao corte

1. Listar os tempos ao usuário (por exemplo: "achei 4 mudanças de cena: 0:12, 0:31, 0:58 e 1:20").
2. Com a aprovação, montar a EDL com um trecho por cena (`reason`: "cena 2") e renderizar pelo script de `many-cuts.md` (nesta pasta), ou gerar um arquivo por cena.
3. Um arquivo por cena com corte preciso: recodificar cada um. Com `-c copy`, cada corte cai no keyframe anterior; avisar.
4. Conferir num quadro PNG logo depois de cada corte se a cena nova começa ali.
