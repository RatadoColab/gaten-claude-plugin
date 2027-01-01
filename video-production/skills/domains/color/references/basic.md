# Correção básica e CDL

## Ler a medida

O script abaixo amostra quadros, mede em RGB (0–255) e dá indícios. Origem HD sem marca é lida como BT.709, como o player faz (o FFmpeg leria como BT.601). Limites usados (indício, não regra):

| Medida | Leitura |
|---|---|
| luma média < 70 | escuro: subir `gamma` ou `brightness`, ou levantar o meio da `curves` |
| luma média > 180 | claro: o contrário |
| luma de 0,5% a 99,5% em menos de 120 níveis | pouco contraste (imagem "lavada"): `contrast` ou uma `curves` em S |
| mais de 2% de pixels com luma ≥ 250 | altas estouradas: o detalhe que estourou na gravação não volta; dá para descer o branco para ficar menos agressivo |
| mais de 2% com luma ≤ 5 | sombras esmagadas: idem |
| canais diferem mais de 15 níveis na média | possível dominante de cor: conferir num branco ou cinza da cena antes de corrigir |
| saturação média < 20 | pouca saturação (pode ser de propósito, como preto e branco) |

Exemplo de calibração, conferido em 2026-12-24 no FFmpeg 6.1.1, num padrão de teste escurecido de propósito com `eq=brightness=-0.25:contrast=0.6,colortemperature=temperature=3500` (números do padrão, não do vídeo do usuário): luma 9 / 64 / 104, R 85 G 60 B 51, indícios "escuro", "pouco contraste" e "dominante de cor".

## Filtros

- `eq=brightness=B:contrast=C:gamma=G:saturation=S`: B de −1 a 1 (0 igual), C de 0 a 2 (1 igual), G de 0,1 a 10 (1 igual; maior clareia os meios), S de 0 a 3 (1 igual). Rápido e global.
- `curves`: pontos `x/y` de 0 a 1 por `master`, `red`, `green`, `blue`. S suave: `curves=master='0/0 0.25/0.20 0.75/0.82 1/1'`. Levantar sombras: `curves=master='0/0.03 0.5/0.52 1/1'`. Os `preset` (`lighter`, `increase_contrast`, `vintage`...) existem, mas são fortes.
- `colorbalance=rs=:gs=:bs=:rm=:gm=:bm=:rh=:gh=:bh=`: de −1 a 1 por canal em sombras (s), meios (m) e altas (h). `pl=1` preserva a luminosidade. Bom para dominante só nas altas ou só nas sombras.
- `colortemperature=temperature=K:mix=1:pl=0`: K de 1000 a 40000, 6500 neutro. Imagem azulada pede K menor (esquenta); amarelada pede K maior.

Uma cadeia, nesta ordem: balanço de branco, exposição e contraste, saturação.

```bash
-vf "scale=in_color_matrix=bt709:in_range=tv,format=gbrp,colortemperature=temperature=5800,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p,eq=brightness=0.04:contrast=1.08:saturation=1.1"
```

## ASC CDL com lutrgb

saída = (entrada × slope + offset) ^ power, por canal, com a entrada de 0 a 1; a saturação vem depois (`eq=saturation=`). Com os valores do usuário (exemplo: slope 1,05 / 1,0 / 0,95, offset 0,01 / 0 / 0, power 0,95 / 1 / 1,05):

```bash
-vf "scale=in_color_matrix=bt709:in_range=tv,format=gbrp,lutrgb=r='255*pow(clip(val/255*1.05+0.01\,0\,1)\,0.95)':g='255*pow(clip(val/255*1.0+0.0\,0\,1)\,1.0)':b='255*pow(clip(val/255*0.95+0.0\,0\,1)\,1.05)',scale=out_color_matrix=bt709:out_range=tv,format=yuv420p,eq=saturation=1.0"
```

O `scale` antes e depois fixa a matriz BT.709: sem ele o FFmpeg passa para RGB em BT.601 e o filtro vê outra cor (conferido em 2026-12-24 no FFmpeg 6.1.1: até 21 níveis de diferença em áreas saturadas). As vírgulas dentro da expressão vão escapadas (`\,`) para o FFmpeg não ler como fim do filtro. O `lutrgb` trabalha em 8 bits: em fonte de 10 bits, preferir `curves` ou uma LUT `.cube`.

## Tom de pele

No quadro ampliado, a pele deve ficar entre o amarelo e o vermelho, sem verde nem magenta. Correção da pele sozinha só depois do balanço de branco da cena, com `colorbalance` nos meios em passos de 0,02 a 0,05, e conferindo de novo no quadro.

## Script: medida

Gravar em `.video-production-tmp/measure.py`. Lê só a origem; não grava nada em `edit/`.

