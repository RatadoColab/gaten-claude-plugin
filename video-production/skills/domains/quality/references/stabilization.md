# Estabilização

## Qual método

Decidir pela lista de filtros, nunca pela versão (D-11):

```bash
ffmpeg -hide_banner -filters | awk '$2=="vidstabdetect" || $2=="vidstabtransform"'
```

- Os dois aparecem: **`vidstabdetect` + `vidstabtransform`** (libvidstab), em duas passadas.
- Falta um deles: **`deshake`**, numa passada, com o aviso ao usuário de que **a qualidade é menor** e de que o vidstab ficou de fora por falta da libvidstab nesta compilação do FFmpeg. Não chamar `vidstabdetect` para "testar": a chamada falha com `No such filter`.

## Duas passadas com vidstab

1. **Análise:** `vidstabdetect=shakiness=5:accuracy=15:result=<base>.trf` mede o movimento entre quadros e grava o arquivo de transformações. `shakiness` vai de 1 (pouco tremido) a 10 (muito); `accuracy` 15 é o máximo. A saída da passada é `-f null -`: só o `.trf` importa.
2. **Correção:** `vidstabtransform=input=<base>.trf:smoothing=30:optzoom=1:interpol=bicubic` suaviza o caminho da câmera numa janela de `smoothing` quadros para cada lado (30 = cerca de 1 s a 30 fps; mais alto, mais "câmera no tripé" e mais corte de borda) e aplica o zoom mínimo que esconde as bordas pretas (`optzoom=1`). Depois, `unsharp=5:5:0.8:3:3:0.0` leve, porque a interpolação amacia a imagem.

O `.trf` fica em `edit/<base>.trf`, ao lado da saída, para a prévia e o final usarem a mesma análise. O script roda o FFmpeg com a pasta `edit/` como pasta de trabalho e passa só o nome simples do `.trf` (letras, números, `-` e `_`), assim nada precisa ser escapado no filtergraph, nem com `:` ou apóstrofo no nome do vídeo.

Opções úteis:

- `tripod=1` nas duas passadas: câmera que deveria estar parada (tripé ou mesa). Trava no primeiro quadro; qualquer panorâmica vira corte de borda.
- `zoom=<n>` (porcentagem) com `optzoom=0`: zoom fixo, quando o automático corta demais. `optzoom=2` muda o zoom ao longo do vídeo (menos corte, mas o enquadramento "respira").
- `crop=black`: deixa bordas pretas em vez de cortar com zoom.

- `maxangle=0` (no script, `--sem-rotacao`): não corrige rotação. Serve quando o tremido é só de deslocamento e o vidstab inclina a imagem por engano (listras ou barras verticais, objetos que se movem sozinhos na cena).

Exemplo de calibração, no F8 (padrão de teste com deslocamento sintético de até 30 px por quadro, sem rotação, 1280×720), conferido em 2026-12-23 no FFmpeg 6.1.1; são números do padrão de teste, não do vídeo do usuário:

| Segunda passada | Oscilação depois (antes: 2,67% da largura) |
|---|---|
| `smoothing=30` | cerca de 1,2%, e as barras ficaram inclinadas |
| `smoothing=30:maxangle=0` | 0,92% |
| `smoothing=15:maxangle=0` | 0,75% |
| `smoothing=0:maxangle=0` | 1,43% |

`shakiness=10` e `smoothing=60` não melhoraram. Por isso o script avisa quando sobra mais de 0,5% e sugere a segunda versão com `--suavizar 15 --sem-rotacao`; entregar a de menor tremido medido. Num vídeo de câmera na mão, a rotação existe: tirar a correção de rotação só quando ela piora o resultado.

## deshake (sem libvidstab)

`deshake=rx=64:ry=64:edge=mirror`: uma passada, busca de até 64 px (o máximo do filtro) e bordas espelhadas. É mais fraco: no mesmo F8, a oscilação não diminuiu (2,67% antes e depois, medido com o vidstab da estação, que o usuário sem libvidstab não tem). Por isso a resposta diz que a qualidade é menor e que o resultado precisa ser conferido assistindo. Para estabilizar de verdade, o caminho é um FFmpeg com libvidstab (a `video-base` mostra como instalar; nada é instalado sem aprovação).

## Medida do tremido

Com `vidstabdetect` disponível, o script mede a oscilação do movimento global antes e depois, numa cópia de 640 px de largura: a mediana do movimento local de cada quadro, menos a mediana da janela de 15 quadros, em porcentagem da largura (panorâmica constante não conta). Se a oscilação não diminuiu, o resultado é `PROBLEMA`. Sem `vidstabdetect`, o tremido não é medido: dizer isso.

