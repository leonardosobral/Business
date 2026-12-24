# Panorama do estudo anual de 2026

O [Panorama](https://business.roadrunners.run/estudo/anual/?ano=2026#panorama-3) mantém os dois quadros anteriores e acrescenta a origem do saldo, os ganhos e perdas das provas pareadas, a distribuição das variações, a leitura por distância e a [consulta das 991 provas](https://business.roadrunners.run/estudo/anual/?ano=2026#panorama-7). Os quatro primeiros quadros novos têm tabelas e CSV próprios. A consulta exporta as provas ou as distâncias do conjunto filtrado, incluindo todas as páginas. O CSV geral continua com as 834 linhas de dados das séries originais.

## Origem dos números

A execução anual 733, célula 418, revisão 16, compara 1º de janeiro a 16 de dezembro de 2025 e de 2026. A unidade é uma chegada elegível. Um atleta pode ter várias chegadas. A execução 729, célula 590, fornece o mapa das edições. O pareamento considera o calendário completo antes de filtrar por período ou presença de resultados. A conferência reproduziu 1.591 pares entre as 22.138 edições de calendário. Em 991 há chegadas dentro da janela nos dois anos, 909 pelo vínculo cadastrado e 82 pelo nome normalizado.

| Condição | Chegadas em 2025 | Chegadas em 2026 | Saldo |
| --- | ---: | ---: | ---: |
| Ambas as edições com chegadas na janela | 1.765.777 | 1.794.719 | +28.942 |
| Ambas na janela e só uma com chegadas | 89.356 | 140.428 | +51.072 |
| Outra edição fora da janela | 23.343 | 11.722 | −11.621 |
| Sem correspondência segura | 3.268.172 | 4.867.599 | +1.599.427 |
| Total | 5.146.648 | 6.814.468 | +1.667.820 |

Os quatro saldos são aditivos. Ausência de correspondência pode refletir cobertura, identificação ou mudanças de calendário. Atribuir esse grupo a estreias ou cancelamentos exigiria verificação adicional. A participação de 95,9% usa como denominador o saldo nacional. As 991 provas concentram 26,3% das chegadas de 2026 e representam 12,5% das provas com chegadas.

O total das 991 provas cresceu 1,64%. A mediana de +2,59% dá peso igual a cada prova. Os quartis usam interpolação linear. O saldo reúne 528 altas (+201.035), 461 quedas (−172.093) e 2 empates. Há duas decomposições alternativas por distância, que não devem ser somadas entre si.

- As 718 provas com as mesmas distâncias observadas somam +5.516. As 273 com diferenças no conjunto somam +23.426.
- Dentro de cada prova, as distâncias com chegadas nos dois anos somam +23.120 em 927 provas. As distâncias com chegadas em um só ano somam +5.822. Uma distância pode ter sido oferecida sem chegadas registradas.

## Reprodução e atualização

1. Recuperar o texto SQL integral da execução 729 sem mudar os bytes. Manter os extratos de trabalho fora do repositório. O [gerador](../scripts/panorama_crescimento_733.py) verifica os hashes do SQL e do pareador em `../RoadRunners/_codex/scripts/brasil_que_corre_edicoes.py`, a partir da raiz do Business.
2. Rodar `python3 -B _codex/scripts/panorama_crescimento_733.py 729.sql` com Python 3.10 ou posterior. Executar a consulta resultante em modo somente leitura sobre os dados da mesma edição. Salvar o objeto JSON da coluna `payload` em `calendario.json`.
3. Rodar `python3 -B _codex/scripts/panorama_crescimento_733.py 729.sql calendario.json`. Comparar a saída com `estudo/anual/crescimento-733.cfm`. O gerador confere os identificadores, o vínculo, a igualdade de percursos, a soma por prova e os totais nacionais. O complemento entregue contém dados agregados.
4. A inclusão em `dados.cfm` vale apenas para a execução 733. O leitor verifica o corte, as contagens e os totais antes de acrescentar as cinco seções. Ao congelar outra execução, refazer o pareamento e as conciliações, versionar o complemento e revisar as referências no leitor. Até lá, uma nova execução mantém os quadros de origem sem este acréscimo. Conferir também a [renovação de Maratonas](2026-12-18_maratonas_anual.md).

## Validação e restauração

Em 18/12, os testes a 1.440 e 390 px compararam as 40 seções anteriores com as preservadas entre as 45 do novo leitor e conferiram a versão sem complemento. A consulta, a navegação, os filtros e as exportações foram exercitados também em tela estreita. O Panorama publicado foi conferido com acesso administrativo. O acesso direto ao complemento retorna 404.

A cópia anterior dos arquivos de runtime fica em `/var/backups/bqc-panorama-991-20261218-v1-anual/business/baseline`. Para restaurar, conferir os hashes antes de repor os arquivos modificados e retirar somente os arquivos acrescentados por essa implantação. As execuções congeladas e as tabelas de origem ficaram intactas.

## Etapa 2 · Crescimento por porte

Três seções levam o estudo de 45 para 48. Os endereços anteriores, inclusive `#panorama-7`, foram mantidos. As novas seções ficam antes da consulta das provas.

- [Porte no Brasil](https://business.roadrunners.run/estudo/anual/?ano=2026#panorama-8) classifica cada evento pelo total de chegadas de todas as suas distâncias no próprio ano. Usa as cinco faixas de Calendário, mas abrange todo o Panorama. A cobertura e as mudanças de grupo afetam a leitura. O Calendário continua com as 7.732 provas de rua elegíveis ao ranking de 2026.
- [Porte das 991 provas](https://business.roadrunners.run/estudo/anual/?ano=2026#panorama-9) fixa o grupo de cada prova pelas chegadas em 2025. A primeira tabela traz volumes, variação, mediana, altas, quedas, empates e a proporção dos eventos nacionais de 2025 com par em cada faixa. A segunda compara as 718 provas com as mesmas distâncias e as 991 agrupadas pela média dos dois anos. A última classificação usa a média sem arredondamento.
- [Mudanças de porte](https://business.roadrunners.run/estudo/anual/?ano=2026#panorama-10) cruza a faixa de 2025 nas linhas com a de 2026 nas colunas. Foram 123 subidas, 783 permanências e 85 descidas. As faixas de 2025 e as células com provas abrem a consulta com os filtros do grupo selecionado. Os filtros de porte podem ser cruzados com os anteriores. Os dois CSVs da consulta continuam com as mesmas colunas e refletem a seleção completa.

| Chegadas | Saldo nacional por porte de cada ano | Provas pareadas por porte de 2025 | Saldo dos pares | Variação dos pares | Mediana dos pares |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 a 99 | +15.756 | 11 | +480 | +62,66% | +20,20% |
| 100 a 499 | +470.148 | 356 | +20.265 | +18,45% | +10,56% |
| 500 a 999 | +397.724 | 196 | +5.304 | +3,62% | −1,82% |
| 1.000 a 4.999 | +655.384 | 351 | +21.999 | +2,94% | −1,11% |
| 5.000 ou mais | +128.808 | 77 | −19.106 | −2,51% | −8,74% |
| Total | +1.667.820 | 991 | +28.942 | +1,64% | +2,59% |

O extremo superior ilustra o efeito de escolher o ano inicial. Na classificação pela média de chegadas das duas edições, 80 provas ficam na última faixa e crescem 0,40% no total. Os dados descrevem grupos específicos. A classificação pelo ano inicial pode destacar recuperações e quedas após anos atípicos.

### Operação

O mesmo gerador e o mesmo extrato da etapa 1 produzem a chave adicional `panorama_crescimento.portes`. São cinco limites inferiores inclusivos, cada qual com provas e chegadas de 2025 e 2026, nessa ordem. O gerador e o leitor conferem as duas somas anuais. A ausência do campo ou falha na conciliação mantém as 45 seções anteriores. A comparação dos pares e os cruzamentos são calculados no leitor. Não houve alteração nas consultas do anual, nas tabelas de dados ou na regra de acesso.

Os quatro novos arquivos CSV são `porte-nacional`, `porte-pares`, `porte-controles` e `porte-transicoes`. O arquivo geral mantém suas 834 linhas de séries. Os arquivos de runtime desta etapa são `estudo/anual/crescimento-733.cfm`, `crescimento.js`, `crescimento.css` e `index.cfm`. A referência para restaurar apenas esta etapa é `/var/backups/bqc-panorama-porte-20261218-v1-anual/business/baseline`, com os quatro arquivos da etapa 1.

Na validação da etapa 2 foram conferidos os totais e os pares contra o extrato original. A comparação da página antes e depois preservou as 45 seções, os sete capítulos, o CSV geral e os endereços existentes. Testes em 320, 390, 768, 1.024 e 1.440 px incluíram os filtros cruzados, links de faixa, matriz, seleção vazia, paginação e exportações. A publicação no Business teve compilação no ColdFusion 2025, conferência dos hashes, das restrições de acesso e leitura dos dez quadros do Panorama em sessão administrativa.

## Etapa 3 · Crescimento por gênero e idade

A [documentação dos cruzamentos de gênero, faixa etária, distância e porte](2026-12-18_panorama_perfil.md) registra as três bases, os controles de cobertura, a geração dos agregados, as exportações e a restauração desta etapa. O [Panorama](https://business.roadrunners.run/estudo/anual/?ano=2026#panorama-11) passa a ter 15 quadros.

## Atualização automática da edição anual

O mapa de pares, a composição do saldo e os portes agora acompanham a saída anual consolidada. A geração manual descrita acima documenta a edição 733. Para as próximas consolidações de 2026, seguir o [fluxo automático do Business](2026-12-18_atualizacao_automatica_anual.md).
