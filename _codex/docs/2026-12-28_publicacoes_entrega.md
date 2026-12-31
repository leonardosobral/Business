# Publicações e entrega privada do anual de 2026

**28/12/2026 · Etapas 21 e 25.** A equipe revisa o material em [Publicações](https://business.roadrunners.run/estudo/central/?aba=publicacoes) e registra a aprovação em [Lançamentos](https://business.roadrunners.run/estudo/central/?aba=lancamentos). A aprovação editorial, a distribuição nominal e a abertura comercial são decisões independentes. Esta implementação mantém os preços privados e as vendas fechadas.

## Conferência por edição e pacote

1. Selecione a referência em [Estudos e edições](https://business.roadrunners.run/estudo/central/?aba=edicoes). A seleção automática acompanha a consolidação e uma seleção fixa preserva a versão em análise.
2. Confira a manutenção obrigatória, o término do período, o corte em 31/12/2026 e a última edição pronta com seu pacote mais recente. A Central mostra as pendências em conjunto.
3. Registre as dez decisões de qualidade. Q09 exige conferência sem ressalvas. Os demais controles admitem ressalva fundamentada com responsável.
4. Confira a web, o livro e o resumo na mesma referência. Registre a evidência e o responsável em cada item. Essas três entregas exigem conferência sem ressalvas. O anexo Tendências tem acompanhamento próprio e permanece fora da aprovação obrigatória do anual.
5. Confira novamente a situação antes de validar a aprovação, a antecipação e a abertura. Uma validação de cronograma registra a decisão da equipe. A emissão de convite, o envio de mensagem, o pagamento e a ativação de acesso ocorrem em operações separadas.

O [controle da Central](../../estudo/includes/StudyControl.cfc) usa o [manifesto da entrega](../../estudo/includes/StudyRelease.cfc). A assinatura da web identifica o resultado congelado do notebook e o arquivo JSON do pacote. Cada peça diagramada identifica os bytes do HTML e do PDF por SHA-256, além da referência, tipo de peça e origem de armazenamento. Ao tentar conferir uma peça alterada desde que a tela foi aberta, a Central pede nova leitura. O estado de revisão da peça reaparece se faltar sua assinatura ou se os arquivos divergirem, preservando a decisão anterior no histórico.

A assinatura do conjunto inclui a web, a íntegra, o resumo e as versões das 13 decisões obrigatórias. A aprovação grava o manifesto na auditoria do cronograma. Uma troca de referência, arquivo ou decisão obrigatória exige nova conferência. Falhas de consulta impedem a aprovação. O histórico conserva os registros anteriores e indica data, autoria, referência e assinatura quando disponíveis.

## Acesso do leitor

O ponto de entrada é [Meus estudos](https://business.roadrunners.run/estudos/?interesse=anual#biblioteca). A URL de entrega recebe o identificador da aprovação e o formato. O servidor consulta a identidade, a licença nominal e a publicação a cada requisição. A URL sozinha não concede direitos. O [rascunho administrativo](../../estudo/anual/_guard.cfm) mantém a proteção original.

| Formato | Edição integral | Imprensa |
| --- | --- | --- |
| Web | HTML da edição ilustrada aprovada | HTML do resumo aprovado |
| PDF | Livro com permissão de download | Resumo com permissão de download |
| CSV e JSON | Indicadores nacionais com permissão de exportação | Indisponíveis |

A [rota privada](../../estudos/entrega/index.cfm) consulta o [licenciamento](../../estudos/includes/StudyLicensing.cfc) e a [relação de publicações licenciáveis](../sql/2026-12-28_estudos_licencas.sql). Aplicam-se também a vigência, o embargo quando definido, os vínculos e as revogações. Uma consolidação posterior conserva a edição anteriormente concedida. Uma reabertura expressa ou uma revisão obrigatória posterior sobre a mesma referência suspende a elegibilidade do aceite anterior. Ao substituir uma aprovação da mesma referência, conferir o impacto nas licenças anteriores. O comprador não é transferido automaticamente.

O HTML da entrega usa a versão hospedada com os recursos incorporados, inclui o retorno à biblioteca no sumário, neutraliza os atalhos do rascunho administrativo e direciona o download ao endpoint protegido quando permitido. O arquivo offline que contém o PDF embutido é recusado. A liberação de HTML e PDF confere a assinatura dos próprios bytes enviados antes de preparar a resposta. Os formatos CSV e JSON conferem o resultado congelado e projetam os anos de 2025 e 2026 com provas cadastradas, com coleta, com concluintes, chegadas, pares e chegadas nas provas comparáveis. A extração deixa de fora a base individual e os dados técnicos de revisão.

O evento `STUDY_DELIVERY` em `estudo.auditoria_comercial` identifica a conta, a aprovação, o formato, a modalidade de entrega e a referência. O registro ocorre após a autorização e a preparação do conteúdo. Ele mede requisições atendidas. Não comprova leitura, download concluído ou faturamento. A indisponibilidade da gravação de uso não impede a resposta.

## Operação e verificações

- Conservar o diretório privado de cada edição licenciada. A auditoria guarda assinaturas e referências. A recuperação dos arquivos depende das cópias privadas versionadas. Nunca substituir uma edição indisponível pela mais recente.
- Antes da primeira distribuição, gerar HTML e PDF finais juntos e revisar também as URLs incorporadas ao próprio PDF. Publicar a peça hospedada no diretório privado da edição correspondente. O serviço recusa arquivos ausentes e assinaturas divergentes.
- As permissões precisam ser testadas em ambiente isolado com conta sem licença, acesso de imprensa, acesso à íntegra, download recusado, concessão e revogação por pessoa ou assento, embargo, nova edição e troca dos bytes de cada arquivo. Antes de liberar uma edição, conferir o sumário e a navegação na versão final. A edição parcial permanece restrita.
- O [teste de contrato e banco](../tests/estudo_publicacoes_entrega.test.cjs) executa as consultas sobre dados sintéticos em PGlite. Abrange a reabertura, a troca de pacote, o histórico, a persistência do direito histórico após nova consolidação, a extração restrita de indicadores e o evento de uso. Esses testes não exercitam o motor ColdFusion nem concedem acesso no ambiente real.

Para executar na raiz do Business com PGlite disponível, use `node --test _codex/tests/estudo_publicacoes_entrega.test.cjs _codex/tests/estudo_central_banco.cjs`. A variável `ESTUDO_PGLITE` permite indicar um módulo PGlite local.
