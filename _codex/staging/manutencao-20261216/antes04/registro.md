## Registro de decisões e fontes

### Revisão de 16/12/2026 · conferir duplicidades antes de recarregar o anual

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
