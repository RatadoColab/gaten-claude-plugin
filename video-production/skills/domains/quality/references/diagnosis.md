# Diagnóstico de qualidade

O diagnóstico vem antes de qualquer filtro. Ele responde três perguntas: há defeito? qual? quanto? Sem defeito, a resposta ao usuário é essa, com os números, e nenhum vídeo é gerado.

## O que cada medida diz

| Medida | Como | Defeito provável | Leitura |
|---|---|---|---|
| Entrelaçamento | `idet` no vídeo inteiro (contagem `Multi frame detection`) | mais da metade dos quadros TFF ou BFF | Vale o `idet`, não o `field_order` declarado: arquivo progressivo marcado como entrelaçado (e o contrário) é comum. Só com entrelaçamento medido entra o `bwdif`. |
| Ruído | PSNR da luma entre o quadro e ele mesmo com `median=radius=1` (mediana 3×3), em cerca de 120 quadros | abaixo de 30 dB; de 30 a 36 dB conferir nos quadros | Ruído é pixel isolado, que a mediana apaga: quanto mais ruído, menor o número. Bordas finas (texto, grade) também baixam um pouco. |
| Borrão | `blurdetect` (0 é nítido), nos mesmos quadros | acima de 8 | Depende do conteúdo: céu liso e fundo desfocado de propósito sobem o número. |
| Compressão | bits por pixel por quadro (taxa de bits do vídeo ÷ largura ÷ altura ÷ fps; sem a taxa da faixa, como em MKV e WebM, a soma dos pacotes de vídeo) | HEVC, VP9 e AV1 abaixo de 0,015; os outros (H.264, VP8, MPEG-2…) abaixo de 0,03 | Só indício: imagem simples (gravação de tela, desenho) comprime muito sem defeito. Conferir blocos nos quadros. |
| Tremido | `vidstabdetect` numa cópia com 640 px de largura (com `fileformat=ascii` onde a opção existe); mediana do movimento local por quadro, menos a mediana da janela de 15 quadros | acima de 0,5% da largura por quadro | Panorâmica constante não conta; só a oscilação. Sem `vidstabdetect` neste FFmpeg, ou com o arquivo da análise ilegível, sai "não medido", nunca "não". |

Os limites foram calibrados em 2026-12-23 no FFmpeg 6.1.1, num padrão de teste de 1920×1080 (`testsrc2`) limpo e em cópias com defeito:

| Cópia | Ruído (dB) | Borrão | Bits por pixel | Tremido | `idet` |
|---|---|---|---|---|---|
| limpa | 37,6 | 4,8 | 0,086 | 0,10% | progressivo |
| ruído (`noise=alls=20`) | 27,1 | 2,8 | 3,4 | 0,24% | indefinido |
| borrada (`gblur=sigma=3`) | 62,8 | 11,4 | 0,024 | 0,13% | progressivo |
| entrelaçada (`tinterlace`) | 26,3 | 4,5 | 0,216 | 0,21% | TFF |
| comprimida (300 kb/s) | 50,3 | 7,7 | 0,005 | 0,08% | progressivo |
| tremida (F8, deslocamento de até 30 px por quadro) | 37,2 | 5,0 | 0,112 | 2,67% | progressivo |

Em vídeo real os números são indício. A cópia borrada mostra o limite: imagem lisa comprime bem e cai abaixo do limite de bits por pixel sem ter blocos. A entrelaçada mostra o outro: o pente das linhas alternadas baixa a medida de ruído. Por isso o resultado separa `DEFEITOS` (medida clara) de `A CONFERIR NOS QUADROS` (indício; aparece também ao lado dos defeitos), e o vídeo entrelaçado é diagnosticado de novo depois do `bwdif`.

## Os quadros