```python
# Mede a cor de um vídeo antes de corrigir (skill color do video-production). Uso:
#   python3 -I measure.py VIDEO [--quadros 5]
# Imprime, por quadro amostrado e na média: luma mínima, média e máxima (0-255), saturação média,
# médias de R, G e B e a porcentagem de pixels estourados (luma ≥ 250) e esmagados (≤ 5).
import argparse, json, os, subprocess, sys


def run(cmd):
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return p.returncode, p.stdout, p.stderr.decode('utf-8', 'replace')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('video')
    ap.add_argument('--quadros', type=int, default=5)
    a = ap.parse_args()
    a.video = os.path.abspath(a.video)  # um nome com ":" não vira protocolo de rede
    rc, out, err = run(['ffprobe', '-v', 'error', '-show_format', '-show_streams', '-of', 'json', a.video])
    if rc != 0:
        print('ERRO: ffprobe falhou: ' + err.strip()[-300:])
        sys.exit(2)
    info = json.loads(out)
    v = next(s for s in info['streams'] if s.get('codec_type') == 'video')
    # Valem as marcas do quadro, que os filtros usam; num celular, as do MP4 podem ser outras (o FFmpeg 8 mostra estas)
    out = run(['ffprobe', '-v', 'error', '-select_streams', str(v['index']), '-read_intervals', '%+#1', '-show_entries',
               'frame=color_range,color_space,color_primaries,color_transfer', '-of', 'json', a.video])[1]
    for q in (json.loads(out or '{}').get('frames') or [])[:1]:
        v.update({k: x for k, x in q.items() if k.startswith('color_') and x != 'unknown'})
    dur = float(info['format'].get('duration') or 0)
    tags = '/'.join(v.get(k) or 'sem marca' for k in ('color_space', 'color_primaries', 'color_transfer'))
    print('marcas de cor: %s; faixa: %s; pix_fmt: %s' % (tags, v.get('color_range') or 'não informada', v.get('pix_fmt')))
    untagged = not any((v.get(k) or 'unknown') != 'unknown' for k in ('color_space', 'color_primaries', 'color_transfer'))
    hd = int(v.get('width', 0)) >= 1280 or int(v.get('height', 0)) > 576
    # HD sem marca: ler como BT.709, como o player faz (o FFmpeg leria como BT.601)
    rd = 'scale=320:-2' + (':in_color_matrix=bt709' if untagged and hd else '') + ',format=rgb24'
    if untagged:
        print('leitura: %s (origem sem marca)' % ('BT.709, como o player supõe em HD' if hd else 'BT.601 (SD)'))
    rows = []
    for i in range(a.quadros):
        t = dur * (i + 0.5) / a.quadros
        rc, raw, _ = run(['ffmpeg', '-v', 'error', '-ss', '%.3f' % t, '-i', a.video, '-frames:v', '1', '-vf',
                          rd, '-f', 'rawvideo', '-'])
        if rc != 0 or not raw:
            continue
        px = memoryview(raw)
        n = len(px) // 3
        r = g = b = sat = 0
        lo = hi = 0
        ys = []
        for k in range(0, len(px), 3):
            R, G, B = px[k], px[k + 1], px[k + 2]
            r += R; g += G; b += B
            y = 0.2126 * R + 0.7152 * G + 0.0722 * B
            ys.append(y)
            mx, mn = max(R, G, B), min(R, G, B)
            sat += (mx - mn)
            if y >= 250: hi += 1
            if y <= 5: lo += 1
        ys.sort()
        row = dict(t=t, ymin=ys[int(n * 0.005)], yavg=sum(ys) / n, ymax=ys[int(n * 0.995) - 1],
                   sat=sat / n, r=r / n, g=g / n, b=b / n, hi=100.0 * hi / n, lo=100.0 * lo / n)
        rows.append(row)
        print('%7.2f s: luma %3.0f / %3.0f / %3.0f; saturação %5.1f; R %5.1f G %5.1f B %5.1f; estourado %4.1f%%; esmagado %4.1f%%'
              % (t, row['ymin'], row['yavg'], row['ymax'], row['sat'], row['r'], row['g'], row['b'], row['hi'], row['lo']))
    if not rows:
        print('ERRO: nenhum quadro lido')
        sys.exit(2)
    m = {k: sum(x[k] for x in rows) / len(rows) for k in rows[0]}
    print('média: luma %3.0f / %3.0f / %3.0f; saturação %5.1f; R %5.1f G %5.1f B %5.1f; estourado %4.1f%%; esmagado %4.1f%%'
          % (m['ymin'], m['yavg'], m['ymax'], m['sat'], m['r'], m['g'], m['b'], m['hi'], m['lo']))
    cast = max(m['r'], m['g'], m['b']) - min(m['r'], m['g'], m['b'])
    print('indícios: %s' % ('; '.join(x for x in (
        'escuro (luma média abaixo de 70)' if m['yavg'] < 70 else '',
        'claro (luma média acima de 180)' if m['yavg'] > 180 else '',
        'pouco contraste (de 0,5% a 99,5% dos pixels em menos de 120 níveis)' if m['ymax'] - m['ymin'] < 120 else '',
        'altas estouradas (%.1f%%)' % m['hi'] if m['hi'] > 2 else '',
        'sombras esmagadas (%.1f%%)' % m['lo'] if m['lo'] > 2 else '',
        'dominante de cor (canais diferem %.0f níveis na média; conferir num branco ou cinza da cena)' % cast if cast > 15 else '',
        'pouca saturação' if m['sat'] < 20 else '') if x) or 'nenhum'))


if __name__ == '__main__':
    main()
```
