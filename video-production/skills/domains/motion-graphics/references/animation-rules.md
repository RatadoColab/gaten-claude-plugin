# Regras de animação

## Easing

`p` é o andamento, de 0 a 1: `clip((t-T0)/D,0,1)`, com `T0` o começo e `D` a duração do movimento. Linear (`p` direto) começa e para de repente e parece defeito; usar sempre uma curva cúbica.

| Curva | Expressão | Uso |
|---|---|---|
| ease-out cúbico (desacelera) | `1-pow(1-p,3)` | entrada |
| ease-in cúbico (acelera) | `pow(p,3)`; opacidade na saída: `1-pow(p,3)` | saída |
| ease-in-out cúbico | `if(lt(p,0.5),4*pow(p,3),1-pow(2-2*p,3)/2)` | elemento que vai de um ponto a outro sem sair da tela |

Posição: `y='Y+40*pow(1-p,3)'` sobe 40 px até `Y` e para. Opacidade no `drawtext`: `alpha='1-pow(1-p,3)'`; num PNG, no canal alfa do `geq` (`pillow.md`, nesta pasta). As expressões vão entre aspas simples, por causa das vírgulas. O filtro `fade` é linear: serve para a imagem inteira, não para um texto que entra. A dissolução do cartão no vídeo (`xfade`) é uma transição, não um movimento, e fica linear.

## Tempos

| Item | Valor |
|---|---|
| entrada | 0,6 s (de 0,4 a 0,8) |
| texto parado | pelo menos 1 s, e cerca de 1 s a cada 15 caracteres |
| saída | 0,4 s, mais curta que a entrada; na abertura, junto com a dissolução do cartão (0,5 s) |
| atraso entre elementos (traço, título, subtítulo) | 0,15 s |
| deslocamento | 5% do menor lado |
| cartão de abertura | 3 a 5 s; padrão 4 s |

Num vídeo que termina com o título na tela, segurar o último quadro por pelo menos 1 s antes do fim (`tpad=stop_mode=clone:stop_duration=1`, com o áudio completado por `apad`).

## Sincronia com a fala

- O olho aceita a imagem um pouco antes do som, e não depois: começar a entrada 0,1 s antes do `start` da palavra.
- O tempo vem do JSON da skill `transcription` (`words`, com `word_timestamps: true`). Transcrição só por frase: usar o começo da frase e dizer que é aproximado.
- Com corte antes do título, os tempos da transcrição são os do vídeo original: transcrever o vídeo cortado ou somar a diferença. Com abertura, somar a duração do cartão.
- Lista falada: um título por item, cada um na sua palavra, com a saída do anterior antes da entrada do próximo.

## Legibilidade

- Corpo do título: 12% do menor lado sobre o vídeo, 19% no cartão, e menor se não couber; nunca menos de 4% (subtítulo, 2,8%).
- Texto em até 84% da largura. No vertical, ficar fora da área da interface dos aplicativos (`safe-margins.md` da skill `captions`).
- `inferior` termina a 80% da altura, para a legenda caber embaixo.
- Contraste: branco com contorno preto sobre vídeo (texto escuro ganha contorno branco); no cartão, fundo escuro e liso. Fundo com cores fortes sob o texto atrapalha a leitura mesmo desfocado.

## Conferir em quadros renderizados

Expressão certa no papel não prova nada: extrair quadros do arquivo. Quatro bastam: no meio da entrada (texto parcial e deslocado), no texto parado, no meio da saída e depois dela (sem texto). Ampliar um deles para ver acentos e contorno.
