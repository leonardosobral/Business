# Leitura e visualizações do estudo anual de 2026

[Estudo no Business](https://business.roadrunners.run/estudo/anual/?ano=2026) · [Edição conferida](https://business.roadrunners.run/estudo/anual/?ano=2026&edicao=800&pacote=11) · [Mapa editorial](2026-12-19_mapa_editorial_anual.md) · [Controles](2026-12-19_qualidade_anual.md) · [Plano](plano_evolucao_estudo_anual_2026.md)

## O que mudou na web

As 119 seções da edição 800, pacote 11, mantêm a ordem, os endereços e a divisão em 117 seções editoriais e duas da equipe. O cabeçalho identifica o grupo do sumário ao lado da posição no capítulo. O início de cada grupo tem um divisor próprio. Os formatos respondem ao recorte ativo e mantêm os valores em texto. A base de dados, a aprovação comercial e o PDF ficaram fora desta rodada.

As 29 seções abaixo receberam tratamento específico nos gráficos, comparações ou destaques.

| Seções | Leitura |
| --- | --- |
| `resumo` | A pista indica a parcela do saldo nacional que veio das provas comparáveis quando os dois saldos são positivos e o parcial cabe no total. Em outros casos o texto apresenta os saldos diretamente. |
| `panorama-4`, `representatividade-4`, `publicos-3`, `mercados` | Na cascata, a altura de cada parcela parte do saldo acumulado. O resultado parte do zero. Os dados de idade usam pontos percentuais antes do arredondamento. |
| `panorama-13`, `panorama-14`, `distancias-5` | Marcadores de formas diferentes comparam dois grupos na mesma escala. |
| `organizadores`, `organizadores-2` | As trajetórias entre 2025 e 2026 usam escala comum e mostram a diferença em pontos percentuais. |
| `historico`, `historico-2`, `historico-3` | Séries com valores anuais. O índice da base e o das provas recorrentes compartilham a referência 100. Lacunas interrompem a linha. |
| `comportamento-2`, `comportamento-4` | A frequência forma uma composição. As distâncias seguintes têm indicadores independentes porque uma conta pode aparecer em várias. |
| `mulheres`, `mulheres-2` | Fluxos proporcionais entre as maiorias dos dois anos e matriz de intensidade com acesso aos casos. |
| `meias-2` a `meias-5` | Variação por grupo, dois anos por local, posição no ranking e presença de cada percurso com seu denominador. |
| `geografia-7` na aba Calendário, `mercados-4`, `calendario` | Trajetórias mensais, marcas distintas por ano e trecho final tracejado para mês parcial. O calendário nacional mantém a seleção pelo teclado. |
| `inscricoes-2`, `inscricoes-3`, `inscricoes-4` | Intervalos entre os percentis 25 e 75, mediana e composição dos preços na interseção de provas. |
| `maratonas-perfil` | Matriz com 100 quadrados e frações nas fronteiras. A base são as chegadas com idade conhecida. |
| `coleta` | Dois arcos de cobertura e contagens por etapa em tabela. |

Quatro tabelas de apoio ficam em controles expansíveis. Há duas em `organizadores-2`, uma em `historico-3` e uma em `publicos`. Barras permanecem quando a ordenação ou a distribuição de valores é o objetivo principal.

## Conferência

- 99 testes Node aprovados, incluindo os quatro casos de `_codex/tests/estudo_visuais_anual.test.cjs`.
- Playwright com os arquivos locais e as respostas de dados da edição em leitura, 733/3, 798/5, 800/11 e uma simulação de atualização pendente. A comparação com a versão anterior preservou títulos, posições, âncoras, inventário de séries e exportações e os estados Q01 a Q10. O CSV geral da edição em leitura manteve os mesmos 442.665 bytes. A central conserva 175 CSV e 56 PNG.
- A leitura contínua foi medida em 320, 390, 600, 768, 850, 1.100 e 1.440 px. Nenhuma seção excedeu a largura do documento. Houve conferência de filtros, matriz feminina, modalidade, calendário por teclado e alternância da leitura. As tabelas largas conservam rolagem interna.
- [Comparativo local com 11 exemplos](../../output/playwright/estudo-anual-2026/visual-LkjxkgQt/comparativo.html) para uso interno. Os exemplos mostram o corte de 16/12/2026.

## Publicação do Business

Somente o leitor anual privado recebeu a versão `20261220-vis1`. A conferência inicial e final cobriu 98 caminhos. O ColdFusion compilou a página antes da troca. O manifesto de 36 arquivos inclui 35 ativos CSS e JS mais `index.cfm`. Os 35 ativos corresponderam byte a byte via HTTPS. Página e dados retornaram 401 sem sessão nas URLs corrente e fixada. A validação visual foi feita no navegador isolado com o conteúdo da edição. A conferência de produção usou os hashes do servidor, os arquivos via HTTPS e a barreira de autenticação.

O manifesto e a cópia anterior estão em `/var/backups/bqc-annual-visual-119-20261220-Fgva4LBh/business/`. Para restauração, conferir se cada hash ativo ainda coincide com o candidato registrado. Os dois arquivos novos são `visuais.js` e `visuais.css`. Respeitar edições posteriores e restaurar pelo manifesto.