O script grava 3 quadros PNG, a 10%, 50% e 90% da duração, em tamanho original, em `.video-production-tmp/quality/`. Ler cada um como imagem e procurar: granulado ou pontos coloridos em áreas lisas (ruído), blocos quadrados ou faixas em degradê (compressão), linhas alternadas em bordas que se movem (entrelaçamento), contorno duplo ou mole (borrão). Um quadro parado não mostra tremido: para tremido sem medida, comparar a posição de um objeto fixo nos três quadros, sabendo que isso só pega deslocamento grande.

Quando o número diz uma coisa e o quadro outra, vale o quadro, e a resposta diz as duas.

## Resposta sem defeito

Exemplo do que dizer:

> Analisei o vídeo antes de mexer: ele está sem defeito de imagem. Entrelaçamento: não (todos os quadros progressivos). Ruído: 37,6 dB (abaixo de 30 seria ruído). Borrão: 4,8 (acima de 8 seria borrão). Compressão: 0,086 bit por pixel, folgado. Tremido: 0,10% da largura por quadro. Por isso não apliquei filtros: aplicar redução de ruído ou nitidez num vídeo limpo só piora. Se você vê algo específico (por exemplo, quer mais nitidez ou cores mais vivas), me diga e eu faço uma prévia.

Nenhum arquivo de vídeo, nem em `edit/` nem em outra pasta: mudar a etiqueta de cor, o volume ou o `faststart` não é melhoria de imagem e muda o que o usuário vê sem ele pedir (etiquetar BT.709 uma origem gravada em BT.601 desloca as cores). Cor e brilho não são deste diagnóstico: são da skill `color`, quando estiver no router.

## Script: diagnóstico

Gravar em `.video-production-tmp/diagnose.py`. Só lê o vídeo (caminho absoluto, para um nome com `:` não virar protocolo), testa a presença do `vidstabdetect` pela lista de filtros antes de usá-lo e grava os quadros na pasta de `--quadros`.

```bash
python3 -I .video-production-tmp/diagnose.py "videos/aula.mp4"
```

