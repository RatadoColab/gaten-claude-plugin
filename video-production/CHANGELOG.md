# Changelog

Todas as mudanças notáveis do plugin `video-production` serão documentadas neste arquivo.

O formato segue [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/),
e este plugin adere ao [Versionamento Semântico](https://semver.org/lang/pt-BR/).
As tags deste plugin têm a forma `video-production--v<versão>`, separadas das tags `v<versão>` do `fullstack-development`.

## [0.1.0] - Não lançado

Primeira versão.

### Adicionado

- **Edição por conversa:** o usuário pede em português e o assistente mede o vídeo, mostra um plano em linguagem
  simples, espera a aprovação, gera uma prévia, confere e só então entrega o arquivo final. O vídeo original
  nunca é alterado.
- **Comando de edição guiada:** `/video-production:new-edit` conduz a edição do começo ao fim, com até 4 perguntas,
  no máximo 3 correções e um relatório com as medidas do arquivo final e o que não pôde ser conferido.
- **Cortes e montagem:** cortar trechos, juntar vídeos, encurtar pausas, cortar pela transcrição e separar cenas,
  sem partir palavras nem criar estalos nas emendas. As pausas são achadas mesmo com o zumbido grave comum da rede elétrica.
  Um ruído de fundo que esconde pausas gera aviso, e nenhum trecho curto demais fica solto entre dois cortes, para a
  imagem não piscar.
- **Gravação de tela e de celular:** a taxa de quadros é medida quadro a quadro, porque o cabeçalho do arquivo pode
  errar, e a taxa variável é acertada antes de cortar, juntar, mudar a velocidade, dar zoom ou estabilizar, para imagem
  e som continuarem juntos. Gravação irregular sai com pelo menos 30 quadros por segundo.
- **Transcrição:** feita no próprio computador, com tempo por palavra, e reaproveitada enquanto o vídeo não muda.
  Quem não tem um motor de transcrição pode usar uma legenda que já exista.
- **Ordens faladas na gravação:** quem grava diz "Comando editor", a ordem e "fim do comando". Quando o usuário pede para
  seguir esses comandos, o plano lista cada ordem com o tempo e o que foi entendido; depois do sim, o assistente edita e
  tira do vídeo e da legenda os trechos em que elas foram faladas. Sem o pedido, ele só avisa que achou.
- **Legendas:** arquivo separado, faixa dentro do vídeo ou queimada na imagem, nos limites de leitura da legenda
  tradicional ou no estilo animado das redes sociais. Os tempos acompanham cortes, junções, velocidade e abertura.
- **Som:** volume ajustado para cada destino, redução de ruído, compressor e música de fundo que abaixa durante a fala.
- **Imagem:** diagnóstico antes de corrigir, redução de ruído, nitidez, desentrelaçamento, estabilização e aumento
  de resolução.
- **Cor:** correção básica, aplicação de LUT e conversão de HDR para SDR.
- **Efeitos:** transições, vídeo sobre vídeo, fundo verde, zoom, velocidade, formato vertical e ocultação de dados
  pessoais.
- **Títulos e aberturas animados**, com indicação das skills oficiais e aviso de licença em projetos Remotion.
- **Exportação por destino:** YouTube, Shorts, Reels, TikTok, WhatsApp, apresentação, arquivo mestre, GIF e
  tamanho máximo em MB.
- **Detecção do ambiente:** ao abrir uma pasta com vídeos, o plugin informa a versão do FFmpeg e os recursos que ele
  tem. Quando falta um recurso, usa uma alternativa e avisa. Nada é instalado nem baixado sem aprovação.

[0.1.0]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/video-production--v0.1.0
