# Q02 a Q04 · Elegibilidade das provas e dos tempos

Referência de 19/12/2026. Edição 800, janela de 1º de janeiro a 16 de dezembro. As conferências comparam o material congelado dentro de uma única edição. Uma soma conferida atesta a coerência dos agregados. A decisão de homologar uma prova e a certificação de uma classificação individual dependem de evidência própria.

O [módulo de conferência](../../estudo/anual/qualidade-provas.js) lê as séries do leitor, o mapa da mesma edição e os complementos já consolidados. Nenhum cadastro ou tempo é alterado. As quantidades abaixo identificam esta verificação e são recalculadas na web. O programa recusa o cruzamento se o número da edição, a referência de pareamento ou o corte forem incompatíveis. Quando faltam percursos por ID, preserva os quadros disponíveis e evita reconstruir a edição com dados mais novos.

## Q02 · Rua e porte

**[Porte](https://business.roadrunners.run/estudo/anual/?ano=2026#porte) · Com ressalva.** O mapa 799 é a referência de elegibilidade por ID. [Distâncias](../sql/manutencao-2026/r09-anual-1812/486.sql) conta chegadas homologadas em eventos ativos com tipo literal `rua` e percurso positivo, agrupando pelo inteiro inferior. [Porte](../sql/manutencao-2026/r09-anual-1812/499.sql) soma as modalidades dentro da prova e exige ranking nulo ou diferente de `false`. A janela usa a data final. As chegadas seguem a seleção anual de concluintes com status final zero.

| Universo | Cadastros | Com chegadas | Chegadas |
| --- | ---: | ---: | ---: |
| Rua | 12.046 | 7.733 | 6.747.479 |
| Elegíveis ao ranking | 12.045 | 7.732 | 6.746.141 |
| Fora do ranking | 1 | 1 | 1.338 |

A Run For Cancer Floripa, ID 40615, tem 962 chegadas em 5 km e 376 em 10 km. O veto de ranking explica a diferença integral. A ficha 48304 tem o mesmo volume e é elegível. Por isso, a verificação cruza o ID com a marcação de ranking. O mapa não contém a justificativa administrativa do veto. Em consulta de leitura em 19/12, a ficha 40615 em `public.tb_evento_corridas` tinha `ranking=false`, `homologado=false` e `obs_homologacao` vazio. A coincidência das duas marcações não demonstra o motivo do veto. Para rever essa decisão, recuperar o histórico de homologação da ficha. Não excluir a prova do total nacional ou atribuir a causa a uma irregularidade sem evidência.

O CSV `q02-rua-porte` tem uma linha por cadastro de rua, inclusive os sem chegadas. Registra o ranking, os percursos, o volume em cada quadro e a razão de entrada ou saída. A conferência recompõe as cinco faixas em provas e chegadas, média, mediana e concentração do décimo superior com arredondamento do número de provas para cima. Na edição 800, as 774 maiores somam 3.264.435 chegadas. As edições 733 e 798 preservam a diferença agregada de 1.338, sem vincular retrospectivamente o mapa 799.

## Q03 · Maratonas

**[Auditoria dos 42 km](https://business.roadrunners.run/estudo/anual/?ano=2026#maratonas-revisao) · Em revisão.** O controle usa a identificação da prova, a distância decimal e a classificação do congelamento. Mantém a lista de casos na área de equipe.

| Apuração | Chegadas | Variação |
| --- | ---: | ---: |
| Rua, de 42 a menos de 43 km | 79.614 | — |
| Rua, de 42 a 42,2 km inclusive | 79.561 | −53 |
| Restrição de ranking | 79.561 | 0 |
| Elegíveis da auditoria 496, execução 681 | 79.106 | −455 |
| Especial 490, execução 676, após Floripa | 79.090 | −16 |

As 53 chegadas de 42,4 km estão no ID 35906. Os 455 registros seguintes distribuem-se por 30 provas. O [SQL do panorama](../sql/manutencao-2026/maratonas-panorama-733.sql) exige tempo positivo e marcação PCD falsa e filtra categorias especiais por texto de modalidade. O pacote agregado não isola o efeito de cada condição. O filtro da edição ainda admite equipes.

A Maratona Internacional de Floripa, ID 34529, tem 3.620 chegadas territoriais entre 42 e 42,2 km e 3.608 elegíveis segundo a seleção operacional. A [RaceTag](https://resultados.racetag.com.br/mycrono/data/14221WX/results.json), célula 402, execução 210, captura de 05/10, reúne 3.592 concluintes de geral e elite. A conta do especial é 79.106 − 3.608 + 3.592 = 79.090. A substituição deve ocorrer uma única vez. Se a referência deixar de ser única ou não coincidir com o valor operacional, o controle sinaliza revisão. Ritmo e CNA conservam suas bases.

Das 106 provas com percurso cadastrado, 77 têm chegadas elegíveis. Outras 20 fichas apresentam resultados sem o percurso correspondente, 19 delas com 1.734 elegíveis. As 1.734 já estão nas 79.106. A triagem 507, execução 687, reúne 2.885 linhas brutas nessas 20 fichas. O bloqueio de percurso continua como atributo separado. São 96 provas com chegadas elegíveis, com 50.743 nas dez maiores após Floripa. A ordenação recalculada por volume é comparada com os nomes, datas, totais e a soma feminino e masculino da lista original.

O CSV `q03-maratonas` preserva os 126 IDs da auditoria de 2026, mesmo sem chegada ou sem percurso cadastrado. Mostra os saldos por etapa, o ajuste oficial, a ordem recalculada e a situação de cada ficha na triagem. A consulta usa o ID como desempate de volume.

### Controles posteriores ainda fora da edição 800

O [registro de manutenção em 18/12](../sql/manutencao-2026/registro.md) e a [consulta de revezamentos](../sql/manutencao-2026/revezamentos-596-1812.sql) separam a verificação posterior dos números vigentes. Na execução 778 da célula 596, há 234 equipes em Niterói (43078), 168 em Mossoró (35906), 105 em Foz do Iguaçu (48640) e 53 no Farol Fast (42366). A seleção individual de 42 a 42,2 km em 490/773 fica em 78.546 antes do ajuste de Floripa, em 95 provas. A 496/774 confirma essa seleção. Na 489/776, CNA passa a 79.799 e Ritmo a 79.001. As 613 equipes de Ritmo incluem as 560 dos demais recortes e os 53 quartetos de 42,4 km. Somar as exclusões duplicaria casos.

A [classificação do Sesc-PR](https://www.sescpr.com.br/maratona/resultados-2026/) na revisão 594/769 de Foz contém 325 individuais, incluindo 13 categorias especiais, 312 no recorte de desempenho e 211 duplas. Os 268 tempos antigos de 42 km abaixo de 40 minutos ficaram fora da recoleta. A execução 593/762 também requer revisar as fichas de trilha ou terreno misto e a de ciclismo. O encerramento das pendências cadastrais na origem não modifica uma execução congelada.

Para a próxima consolidação, reprocessar 489, 490, 496 e 507 sobre a mesma carga, verificar os códigos de modalidade e as equipes, reconciliar Foz, validar o terreno e o ajuste de Floripa e comparar novamente as dez maiores. Aplicar as regras sobre a nova base. Os saldos desta revisão não são descontos fixos.

## Q04 · Tempos e faixas

**[Faixas do Corrida no Ar](https://business.roadrunners.run/estudo/anual/?ano=2026#faixas) · Em revisão.** A [montagem anual 418](../sql/manutencao-2026/r09-anual-1812/418.sql) usa a [489 v8](../sql/manutencao-2026/r09-anual-1812/489.sql), execução 788, nos 5, 10 e 21 km. Os 42 km permanecem na 489 v6, execução 675, enquanto se conferem as equipes. A referência de cada série acompanha o CSV. Ritmo usa o campo de tempo líquido registrado, `tempo_total > 0`, sem substituição por `tempo_bruto`. Não filtra PCD nem ranking. CNA usa o mesmo campo positivo, exige ranking elegível e `pcd IS FALSE`, portanto exclui a indicação ausente. Admite outros tipos de prova. Nenhum dos recortes valida sozinho a modalidade individual.

| Km | Distâncias | Rua no percurso de Ritmo | Ritmo | Rua no percurso CNA e ranking | Trail | Outros códigos | Base CNA antes dos filtros | CNA | Diferença base − CNA |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 5 | 3.842.149 | 3.813.032 | 3.812.962 | 3.812.070 | 5.561 | 2.963 | 3.820.594 | 3.792.227 | 28.367 |
| 10 | 1.008.725 | 1.001.939 | 1.001.938 | 1.001.563 | 4.286 | 761 | 1.006.610 | 1.001.012 | 5.598 |
| 21 | 409.006 | 409.006 | 409.006 | 408.584 | 4.065 | 0 | 412.649 | 410.991 | 1.658 |
| 42 | 79.614 | 79.614 | 79.614 | 79.561 | 1.152 | 0 | 80.713 | 80.359 | 354 |

Ritmo e CNA exigem 5 e 10 km exatos. Ritmo aceita de 21 a menos de 22 e de 42 a menos de 43 km. CNA admite de 21 a 21,1 e de 42 a 42,2 km inclusive. A coluna de outros códigos inclui os eventos com grafia literal “Corrida de Rua”. A diferença final agrega tempo e elegibilidade. Não equivale a uma contagem de pessoas com deficiência nem de pessoas únicas.

Os tetos de Ritmo são inclusivos. Na consulta CNA o teto é exclusivo e abre a faixa seguinte. Os limites em minutos, de Mestre a Branca, são 15/17/20/22/25/27/30, 35/40/42/45/50/55/60, 80/85/90/100/105/110/120 e 150/165/180/195/210/225/240. Em 4h exatas nos 42 km, a marca entra em até 4h em Ritmo e na Branca em CNA. O controle reproduz a classificação do estudo. Falta obter confirmação independente do regulamento externo aplicável e auditar as marcas originais e a sinalização de deficiência por resultado. O pacote de agregados não fornece esses campos individuais.

O CSV `q04-tempos-faixas` inclui as 51 linhas de Ritmo (geral, feminino e masculino) e as 32 de CNA, com contagens, denominadores e fontes. Cada série é conferida contra a soma dos intervalos e os percentuais. A diferença entre geral e F + M permanece visível. As colunas de contexto se repetem por faixa e não devem ser somadas.

## Reprodução

Executar `node --test _codex/tests/estudo_qualidade_provas.test.cjs`. Para reproduzir a conferência das amostras autorizadas de 19/12, informar em `ANUAL_PROVAS_JSON` os caminhos separados por vírgula. No ensaio com as respostas 733, 798, 800, a edição em leitura e a simulação de nova consolidação, foram verificadas as contagens, as três exportações quando disponíveis, uma inversão de ranking, percursos duplicados ou incompatíveis, troca de edição, perda da correspondência de Floripa e alterações nas faixas, na triagem e nas maiores provas. Os dados externos de teste não integram o repositório.
