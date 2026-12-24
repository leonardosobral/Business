# Panorama do estudo anual de 2026 · Etapa 3

O [primeiro quadro novo](https://business.roadrunners.run/estudo/anual/?ano=2026#panorama-11) abre a análise de gênero. Seguem os quadros de idade, distância e porte e a [consulta com os quatro filtros](https://business.roadrunners.run/estudo/anual/?ano=2026#panorama-15). As cinco âncoras vão de `panorama-11` a `panorama-15`. São as posições 9 a 13 do Panorama, antes da consulta de provas da [etapa 1 e da análise de porte da etapa 2](2026-12-18_panorama_crescimento.md). Os endereços antigos permanecem válidos.

## O que se pode comparar

O período de cada ano vai de 1º de janeiro a 16 de dezembro. A unidade é uma chegada elegível. Uma pessoa pode somar várias chegadas e passar de uma faixa etária a outra entre edições. As três bases se sobrepõem.

| Base | Chegadas em 2025 | Chegadas em 2026 | Saldo | Saldo feminino | Sem faixa em 2025 | Sem faixa em 2026 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Nacional | 5.146.648 | 6.814.468 | +1.667.820 | +982.360 | 1.119.426 | 1.076.256 |
| 991 provas comparáveis | 1.765.777 | 1.794.719 | +28.942 | +24.980 | 423.054 | 204.880 |
| 217 das 991 com faixa completa | 191.225 | 188.403 | −2.822 | −522 | 0 | 0 |

O feminino respondeu por 86,3% do saldo das 991 provas, com ganho de 2,72% sobre suas próprias chegadas. O masculino somou 3.806 chegadas adicionais e os registros fora de F/M, 156. A faixa de 11 a 29 km liderou nos pares com +19.580 chegadas, das quais +12.404 no feminino. Na base nacional, que também reflete mudanças de cobertura, a liderança foi dos percursos de até 5 km. O ganho feminino nos pares foi maior nas provas com 1.000 a 4.999 chegadas em 2025, com +18.909.

A cobertura de idade nos pares passou de 76,04% para 88,58%. A queda de 218.174 chegadas sem faixa supera o próprio saldo das provas. Para a leitura por idade, o destaque são os 217 pares em que todas as chegadas registradas têm faixa em ambos os anos. Essa condição não atesta a completude das listas de resultados. Nesse grupo, 40 a 49 anos teve +2.501 chegadas, das quais +1.874 no feminino. A faixa de 20 a 29 anos teve −4.455. Os resultados se referem ao subconjunto, cuja composição difere das demais bases.

O atalho do quadro de porte seleciona mulheres de 40 a 49 anos em percursos de rua de até 5 km nos 217 pares. Nas provas com 100 a 499 chegadas, esse público passou de 3.176 para 4.238. Nas provas com 5 mil ou mais, passou de 4.012 para 3.056. Só quatro pares pertencem a esse último porte. Os percursos oferecidos podem mudar de um ano para outro.

## Regras de classificação

- O porte considera todas as chegadas da prova antes dos filtros. Na base nacional vale o porte de cada ano. Nos pares e no subconjunto de 217 vale o porte de 2025. Os limites inferiores inclusivos são 1, 100, 500, 1.000 e 5.000.
- Em provas de rua, o quilômetro inteiro define as faixas. São distâncias positivas abaixo de 6 km, de 6 até menos de 11 km, de 11 até menos de 30 km e a partir de 30 km. Os refinamentos para 5, 10, 21 e 42 km usam a mesma regra. O restante fica em uma classe separada que entra no total.
- A idade em 31/12 do ano da edição vem do nascimento válido até o dia da prova, com idade de 0 a 120. Na ausência dele, só entra a categoria integralmente contida em uma das sete faixas. O restante fica em “Sem faixa”. Para gênero, conservar F e M e agrupar os demais registros em uma terceira classe.
- A consulta mostra volumes, saldo e variação sobre 2025. A variação fica vazia no CSV quando o denominador é zero. A cobertura considera o recorte antes do filtro de idade. A consulta mantém as seleções ao mudar o eixo. O atalho do exemplo aplica todas as seleções em conjunto.
- Os cinco arquivos CSV têm os sufixos `perfil-sexo`, `perfil-idade`, `perfil-km`, `perfil-porte` e `perfil-cruzamento`. As tabelas de detalhe têm linhas de total e de gênero para cada base. O último CSV registra também os filtros, o critério de porte e a cobertura de cada ano.

## Fontes e reprodução

A execução 733, célula 418, revisão 16, permanece congelada. O complemento `panorama_perfil` só entra nessa execução, via `dados.cfm`. O leitor recebe apenas somas por base, ano, porte, distância, gênero e oito contagens de idade. A consulta interativa funciona no navegador, sem acesso a resultados individuais ou novas consultas ao banco.

1. Trabalhar fora da árvore publicada com os textos integrais das execuções congeladas 670 e 729, salvos como `670.sql` e `729.sql`. Copiar o `calendario.json` da etapa 1 para `eventos.json` na mesma pasta. O [gerador](../scripts/panorama_perfil_733.py) aceita o objeto da coluna `payload` ou os eventos já convertidos em objetos. Os pares e os limites de porte vêm de `estudo/anual/crescimento-733.cfm`.
2. A partir da raiz do Business, rodar `python3 -B _codex/scripts/panorama_perfil_733.py 2025 PASTA` e repetir com `2026`. Executar os SQLs produzidos em modo de leitura e salvar os objetos da coluna `payload` como `ag2025.json` e `ag2026.json`. Também são aceitas as listas decodificadas da chave `dados`. Os extratos são agregados por prova, percurso e gênero.
3. Em 2025, manter os recortes de 36141 e 36569, as duas chegadas complementares de Tubarão, os ajustes da execução 715 e a correção de percurso em 33797. A edição 31229 usa as 485 chegadas históricas da fato para manter o corte anterior às mudanças de situação.
4. Em 2026, combinar a fato congelada em 17/12 com o complemento da execução 670. Em 26 lotes reprocessados em 18/12, os nascimentos operacionais alterariam o perfil do corte. Nesses lotes, preservamos as categorias de origem e o complemento congelado. Isso conserva 3.945 chegadas a mais sem faixa em relação à leitura operacional. A reconstrução foi conferida com os 42 controles de idade, cobertura e qualidade da 670.
5. Rodar `python3 -B _codex/scripts/panorama_perfil_733.py gerar PASTA` e comparar a saída com `estudo/anual/perfil-crescimento-733.cfm`. O gerador verifica o volume por prova e percurso, os totais femininos por prova, o porte e os pares. O resumo SHA-256 da distribuição completa impede aceitar alterações silenciosas nas fontes operacionais. Em nova edição, rever as fontes, os casos históricos, as conciliações e as referências do leitor antes de gerar outro complemento.

## Testes e restauração

Em 18/12, a comparação em 390 e 1.440 px preservou as 48 seções anteriores, os sete capítulos e as 834 linhas do CSV geral. Com o complemento válido, o estudo contém 53 seções, 15 delas no Panorama. Um complemento ausente ou incompatível mantém os 48 quadros da etapa 2. Foram testados os filtros, o exemplo por porte, as exportações, os recortes vazios e a navegação nas larguras de 320, 390, 768, 1.024 e 1.440 px.

A publicação de 18/12 foi compilada e validada nos seis arquivos de `estudo/anual/`. A edição 733 manteve o resumo SHA-256 original. O acesso sem sessão ao leitor e a `dados.cfm` continua em 401, o ano inválido em 400 e o acesso direto ao complemento em 404. Com acesso administrativo foram conferidos os 15 quadros do Panorama, incluindo os valores e a consulta com CSV.

O backup fica em `/var/backups/bqc-panorama-perfil-20261218-v1-anual/business/baseline`. Para reverter apenas a etapa 3, verificar os hashes e repor `index.cfm`, `anual.js` e `dados.cfm` do backup. Retirar apenas as adições desta etapa, `perfil-crescimento-733.cfm`, `perfil-crescimento.js` e `perfil-crescimento.css`. Revalidar o leitor com as 48 seções da etapa 2.


## Atualização automática da edição anual

A base de perfis e o grupo com faixa etária completa acompanham o mapa e a fonte de idades da edição consolidada. A geração manual descrita acima documenta a edição 733. Para as próximas consolidações de 2026, seguir o [fluxo automático do Business](2026-12-18_atualizacao_automatica_anual.md).
