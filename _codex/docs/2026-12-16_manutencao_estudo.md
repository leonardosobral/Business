# Manutenção do Brasil que Corre Provas 2026

A [seção 70 do caderno de publicação](https://business.roadrunners.run/estudo/?caderno=6&secao=70) é a fonte das verificações. A página e os detalhes são administrativos. A [central de lançamento](https://business.roadrunners.run/estudos/lancamento/) apresenta o mesmo estado. Nenhuma dessas ações atualiza cadastros, importa provas ou publica o estudo.

## Como trabalhar

1. Abrir a seção e conferir as datas. **Rodar verificação** envia as nove consultas salvas em sequência. Cada execução completa recebe um congelamento no histórico. Abrir a página apenas lê os últimos resultados. A base pode mudar entre consultas.
2. Escolher um indicador no painel ou o filtro **Bloqueios**. As oito linhas de cobertura têm marcação automática quando todas as ocorrências daquela medida são atendidas. Uma coluna preenchida pode conter uma informação inválida. Os denominadores variam por regra.
3. **Detalhes** abre a lista completa da execução por lotes, com busca, páginas de 25 linhas, links para o evento e exportação CSV da lista inteira. A quantidade de uma regra de resultados soma o campo afetados. Já o impacto mede conclusões, podendo se sobrepor a outras regras. A variação usa o congelamento anterior do mesmo SQL e da mesma revisão.
4. **Prioridades e fontes** leva à célula 478. Registrar nela IDs, fonte pública, ação e responsável. Sugestões por normalização são pistas. A equipe deve conferir o regulamento, o organizador e a cronometragem. Não transmitir dados individuais de atletas a serviços externos nem inferir idades pelo nome.
5. Corrigir na origem e repetir. A [carga anual](https://business.roadrunners.run/estudo/anual/carga.cfm) precisa de uma nova versão após o saneamento. Abrir os resultados já congelados não atualiza seu conteúdo.
6. Verificar novamente após 31/12 em Brasília. O controle na central impede marcar aprovação, antecipação e abertura do anual com cortes incompletos, revisões antigas, execuções parciais, falhas ou algum bloqueio positivo. A edição pode ser preparada, e a trilha da parceria segue separada. A trava se aplica à validação dessas etapas na central. Não substitui a revisão editorial nem muda permissões de banco.

### Recorte e níveis

O calendário usa data final desde 01/01/2026 até o dia da verificação em Brasília, limitado a 31/12. O país é avaliado antes do filtro BR, com data inicial como alternativa se faltar a final e inclusão de ativos sem ambas as datas. As nove consultas só consideram eventos com `ativo IS TRUE`. Os demais controles usam BR. Uma ficha ativa cancelada ou adiada com conclusão exige conferência na regra v04. Conclusões exigem status 0, homologação e marca de concluinte.

**Bloqueio** exige correção ou revisão fundamentada da regra até zerar. **Revisão** demanda análise e registro de exceções legítimas. **Cobertura** mostra informação disponível e lacunas reais, sem exigir preenchimento artificial. A rodada de ativos de 16/12 tem 63 regras, 10 com bloqueios em aberto. As execuções vigentes da primeira conferência com essa regra são 405, 396–402 e 404, por ordem de célula. O painel lê a base operacional ativa. Em 2026, são 12.512 fichas com 6.874.942 conclusões antes da conciliação.

A triagem da célula 480 é um diagnóstico auxiliar. Ela compara os dois lados, inclusive inativos, para não descontar duas vezes. As decisões da [célula 481](../sql/manutencao-2026/decisoes-duplicidades.sql) e a [conferência da 482](../sql/manutencao-2026/impacto-duplicidades.sql) correspondem às execuções 393 e 413. A 394 é a simulação anterior à regra dos ativos. Em 18 pares com 14.144 conclusões repetidas, 1.138 já saíram pelo status da ficha 48041. São 17 fichas adicionais com 13.006 conclusões. Restam 31 pares em revisão. As fontes geográficas, os critérios e as ações estão no [registro](../sql/manutencao-2026/registro.md).

### Histórico da primeira rodada, antes do filtro de ativos

| Célula | Execução | Diagnóstico |
|---|---|---|
| 469 | 374 | País, calendário e preço. 12.556 países preenchidos e um código inválido |
| 470 | 375 | 74 cidades ausentes, 83 UFs ausentes ou inválidas, 420 vínculos de localidade sem resolução única para provas com conclusões |
| 471 | 376 | 6.021 de 12.546 eventos BR com algum texto de organizador. 2.330 com texto não genérico e um único vínculo padronizado no BI |
| 472 | 368 | Status, marca de conclusão, tempos, modalidade. 86 tempos líquidos zerados |
| 473 | 377 | Faixas e nascimentos. Os filtros i10 e i11 comparam as duas granularidades e listam as provas |
| 474 | 370 | Rótulos para revisão pelo DBA. Conferir os dois extremos inclusivos quando a categoria assim determinar |
| 475 | 371 | Distâncias e modalidade. 19 provas de rua com 42 a 42,2 km sem o percurso correspondente |
| 476 | 372 | Coleta, sinais de duplicidade, processamento e calendário |
| 477 | 373 | Integridade de resultados e indícios de duplicidade |

Na geografia, 337 das 420 provas têm uma correspondência candidata por nome normalizado na mesma UF. No organizador, há 503 provas com sugestão única de padronização entre as 3.680 sem vínculo exato. Nenhum candidato foi aplicado automaticamente. Para as idades, revisar especialmente 187.288 ocorrências com possível perda do ano superior. Por exemplo, se o regulamento confirmar 31 a 40 inclusive, a representação correta é `[31,41)`. Nem toda sequência de dígitos descreve uma faixa etária.

## Capítulo de idades

O [rascunho anual](https://business.roadrunners.run/estudo/anual/?ano=2026#idades) recebe os números da célula 479 na [seção 69](https://business.roadrunners.run/estudo/?caderno=6&secao=69), execução 424. A revisão 6 da célula 418, execução 442, incorpora o recálculo dos capítulos anuais com a [base R2](2026-12-16_estudo_anual.md). A distribuição de idade reproduz a execução 411. A saída 412 segue no histórico.

Nascimento e faixa são consultados na origem para o calendário ativo de 16/12, sem exportar datas individuais e sem as cópias da execução 393. Aceitar nascimento até o dia da prova e idade de 0 a 120 anos em 31/12. Sem ele, o intervalo válido deve caber inteiro no grupo. Até 19, décadas de 20 a 69 e 70+ substituem para este gráfico a divisão anterior que separava até 13, 14 a 19 e quinquênios de 20 a 69. A classificação de gerações permanece independente.

| Cenário | Participações de 6.861.936 | Cobertura |
|---|---:|---:|
| Faixas anteriores | 4.999.607 | 72,86% |
| Faixas por década | 5.818.682 | 84,80% |

A diferença de 819.075 decorre da granularidade. Permanecem 476.752 faixas amplas, 566.319 participações sem nascimento utilizável nem faixa e 183 faixas inválidas sem outra evidência. As verificações da operação avaliam também intervalos inválidos de pessoas com nascimento aproveitável, por isso i05 chega a 254. Os percentuais mantêm todas as participações do recorte no denominador.

As cinco primeiras provas prioritárias sem categoria, data de nascimento ou faixa somam 47.219 participações. A célula 478 tem links para os eventos 40289, 37896, 37320, 37904 e 39975. Conferir o detalhamento por modalidade e solicitar à cronometragem o que estiver ausente. O potencial de recuperação depende das fontes.

## Atualização técnica

- Ler as revisões salvas no notebook antes de alterar SQL. Os arquivos em [manutencao-2026](../sql/manutencao-2026) são referências desta instalação. O gerador local apenas monta arquivos SQL. Não restaure cópias sobre revisões posteriores.
- O POST administrativo de /estudo/api.cfm com a ação maintenance exige sessão e CSRF. StudyMaintenance lê os resultados congelados e o estado da última execução de cada célula. Códigos e níveis esperados ficam em origem.regras. Ao adicionar uma nova consulta de controle, revisar esse contrato, a contagem de nove consultas e a interface. SQL exploratório sem a chave do grupo não entra na validação.
- Para o próximo fechamento, revisar [a análise de idades](../staging/anual-20261216-r2/479.sql) na fonte, trocar carga e corte no notebook, reconciliar as três populações e congelar. Atualizar [a saída](../staging/anual-20261216-r2/418.sql) com as novas referências, notas e datas. Somente o congelamento de uma saída anual válida alimenta o rascunho. Para recuar, conferir o histórico, preservar o trabalho posterior e congelar de novo uma revisão compatível.
