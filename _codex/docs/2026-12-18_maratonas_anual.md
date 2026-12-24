# Maratonas no anual de 2026

## Leitura

O [anual](https://business.roadrunners.run/estudo/anual/?ano=2026#maratonas) traz volume e evolução, mapa de sedes, idade e sexo, e as dez maiores provas. Os três primeiros quadros têm tabelas e CSV próprios. O ranking conserva as fontes, o cadastro e os destaques. O CSV geral segue com as mesmas 137 séries e 834 registros da edição 733, incluindo a performance. As 36 seções dos outros capítulos permanecem na leitura. A pergunta de passagem do calendário antecipa a comparação de maratonas.

[Maratonas do Brasil](https://business.roadrunners.run/estudos/lancamento/maratonas.cfm?ano=2026) mantém a prévia de janeiro a setembro e a referência de 2025. O [recorte anual de desempenho](https://business.roadrunners.run/estudos/lancamento/maratonas-anual.cfm?ano=2026) usa os mesmos sete quadros e nove CSVs que o anual exibia antes. Há links diretos para tempos, sub-4h, sub-3h, sub-2h30, grupos e pódio. Os favoritos antigos do anual, de `#maratonas-2` a `#maratonas-7`, levam aos links correspondentes no fim do capítulo. Tudo segue restrito a administradores.

## Fontes

A edição preservada vem da célula 418, revisão 16, execução congelada 733, com resultados até 16/12. O especial consulta essa execução pelo identificador, com a mesma guarda de acesso do anual. A consulta foi comparada integralmente com a saída do leitor. O SHA-256 da cadeia JSON da edição é `79c1d20e797086d87d66e810a97ddea5caf6f881fd634b54ee04a807a18ab282`.

- A base de rua de 42 a 42,2 km tem 58.832 chegadas em 71 eventos em 2025. Em 2026 são 79.090 em 96. O cadastro da execução 681 tem 79.106. A execução 210 substitui as 3.608 chegadas operacionais de Floripa por 3.592 oficiais em 2026. Esse ajuste entra uma vez em cada recorte.
- O percentual no estudo usa as chegadas gerais de cada ano, 5.146.648 e 6.814.468. A distribuição por quilômetro inteiro tem critérios diferentes. O mapa usa sede do evento por município e UF. Identificamos 59 e 78 sedes, ignorando diferenças de caixa nos nomes.
- Dos 991 pares da execução 729, 33 têm chegadas elegíveis de maratona nos dois anos, somando 52.077 e 57.906. Cresceram 19 e recuaram 14. A variação da cobertura afeta a leitura.
- A consulta da execução 676 foi conferida por evento. O perfil segue o critério da célula 479 para a idade em 31/12 e a categoria inteira em uma faixa. Há 72.334 resultados com idade e 6.756 sem idade definida. Todos os resultados oficiais de Floripa entram no sexo. A idade de Boston ficou fora da distribuição etária.
- Esta edição ainda inclui 560 resultados de revezamento identificados depois, na conferência 778. A revisão de modalidades e novas cargas são etapas de fechamento dos dados. Nenhum resultado foi editado.

## Atualização

A consulta somente leitura [maratonas-panorama-733.sql](../sql/manutencao-2026/maratonas-panorama-733.sql) reproduz o complemento agregado no `cfsavecontent` de `estudo/anual/maratonas-733.cfm`. A conferência de 18/12 comparou todas as chaves, sedes, faixas e pares. Modalidade e nascimento são atributos operacionais usados apenas durante o cálculo. O leitor não faz essa consulta em cada acesso.

O complemento é incluído no JSON somente para a execução 733. O leitor deixa os quadros originais no anual quando recebe uma edição sem o complemento ou sem a validação do conjunto. Para renovar a leitura, preservar primeiro a nova edição no especial, mantendo acesso à anterior. Conferir os sete quadros e os CSVs antes de habilitar o novo complemento. Revisar corte, regras, textos, contagens, SQL e guardas de versão em conjunto.

## Validação e restauração

Conferidos em navegador os controles de todas as provas, valores e CSVs individuais, navegação pelos sete capítulos, mapa, filtros, sumário, leitura contínua, larguras de 320, 390, 1.360 e 1.440 pixels e a edição sem complemento. Os manifestos e cópias anteriores estão em `/var/backups/bqc-maratonas-20261218-1527-especial/business/` e `/var/backups/bqc-maratonas-20261218-1527-anual/business/`. Se houver necessidade de restaurar, conferir os hashes e reverter primeiro o anual. Manter o especial acessível enquanto o anual apontar para ele.

## Atualização automática da edição anual

O panorama de maratonas e o link de desempenho acompanham a edição consolidada. O endereço histórico sem o parâmetro de edição conserva os dados da execução 733. A geração manual descrita acima documenta a edição 733. Para as próximas consolidações de 2026, seguir o [fluxo automático do Business](2026-12-18_atualizacao_automatica_anual.md).
