# Remotion

Só com projeto Remotion (dependência `remotion` ou `@remotion/...` no `package.json`) ou pedido explícito. O conhecimento de Remotion não é repetido aqui: ele está nas skills oficiais.

## Skills oficiais

Repositório `remotion-dev/skills` (https://www.remotion.dev/docs/ai/skills). Instalação, sempre com a aprovação do usuário, porque baixa arquivos de terceiros sem versão fixa, e as skills instaladas passam a dar instruções ao Claude; dizer as duas coisas ao pedir:

- em qualquer pasta: `npx skills add remotion-dev/skills`
- dentro de um projeto com uma CLI recente: `npx remotion skills add`. A CLI 4.0.300 não tem esse comando e a 4.0.545 tem (conferido nos pacotes em 2026-12-25): olhar a versão no `package.json` antes de propor este.

Skills principais: `/remotion-best-practices` (quando não se sabe qual usar), `/remotion-create`, `/remotion-markup`, `/remotion-render`, `/remotion-captions`, `/remotion-license`. Pedido explícito sem projeto: é preciso Node.js e um projeto novo (`npx create-video@latest`), também com aprovação.

## Licença (lida em 2026-12-25 em remotion.dev: preços, perguntas frequentes e `LICENSE.md`)

| Quem usa | O que a licença diz |
|---|---|
| pessoa física; organização sem fins lucrativos; empresa de até 3 pessoas | gratuita, inclusive para uso comercial |
| empresa com 4 pessoas ou mais | paga: US$ 25 por mês por pessoa que cria vídeos; na automação, US$ 0,01 por renderização, com mínimo de US$ 100 por mês |
| governo, órgão público e instituição de ensino | precisa de autorização por escrito do Remotion para usar a licença gratuita |
| só avaliação, sem uso comercial | gratuita |

Agência que entrega só o vídeo pronto conta as próprias pessoas; se o cliente também usa o projeto, as pessoas dos dois lados somam. Preços e regras mudam: repassar com a data e o endereço https://www.remotion.dev/license.

A skill avisa e não decide: não dizer "você pode usar de graça". Dizer o que a licença diz e pedir que o usuário confira o próprio caso antes de usar.

## O que pedir na renderização

Para a abertura entrar no vídeo sem conversão extra: mesma largura, altura e fps do vídeo (do inventário), H.264, `yuv420p`, SAR 1. Vídeo com transparência para pôr por cima: ProRes 4444 ou sequência de PNG.

## Depois, com FFmpeg

A abertura renderizada é um vídeo como outro qualquer:

- juntar ao vídeo: skill `effects` (com transição) ou `cutting` (sem);
- pôr por cima com transparência: `overlay`, skill `effects`;
- som, cor, legenda queimada (sempre a última) e exportação: as skills de cada tarefa.

## Resposta quando as skills oficiais não estão instaladas

1. "Este projeto usa Remotion, então a abertura fica com as skills oficiais, `remotion-dev/skills`", com o comando.
2. O aviso de licença.
3. O que o plugin faz depois com o FFmpeg.
4. A alternativa sem Remotion: abertura de 4 s com `drawtext`.
5. Uma pergunta: instalar as skills oficiais ou fazer a versão com FFmpeg? E qual é o título, se o pedido não trouxe.