## Limites

- Borrão de movimento (o quadro já gravado borrado pelo tremido) não sai: a imagem fica estável e continua borrada nos trechos de tremido forte.
- Obturador eletrônico (rolling shutter) deforma a imagem em tremido rápido; a estabilização não desfaz a deformação.
- O zoom automático corta as bordas: dizer ao usuário quanto da imagem pode sair, e oferecer `smoothing` menor se cortar demais.

## Script: estabilização

Gravar em `.video-production-tmp/stabilize.py`. Prévia (menor lado em 720 px) com `--previa`; final sem. O vídeo sai em H.264 CRF 18 `yuv420p`, o áudio é copiado e as marcas de cor seguem as da origem. A saída é escrita em `.video-production-tmp/` e só vai para o nome final quando os quadros e a duração conferem (até 0,05 s) e, com vidstab, quando o tremido diminuiu; reprovado, fica como `.rejeitado`. Recusa sobrescrever e recusa a saída igual à origem.

```bash
python3 .video-production-tmp/stabilize.py "videos/aula.mp4" "videos/edit/aula-estabilizado.mp4"
```

```python
# Uso: python3 stabilize.py <vídeo> <saída.mp4> [--previa] [--suavizar 30] [--zoom 0] [--sem-rotacao]
# Estabilização em duas passadas: vidstabdetect grava <base>.trf na pasta da saída (edit/) e vidstabtransform
# aplica; sem esses filtros, deshake (qualidade menor) e o aviso. Vídeo em H.264 CRF 18, áudio copiado.
# Confere quadros e duração contra a origem; com vidstab, mede o tremido antes e depois. Reprovado: .rejeitado.
import json, os, re, shutil, statistics, subprocess, sys, tempfile
def opt(name, default=None):
    if name in sys.argv:
        i = sys.argv.index(name)
        if i + 1 >= len(sys.argv): sys.exit('ERRO: %s pede um valor' % name)
        v = sys.argv[i + 1]; del sys.argv[i:i + 2]; return v
    return default
smooth, zoom = int(opt('--suavizar', '30')), float(opt('--zoom', '0'))
flags = {f: f in sys.argv for f in ('--previa', '--sem-rotacao')}
for f in flags:
    if flags[f]: sys.argv.remove(f)
preview, norot = flags['--previa'], flags['--sem-rotacao']
if len(sys.argv) != 3: sys.exit('uso: stabilize.py <vídeo> <saída.mp4> [--previa] [--suavizar 30] [--zoom 0] [--sem-rotacao]')
src, out = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])  # absolutos: ":" no nome não vira protocolo
if not os.path.isfile(src): sys.exit('ERRO: arquivo não encontrado: %s' % sys.argv[1])
if os.path.exists(out): sys.exit('ERRO: %s já existe; escolher outro nome (-2, -3...)' % sys.argv[2])
if src == out: sys.exit('ERRO: a saída não pode ser o arquivo de origem')
outdir = os.path.dirname(out); os.makedirs(outdir, exist_ok=True)
tmpdir = os.path.join(os.getcwd(), '.video-production-tmp'); os.makedirs(tmpdir, exist_ok=True)
def run(cmd, cwd=None):
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, cwd=cwd)
    return p.returncode, p.stdout.decode('utf-8', 'replace'), p.stderr.decode('utf-8', 'replace')
def probe(f):
    rc, o, e = run(['ffprobe', '-v', 'error', '-count_packets', '-select_streams', 'v:0', '-show_entries',
                    'stream=nb_read_packets,duration:format=duration', '-of', 'json', f])
    if rc != 0: sys.exit('ERRO: ffprobe falhou em %s: %s' % (os.path.basename(f), e.strip()[:200]))
    d = json.loads(o); st = (d.get('streams') or [{}])[0]
    return int(st.get('nb_read_packets') or 0), float(st.get('duration') or d.get('format', {}).get('duration') or 0)
filters = run(['ffmpeg', '-hide_banner', '-filters'])[1]
has = lambda f: re.search(r'^\s*\S+\s+%s\s' % re.escape(f), filters, re.M) is not None
vidstab = has('vidstabdetect') and has('vidstabtransform')
n_src, d_src = probe(src)
if not n_src: sys.exit('ERRO: o arquivo não tem faixa de vídeo')
base = re.sub(r'[^A-Za-z0-9_-]+', '_', os.path.splitext(os.path.basename(src))[0]) or 'video'
trf = base + '.trf'  # nome simples, lido com cwd = pasta da saída: nada a escapar no filtergraph
scale = ",scale='if(gt(iw,ih),-2,720)':'if(gt(iw,ih),720,-2)'" if preview else ''
def jitter(video):
    t = tempfile.mkdtemp()
    run(['ffmpeg', '-nostdin', '-v', 'error', '-i', video, '-map', '0:v:0', '-vf',
         'scale=640:-2,vidstabdetect=shakiness=5:result=j.trf', '-f', 'null', '-'], t)
    mx, my = [], []
    for line in open(os.path.join(t, 'j.trf'), encoding='utf-8', errors='replace') if os.path.isfile(os.path.join(t, 'j.trf')) else []:
        if line.startswith('Frame'):
            lm = re.findall(r'\(LM (-?\d+) (-?\d+) ', line)
            mx.append(statistics.median(int(a) for a, b in lm) if lm else 0)
            my.append(statistics.median(int(b) for a, b in lm) if lm else 0)
    shutil.rmtree(t, ignore_errors=True)
    dev = lambda v: statistics.mean(abs(v[i] - statistics.median(v[max(0, i - 7):i + 8])) for i in range(len(v))) if v else 0
    return 100 * (dev(mx) + dev(my)) / 640 if mx else None
if vidstab:
    t = os.path.join(outdir, trf)  # análise da origem: a prévia grava, o final reaproveita se for mais nova que a origem
    if not (os.path.isfile(t) and os.path.getmtime(t) >= os.path.getmtime(src)):
        rc, o, e = run(['ffmpeg', '-nostdin', '-hide_banner', '-v', 'error', '-y', '-i', src, '-map', '0:v:0', '-vf',
                        'vidstabdetect=shakiness=5:accuracy=15:result=%s' % trf, '-f', 'null', '-'], outdir)
        if rc != 0 or not os.path.isfile(t): sys.exit('ERRO: vidstabdetect falhou: %s' % e.strip()[-300:])
    vf = ('vidstabtransform=input=%s:smoothing=%d:optzoom=%d:zoom=%g:interpol=bicubic%s,unsharp=5:5:0.8:3:3:0.0'
          % (trf, smooth, 0 if zoom else 1, zoom, ':maxangle=0' if norot else ''))
    method = 'vidstab em duas passadas (%s em %s; suavização %d%s)' % (
        trf, os.path.basename(outdir) + '/', smooth, ', sem corrigir rotação' if norot else '')
else:
    vf = 'deshake=rx=64:ry=64:edge=mirror'
    method = 'deshake (sem vidstabdetect e vidstabtransform neste FFmpeg: qualidade menor que a do vidstab)'
part = os.path.join(tmpdir, os.path.basename(out))
if os.path.exists(part): os.remove(part)
rc, o, e = run(['ffmpeg', '-nostdin', '-hide_banner', '-v', 'error', '-i', src, '-map', '0:v:0', '-map', '0:a?',
                '-vf', vf + scale + ',format=yuv420p', '-c:v', 'libx264', '-crf', '18', '-preset', 'medium',
                '-c:a', 'copy', '-movflags', '+faststart', part], outdir)
if rc != 0:
    if os.path.exists(part): os.remove(part)
    sys.exit('ERRO: o FFmpeg falhou: %s' % e.strip()[-300:])
n_out, d_out = probe(part)
ok = n_out == n_src and abs(d_out - d_src) <= 0.05
print('Método: ' + method)
print('Quadros: %d na origem, %d na saída; duração do vídeo %.3f s e %.3f s' % (n_src, n_out, d_src, d_out))
if vidstab and not preview:
    b, a = jitter(src), jitter(part)
    if b is not None and a is not None:
        print('Tremido (oscilação por quadro, %% da largura): %.2f antes, %.2f depois' % (b, a))
        if a >= b: ok = False; print('O tremido não diminuiu.')
        elif a > 0.5:
            print('Ainda sobra tremido acima de 0,5%%%s.' % ('' if norot and smooth <= 15 else
                  ': gravar outra versão com --suavizar 15 --sem-rotacao (nome -2) e entregar a de menor tremido'))
elif not vidstab:
    print('Tremido não medido (a medida usa o vidstabdetect): conferir nos quadros e com o usuário.')
if ok:
    shutil.move(part, out); print('OK: ' + out)
else:
    os.replace(part, part + '.rejeitado'); print('PROBLEMA: saída reprovada, ficou em ' + part + '.rejeitado'); sys.exit(1)
```
