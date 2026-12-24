# Auditoria dos vínculos de edições

A [revisão administrativa](https://business.roadrunners.run/administracao/agrega-revisao/) compara duas provas por vez dentro de cada agregador de edições. A função de auditoria recebe o calendário selecionado, com referência de 2024 a 2027. Considera eventos ativos com data e identificador de agregador positivo. Exclui os agregadores de tipo circuito. Não cria, desfaz ou aprova vínculos.

Cada par tem as provas em ordem cronológica, com desempate por ID. Quatro eventos no mesmo agregador geram seis comparações. Contagens de pares podem incluir a mesma prova várias vezes. No mesmo ano, duas fichas também formam um par para conferir se são etapas distintas, mais de uma edição, uma duplicata ou um erro de vínculo. Um agregador com uma única prova na janela fica sem comparação.

## Ordem de revisão

O nível é uma prioridade de conferência humana. A soma dos pontos não mede a probabilidade de erro.

| Nível | Critério |
| --- | --- |
| Alta | 5 pontos ou mais |
| Atenção | 1 a 4 pontos |
| Conferir dados | Nenhum ponto e falta de identificação, chegadas ou distribuição por distância, ou aviso de coleta |
| Sem alertas | Nenhum alerta nos critérios observados e dados disponíveis |

Dentro de cada nível vêm primeiro os pares de 2025 e 2026, depois a maior pontuação. Os IDs do agregador e das duas fichas estabilizam os empates. Uma divergência cadastral continua visível mesmo sem resultados. Um par regular ainda pode exigir confirmação nas páginas oficiais.

## Sinais cadastrais

| Sinal | Pontos |
| --- | ---: |
| Duas fichas no mesmo ano | 6 |
| Países diferentes, UFs diferentes ou municípios diferentes | 6, 5 ou 3, apenas o primeiro aplicável |
| Tipos de corrida diferentes | 4 |
| Números de etapa diferentes | 5 |
| Menção infantil, kids, infanto juvenil ou mirim em um lado apenas | 3 |
| Nomes com palavras distintivas nos dois lados e nenhuma em comum | 4 |
| Outras divergências de nome com pouca coincidência | 2 |
| Mais de 90 dias de diferença sazonal, ou 46 a 90 dias | 3 ou 1 |
| Ordinal repetido ou menor, ou avanço diferente do intervalo de anos | 3 ou 1 |

Compara-se a data mais recente deslocada para o ano antigo. O intervalo entre anos pode ser maior que um. Por exemplo, a primeira edição em 2025 e a terceira em 2027 são compatíveis. A interrupção de uma série também é possível. A pontuação dos ordinais só se aplica quando ambos os nomes informam edição e as datas são de anos diferentes.

O nome passa pela mesma normalização de edição, acentos e pontuação usada na geração, retirando o ano da própria prova. As etapas numéricas são comparadas separadamente, inclusive em algarismos romanos. A comparação usa as palavras distintivas do gerador, sem duplicar palavras repetidas. Quando há uma única palavra em cada lado, uma diferença de uma letra em palavras de pelo menos cinco caracteres é tolerada. Uma inclusão de patrocinador pode preservar todas as palavras de um dos lados. Se houver palavras exclusivas dos dois lados, o alerta de baixa coincidência usa o dobro das palavras comuns dividido pela soma das quantidades em cada nome, abaixo de 60%. Nomes distintos sem palavras comparáveis também recebem o alerta leve.

## Tamanho e distribuição da prova

A referência do [estudo anual](2026-12-18_panorama_crescimento.md) é uma chegada elegível por linha de resultado homologada com status final zero e marca de concluinte. A contagem não é de atletas únicos. A [auditoria dos resumos](2026-12-17_plano_resumos.md) registrou divergências de volume e precisão. Usar os dados individuais agregados por prova e quilometragem antes de comparar. As contagens operacionais podem ter mudado desde o fechamento da edição do estudo.

A função compartilha os mesmos critérios entre revisão de vínculos e análise de sugestões. O total feminino pode acompanhar a consulta para análise. A variação na participação feminina não altera a prioridade de revisão.

- Sem chegadas em uma ou nas duas provas, o porte e a distribuição ficam sem pontuação. Uma prova futura não vira uma queda de 100%.
- Uma razão de pelo menos 2 entre o maior e o menor total, com diferença de 50 ou mais chegadas, vale 1 ponto. Razão de pelo menos 4 e diferença de 100 ou mais valem 3 pontos no lugar do primeiro.
- A composição usa somente distâncias positivas com chegadas. Se a soma não fechar com o total de cada edição, a composição fica indisponível. O alerta de porte continua válido.
- Quando a composição observada está indisponível, o sistema compara as distâncias cadastradas nos dois eventos. Se as duas listas tiverem dados e nenhum percurso coincidir com a tolerância de 1%, a revisão exibe um aviso sem acrescentar pontos.
- A comparação ordena os percursos de cada edição por km. Admite diferença de até 1% da maior distância para acomodar diferenças de precisão, como 21 e 21,0975 km. Essa tolerância serve apenas à triagem. Os valores originais permanecem intactos.
- Em cada distância compatível, a parcela comum é a menor participação disponível nos dois anos. Cada parcela usada sai dos dois saldos. O que sobra depois de todos os encontros indica a parcela da distribuição que mudou. De 30% até menos de 60% vale 1 ponto. A partir de 60% vale 3 pontos, inclusive quando não há quilometragem comum.

Por exemplo, se a concentração em 5 km cair de 80% para 20% e o restante estiver em 10 km nos dois anos, a parcela comum será 40%. Os 60% restantes geram um alerta mesmo sem mudança na lista de percursos. Alterações de oferta, coleta parcial, interrupções ou mudanças legítimas de sede podem explicar os sinais. Conferir as fichas, o regulamento e as fontes de cronometragem antes de concluir que o vínculo está incorreto.

## Cálculo e testes

O arquivo `administracao/agrega-revisao/includes/audit.cfm` deve ser incluído depois de `matching.cfm`. A função `agregaReviewAudit(events, metrics)` recebe uma consulta de eventos e uma estrutura indexada por ID de evento, com total, feminino e mapa das chegadas por km. A função `agregaReviewCompareResults(firstMetric, secondMetric)` aceita estruturas vazias para dados ausentes. Ambas trabalham em memória.

Para testar em ambiente protegido, colocar cópias de `matching.cfm`, `audit.cfm` e `_codex/tests/agrega_audit_test.cfm` na mesma pasta e executar o último arquivo via ColdFusion. Todos os elementos da resposta JSON devem ter `passed` verdadeiro. As provas e os resultados são fictícios. O teste usa apenas memória.

## Conferência da coleta e de fichas paralelas

Com pelo menos 100 chegadas por lado, quando uma edição tem 0% ou 100% de chegadas femininas e a diferença ultrapassa 30 pontos percentuais, há um aviso para conferir se a coleta está completa. Outro aviso sinaliza um único percurso de cada lado com razão exata de dez entre os km. Essas verificações não somam pontos. Sem outro sinal, o aviso direciona o caso para **Conferir dados**. Uma prova exclusiva para mulheres ou uma alteração de distância pode ser legítima.

A tela consulta ainda outras fichas ativas do mesmo dia, município, UF, país e tipo, com nome normalizado igual ou o mesmo conjunto não vazio de palavras distintivas. Os totais das fichas paralelas aparecem separados. Não se somam resultados de inscrições possivelmente repetidas. O atalho na lista fica oculto nesses casos.

## Conferência de 18/12/2026, horário de Brasília

A busca percorreu 30.049 registros entre 2024 e 2027 e incluiu 2.257 pares na fila de revisão. A seleção é de uma pendência por evento. Um novo processamento após a revisão pode descobrir mais pares da mesma série. O estado das chegadas abaixo corresponde ao momento da geração, antes de conciliações editoriais ou corte da data do estudo.

| Anos | Sugestões incluídas | Com chegadas nos dois anos |
| --- | ---: | ---: |
| 2025 e 2026 | 1.120 | 627 |
| 2024 e 2025 | 614 | 345 |
| 2024 e 2026 | 327 | 145 |
| 2026 e 2027 | 116 | 0 |
| 2025 e 2027 | 48 | 0 |
| 2024 e 2027 | 32 | 0 |

A auditoria dos vínculos preexistentes comparou 3.768 pares em 2.389 agregadores. Houve 186 alertas altos em 54 agregadores. No [recorte principal de 2025 e 2026](https://business.roadrunners.run/administracao/agrega-revisao/?aba=auditoria&recorte=2025-2026) foram 1.637 pares, 1.027 com chegadas dos dois lados. Desses 1.637, 41 receberam prioridade alta, 281 atenção, 551 ficaram para conferência de dados e 764 sem alertas. As [41 comparações de alta prioridade](https://business.roadrunners.run/administracao/agrega-revisao/?aba=auditoria&recorte=2025-2026&nivel=alta) concentram-se em 21 agregadores. O grupo 498, por exemplo, contém provas em Niterói e em Aurora do Pará. No grupo 711, a Corrida dos Namorados das duas cidades pode ser conferida separadamente pelos anos e percursos. Os sinais pedem confirmação humana antes de modificar o cadastro.

### Cruzamento com a edição 733

Dos 991 pares da edição anual, 983 tinham ambos os IDs no mesmo agregador na data da consulta. Quatro desses 983 pares receberam alerta alto, 221 atenção, três pedem conferência de dados e 755 ficaram sem alerta. Os quatro prioritários são a Meia de Anápolis (525), Corrida da Fogueira (1079), Circuito Petrobrás em São José dos Campos (1450) e Terras Altas Trail Run (2309). Em Anápolis, a separação de 4.048 chegadas de 5 km já foi aplicada no estudo. No Terras Altas, as 111 chegadas da ficha de 2026 são femininas e de 7 km. Conferir a cobertura da coleta.

Os oito pares restantes têm fichas alternativas, divisão por percursos ou histórico de etapas. Em Só Para Elas e Uniprime Credicana Assis, há fichas sem chegadas vinculadas a agregadores no mesmo dia que outras fichas com 473 e 392 chegadas, respectivamente. Imaruí Ultra Trail, Circuito das Estações de inverno em Salvador e Somos Tão Jovens Run em Atibaia têm mais de uma ficha em 2025. A Corrida Otaviano Ferreira tem fichas distintas por percurso. Duas etapas ASICS de Recife e Salvador estão no mesmo agregador com outras cidades em 2026. O cruzamento não autoriza aplicar os totais operacionais ao estudo publicado.

### Publicação e reversão

Foram compilados e conferidos no Business os seis templates de `administracao/agrega-revisao/` na ordem `includes/audit.cfm`, `includes/analysis.cfm`, `includes/comparison.cfm`, `includes/matching.cfm`, `includes/backend.cfm`, `home.cfm`. O controle de acesso e o aceite rápido permaneceram com os hashes anteriores. A URL sem autenticação redirecionou ao início. As verificações de templates usaram execução protegida no servidor e a visualização em computador usou o HTML renderizado sem campos de sessão. Passaram 40 casos de descoberta, 44 de auditoria e 17 de integração em PostgreSQL descartável com CommandBox. O teste de integração inclui repetição, histórico, conflitos e reversão de uma geração com alteração concorrente.

O lote automático, sem autor individual, criou os grupos 6360 a 8616 e 4.514 candidatos. A checagem verificou a lista exata de chaves, os hashes de todos os vínculos e agregadores, além do histórico e candidatos dos grupos até 6359. Nenhum evento ficou em duas pendências e o recálculo devolveu zero novas propostas. As tabelas do estudo e os resultados permaneceram fora da escrita.

O diretório privado de recuperação é `/var/backups/business-agrega-pares-20261219-01a28bee-9n_l99vn`. Antes de restaurar, comparar os hashes de todos os arquivos com o manifesto. Repor os três arquivos anteriores a partir de `baseline` e retirar apenas os três includes novos se ainda corresponderem ao lote. A volta do código preserva a fila e as decisões posteriores. Não excluir um intervalo de IDs na reversão. Não há migração de banco.

## Aplicação posterior do lote ED2427-01A28BEE

O proprietário pediu para aplicar em lote os pares da fila e auditar os vínculos depois. A conferência do resultado ocorreu às 23h22 de 18/12/2026 em Brasília, já em 19/12 UTC. Esta operação foi pontual e não altera o aceite de sugestões futuras. As 27 decisões anteriores foram preservadas. Dos 2.230 pares pendentes no intervalo 6360 a 8616, foram aplicados 2.185 e permaneceram 45 para análise. Os 1.737 agregadores novos receberam os IDs 4383 a 6119. Em 106 nomes foi acrescentado o sufixo de cidade. Outros 448 pares aproveitaram 434 agregadores existentes. Foram preenchidos 3.922 vínculos vazios e nenhuma prova teve o agregador substituído.

| Período | Pares aplicados |
| --- | ---: |
| 2025–2026 | 1.074 |
| 2024–2025 | 603 |
| 2024–2026 | 317 |
| 2026–2027 | 115 |
| 2025–2027 | 46 |
| 2024–2027 | 30 |

As exceções incluem agregadores conflitantes, anos e nomes incompatíveis, provas infantis, etapas ou modalidades diferentes, colisões de nome no município, duas entradas para o mesmo ano, destinos com alerta alto e divergências de porte e distâncias associadas a nomes pouco específicos. A planilha de auditoria registra os motivos por grupo. Os grupos e os dois candidatos de cada par aplicado têm o identificador do lote em `review_note`, `reviewed_by` nulo e o vínculo anterior em `id_agrega_evento_atual` de cada candidato. A operação não representa verificação humana individual.

A conferência comparou os 2.257 grupos, 4.514 candidatos, 10.082 fichas no escopo e os agregadores antes e depois. A primeira tentativa voltou integralmente por uma referência ambígua na conferência final, com igualdade das quatro fotografias após a reversão. A sequência avançou normalmente. A execução corrigida confirmou as quantidades e os vínculos na mesma transação. Uma leitura independente conferiu os recibos, os dados preservados e as 45 pendências na tela. Resultados, percursos, circuitos e o estudo anual ficaram fora da escrita.

A auditoria posterior contou 6.445 combinações de edições em 4.177 agregadores, incluindo 2.746 comparações de 2025 com 2026. Há chegadas dos dois lados em 1.652 dessas comparações, incluindo 594 dos 1.074 novos pares diretos. Os vínculos do lote geraram 463 comparações adicionais com outras edições. Há seis alertas altos nos pares diretos e cinco adicionais, distribuídos por dez agregadores. Os alertas indicam prioridade de conferência antes de analisar o crescimento. O [filtro de alta prioridade de 2025–2026](https://business.roadrunners.run/administracao/agrega-revisao/?aba=auditoria&recorte=2025-2026&nivel=alta) abrange todo o histórico. Seus 45 alertas naquele momento são independentes das 45 pendências da [fila](https://business.roadrunners.run/administracao/agrega-revisao/).

### Recuperação do lote de vínculos

O diretório restrito `/var/backups/business-agrega-ed2427-01a28bee` contém a fotografia anterior dos registros afetados, manifesto, recibos, resumo, scripts e roteiro de reversão seletiva, compactados individualmente. A versão executada está em `batch2.sql.gz` e `apply2.cfm.gz`. O SHA-256 do conteúdo descompactado de `payload.json.gz` é `2086765e484b76c0b1a6392557bcc031d76dfa5b4dcff0bad34e7fe169421cb7`. O arquivo de reversão foi preparado, sem execução na base operacional. Uma futura reversão requer autorização, comparação com o recibo e teste em cópia isolada. A seleção é por IDs de grupos explícitos. O roteiro rejeita edições posteriores nos registros envolvidos, preserva os vínculos e destinos preexistentes e só remove agregadores criados pelo próprio lote quando continuam íntegros e sem referências. Não retroceder a sequência de IDs.
