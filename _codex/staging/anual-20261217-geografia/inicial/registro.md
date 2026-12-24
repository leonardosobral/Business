## Registro de decisões e fontes

### 17/12/2026 · Carga física conferida · execução 560

[Leitor interno](https://business.roadrunners.run/estudo/anual/?ano=2026) · [Conferência da base](https://business.roadrunners.run/estudo/anual/carga.cfm) · [Fontes](https://business.roadrunners.run/estudo/?caderno=6&secao=69) · [Manutenção](https://business.roadrunners.run/estudo/?caderno=6&secao=70) · [Bases e espaço](https://business.roadrunners.run/estudo/bases/)

**Versão em uso pela equipe.** O leitor interno usa a célula 418, revisão 8, execução 560. O corte vai de 01/01 a 16/12 de cada ano. A última prova com conclusões em 2026 é de 13/12. A edição continua em preparação até o fechamento de dezembro e a aprovação editorial.

**Tabela física.** Recibo de estudo.fat_perfil_br_2026_20261217 conferido em 17/12 às 08h22 de Brasília, com status ready_for_review. Das 6.859.404 conclusões da carga, as consultas descontam uma vez as 973 cópias identificadas no Paraná pela execução 502. O total é de 6.858.431. Os 24 meses, as 42 linhas de idades e os 22.325 registros do calendário conferem após padronizar o tipo do código do município. Os 835 indicadores mantiveram os valores, numeradores e denominadores da execução anterior, 536, preservada no histórico.

**[Bases e espaço](https://business.roadrunners.run/estudo/bases/).** A página administrativa consulta o catálogo do PostgreSQL e as referências nas células SQL ativas. Reutilize a carga para ajustar consultas e congelar novas saídas. Gere outra base completa quando for preciso renovar a origem ou o corte. A recomendação é preservar a fonte do leitor, a carga mais recente, a anterior como reserva e as versões com dependências.

**Revisão de espaço em 17/12.** Quatro versões somam 4,50 GB com índices. O histórico de execuções ocupa 61,60 MB. A de 17/12 alimenta a leitura interna e a R2 de 16/12 fica como reserva. A versão de 09/11 tem três views sem data e referência da prévia arquivada. O DBA pode avaliar a primeira de 16/12 (1,21 GB) depois de conferir o script 462 e o uso do calendário na consulta de inativos e duplicidades 482. Antes de excluir é preciso verificar rotinas externas e SQL dinâmico, obter autorização e testar a restauração. Nenhum objeto foi removido.

No controle de qualidade, as nove consultas estavam congeladas e dez regras ainda bloqueavam a publicação. O rascunho permanece interno.

**Conferência por prova.** A carga de 17/12 confere com os calendários de controle 505 e 506, que incluem os eventos ativos do Brasil e já excluem as reservas das execuções 495 e 502. Os 24 meses da execução 538 coincidem com a 503. A execução 539 não encontrou divergências no total de conclusões nem nas femininas em nenhuma das 7.952 provas. Uma coleta exige pelo menos uma linha. Para contar uma conclusão exigimos homologação, status final zero e marca de concluinte. Cada participação conta uma vez. A mesma pessoa pode terminar várias provas.

| Ano | Cadastradas | Com coleta | Com conclusões | Conclusões | Femininas |
|---|---:|---:|---:|---:|---:|
| 2025 | 9.180 | 5.045 | 5.043 | 5.212.923 | 2.757.857 |
| 2026 | 12.487 | 8.000 | 7.952 | 6.858.431 | 3.729.310 |

**Mudanças desde a execução 442.** O lote de Caém aparece uma vez em São Paulo em 2025, com 1.559 conclusões no evento 33084. Em 2026 foram descontadas essas 1.559, outras 218 de provas fora do Brasil e 1.728 cópias confirmadas em Santos, Araraquara e no Paraná. A redução líquida foi de 3.505. Não aplicar esses descontos outra vez.

**Comparação das edições · 542.** São 985 pares, 907 pelo vínculo no portal e 78 pelo nome normalizado. O total registrado passou de 1.765.621 para 1.788.335 (+1,29%). Desses pares, 523 cresceram, 460 caíram e dois mantiveram o volume. Nos 713 com as mesmas distâncias, as conclusões passaram de 1.420.829 para 1.420.604 (−0,02%). Usamos a variação das somas. O calendário cadastrado cresceu 36,02% e o volume total observado cresceu 31,57%. A diferença de cobertura impede atribuir todo esse aumento a crescimento de público.

**Idades · 541 e 537.** O resultado por década confere integralmente com a 504. A idade em 31/12 tem prioridade quando há nascimento plausível. Classificamos 5.770.473 conclusões (84,14%). Outras 521.130 têm faixa ampla, 566.645 não têm idade informada e 183 têm faixa inválida sem nascimento utilizável. Uma faixa de 31 a 40 inclui quem tem 40 e cruza duas décadas. Evitar atribuir a década por aproximação. A regra de proximidade vale para gerações.

| Alerta i06 | Na origem | No anual | No anual sem nascimento válido |
|---|---:|---:|---:|
| Código ambíguo | 13 | 13 | 10 |
| Sobreposição no limite | 468 | 468 | 370 |
| Sem faixa seguinte confirmada | 7.188 | 7.186 | 5.706 |
| Total | 7.669 | 7.667 | 6.086 |

**Prioridades.** A execução 537 reconcilia os congelamentos 477, 483 e 506. Os 179.611 ajustes em 2.042 provas permanecem válidos. Não repetir o reprocessamento. Restam 557 provas na origem e 555 no recorte anual. Os 2.108 códigos M0015 ou F0015 sem comprovação, em cinco eventos da 496, já contam como idade desconhecida. Priorizar a revisão das outras 3.978 conclusões sem nascimento válido nesse grupo de alertas. Os alertas se sobrepõem às lacunas acima.

**Localidades, tempos e maratonas.** As 27 UFs fecham o volume nacional. A fila 540 tem 25 provas com cidade e UF, mas sem vínculo com a dimensão do BI (7.329 conclusões), e outras 15 com 86 tempos zerados. Conferir a largada antes de atualizar cada município. A execução 559 aponta 20 provas com resultado de 42 km sem percurso correspondente e seis sem triagem anterior. Para o desempenho de Floripa a fonte oficial 210 mantém 3.592 concluintes, 16 a menos que a base operacional.

### Histórico anterior à execução 560

### 17/12/2026 · Conciliação do leitor anual · execução 536

[Leitor interno](https://business.roadrunners.run/estudo/anual/?ano=2026) · [Conferência da base](https://business.roadrunners.run/estudo/anual/carga.cfm) · [Fontes](https://business.roadrunners.run/estudo/?caderno=6&secao=69) · [Manutenção](https://business.roadrunners.run/estudo/?caderno=6&secao=70)

**Versão em uso pela equipe.** O rascunho da célula 418, revisão 7, execução 536, usa os resultados agregados e congelados no notebook em 17/12. O corte vai de 01/01 a 16/12 de cada ano. A última prova com conclusões em 2026 é de 13/12. A edição continua em preparação até o fechamento de dezembro e a aprovação editorial.

**Tabela física.** O recibo da carga 515 ainda estava pendente na ativação. Cada agregado tem sua própria execução. Para conferir o estado atual, abra o painel da carga. Se o recibo da versão 20261217 aparecer, compare os volumes brutos com a 497, aplique a dedução da 502 uma única vez e confira os 24 meses com a 503 e as 42 linhas de idade com a 504. A versão anterior continua disponível no histórico, execução 442.

**Conferência por prova.** Os calendários 505 e 506 incluem os eventos ativos do Brasil e já excluem as reservas das execuções 495 e 502. Os 24 meses da execução 507 coincidem com a 503. A execução 508 não encontrou divergências no total de conclusões nem nas femininas em nenhuma das 7.952 provas. Uma coleta exige pelo menos uma linha. Para contar uma conclusão exigimos homologação, status final zero e marca de concluinte. Cada participação conta uma vez. A mesma pessoa pode terminar várias provas.

| Ano | Cadastradas | Com coleta | Com conclusões | Conclusões | Femininas |
|---|---:|---:|---:|---:|---:|
| 2025 | 9.180 | 5.045 | 5.043 | 5.212.923 | 2.757.857 |
| 2026 | 12.487 | 8.000 | 7.952 | 6.858.431 | 3.729.310 |

**Mudanças desde a execução 442.** O lote de Caém aparece uma vez em São Paulo em 2025, com 1.559 conclusões no evento 33084. Em 2026 foram descontadas essas 1.559, outras 218 de provas fora do Brasil e 1.728 cópias confirmadas em Santos, Araraquara e no Paraná. A redução líquida foi de 3.505. Não aplicar esses descontos outra vez.

**Comparação das edições · 510.** São 985 pares, 907 pelo vínculo no portal e 78 pelo nome normalizado. O total registrado passou de 1.765.621 para 1.788.335 (+1,29%). Desses pares, 523 cresceram, 460 caíram e dois mantiveram o volume. Nos 713 com as mesmas distâncias, as conclusões passaram de 1.420.829 para 1.420.604 (−0,02%). Usamos a variação das somas. O calendário cadastrado cresceu 36,02% e o volume total observado cresceu 31,57%. A diferença de cobertura impede atribuir todo esse aumento a crescimento de público.

**Idades · 509 e 537.** O resultado por década confere integralmente com a 504. A idade em 31/12 tem prioridade quando há nascimento plausível. Classificamos 5.770.473 conclusões (84,14%). Outras 521.130 têm faixa ampla, 566.645 não têm idade informada e 183 têm faixa inválida sem nascimento utilizável. Uma faixa de 31 a 40 inclui quem tem 40 e cruza duas décadas. Evitar atribuir a década por aproximação. A regra de proximidade vale para gerações.

| Alerta i06 | Na origem | No anual | No anual sem nascimento válido |
|---|---:|---:|---:|
| Código ambíguo | 13 | 13 | 10 |
| Sobreposição no limite | 468 | 468 | 370 |
| Sem faixa seguinte confirmada | 7.188 | 7.186 | 5.706 |
| Total | 7.669 | 7.667 | 6.086 |

**Prioridades.** A execução 537 reconcilia os congelamentos 477, 483 e 506. Os 179.611 ajustes em 2.042 provas permanecem válidos. Não repetir o reprocessamento. Restam 557 provas na origem e 555 no recorte anual. Os 2.108 códigos M0015 ou F0015 sem comprovação, em cinco eventos da 496, já contam como idade desconhecida. Priorizar a revisão das outras 3.978 conclusões sem nascimento válido nesse grupo de alertas. Os alertas se sobrepõem às lacunas acima.

**Localidades, tempos e maratonas.** As 27 UFs fecham o volume nacional. A fila 511 tem 25 provas com cidade e UF, mas sem vínculo com a dimensão do BI (7.329 conclusões), e outras 15 com 86 tempos zerados. Conferir a largada antes de atualizar cada município. A execução 535 aponta 20 provas com resultado de 42 km sem percurso correspondente e seis sem triagem anterior. Para o desempenho de Floripa a fonte oficial 210 mantém 3.592 concluintes, 16 a menos que a base operacional.

### Histórico anterior à execução 536

### 17/12/2026 · Pendências adicionais encontradas depois de preparar a carga 515

**O cenário da próxima revisão tem 6.858.431 conclusões.** A carga interna da célula 515 foi preparada com 6.859.404 até 16/12 e ainda inclui três cópias no Paraná. A simulação da célula 519, execução 502, desconta 973 conclusões, das quais 547 femininas. O cenário passa a 12.487 provas cadastradas, 8.000 com coleta, 7.952 com conclusões e 3.729.310 conclusões femininas. Reconciliar os meses, o calendário, o perfil e os pares de edições antes de atualizar o leitor. Não somar os totais repetidos nas linhas da simulação.

**Controles revisados.** Na [seção anual](https://business.roadrunners.run/estudo/?caderno=6&secao=69), a célula 520, execução 503, recalculou os 24 meses na origem. Em relação à 497, apenas maio (−235) e agosto (−738) de 2026 mudaram. A 521, execução 504, recalculou o perfil sobre 6.858.431 conclusões. Há 5.770.473 com década conhecida (84,14%), 521.130 com faixa ampla, 566.645 sem idade informada e 183 com faixa inválida sem nascimento utilizável. Essas consultas conferem os três pares da 502 antes de deduzir as cópias. A referência de 2025 continua com 5.212.923 conclusões até 16/12. Após o recibo da 515, aplicar o filtro da 502 nas consultas da edição e conferir com a 503 e a 504 antes de atualizar o leitor. Não descontar novamente quando a versão física já excluir essas cópias.

**Como localizar cópias que têm tempos diferentes.** A célula 516, execução 499, procura o mesmo arquivo de cronometragem na mesma data e UF. A 519 reconfere as chegadas individualmente. O tempo líquido da ficha a manter aparece no campo de tempo bruto da outra em todas as 973 linhas. Em 891 cópias o bruto é menor que o líquido. As três fichas a manter preservam os vínculos de conta. Nenhum cadastro foi removido.

| Prova | Manter | Descontar na próxima versão | Cópias | Bruto menor que líquido na cópia |
|---|---:|---:|---:|---:|
| KR Run | 43452 | 48389 | 438 | 397 |
| Pace e Poeira | 44174 | 50140 | 300 | 287 |
| AMAPAI Run | 38726 | 50138 | 235 | 207 |

**Intervalos vazios.** A célula 517, execução 500, detalha os 254 registros em 28 grupos de prova e categoria. Há 71 com nascimento utilizável. Dos demais, 56 têm indicação recuperável em provas infantis (36 idades individuais na Princesinha da Colina e 20 na categoria de 6 a 9 anos de outras duas provas), 82 usam marcadores sem idade e 45 exigem conferir os rótulos. Destes, 41 estão como `30 A 30 ANOS MAS` na Prosa & Segredo Sunset. A [divulgação da prova](https://corrida.wtennis.com.br/prosa-segredo-sunset-2026-campo-grande/) indica 30 a 39. Solicitar o regulamento ou a classificação corrigida antes de atribuir essa faixa. Não reprocessar esses rótulos em massa.

**Municípios.** A célula 518, execução 501, reúne sugestões de chave municipal para 20 provas com 6.381 conclusões. Checar as fontes caso a caso. Outras seis exigem tratamento separado. A 50140 é a cópia de Pace e Poeira. A 47565 requer atualizar a dimensão para Boa Esperança do Norte, [IBGE 5101837](https://www.ibge.gov.br/explica/codigos-dos-municipios.php). Conferir a largada da Aputrail 46698 e das duas provas de Alphaville 51116 e 51177. A 47128, com 220 conclusões, está cadastrada em Santa Elena de Uairén, AC. A [cobertura do Desafio Elite](https://clicksport.fotto.com.br/en/clicksport1) e o [Itamaraty](https://concordia.itamaraty.gov.br/ApiConcordia/Acordo/integra-acordo-html/6908) apontam para a Venezuela. Validar o local de largada antes de mudar o país. Essas 220 conclusões permanecem no cenário acima.

### 17/12/2026 · Provas repetidas e categorias genéricas · corte em 16/12

**Versão interna 20261217.** SQL de carga na seção 63, célula 515. Executar uma única vez no DataGrip. O recibo em `estudo.fat_perfil_br_2026_20261217_audit` é a confirmação da carga. Os números abaixo são controles independentes do notebook. A revisão editorial e a publicação são etapas separadas.

**Provas ativas no Brasil, de 01/01 a 16/12 nos dois anos.** A célula 513, execução 497, confere os 24 meses. Uma coleta exige pelo menos uma linha de resultado. Para contar uma conclusão, o registro precisa ser homologado, concluinte e ter status final zero. Uma pessoa pode concluir mais de uma prova.

| Ano | Cadastradas | Com coleta | Com conclusões | Conclusões |
|---|---:|---:|---:|---:|
| 2025 | 9.180 | 5.045 | 5.043 | 5.212.923 |
| 2026 | 12.490 | 8.003 | 7.955 | 6.859.404 |

**Conciliação com 20261216_r2.** A redução de 2.532 em 2026 soma 1.559 conclusões da prova 33084 em São Paulo, que devem ficar apenas em 2025, 755 cópias em duas provas e 218 conclusões de eventos fora do Brasil (42139 e 49630). Conferir os 1.559 IDs nos dois anos. O comparativo antigo conserva a duplicação desse lote.

**Fichas repetidas.** A triagem 480, execução 492, encontrou 51 pares. Na célula 511, execução 495, 20 têm evidência para contar uma vez e 31 permanecem em revisão. Das 14.899 conclusões nas cópias, 1.138 já saem pelo filtro de atividade. Desconto líquido de 13.761. Preservar os cadastros, os resultados e os vínculos no portal.

- [Corrida da Padroeira em Santos](https://www.apuracaodetempos.com.br/Resultados/1corridadapadroeira/Resultados.html) · 534 chegadas iguais. Manter 45955 e descontar 47353. Conferir à parte quatro registros da classificação PCD antes de considerar nova coleta. Caminhada fora do recorte de corrida.
- [Desafio Fit em Araraquara](https://resultado.chiptiming.com.br/resultados/2026/desafiofit2026) · manter 49526 e descontar 59171. Usar a categoria etária da segunda ficha apenas para as 221 chegadas com correspondência única por nome normalizado, número de peito, distância, sexo e tempo. Qualquer mudança exige nova conferência.

**Idades.** A célula 512, execução 496, identifica 2.108 conclusões sem nascimento e com códigos M0015 ou F0015 em cinco edições inteiras. Manter essas conclusões no denominador e registrar idade, geração e categoria etária desconhecidas na carga. A decisão vale apenas para as cinco fontes conferidas, enquanto os dados coincidirem. Preservar os códigos nas demais provas, inclusive categorias juvenis.

| Edição | Conclusões no estudo | Conferência da fonte |
|---|---:|---|
| [Dia do Soldado](https://esportecorrida.com.br/v3/resultado_.php?evt=2715) · 46804 | 1.062 | Idade zero |
| [Contra o Feminicídio em Niterói](https://esportecorrida.com.br/v3/resultado_.php?evt=2391) · 40541 | 448 | Idade zero |
| [IBBANA Run](https://esportecorrida.com.br/v3/resultado_.php?evt=2549) · 43491 | 124 | Idade zero |
| [PX Run](https://www.cronotag.com.br/v2/resultados_.php?a=1779) · 47602 | 117 | Idade zero. Revisar a diferença de 12 para as 129 linhas da classificação. |
| [WSNET Run](https://globalcronometragem.com.br/evento.php?slug=1%C2%B0+Corrida+Wsnet++Run+2026) · 41495 | 357 | [Regulamento](https://www.sympla.com.br/evento/wsnet-run-solidario-1-edicao/3358362) exige 18 anos. Revisar a diferença de duas para as 359 linhas da classificação. |

**Controle por década.** A célula 514, execução 498, identifica 5.771.445 de 6.859.404 conclusões (84,14%). Restam 1.087.959 sem grupo definido. Usar idade em 31/12 se houver nascimento válido. Sem ele, só atribuir uma categoria que caiba inteira na mesma faixa do gráfico. A célula 473, execução 489, acompanha os 7.669 alertas de limite na origem. As 2.108 exceções estão incluídas nesse universo e recebem tratamento apenas no estudo. Manter os alertas originais visíveis para futuras coletas.

### 16/12/2026 · Faixas corrigidas na origem e pendências do anual

**Lote 477 aplicado e conferido.** Alteramos somente a faixa de idade em 179.611 resultados de 2.042 provas ativas. O diagnóstico anterior indicava 187.280 possíveis perdas da última idade. A faixa seguinte precisava começar um ano depois do limite escrito, na mesma prova, distância e sexo. Na Chevrolet Run, os 282 registros M-36-41 agora incluem quem tem 41 anos. A função e a correção dos registros antigos estão concluídas. Não repetir os scripts do DataGrip desta rodada.

| Conferência da base ativa antes de descontar provas duplicadas | Antes | Depois |
|---|---:|---:|
| Possível perda da idade final da faixa | 187.280 | 7.669 |
| Idade em 31/12 fora da categoria | 17.438 | 9.097 |
| Sem faixa cadastrada | 972.719 | 972.719 |
| Sem grupo de dez anos definido | 1.042.562 | 1.086.957 |
| Sem grupo de cinco anos definido | 1.863.531 | 1.880.058 |

**O que mudou na leitura.** Em 6.873.165 conclusões, a parcela sem grupo de dez anos passou de 15,17% para 15,81%. Ao incluir 40 anos, uma faixa de 31 a 40 cruza os grupos de 30 a 39 e de 40 a 49. Sem nascimento válido, não atribuir uma década individual. Essa correção aumentou em 44.395 as conclusões sem década definida. Preservar a idade em 31/12 quando houver nascimento válido. As regras de revisão se sobrepõem.

**Congelamentos do notebook.** Idades na célula 473, execução 480. Categorias em 474, execução 482. Detalhamento em 508, execução 481. A nova célula 509, execução 483, separa 1.016 grupos em 557 provas por percurso, sexo e categoria. Dos 7.669 alertas restantes, 6.088 não têm nascimento utilizável. Há 4.471 sem faixa seguinte na prova, 2.717 com a sequência apenas em outra distância ou sexo, 468 com sobreposição e 13 com código ambíguo. Nenhum destes casos foi alterado. A célula 509 acompanha a lista da execução 481. Recalcular a 508 para descobrir novos casos.

**Idade zerada na fonte.** Conferimos as classificações completas da [Corrida do Dia do Soldado](https://esportecorrida.com.br/v3/resultado_.php?evt=2715) e da [Corrida e Caminhada Contra o Feminicídio de Niterói](https://esportecorrida.com.br/v3/resultado_.php?evt=2391). Nos 1.062 e 448 resultados, respectivamente, a idade é zero e os únicos códigos são M0015 e F0015. Tratar essas 1.510 idades como desconhecidas na próxima carga caso a cronometragem não forneça dados melhores. Manter as conclusões no total. O intervalo anterior ainda está na origem. Não usar esses dois códigos sozinhos para excluir outras categorias juvenis.

A nova célula 510, execução 484, verifica os dois códigos em toda a base ativa. Das 21.364 ocorrências em 796 provas, 3.455 estão entre os 7.669 alertas. Além das duas provas conferidas, revisar [WSNET Run](/eventos/?id_evento=41495&sessao=dados), [IBBANA Run](/eventos/?id_evento=43491&sessao=dados) e [PX Run](/eventos/?id_evento=47602&sessao=dados). Juntas, têm 598 conclusões com o mesmo padrão. Conferir as fontes antes de decidir.

**Antes de renovar o anual.** Preservamos os congelamentos anteriores. O comparativo auxiliar 20261216_r2 tem 3.118 linhas para os 1.559 IDs transferidos de Caém. Na origem, todos aparecem uma só vez em São Paulo em 2025. Regerar a carga e conferir os IDs antes de usar o comparativo. As 18 decisões anteriores continuam compatíveis, com desconto líquido de 13.006 conclusões de fichas ativas. A nova triagem identificou 51 pares, dois a mais que na execução 386. Revisar Santos (45955 e 47353, 534 coincidências) e Araraquara (49526 e 59171, 221 coincidências, categorias diferentes em todas). Nenhuma dedução nova aplicada.

**Recuperação.** O lote foi aplicado pelo Business em uma transação, após ensaio de reversão em 8.613 linhas. Conferimos cada ID em uma segunda transação. A cópia restrita do servidor contém as faixas anteriores e o roteiro de reversão do lote i06-477. A tabela de backup prevista no roteiro opcional do DataGrip não foi criada.

### 16/12/2026 · Resultados transferidos para São Paulo e revisão da função de idades

**Transferência concluída na origem.** Foram transferidos da [ficha 37644 de Caém](/eventos/?id_evento=37644&sessao=dados) para a [ficha 33084 de São Paulo](/eventos/?id_evento=33084&sessao=dados) os 1.559 resultados oficiais da Corrida e Caminhada da Consciência de 20/11/2025. Conferência por ID e assinatura de linha, incluindo tempos, números de peito e chaves. Lote, área temporária, processamento, auditoria da importação e resumos acompanharam as chegadas. Preservados os três registros de desvinculação. Os dois cadastros continuam ativos. O link e a indicação de resultado completo foram retirados de Caém. A prova baiana aguarda a própria classificação. O serviço gerou uma nova auditoria pendente e vazia para Caém.

| Percurso de São Paulo | Mulheres | Homens | Total |
|---|---:|---:|---:|
| 5 km | 572 | 381 | 953 |
| 10 km | 245 | 361 | 606 |
| Total | 817 | 742 | 1.559 |

**Conferência mensal na origem.** Mesma consulta da célula 460, versão 2, com os dois meses afetados. Em novembro de 2025 as conclusões passaram de 722.366 para 723.925 e as provas coletadas de 770 para 771. Em fevereiro de 2026 passaram de 187.378 para 185.819 e de 224 para 223 provas coletadas. O total dos dois meses não mudou. O lote aparece uma única vez nas views operacionais de resultados e histórico.

**Atenção antes de publicar.** Manter os congelamentos antigos para referência. A view auxiliar de comparação 20261216_r2 reúne 2025 ao vivo e 2026 congelado. Depois da transferência ela ainda lista 1.559 linhas em cada ficha. Não usar essa versão para recalcular o comparativo. Renovar a carga versionada do anual e verificar uma única ocorrência por ID de resultado antes de usar os números. O rascunho 442 permanece anterior à mudança.

**Manutenção de 2026.** Novos congelamentos das nove verificações, na ordem das células 469 a 477, são 479, 471, 478, 474, 470, 472, 475, 473 e 476. A execução 471 contabiliza 26 provas com resultados sem correspondência municipal única, com 7.629 conclusões. As 10 cidades vazias e 5 UFs ausentes não têm conclusões no recorte. A saída de 37134 da fila de UF decorre de inativação independente desta operação.

**Faixas etárias.** A nova função já está instalada. Seu script cria e testa a definição, sem atualizar os valores anteriores de idade_range. O diagnóstico detalhado da célula 508, execução 477, confirma os mesmos 187.280 alertas da execução 461 em 2.161 provas. Na Chevrolet Run, os 282 registros de M-36-41 ainda têm a faixa de 36 a 40. A função agora retorna 36 a 41.

A simulação da primeira rodada de reprocessamento histórico selecionou 179.611 registros com a faixa gravada anterior intacta e a próxima faixa começando no ano seguinte ao teto, na mesma prova, distância e sexo. Deixou 7.188 sem essa vizinha, 468 com sobreposição e 13 com código ambíguo para revisão. Arquivo para o DBA em `_codex/sql/2026-12-16_reprocessar_faixas_i06.sql`. Sem execução de atualização das faixas nesta rodada. Reexecutar 473, 474 e 508 após a correção e reavaliar o grupo de categorias por extenso em separado.

### 16/12/2026 · Municípios revisados, origem dos resultados de Caém e simulação de faixas

**Conferência geográfica 466.** Corrigimos a grafia e preenchemos o código IBGE em 33 fichas ativas que já tinham o ID de localidade correto. Conferimos as duas referências de município, a UF e a fila de geocodificação. Preservamos os IDs, UFs, coordenadas e resultados. Nenhum conflito entre chaves na regra g05. Execuções atualizadas de cadastro 467, geografia 466, coleta 468 e organizadores 469. O anual 442 ainda representa a carga anterior.

| Regra | Anterior · 462 | Atual · 466 | Conclusões restantes |
|---|---:|---:|---:|
| Município sem correspondência única no BI, com resultados | 60 | 27 | 9.188 |
| Cidade vazia | 11 | 11 | 1.559 |
| UF ausente ou inválida | 6 | 6 | 0 |

A redução de 32.446 para 9.188 conclusões com município pendente representa 23.258 conclusões conciliadas. Os grupos se sobrepõem. As execuções preservam a lista e os dados de cada etapa.

**Vínculo incorreto confirmado.** A [ficha 37644 de Caém/BA](/eventos/?id_evento=37644&sessao=dados) e a [33084 de São Paulo/SP](/eventos/?id_evento=33084&sessao=dados) apontam para a mesma [classificação da NgTechno](https://cloudngui.z15.web.core.windows.net/#/ranking?idCorrida=CONSCIENCIA). Houve correspondência de 1.559 em 1.559 por número de peito, sexo, percurso e tempos líquido e bruto. São 953 nos 5 km e 606 nos 10 km. A [organização](https://viradadaconsciencia.com.br/8a-corrida-e-caminhada-da-consciencia-move-sao-paulo-no-dia-da-consciencia-negra/) confirma a 8ª Corrida e Caminhada da Consciência em 20/11/2025 no Ipiranga. Os quatro vencedores coincidem com a [publicação da universidade](https://zumbidospalmares.edu.br/corrida-da-zumbi-dos-palmares-marca-o-dia-da-consciencia-negra/).

A ficha 33084 está marcada como completa, sem linhas de resultado. Não encontramos cópia exata do lote em 2025 nem na edição paulistana de 2026. O [regulamento de Caém](https://cronoschip.com.br/files/uploads/regras/ORoOBPAA1767107952215.pdf#page=2) previa 5 km e 150 vagas. A realização e os resultados próprios de Caém seguem sem confirmação. Antes da próxima carga, revisar a transferência do lote e suas dependências para 33084, corrigir os links e os indicadores de coleta, conferir as duas edições e buscar a classificação baiana. Nenhuma transferência ou exclusão foi feita.

**Simulação local de extrair_faixa_etaria.** A função atual soma um ao limite superior apenas quando o último algarismo é 4 ou 9 nas faixas simples. A proposta usa os dois extremos inclusivos, como em `int4range(36,41,'[]')`, que contém os 41 anos. Mantém a prioridade do nascimento plausível no estudo. Sem evidência, a categoria permanece sem faixa. A função e os registros em produção permanecem como estavam.

- **Execução 461**. Dos 1.025 rótulos em alerta, 1.020 passam a incluir a última idade escrita, somando 187.267 conclusões candidatas. Outros cinco abrangem 13 conclusões em sete provas. Em M10 60, F10 60, M14 70, M21 70 e M42 70 o primeiro número coincide com o percurso. Sem o sinal de mais, revisar antes de classificar. F5 60+ informa 60 ou mais.
- **Fora da regra i06**. Em 18.908 conclusões de 82 rótulos com o formato de X até Y anos e mínimo positivo, a função atual começa em zero. A proposta recupera o mínimo. Os volumes medem a interpretação do texto e não equivalem a alterações de idade individual ou de dados gravados.
- **Revisão técnica**. A proposta passou em 60 testes locais e valida a definição anterior antes de substituir a função. As rotinas gera_resultados e nova_gera_resultados podem sobrescrever idade_range ao reimportar. Antes de qualquer reprocessamento, conferir as faixas vizinhas por prova e percurso, preservar correções manuais, separar casos ambíguos e guardar os valores anteriores. Recalcular os controles 473 e 508 antes da próxima carga. O histórico abaixo mantém os valores e hipóteses de cada rodada.

### 16/12/2026 · UFs e última idade das categorias

**Manutenção da origem.** O recorte considera provas ativas do Brasil até 16/12 e precede a conciliação de fichas duplicadas. As nove consultas mantiveram as versões do notebook. As execuções finais são 463, 462, 465, 456, 454, 455, 458, 464 e 460, na ordem das células 469 a 477. O congelamento anual 442 permanece anterior às correções.

| Conferência geográfica | Antes · 396 | Depois · 462 | Conclusões ainda afetadas |
|---|---:|---:|---:|
| UF ausente ou inválida | 83 | 6 | 0 |
| Cidade vazia | 72 | 11 | 1.559 |
| Provas com resultados sem localidade única no BI | 148 | 60 | 32.446 |
| Incompatibilidades entre chaves de município e UF | 0 | 0 | 0 |

Os grupos se sobrepõem. Foram ajustados **170 cadastros** após a conferência final. Em 77 das 83 fichas da fila de UF, identificamos 76 locais no Brasil e uma prova nos EUA. Na segunda rodada, corrigimos mais 93 fichas, incluindo uma da Guiana. As seis UFs pendentes são 37134, 38352, 43488, 46854, 59220 e 59878. Local da assessoria ou prefixo da cronometragem não comprovam a largada.

- [Cocoa Beach](https://globalcronometragem.com.br/evento.php?slug=cocobeach2026) e [Lethem](https://running.life/pt/event/coffee-milk-internacional-run) somam 71 e 147 conclusões. Os dois cadastros estão preservados no exterior. A próxima carga nacional deve excluir essas 218 conclusões.
- A [Igara Day Run](https://www.trichip.com.br/resultado-evento/igara-day-run-2026) passou de Igara/AC para Canoas/RS. A [etapa Verão da Paraíba](https://ge.globo.com/pb/circuito-das-estacoes/noticia/2026/12/12/circuito-das-estacoes-etapa-verao-acontece-neste-domingo-em-intermares-em-cabedelo.ghtml) largou em Cabedelo. Os kits foram entregues em João Pessoa. Manter a revisão de duplicidade das fichas 37766 e 59909.
- **Resultados da [37644](/eventos/?id_evento=37644&sessao=dados)**. A [prova de Caém/BA](https://cronoschip.com.br/files/uploads/regras/ORoOBPAA1767107952215.pdf#page=1) prevê 150 inscrições e 5 km. Há 953 conclusões em 5 km e outras 606 em 10 km no cadastro. A atribuição de cidade da execução 452 foi revertida e conferida na 462. Recolher a classificação correta e conferir a origem do arquivo vinculado.
- **Fila do BI**. Em 33 das 60 fichas, o ID da localidade aponta para a sugestão única da mesma UF. São 23.258 conclusões. Revisar a geocodificação antes de substituir as grafias. [Boa Esperança do Norte/MT](https://www.ibge.gov.br/cidades-e-estados/mt/boa-esperanca-do-norte.html) aguarda cadastro nas referências locais e do BI, código IBGE 5101837. Confirmar o país da ficha 47128, Santa Elena de Uairén/AC, com a organização.

**Idades · célula 508, execução 461.** A consulta complementar discrimina a regra i06 da célula 473 por faixa, prova e categoria, reunindo as distâncias da edição. São 187.280 conclusões em 2.161 provas após a saída de oito registros de Cocoa Beach. Todos os 1.025 rótulos testados reproduziram a faixa gravada ao passar pela função extrair_faixa_etaria. Nos formatos simples avaliados, a função soma uma unidade ao limite superior quando termina em 4 ou 9. Nos demais casos investigados, deixa de fora a última idade escrita.

| Prova e categoria | Faixa gravada | Evidência em 31/12/2026 |
|---|---|---|
| [Chevrolet Run](/eventos/?id_evento=41096&sessao=dados) · M-36-41 | 36 a 40 | 54 de 282 tinham 41 anos |
| [Terra da Luz](/eventos/?id_evento=41592&sessao=dados) · M3640 e F3640 | 36 a 39 | 88 de 398 tinham 40 anos |
| [Corrida do Vieira](/eventos/?id_evento=39973&sessao=dados) · M1617 | Apenas 16 | 41 de 70 tinham 17 anos |
| [Boníssima Verão](/eventos/?id_evento=36711&sessao=dados) · F3140 | 31 a 39 | 1.032 sem nascimento utilizável. O [item 6.8 do regulamento](https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/74676/d44ebb839fc94da48119c23ff33457a7638985403034696387.pdf#page=7) confirma 31 a 40 nos 5 km, com 463 dessas conclusões. Conferir os 10 e 21 km separadamente. |

Dos 57.046 registros com nascimento plausível, 8.539 em 397 provas estão exatamente na última idade. Em outros 94 a idade continua fora da categoria mesmo com o limite incluído. O estudo prioriza o nascimento. Os 130.234 sem nascimento utilizável exigem mais cuidado. Se todos os limites forem inclusivos, 44.926 conclusões hoje em uma década passariam a abranger mais de uma. Por exemplo, 31 a 40 cruza 30–39 e 40–49. A simulação mede incerteza e não atribui idades individuais.

**Próxima revisão com o DBA.** Conferir o regulamento de cada distância e as categorias adjacentes. Quando os dois extremos forem inclusivos, gravar o limite final mais um no intervalo semiaberto. Exemplo em PostgreSQL, `int4range(36,42,'[)')` inclui os 41. Ajustar a extração para novas coletas, testar em amostra e só então reprocessar o histórico validado. Manter sem idade as categorias sem evidência suficiente. Reexecutar o painel e a célula 508 antes de renovar o anual. Nenhuma faixa ou data de nascimento foi modificada nesta rodada.

### 16/12 · Eventos ativos e contagem das cópias

**Regra do estudo para os dois anos**. Só entram provas com `ativo IS TRUE`. A inativação no Business elimina a ficha do próximo cálculo. A ação de excluir evento e resultados é permanente e desnecessária para este tratamento. A condição de cancelamento ou adiamento fica separada para conferência.

O painel verifica a origem ativa antes de conciliar as cópias. Na [conferência do anual](/estudo/anual/carga.cfm), a janela equivalente termina em 16/12. A comparação reúne 980 pares de 2025 e 2026, com 1.761.545 e 1.785.361 conclusões, variação de +1,35%. Cada conclusão equivale a uma participação. A cobertura de coleta pode variar.

| Etapa de 2026 | Fichas | Conclusões |
|---|---:|---:|
| Primeira carga, antes da revisão | 12.546 | 6.876.963 |
| Inativas fora do cálculo | 34 | 2.021 |
| Base ativa para manutenção | 12.512 | 6.874.942 |
| Cópias ainda ativas fora do estudo | 17 | 13.006 |
| **Controle anual revisado** | **12.495** | **6.861.936** |

Apenas quatro inativas tinham conclusões. S Run de Limeira (48041) tinha 1.138, Canoas Shopping Run (38624) tinha 457, Club21 Run Passos (59428) tinha 330 e Vital Health (59429) tinha 96. A cópia de Limeira aparece no diagnóstico de duplicidade e já saiu entre as inativas. A **célula 482, execução 413** confere o desconto por mês. A linha de mês zero é o total.

Em 2025, 11 inativas tinham 1.094 conclusões em duas provas. A primeira carga continha também a ficha 32324, em Chapecó, com 1.302 conclusões. Essa ficha deixou de existir no cadastro consultado. A 34369 continua na mesma data e cidade. A diferença de cadastro fica separada do filtro de atividade.

**Decisões sobre os 49 pares.** A triagem 480 e a análise 481 examinam ambos os lados, inclusive inativos, para conferir a sobreposição. A execução 393 fixa 18 pares com correspondência um a um de todas as chegadas elegíveis por número de peito, distância, nome sem diferenças de caixa ou espaços nas pontas, sexo e tempo líquido. Conferimos também tempo bruto, nascimento, categoria, faixa, PCD, vínculos, localidade e situação dos cadastros. A coluna principal indica a ficha usada pelo estudo. A reserva fica preservada na origem. A decisão serve só para o estudo. O rascunho não transfere percursos, inscrições ou metadados entre cadastros.

**31 pares continuam em revisão**. São 20 sobreposições parciais e 11 pares com coincidência integral nas chaves de chegada. Destes, três têm divergência de nascimento, quatro precisam de revisão do tempo bruto, três têm vínculo de conta exclusivo e um tem conflito de cidade. A classificação indica o primeiro motivo encontrado. Nenhum dos 31 teve desconto por duplicidade. Conferir a classificação oficial por distância antes de avançar.

**Municípios de largada conferidos**. Foram corrigidas cinco fichas, com 2.348 conclusões na origem. O total mede o alcance das correções e inclui fichas repetidas.

| Ficha | Cidade confirmada | Referência |
|---|---|---|
| 47355 · Corrida Pela Vida | Cabo Frio/RJ | [Regulamento, item 2](https://storagefileta.blob.core.windows.net/ticketagora/arquivos/evento/86917/706dffbcbcec469594db3fcf3776f6bb639141195549164525.pdf) |
| 42422 · Corrida do Comércio | Chapecó/SC | [Federação Catarinense de Atletismo](https://fcatletismo.org.br/?id=2437&pagina=corrida&tipo=c) |
| 39936 · Corrida do Samba | Rio de Janeiro/RJ | [Regulamento, Porto Maravilha](https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/85335/e050fe67a7b24f928353e15ada27d6a2639034732942886868.pdf) |
| 42335 · Corrida UFMT | Pontal do Araguaia/MT | [Ofício da UFMT](https://sapl.barradogarcas.mt.leg.br/docadm/5931) e [cronometragem](https://www.acronoesportes.com.br/evento/corrida-ufmt-5km-araguaia-2026) |
| 45269 · Vex Run | Jaguaribe/CE | [Regulamento, artigos 2 e 3](https://storagefileta.blob.core.windows.net/ticketagora/arquivos/evento/87179/943123b1aaca4e99a9cb6a882cb9f6d4639153299079752806.pdf) |

Manter 51857 e 58129 em revisão. A cronometragem aponta [Campos dos Goytacazes](https://esportecorrida.com.br/v3/resultado_.php?evt=2911) e [Rio de Janeiro](https://esportecorrida.com.br/v3/resultado_.php?evt=2909) para a Trail Night Run. O registro de 16/12 ficou sem alteração.

**Próxima carga**. A [célula 484 da seção de fontes](/estudo/?caderno=6&secao=63) contém a revisão r2 para o DataGrip. As execuções 406 e 407 já conferem mês a mês. A lista geográfica da primeira carga é histórica. Para tratar a origem, usar o painel atual. Antes de fechar o ano, refazer a triagem e as decisões, recalcular os recortes pendentes e renovar os congelamentos.

### Histórico anterior à regra de ativos · revisão de 16/12/2026 · conferir duplicidades antes de recarregar o anual

**49 pares de eventos para revisão.** As 98 fichas estão na tabela fato provisória de 16/12 com os respectivos volumes. Em 29 pares o conjunto de chegadas coincide integralmente dos dois lados, somando **22.424 coincidências**. Conferência interna adicional confirmou a grafia do nome nas 22.424 e, em 23 dos 29 pares, também coincidiram as categorias e tempos brutos de todas as linhas. O notebook guarda somente totais por prova. Nenhum resultado excluído ou abatido.

| Prioridade | Fichas no Business | Conclusões nas duas fichas | Coincidências |
|---|---|---:|---:|
| Circuito RJ | [38689](/eventos/?id_evento=38689&sessao=dados) e [42896](/eventos/?id_evento=42896&sessao=dados) | 6.696 e 6.694 | 6.692 |
| Night Run SP | [37822](/eventos/?id_evento=37822&sessao=dados) e [41926](/eventos/?id_evento=41926&sessao=dados) | 5.677 e 11.460 | 5.675 |
| Redepharma Run | [48761](/eventos/?id_evento=48761&sessao=dados) e [59022](/eventos/?id_evento=59022&sessao=dados) | 5.583 e 5.588 | 5.581 |
| Verão PB | [37766](/eventos/?id_evento=37766&sessao=dados) e [59909](/eventos/?id_evento=59909&sessao=dados) | 2.606 e 2.607 | 2.606 |
| Sorriso MT | [49860](/eventos/?id_evento=49860&sessao=dados) e [59151](/eventos/?id_evento=59151&sessao=dados) | 1.014 e 1.016 | 1.013 |

A **célula SQL 480** ao final desta seção repete a triagem. Executar separadamente das nove verificações automáticas. O resultado de 16/12 está congelado na execução **386**. Comparamos mesma UF e data final. A pré-seleção exige pelo menos três coincidências entre números de peito divisíveis por 19. Depois conferimos todas as chegadas válidas dos pares candidatos por peito, distância, tempo líquido e sexo F ou M, com uma ocorrência por lado. A lista mostra pelo menos dez coincidências e 50% da ficha menor. Pode deixar de fora provas menores, datas divergentes ou trocas de numeração.

Conferir o arquivo oficial por distância e identificar qual ficha deve permanecer. Preservar dados exclusivos, vínculos dos atletas e histórico. Em caso de sobreposição parcial, verificar se uma das fichas contém mais percursos. Para a [etapa Verão PB](https://www.circuitodasestacoes.com.br/joao-pessoa/verao/), a largada indicada é em Cabedelo. Revisar também o [endereço do 5º BBM em Sorriso](https://www.bombeiros.mt.gov.br/web/BOMBEIROS/saiba-onde-protocolizar-o-seu-pedido). Esses dois pares ficaram fora dos acertos geográficos.

**Outras fontes que precisam de conciliação.** A [prova 37644](/eventos/?id_evento=37644&sessao=dados) tem 1.559 conclusões de 5 e 10 km. O [regulamento de Caém](https://cronoschip.com.br/files/uploads/regras/ORoOBPAA1767107952215.pdf) prevê 5 km e 150 inscrições. Não atribuir o município enquanto a origem não for confirmada. Na [Maratona de Montevidéu](https://eventos.montevideo.gub.uy/actividad/maraton-de-montevideo-2026) o calendário oficial indica 10/05, enquanto a ficha 52196 informa 10/04. Corrigimos apenas o país para UY. Conferir data com a cronometragem.

### O que foi corrigido na origem

- **Localização.** 413 grafias conciliadas com o mesmo ID, UF e município único no cadastro e no BI. Quatro municípios conferidos em fontes da prova ou da cronometragem. [NIGHT S A](https://www.cronoserv.com.br/eventos/night-s-a%2C260135/lista-inscritos) em Santo André, [14º BPM](https://a3eventosesportivos.com/wp-content/uploads/2026/01/REGULAMENTO-4a-CORRIDA-14oBPM-2026.pdf) e [Night Run SAJ](https://a3eventosesportivos.com/wp-content/uploads/2025/12/Regulamento-da-3a-Edicao-Night-Run-SAJ-1.pdf) em Santo Antônio de Jesus e [Desafio dos Fortes](https://www.corridadesafiodosfortes.com.br/) em Niterói. Mais 7.579 códigos vazios preenchidos sem mudar o texto. Ao todo foram preenchidos 7.985 códigos IBGE. Casos em geocodificação ficaram de fora.
- **Impacto.** As provas com conclusões sem correspondência na carga passaram de 420 para 149. As 271 recuperadas têm 169.913 conclusões e passaram pelo mesmo cruzamento por cidade e UF da carga anual. Nenhum conflito novo entre as chaves. Os totais medem cobertura cadastral. O mesmo resultado pode ter outras pendências.
- **Organizadores.** 167 grafias conciliadas por caixa e espaços com uma única referência no BI, sem criar fornecedores. A ficha 44351 manteve o texto genérico original. Ainda há 6.525 provas sem organizador e 3.513 com nome sem correspondência exata.
- **Faixas.** Recuperamos 960 intervalos escritos nas categorias, todos sem nascimento e sem faixa preenchida. São 137 da [SuperAÇÃO](https://resultados.eventosesportes.com.br/#/superacao-running-1-edicao), 242 da [Corrida do Soldado](https://resultados.eventosesportes.com.br/#/corrida-do-soldado-2026) e 581 da [Porto Bracuhy](https://resultadorun.com.br/prova/porto-bracuhy-2026). Os 137 de 30 a 39 ou de 40 a 49 entram por década. Os outros 823 cruzam limites e seguem sem uma década atribuída. Mantidas as categorias gerais e PCD sem intervalo explícito. Nenhuma idade individual inferida.
- **A revisar com o DBA.** Há 187.288 alertas de último ano possivelmente excluído. Na [Boníssima Verão](https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/74676/d44ebb839fc94da48119c23ff33457a7638985403034696387.pdf) a faixa de 31 a 40 é inclusiva no item 6.8 para os 5 km. A categoria F3140 está gravada como [31,40), que exclui 40. Conferir modalidades e corrigir o tratamento na origem antes de executar qualquer ajuste geral. Uma faixa de 31 a 40 cruza duas décadas.

**O rascunho anual ainda usa o congelamento anterior.** A conferência 383 da base operacional passou a 5.832.304 conclusões classificáveis por década entre 6.876.963. Conciliar as fichas duplicadas, rodar a manutenção novamente, preparar uma nova versão da fato e renovar os congelamentos analíticos antes de publicar.

### Confidencialidade · detalhes e exportações

O serviço do Business protege campos textuais dos diagnósticos quando detecta indícios de e-mail, telefone, documento ou parâmetros de acesso em links. A indicação **[dado protegido]** substitui o campo inteiro. Um valor oculto ainda pode exigir correção no cadastro. O cálculo usa os dados originais.

A proteção atua na gravação das novas execuções da seção e na leitura do histórico pelo serviço, inclusive nas exportações. Os congelamentos anteriores continuam preservados no banco. A máscara é preventiva e pode ocultar textos válidos ou deixar passar formatos incomuns. Manter o acesso administrativo restrito e compartilhar apenas os totais agregados. A execução 388 conferiu a gravação protegida contra a 380, com os mesmos indicadores.

### Idades · primeira fila para recoleta em 16/12/2026

As execuções 377 e 378 concordam no total de 6.876.963 conclusões e nas 5.832.167 classificáveis por década. A primeira consulta mostra quais provas revisar. A segunda usa a carga versionada no [capítulo de idades do anual](/estudo/anual/?ano=2026#idades). A idade é calculada em 31/12 do ano da prova. Refaça a conferência no fechamento.

Em cinco provas verificadas na base, as 47.219 conclusões estão sem categoria preenchida, sem faixa e sem data de nascimento. Os links indicam **onde procurar**. A disponibilidade da classificação por idade ainda precisa ser confirmada.

| Prova no Business | Conclusões a revisar | Fonte cadastrada |
|---|---:|---|
| [41ª Corrida Cidade de Aracaju](/eventos/?id_evento=40289&sessao=dados) | 11.000 | [RunKing](https://resultados.runking.com.br/Speed/41-corrida-cidade-de-aracaju) |
| [Corrida e Caminhada pela Inclusão · RJ](/eventos/?id_evento=37896&sessao=dados) | 10.000 | [ChipVale](https://www.chipvale.com.br/resultado/olgarj) |
| [Corrida e Caminhada pela Inclusão · SP](/eventos/?id_evento=37320&sessao=dados) | 9.234 | [ChipVale](https://www.chipvale.com.br/resultado/olgasp) |
| [New Balance 15K São Paulo](/eventos/?id_evento=37904&sessao=dados) | 8.896 | [RunKing](https://resultados.runking.com.br/run-sports/new-balance-15k-sao-paulo-2026) |
| [Athenas Run Faster](/eventos/?id_evento=39975&sessao=dados) | 8.089 | [RunKing](https://resultados.runking.com.br/iguana-sports/athenas-run-faster-2026) |

1. Procurar as classificações por categoria em todas as distâncias da prova. Conferir se a coleta guardou o nome da categoria além da colocação. Um valor numérico de colocação não revela a faixa.
2. Se houver fonte mais detalhada, conferir modalidade, número de peito, gênero e tempo. Tratar duplicidades e comparar totais antes e depois. Uma correspondência por nome isolado é insuficiente.
3. Quando a categoria atravessa a fronteira de uma década, buscar recorte mais preciso. Exemplo de base com faixa já preenchida é [Inclusão a Toda Prova · SP](/eventos/?id_evento=40170&sessao=dados), com 9.897 de 9.909 conclusões ainda sem classificação por década.
4. Para cada caso sem evidência suficiente, registrar a limitação. Reexecutar as verificações após as correções e atualizar a carga versionada antes de gerar a próxima saída.

### Histórico da equipe

Edite esta célula a cada lote revisado. Não inclua nomes, contatos ou datas de nascimento de atletas.

| Data e responsável | Regra e IDs das provas | Fonte e evidência | Decisão e ação na origem | Execução de conferência |
|---|---|---|---|---|
| 16/12/2026 · diagnóstico inicial | i10 e i11 | Fato anual e base operacional conciliadas | Rascunho por década. Preservados os dados originais. Recoleta pendente | 377, 378 e 379 |
| 16/12/2026 · manutenção assistida | a02, g01–g07, v01 | BI, municípios, ISO e fontes acima | 417 cidades, 7.985 códigos IBGE e um país. Listas sobrepostas | 380–382 |
| 16/12/2026 · manutenção assistida | i01 e i10 · 40060, 50078 e 50125 | Rótulos e intervalos explícitos | 960 faixas recuperadas, 137 a mais por década | 383 e 384 |
| 16/12/2026 · manutenção assistida | o03 | Nome original único e mesma grafia sem diferenciar maiúsculas | 167 acertos. Valor genérico da 44351 restaurado | 385 e 387 |
| 16/12/2026 · triagem complementar | SQL 480 | Conferência por pares de fichas | Revisar 49 pares, sem excluir linhas | 386 |
| 16/12/2026 · manutenção assistida | 5 municípios e 49 pares | Fontes públicas e registros de chegada | Ajustar 5 fichas. Contar uma única vez 18 pares, com uma cópia já inativa | 389 a 394 |
| 16/12/2026 · regra de ativos | 469 a 477, 482 e conferência anual | Cadastro ativo, controle por mês | 34 inativas e 17 outras cópias em 2026 | 395 a 402, 404 a 413 |
