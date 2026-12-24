# Estudo anual do Business · Q05 a Q07

Conferência de 19/12/2026. A referência numérica deste documento é a edição 800, com corte em 16/12/2026 e janela equivalente em 2025. A leitura do site usa os agregados da edição aberta. Os números desta nota e a simulação das ofertas não alimentam a página.

## Q05 · Idades e gerações

Em [Idades](https://business.roadrunners.run/estudo/anual/?ano=2026#idades-2), o controle cruza `panorama_perfil` e `meta.anual_r2.pares`, a execução de idades e as séries de qualidade, cobertura, décadas, critérios e distribuição por geração. A unidade é a chegada. Os grupos abaixo se sobrepõem.

| Cobertura de faixas de dez anos | 2025 | 2026 |
| --- | ---: | ---: |
| Brasil | 4.027.222 de 5.146.648 · 78,25% | 5.737.277 de 6.813.461 · 84,21% |
| 1.611 pares | 1.885.093 de 2.526.043 · 74,63% | 2.262.583 de 2.581.530 · 87,65% |
| 375 pares com classificação completa nos dois períodos | 336.402 de 336.402 | 339.065 de 339.065 |

Nos pares, 377.490 chegadas a mais com classificação e 322.003 a menos sem classificação somam o saldo de 55.487. A alteração do preenchimento limita a interpretação do crescimento por idade. Os agregados não permitem atribuir causalidade nem acompanhar uma pessoa.

Em 2026, a década resulta de 2.112.802 nascimentos plausíveis e 3.624.475 faixas de categoria. Ficam de fora 514.327 faixas amplas, 561.674 ausências e 183 faixas inválidas. A idade é referida a 31/12. O nascimento deve ser anterior ou igual ao dia da prova e a idade deve estar entre 0 e 120 anos. Na ausência de nascimento plausível, o intervalo inteiro deve caber no grupo. Com grupos de cinco anos, a cobertura cai para 4.957.939 de 6.813.461 (72,77%).

Em `proximidade_v2`, 976.056 gerações foram aproximadas (14,33% das chegadas) pela idade central da faixa finita a partir de 14 anos, escolhendo a idade menor no empate. Geração e década têm regras diferentes. A geração indeterminada (230.685) e a idade ausente (561.674) somam as 792.359 indeterminadas ou ausentes da série de critérios. A verificação confere esses agregados sem recuperar datas individuais.

## Q06 · Preços e elegibilidade

Em [Inscrições](https://business.roadrunners.run/estudo/anual/?ano=2026#inscricoes-4), o controle reconcilia as referências de entrada e categoria geral com `precos_anual` e os mesmos eventos de `territorio`. Cada mediana usa um único mínimo elegível por prova no respectivo recorte. A amostra de 21 km exige essa distância exata na oferta.

| Indicador | Provas |
| --- | ---: |
| Calendário elegível de rua | 12.045 |
| Entrada informada | 3.260 |
| Entrada acima de R$ 0,01 | 3.257 |
| Com opções cadastradas | 3.419 |
| Com opções e sem categoria geral identificada | 2.517 |
| Com categoria geral identificada | 902 |
| Com ambos os valores | 901 |
| Entrada com porte observado | 1.857 de 3.257 |
| Geral com porte observado | 564 de 902 |
| Geral com distância, kit e lote identificados na mesma opção | 27 de 902 |

A entrada exclui três valores simbólicos. Há 361 divergências entre preço resumido e menor positivo das opções. A regra geral inclui 2.197 opções, com mediana de R$ 90,00 entre os mínimos das 902 provas. A entrada tem mediana de R$ 60,00. A existência de chegadas permite calcular porte. Descontos, público restrito, taxas adicionais, cupons e pagamento efetivo impedem converter preços de anúncio em receita ou inferir reajuste entre edições.

### Verificação de “meia maratona” em 19/12

As execuções 682 e 683 preservam a consulta e os agregados de entrada e geral. A execução 683 é a revisão 7 da célula 498. O campo `public.tb_evento_corridas.precos` é mutável. `AnnualPrices.cfc` registra mínimos por combinação, controle de elegibilidade e a contagem de provas com menção excluída em `precos_anual.meia`. O texto histórico de cada opção não consta da resposta. Não é possível reconstruir todos os anúncios de uma versão fixa somente com esses mínimos.

Na conferência em modo somente leitura, a regra original da execução 683, reaplicada ao cadastro consultado, reproduziu as 2.197 opções gerais e os 902 mínimos por prova da edição 800, sem diferença em centavos. A classe “Desconto ou público restrito” continha 67 opções com a expressão “meia maratona”, em 22 provas. Para testar a ambiguidade, mantivemos o `CASE` original e substituímos unicamente o operando `texto` na expressão de desconto por `regexp_replace(texto,'\mmeia\s+maratona\M',' ','g')` nas opções sinalizadas. Todas as demais condições foram preservadas.

| Resultado do teste de elegibilidade | Opções | Provas | Opções de 21 km exatos | Provas de 21 km exatos |
| --- | ---: | ---: | ---: | ---: |
| Mantêm desconto ou público restrito | 26 | 14 | 23 | 12 |
| Continuam sem categoria geral explícita | 26 | 14 | 24 | 12 |
| Passam ao grupo geral | 15 | 10 | 14 | 9 |

Uma prova pode aparecer em mais de uma linha. A simulação manteria as 902 provas, todos os mínimos nacionais e a mediana de R$ 90,00. Nos 21 km, preservaria os 28 mínimos existentes e adicionaria nove provas. A mediana passaria de R$ 142,45 em 28 provas para R$ 160,00 em 37. A diferença decorre da composição da amostra.

Essa simulação indica risco concreto de exclusão indevida. A validação exige conferir os termos originais, inclusive outras restrições, antes de aprovar uma regra e consolidar nova edição. Não houve mudança na classificação, no cadastro ou no arquivo consolidado. O site sinaliza revisão quando `meia` é positivo e mostra os mínimos efetivamente publicados. Os resultados do teste acima valem apenas para a leitura de 19/12.

## Q07 · Cobertura de contas vinculadas

Em [Comportamento](https://business.roadrunners.run/estudo/anual/?ano=2026#comportamento), `AnnualBehavior.cfc` fornece contas com e-mail verificado e vínculos aceitos, sem expor identificadores pessoais. A rotina confere os totais por UF, gênero e distância, além de comparar cada denominador por quilômetro e ano com o perfil nacional. Usa a parte inteira dos quilômetros de rua. Os grupos divulgados exigem ao menos dez contas.

| Chegadas vinculadas | 2025 | 2026 |
| --- | ---: | ---: |
| Brasil | 51.617 de 5.146.648 · 1,00% | 19.965 de 6.813.461 · 0,29% |
| 5 km | 18.984 de 2.760.674 · 0,69% | 5.826 de 3.842.149 · 0,15% |
| 10 km | 11.357 de 911.020 · 1,25% | 3.684 de 1.008.725 · 0,37% |
| 21 km | 7.252 de 337.142 · 2,15% | 3.148 de 409.006 · 0,77% |
| 42 km | 3.777 de 59.620 · 6,34% | 3.286 de 79.614 · 4,13% |

Em 2025, 13 provas e 10.348 chegadas sem atribuição segura permanecem no denominador. Em 2026, 5.612 contas registram 19.499 participações distintas por prova. Das 13.628 participações com UF declarada, 2.746 ocorreram fora dela. A UF do cadastro na consulta não comprova viagem. Das contas observadas, 2.086 não têm vínculo no período anterior. Isso não comprova estreia esportiva.

Nos pares, houve 2.700 retornos em 27.372 presenças conta-prova. Usando contas distintas, voltaram 1.543 de 9.957. Os vínculos são atualizáveis depois da prova. A baixa cobertura e a diferença entre anos e percursos limitam inferências de retenção e abandono.

## Integração e testes

`estudo/anual/qualidade-publicos.js` devolve três controles à conferência comum e acrescenta painéis com classe `cq-extra`. Cada CSV inclui edição, corte, data de consulta complementar quando aplicável, unidade, numerador, denominador e percentual. Q06 também traz a mediana quando aplicável. Os botões `data-cqpc-csv` usam delegação em `#content` e o mapa de arquivos é renovado a cada renderização. Com fontes inconciliáveis, a rotina suspende a exportação afetada e indica revisão, preservando os quadros originais.

Executar `node --test _codex/tests/estudo_qualidade_publicos.test.cjs`. A variável opcional `ANUAL_PUBLICOS_JSON` admite caminhos de respostas separados por vírgula. Passaram quatro testes locais e cinco respostas do leitor. As referências 733 e 798 preservaram 991 pares, com 217 e 218 pares completos e 5.610 e 5.611 contas respectivamente. A 800 preservou 1.611 pares, 375 completos e 5.612 contas. A leitura da fila registrou 5.620 contas. A contagem posterior não foi aplicada às versões fixas.
