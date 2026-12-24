# Brasil que Corre Provas · edição anual 2026

A [central de lançamento](https://business.roadrunners.run/estudos/lancamento/) abre o cronograma anual. A chave anual-2026-20261216 separa as nove etapas das validações trimestrais. A trilha da ABRACEO tem mais duas etapas, com contagem independente. Leo e Carlos são os responsáveis iniciais. A equipe edita as observações e registra as aprovações. A meta de 06/01/2027 para antecipação e de 11/01/2027 para venda geral depende de fechamento, revisão e teste de compra.

## Revisão com eventos ativos · 16/12

O calendário e os resultados do anual exigem `ativo IS TRUE` em 2025 e 2026. O recorte de 01/01 a 16/12 exclui os 34 inativos brasileiros de 2026 e 17 outras cópias ainda ativas. A execução 393 inclui também a cópia de Limeira, já inativa. As duas fichas de cada par permanecem na origem. A revisão não desativa ou apaga cadastros.

| Período | Cadastradas | Com coleta | Com conclusão | Conclusões |
|---|---:|---:|---:|---:|
| 2025 até 16/12 | 9.180 | 5.044 | 5.042 | 5.211.364 |
| 2026 até 16/12 | 12.495 | 8.008 | 7.960 | 6.861.936 |

A [conferência administrativa](https://business.roadrunners.run/estudo/anual/carga.cfm) confronta as 24 linhas mensais da execução 406, controle operacional independente, com as da execução 440, calendário da R2. As duas fontes conferem. Em 2025 a ficha 32324 deixou de existir na origem. Suas 1.302 conclusões explicam a diferença adicional aos dois inativos com 1.094 conclusões.

O [SQL da revisão física R2](../staging/anual-20261216-carga/2026-12-16_preparar_estudo_anual_r2.sql) está na célula 484 da seção 63. O recibo confirma a carga de 16/12. O [rascunho anual](https://business.roadrunners.run/estudo/anual/?ano=2026) usa a [montagem da célula 418](https://business.roadrunners.run/estudo/?caderno=6&secao=65), revisão 6, execução 442. Dezembro é parcial e a última prova de 2026 com conclusões é de 13/12. O congelamento 351 fornece apenas unidades e ordem de leitura. A execução 412, com idades de dezembro e demais capítulos anteriores, permanece no histórico.

| Fonte na [seção anual](https://business.roadrunners.run/estudo/?caderno=6&secao=69) | Execução | Conferência |
|---|---|---|
| 464 | 440 | Calendário de eventos ativos. Uma só cópia por duplicidade confirmada |
| 465 e 467 | 437 e 439 | Os totais de conclusões e participações femininas conferem em cada prova. Revisar 148 eventos com 70.974 conclusões sem vínculo de localidade no BI e 86 tempos zerados em 15 provas. A fila baixou de 430 para 163 provas |
| 466 | 438 | 982 pares, 907 por vínculo de edições e 75 pelo nome normalizado. As conclusões somadas passam de 1.764.735 para 1.787.292 (+1,28%). Nos 710 pares de mesmas distâncias passam de 1.419.943 para 1.419.561 (−0,03%) |
| 479 | 424 | Idade por década em 84,80% das conclusões. Usar a data de 31/12 e manter lacunas no denominador |
| 485 a 500 | 414 a 423 e 425 a 430 | Base dos dois períodos, gerações, ritmo, maratonas, coleta, cidades, capital e interior, perfil, mapeamento, cadastro de 42 km, preços, porte e oferta de 5 km |
| 501 a 506 | 431 a 436 | Três períodos de atividades, comparação de gerações, referência externa e consolidação de atividades |
| 507 | 441 | Dos 20 cadastros sem percurso de maratona correspondente, 19 têm linhas elegíveis. Há 14 casos com evidência de outubro a rever e seis sem análise anterior |

O quadro de desempenho de maratonas usa 3.592 conclusões oficiais de Floripa na execução 210, com 50.743 no Top 10. Manter a diferença de 16 com a carga em revisão. Panorama e comparativo continuam com a base operacional. O mapeamento cobre as 12.412 provas com UF reconhecida. A variação de volume geral e das mesmas provas pode refletir mudanças de cobertura. Uma pessoa pode ter várias conclusões.

A validação da saída incluiu a comparação integral da resposta do serviço com a montagem testada, 139 séries e 843 valores. O CSV contém 842 registros distintos porque o destaque de provas mapeadas já está na série de mapeamento. Conferência em telas de 1366 × 980 e 390 × 844, 43 páginas e 58 gráficos. As edições comerciais e a distribuição pública têm ativação separada.

Para o fechamento, seguir o [procedimento atualizado](../staging/anual-20261216-carga/README.md#próxima-carga), ler primeiro as versões salvas no notebook e atualizar os cortes dos dois períodos, o mapa de pares e os complementos operacionais. Renovar os congelamentos, as referências explícitas e as validações de totais da [montagem R2](../staging/anual-20261216-r2/418.sql). Conferir os indicadores de cada capítulo e os critérios da [manutenção](2026-12-16_manutencao_estudo.md) antes da aprovação editorial. As cópias de segurança desta atualização estão em /var/backups/bqc-anual-20261216-r2-base-1 e /var/backups/bqc-anual-20261216-r2-leitura-1 no servidor do Business.

## Histórico da primeira carga, antes da regra de ativos

A [seção 69 do caderno 6](https://business.roadrunners.run/estudo/?caderno=6&secao=69) reúne os controles do corte de 16/12. O arquivo [SQL de preparação](../sql/2026-12-16_preparar_estudo_anual.sql) já foi executado e está na célula 462 da seção 63. Preservamos a rotina do DBA na célula 458, revisão 1. Ver [procedimento para a próxima carga](../staging/anual-20261216-carga/README.md).

| Célula | Execução congelada | Uso |
|---|---|---|
| 460 | 360 | Controle independente da fonte operacional, 24 linhas |
| 464 | 361 | Totais por mês do calendário congelado. Mesmos 24 resultados |
| 465 | 362 | Comparação por evento entre fato e calendário. As 7.981 provas com conclusões conferem em volume e total feminino |
| 466 | 363 | 981 pares de provas. O mapa deve ser gerado novamente a cada versão |
| 467 | 364 | Lista de 432 provas distintas para revisão. 420 com chave de localidade ausente, 15 com tempos zero, 3 com as duas ocorrências |

A primeira conferência mensal comparou os agregados com o recibo da carga inicial. Os resultados de 2026 se estendem a provas de 13/12. A seleção por data final vai de 01/01 a 16/12 nos dois anos. Uma participação pode pertencer a uma pessoa que concluiu outras provas. A variação de calendário pode refletir cobertura cadastral.

## Distribuição e parceria

O [primeiro acesso](https://business.roadrunners.run/estudos/primeiro-acesso/) segue disponível. A campanha abraceo-anual-2026 foi criada em rascunho. Os pré-cadastros continuam válidos para conferência. Os convites antigos não serão reaproveitados. As campanhas anteriores de primeiro acesso e piloto ficaram em pausa. Não houve novos envios ou resgates.

1. Aprovar o contrato e a comunicação na aba ABRACEO. Combinar o período de exclusividade anterior a qualquer outra distribuição da prévia.
2. Após a revisão do ano, a saída do notebook para a prévia deve conter uma linha JSONB com a coluna payload. Usar edicao igual a previa-anual-2026, periodo_inicio 2026-01-01, periodo_fim 2026-12-31 e indicadores como lista de objetos. Cada item tem rotulo e descricao textuais e percentual com sinal opcional, até duas casas decimais e símbolo %. Manter somente informações destinadas à divulgação pública. Publicar a cópia exata do resultado congelado e vincular somente o produto de prévia. Reservar a mesma saída para o hotsite após a antecipação.
3. Confirmar a janela da campanha e ativá-la na gestão. Abrir o resgate somente após validar os termos. A declaração de representação exige a conta pessoal e voucher nominal ou CNPJ do pré-cadastro. O resgate libera apenas a seleção de destaques e registra elegibilidade a 50% na compra de anual-2026. O produto pago e o acesso operacional à empresa têm fluxos próprios.
4. Definir preço e validade do benefício. Testar emissão, resgate, conta errada, revogação e pagamento de ponta a ponta antes de enviar convites. Validar o desconto no servidor de pagamentos sem somar benefícios. A abertura da venda e o envio de mensagens permanecem manuais.

## Operação

Antes de publicar, verificar alterações concorrentes e os manifestos dos três destinos. O backup no servidor fica em /var/backups/bqc-anual-20261216-v1, com uma pasta por ambiente e atualizações em updates. O arquivo de limite de acesso do Business conserva a diferença anterior do servidor. Para reverter a interface, comparar os hashes e restaurar somente os arquivos desta entrega. Não reativar campanhas, não apagar execuções nem trocar fontes de dados em uma restauração de interface.
