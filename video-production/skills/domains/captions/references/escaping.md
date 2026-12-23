# Escapes: ASS, VTT, drawtext e caminhos

Conferido no FFmpeg 6.1 (libass 0.17) em 2026-12-23, comparando quadros renderizados.

## ASS

| Caractere | No texto do evento | Por quê |
|---|---|---|
| `{` | `\{` | `{...}` abre um bloco de tags e o texto some |
| `}` | `\}` | fecha o bloco |
| `\` | `\` seguido de U+2060 (separador invisível) | `\N`, `\n`, `\h`, `\{` são comandos; o separador impede que a barra vire comando |

Ordem: primeiro a barra, depois as chaves. Comandos de propósito: `\N` quebra a linha (tradicional), `\h` é espaço que não quebra. Na libass, `\\` aparece como duas barras: não é escape.

## VTT

`&` → `&amp;`, `<` → `&lt;`, `>` → `&gt;` (nessa ordem, o `&` primeiro). Sem isso, `<já>` vira uma tag e some. O SRT não tem escape padrão: o texto vai como está no arquivo, mas não se queima um SRT direto (o FFmpeg o converte para ASS com estilo padrão de 384×288, e `{...}` vira tag): queimar sempre o ASS gerado pelos scripts, com o texto escapado.

## drawtext (título com texto do usuário)

O valor de `text=` passa por dois níveis de leitura do FFmpeg:

1. opção do filtro: barra invertida antes de `\`, `'` e `:`;
2. filtergraph: barra invertida antes de `\`, `'`, `,`, `;`, `[` e `]`, aplicada sobre o resultado do nível 1.

Com `expansion=none`, o `%` fica literal. Sem ele (`expansion=normal`, o padrão), antes do nível 1 escapar também `\` e `%` (`%` vira `\%`; sem isso, "Stray %"). Os três jeitos dão o mesmo quadro (conferido): `text=` com os dois níveis, com e sem `expansion=none`, e `textfile=` com `expansion=none`.

Rodar o FFmpeg pelo Python com lista de argumentos (sem shell): assim não há um terceiro nível, o do shell. Caminho de fonte ou de arquivo no filtergraph: regra da `video-base` (entre aspas simples, `\:` dentro, `/` no lugar de `\`; nome com apóstrofo copiado para um nome simples em `.video-production-tmp/`).

Sem o filtro `drawtext` (sem libfreetype): gerar um PNG do título com Pillow e aplicar com `overlay` (matriz da `video-base`).

## Script: texto do usuário → ASS, VTT e título

Gravar em `.video-production-tmp/text_tools.py`. Um evento com o texto inteiro, de `--inicio` a `--fim`; `--largura` e `--altura` do quadro onde o ASS é desenhado (depois de `scale`, `crop` e `pad`). O título usa `drawtext` com `text=` escapado, no alto do quadro, e copia o áudio.

```bash
python3 .video-production-tmp/text_tools.py "texto.txt" --ass "edit/aula.ass" --vtt "edit/aula.vtt" \
  --inicio 0 --fim 4 --largura 1920 --altura 1080
python3 .video-production-tmp/text_tools.py "texto.txt" --titulo "aula.mp4" "edit/aula-titulo.mp4" \
  --inicio 0 --fim 3 --fonte "$(fc-match -f '%{file}' 'DejaVu Sans')"
```

```python
# Uso: python3 text_tools.py <texto.txt> --ass <saída.ass> --vtt <saída.vtt> --inicio S --fim S --largura W --altura H
#      python3 text_tools.py <texto.txt> --titulo <vídeo> <saída.mp4> --inicio S --fim S --fonte <arquivo .ttf/.otf>
import os, subprocess, sys, tempfile
def opt(name, n=1):
    if name not in sys.argv: return None
    i = sys.argv.index(name)
    if i + n >= len(sys.argv): sys.exit('ERRO: %s pede %d valor(es)' % (name, n))
    v = sys.argv[i + 1:i + 1 + n]; del sys.argv[i:i + 1 + n]; return v if n > 1 else v[0]
def ass_esc(t): return t.replace('\\', '\\\u2060').replace('{', '\\{').replace('}', '\\}').replace('\n', '\\N')
def vtt_esc(t): return t.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')
def level(t, chars): return ''.join('\\' + c if c in chars else c for c in t)
def drawtext_value(t):  # expansion=none: nível da opção (\ ' :) e depois o do filtergraph (\ ' , ; [ ])
    return level(level(t, "\\':"), "\\',;[]")
def save(path, text):
    if os.path.exists(path): sys.exit('ERRO: %s já existe; escolher outro nome (-2, -3...)' % path)
    d = os.path.dirname(os.path.abspath(path))
    try:
        os.makedirs(d, exist_ok=True); fd, tmp = tempfile.mkstemp(dir=d, suffix='.tmp')
    except OSError as exc:
        sys.exit('ERRO: sem escrita em %s (%s); usar ./edit/ na pasta do projeto e avisar o usuário' % (d, exc))
    with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as fh: fh.write(text)
    os.replace(tmp, path)
def t_ass(x): c = int(round(x * 100)); return '%d:%02d:%02d.%02d' % (c // 360000, c // 6000 % 60, c // 100 % 60, c % 100)
def t_vtt(x): m = int(round(x * 1000)); return '%02d:%02d:%02d.%03d' % (m // 3600000, m // 60000 % 60, m // 1000 % 60, m % 1000)
ass_out, vtt_out, title = opt('--ass'), opt('--vtt'), opt('--titulo', 2)
st, en = float(opt('--inicio') or 0), float(opt('--fim') or 0)
W, H, font = int(opt('--largura') or 0), int(opt('--altura') or 0), opt('--fonte')
text = open(sys.argv[1], encoding='utf-8-sig').read().strip().replace('\r', '')
if en <= st: sys.exit('ERRO: --fim deve ser maior que --inicio')
if ass_out:
    if not (W and H): sys.exit('ERRO: --largura e --altura do quadro onde o ASS é desenhado (depois de scale/crop/pad)')
    size = round(H * 0.055)
    save(ass_out, ('[Script Info]\nScriptType: v4.00+\nPlayResX: %d\nPlayResY: %d\nScaledBorderAndShadow: yes\n\n'
        '[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, '
        'Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding\n'
        'Style: Default,DejaVu Sans,%d,&H00FFFFFF,&H00FFFFFF,&H00000000,&H80000000,0,0,0,0,100,100,0,0,1,%d,0,2,%d,%d,%d,1\n\n'
        '[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n'
        'Dialogue: 0,%s,%s,Default,,0,0,0,,%s\n') % (W, H, size, max(2, size // 14), round(W * .08), round(W * .08), round(H * .06), t_ass(st), t_ass(en), ass_esc(text)))
    print('gravado: ' + ass_out)
if vtt_out:
    save(vtt_out, 'WEBVTT\n\n%s --> %s\n%s\n' % (t_vtt(st), t_vtt(en), vtt_esc(text)))
    print('gravado: ' + vtt_out)
if title:
    video, out = title
    if not font or not os.path.isfile(font): sys.exit('ERRO: --fonte com o arquivo da fonte (fc-match -f "%{file}" "DejaVu Sans")')
    if os.path.exists(out): sys.exit('ERRO: %s já existe; escolher outro nome (-2, -3...)' % out)
    if os.path.basename(video).startswith('-') or ':' in os.path.basename(video): video = os.path.join('.', video) if not os.path.isabs(video) else video
    vf = ("drawtext=fontfile=%s:expansion=none:text=%s:fontsize=h*0.06:fontcolor=white:borderw=3:bordercolor=black"
          ":x=(w-text_w)/2:y=h*0.12:enable=between(t\\,%g\\,%g)") % (drawtext_value(font), drawtext_value(text), st, en)
    cmd = ['ffmpeg', '-nostdin', '-hide_banner', '-n', '-i', video, '-map', '0:v:0', '-map', '0:a?', '-vf', vf,
           '-c:v', 'libx264', '-crf', '18', '-pix_fmt', 'yuv420p', '-c:a', 'copy', '-movflags', '+faststart', out]
    p = subprocess.run(cmd)  # lista de argumentos: sem a camada do shell
    if p.returncode != 0: sys.exit('ERRO: o FFmpeg saiu com %d' % p.returncode)
    print('gravado: ' + out)
```

Conferir depois: abrir o `.ass` e o `.vtt` e ver o texto escapado (`\{`, `&amp;`); extrair um quadro PNG do título e da prévia da legenda queimada e conferir que todos os caracteres aparecem.
