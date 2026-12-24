# Manutenção do estudo anual · 17/12/2026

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

[Revisar idades](2026-12-17_idades_anual.csv) · [Localidades e tempos](2026-12-17_localidades_tempos_anual.csv)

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

[Revisar idades](2026-12-17_idades_anual.csv) · [Localidades e tempos](2026-12-17_localidades_tempos_anual.csv)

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
