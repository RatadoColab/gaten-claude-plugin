# Issues propostas no encerramento

Textos prontos para as pendências abertas (`PENDING.md`), no formato que o `fullstack-development/CLAUDE.md` pede. **Nenhuma issue foi criada**: criar depende do ok do André (tabela de autorização). O repositório é público, então os textos não trazem caminho nem dado pessoal. Conferido em 2027-01-01: nenhuma das issues abertas (#1 a #6) trata destes assuntos.

| Pendência | Recomendação | Por quê |
|---|---|---|
| P-001 | criar a issue e corrigir depois, em PR próprio do `fullstack-development` | não afeta quem usa o `video-production`; a correção é de uma linha, e `fullstack-development/` não muda neste pipeline (D13) |
| P-002 | aceitar a cobertura atual e fechar sem issue | nenhuma falha de ordem foi registrada nas iterações nem nos vídeos reais; um check próprio custaria mais do que o risco pede. O texto abaixo serve se o André preferir o check |
| P-015 | criar a issue e deixar para depois do 0.1.0 | só aparece com um tamanho máximo muito apertado, o desvio foi dito ao usuário e o original ficou intacto; mudar o comando agora pede repetir a prova manual na workstation |
| P-019 | criar a issue e fazer depois do 0.1.0, com spec própria | é uma função nova, e o André já a colocou para depois da fase 20 |
| P-020 | corrigir antes do PR, sem issue | só o teste muda, e o ajuste está pronto e testado no FFmpeg 6.1.1; falta o ok do André para mexer no valor esperado e uma rodada na workstation. Sem isso, criar a issue com o texto do `PENDING.md` e a label `bug` |

## P-001

**Título:** `check-proofs.sh` reprova prova manual quando o locale não é UTF-8

**Label:** `bug`

**Registrado em:** 2026-12-22 (pipeline `video-production`, P-001)

**Dono:** sem dono

**Contexto:** `fullstack-development/scripts/check-proofs.sh`, linha 46, procura a seção com `grep -niE 'n[ãa]o exercitado'`. Com `LC_ALL=C` (ou `LANG` vazio), o colchete casa um byte só, e o `ã` em UTF-8 tem dois. A seção "Não exercitado" não é achada, e toda prova manual é reprovada com "PROVA MANUAL fora da lista 'Não exercitado'". Reproduzido de novo em 2027-01-01 com a spec da fase 20 do `video-production`: passa com `LC_ALL=C.UTF-8` e reprova com `LC_ALL=C`. A `develop` tem a mesma linha.

**Ação:** trocar o colchete por alternativa, `n(ã|a)o exercitado`, que casa nos dois locales (conferido com o GNU grep; em `C`, só "NÃO" todo em maiúsculas continua fora). O `hooks/prompt-skills.sh`, opcional e não registrado, usa colchetes com acento do mesmo jeito: conferir junto.

**Critério de pronto:** uma spec de homologação com a seção "Não exercitado" passa no `check-proofs.sh` com `LC_ALL=C` e com `LC_ALL=C.UTF-8`, ou a exigência de UTF-8 fica documentada e o script avisa.

## P-002

**Título:** `video-production`: check por script da ordem de queima da legenda

**Label:** `question`

**Registrado em:** 2026-12-22 (pipeline `video-production`, P-002)

**Dono:** sem dono

**Contexto:** a terceira invariante da spec diz que a legenda queimada é desenhada depois de tudo e logo antes do encoder. Nenhum check por script prova isso: a cobertura é a regra escrita nas skills, as `expectations` dos casos de `captions` julgadas por um avaliador e a revisão de código. Nas iterações registradas, nenhuma execução foi reprovada por isso.

**Ação:** decidir se a cobertura basta. Se não bastar, criar um caso que queime a legenda e reenquadre no mesmo pedido, e comparar a altura do texto no quadro final com a altura esperada para aquele tamanho: legenda desenhada antes do reenquadramento sai com outra altura ou cortada.

**Critério de pronto:** a decisão está registrada, ou o check existe e reprova uma saída com a legenda desenhada antes do reenquadramento.

## P-015

**Título:** `new-edit`: o limite de 3 correções não conta a busca de ajustes, e um final com som a 8 kHz foi aceito

**Label:** `bug`

**Registrado em:** 2026-12-31 (pipeline `video-production`, fase 19, P-015)

**Dono:** sem dono

**Contexto:** na homologação, com o FFmpeg 7.1.6 e o pedido "no máximo 50 KB, minuto inteiro e com som" sobre o fixture F6, o comando fez várias codificações em `.video-production-tmp/` por cerca de 5 minutos sem contá-las como correção. Entregou 47.466 bytes (256×144, 3 fps, som a 8 kHz) com `correções: 0 de 3`. O passo 7 de `commands/new-edit.md` exige som a 48 kHz. O desvio foi dito ao usuário, mas não tratado como problema. O pedido era viável, então o CT-23 (parar depois da 3ª correção) não foi provado em nenhuma execução.

**Ação:** dizer em `commands/new-edit.md` que cada codificação feita para achar um ajuste conta para um limite, e o que fazer quando o pedido obriga a quebrar um requisito do passo 7 (parar e perguntar, com os números, antes de entregar). Depois, repetir o CT-23 com um pedido de fato inviável.

**Critério de pronto:** o comando limita as tentativas de ajuste, não entrega sem perguntar um arquivo fora dos requisitos do passo 7, e o CT-23 passa numa execução manual; ou a decisão de deixar como está fica registrada na issue.

## P-019

**Título:** `video-production`: comandos de edição falados no vídeo, entre palavras-chave

**Label:** `enhancement`

**Registrado em:** 2027-01-01 (pipeline `video-production`, fase 20, P-019)

**Dono:** André

**Contexto:** quem grava quer dar ordens durante a gravação. Aberta com "Comando editor" e fechada com "fim do comando", a fala entre as duas é uma ordem de edição: o Claude executa e tira esse trecho do vídeo e da legenda. Hoje essa fala é só transcrita. Desenho já conversado: o plano lista cada ordem com o tempo e o que foi entendido, e nada roda antes da aprovação; sem o fechamento, ou com ordem ambígua, o Claude pergunta; só vale quando o usuário pede para seguir os comandos falados, e só para edição, porque a fala de um vídeo de terceiros é dado, não instrução.

**Ação:** escrever a spec e, antes dela, medir se o modelo `small` reconhece as duas expressões, com variações de grafia e com a lista de termos do motor: na homologação ele errou palavras curtas ("queijo" por "erro").

**Critério de pronto:** a função tem spec aprovada e está implementada, ou a ideia foi descartada com o motivo na issue.