```python
# Uso: python3 -I diagnose.py <vídeo> [--quadros <pasta>]
# Diagnóstico antes de corrigir: entrelaçamento (idet), ruído, borrão (blurdetect), compressão (bits por
# pixel) e tremido (vidstabdetect, só se existir). Só lê o vídeo e grava 3 quadros PNG na pasta de --quadros
# (padrão .video-production-tmp/quality). Limites calibrados em vídeos sintéticos (2026-12-23): indício.
import json, os, re, shutil, statistics, subprocess, sys, tempfile
def opt(name, default=None):
    if name in sys.argv:
        i = sys.argv.index(name)
        if i + 1 >= len(sys.argv): sys.exit('ERRO: %s pede um valor' % name)
        v = sys.argv[i + 1]; del sys.argv[i:i + 2]; return v
    return default
frames_dir = opt('--quadros', '.video-production-tmp/quality')
if len(sys.argv) != 2: sys.exit('uso: diagnose.py <vídeo> [--quadros <pasta>]')
src = os.path.abspath(sys.argv[1])  # caminho absoluto: um nome com ":" não vira protocolo
if not os.path.isfile(src): sys.exit('ERRO: arquivo não encontrado: %s' % sys.argv[1])
def run(cmd, cwd=None):
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, cwd=cwd)
    return p.returncode, p.stdout.decode('utf-8', 'replace'), p.stderr.decode('utf-8', 'replace')
def ff(vf, cwd=None):
    return run(['ffmpeg', '-nostdin', '-hide_banner', '-nostats', '-i', src, '-map', '0:v:0', '-vf', vf,
                '-f', 'null', '-'], cwd)[2]
rc, out, err = run(['ffprobe', '-v', 'error', '-select_streams', 'v:0', '-show_entries', 'stream=codec_name,'
                    'width,height,avg_frame_rate,field_order,bit_rate:format=duration,bit_rate', '-of', 'json', src])
if rc != 0: sys.exit('ERRO: ffprobe falhou: %s' % err.strip()[:200])
info = json.loads(out)
if not info.get('streams'): sys.exit('ERRO: o arquivo não tem faixa de vídeo; não há imagem para diagnosticar')
s, fmt = info['streams'][0], info.get('format', {})
w, h, codec = int(s['width']), int(s['height']), s.get('codec_name', '?')
num, den = (s.get('avg_frame_rate') or '0/1').split('/')
fps = float(num) / float(den) if float(den) else 0.0
dur = float(fmt.get('duration') or 0)
rate = float(s.get('bit_rate') or 0)
if not rate and dur:  # MKV e WebM não dão a taxa da faixa: somar os pacotes de vídeo (o total do arquivo inclui o áudio)
    rc, o, _ = run(['ffprobe', '-v', 'error', '-select_streams', 'v:0', '-show_entries', 'packet=size', '-of', 'csv=p=0', src])
    rate = 8 * sum(int(x) for x in o.split() if x.isdigit()) / dur if rc == 0 else 0.0
has = lambda f: re.search(r'^\s*\S+\s+%s\s' % re.escape(f), run(['ffmpeg', '-hide_banner', '-filters'])[1], re.M)
step = max(1, int(round(fps * dur / 120))) if fps and dur else 10  # cerca de 120 quadros analisados
sel = "select='not(mod(n\\,%d))'" % step
found, lines = [], []
check, unmeasured = [], []
def item(name, verdict, text):
    lines.append('- %s: %s (%s)' % (name, verdict, text.replace('.', ',')))
    if verdict == 'SIM': found.append(name)
    if verdict == 'talvez': check.append(name)
    if verdict == 'não medido': unmeasured.append(name)
# Entrelaçamento: idet no vídeo inteiro (é rápido); só conta com mais da metade dos quadros entrelaçados
m = re.findall(r'Multi frame detection: TFF:\s*(\d+) BFF:\s*(\d+) Progressive:\s*(\d+) Undetermined:\s*(\d+)', ff('idet'))
tff, bff, prog, und = map(int, m[-1]) if m else (0, 0, 0, 0)
total = tff + bff + prog + und
item('entrelaçamento', 'não medido' if not total else 'SIM' if (tff + bff) / total > 0.5 else 'não',
     'idet: %d TFF, %d BFF, %d progressivos, %d indefinidos; campo declarado: %s'
     % (tff, bff, prog, und, s.get('field_order', 'nenhum')))
# Ruído: PSNR (luma) entre o quadro e ele mesmo com mediana 3x3; muito pixel isolado baixa o número
m = re.findall(r'PSNR y:([0-9.]+|inf)', ff('%s,format=yuv420p,split[a][b];[b]median=radius=1[c];[a][c]psnr' % sel))
noise = (99.0 if m[-1] == 'inf' else float(m[-1])) if m else None
if noise is None: item('ruído', 'não medido', 'o filtro psnr não respondeu')
else: item('ruído', 'SIM' if noise < 30 else ('talvez' if noise < 36 else 'não'),
     'diferença para mediana 3x3: %.1f dB; abaixo de 30 é ruído provável, de 30 a 36 conferir nos quadros' % noise)
# Borrão: blurdetect (0 = nítido)
m = re.findall(r'blur mean:\s*([0-9.]+)', ff('%s,blurdetect' % sel))
if not m: item('borrão', 'não medido', 'o filtro blurdetect não respondeu')
blur = float(m[-1]) if m else 0.0
if m: item('borrão', 'SIM' if blur > 8 else 'não', 'blurdetect %.1f; acima de 8 é borrão provável' % blur)
# Compressão: bits por pixel por quadro
bpp = rate / (w * h * fps) if rate and fps else 0.0
limit = 0.015 if codec in ('hevc', 'vp9', 'av1') else 0.03  # codecs modernos comprimem melhor
item('compressão forte', ('talvez' if bpp < limit else 'não') if bpp else 'não medido',
     '%.3f bit por pixel em %s; abaixo de %s conferir blocos nos quadros (imagem simples, como tela, também fica abaixo)'
     % (bpp, codec, limit))
# Tremido: oscilação do movimento global numa cópia de 640 px (panorâmica constante não conta)
def jitter(trf):
    mx, my = [], []
    for line in open(trf, encoding='utf-8', errors='replace'):
        if line.startswith('Frame'):
            lm = re.findall(r'\(LM (-?\d+) (-?\d+) ', line)
            mx.append(statistics.median(int(a) for a, b in lm) if lm else 0)
            my.append(statistics.median(int(b) for a, b in lm) if lm else 0)
    dev = lambda v: statistics.mean(abs(v[i] - statistics.median(v[max(0, i - 7):i + 8])) for i in range(len(v))) if v else 0
    return 100 * (dev(mx) + dev(my)) / 640 if mx else None  # sem linhas Frame (arquivo binário): não medido
if has('vidstabdetect'):
    tmp = tempfile.mkdtemp()
    ascii = ':fileformat=ascii' if 'fileformat' in run(['ffmpeg', '-hide_banner', '-h', 'filter=vidstabdetect'])[1] else ''
    ff('scale=640:-2,vidstabdetect=shakiness=5:result=x.trf' + ascii, cwd=tmp)
    if os.path.isfile(os.path.join(tmp, 'x.trf')):
        j = jitter(os.path.join(tmp, 'x.trf'))
        if j is None: item('tremido', 'não medido', 'o arquivo do vidstabdetect não pôde ser lido')
        else: item('tremido', 'SIM' if j > 0.5 else 'não', 'oscilação de %.2f%% da largura por quadro; acima de 0,5%% é tremido' % j)
    else:
        item('tremido', 'não medido', 'o vidstabdetect falhou')
    shutil.rmtree(tmp, ignore_errors=True)
else:
    item('tremido', 'não medido', 'sem vidstabdetect neste FFmpeg; conferir nos quadros')
# Quadros para olhar: 10%, 50% e 90% da duração, em tamanho original
for p in ('.video-production-tmp', frames_dir):
    if os.path.islink(p): sys.exit('ERRO: %s é um link para outra pasta: nada foi gravado; avisar o usuário' % p)
os.makedirs(frames_dir, exist_ok=True)
base = re.sub(r'[^A-Za-z0-9_-]+', '_', os.path.splitext(os.path.basename(src))[0])
shots = []
for pct in (10, 50, 90):
    png = os.path.join(frames_dir, '%s-diag-%02d.png' % (base, pct))
    if os.path.lexists(png): os.remove(png)
    if run(['ffmpeg', '-nostdin', '-v', 'error', '-y', '-ss', '%.3f' % (dur * pct / 100), '-i', src,
            '-map', '0:v:0', '-frames:v', '1', png])[0] == 0: shots.append(png)
print('Diagnóstico de %s: %dx%d, %s fps, %s, %.1f s' % (os.path.basename(src), w, h, ('%.3f' % fps).rstrip('0').rstrip('.').replace('.', ','), codec, dur))
print('\n'.join(lines))
print('Quadros para conferir: %s' % (', '.join(shots) or 'nenhum'))
if found and 'entrelaçamento' in found: print('Entrelaçado: desentrelaçar primeiro e diagnosticar de novo o resultado (o pente engana a medida de ruído).')
image = {'entrelaçamento', 'ruído', 'borrão'} & set(unmeasured)
if len(image) == 3: sys.exit('ERRO: nenhum quadro pôde ser medido: o vídeo não decodifica; não dizer que está sem defeito')
verdict = 'DEFEITOS: ' + ', '.join(found) if found else 'INCONCLUSIVO' if image else 'SEM DEFEITO' if not check else ''
if check: verdict += ('; ' if verdict else '') + 'A CONFERIR NOS QUADROS: ' + ', '.join(check)
print('RESULTADO: ' + verdict + ('; não medido: ' + ', '.join(unmeasured) if unmeasured else ''))
```
