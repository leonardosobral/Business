# Fechamento de 2026

Os recortes atuais usam **apenas eventos com `ativo IS TRUE` em 2025 e 2026**. O [SQL original de 16/12](../../sql/2026-12-16_preparar_estudo_anual.sql) permanece no histórico. Para conferir o corte de 16/12 com a regra dos ativos, usar a [revisão r2](2026-12-16_preparar_estudo_anual_r2.sql). Para o fechamento seguir as instruções de [próxima carga](#próxima-carga).

A r2 confere as duas fichas das 18 duplicidades contra as execuções 386 e 393. O calendário, a fato e a comparação de 2025 exigem cadastro ativo. No levantamento de 16/12, 1.138 das 14.144 conclusões das reservas pertencem à ficha inativa 48041. A dedução adicional entre ativos é de 13.006. Conferir o valor efetivo no recibo porque o estado dos eventos pode mudar até a execução. `quality.duplicidades` discrimina a sobreposição e o mapa. `quality.conciliacao` traz os totais brutos, inativos, com situação ausente, ativos, reservas e saldo por período.

Executar o SQL completo da versão escolhida em uma **conexão nova do DataGrip, sem transação pendente**. Uma aba nova pode reutilizar a conexão anterior. O arquivo abre uma transação em REPEATABLE READ, confere os dados e só então confirma a carga. Em caso de erro na transação, executar ROLLBACK e revisar a causa. A versão já confirmada fica protegida contra reexecução. A consulta final lê o recibo depois do COMMIT. Se a conexão cair, verificar primeiro se esse recibo existe.

O script foi derivado da célula 458, revisão 1, conferida com o banco em 16/12. A revisão é verificada novamente na entrada, junto com as definições das quatro funções e quatro views em uso. O arquivo de 09/11 permanece intacto. Nenhuma view existente é substituída, nenhuma consulta é editada e nenhum produto é ativado. O SQL concede apenas leitura dos seis objetos novos ao papel estudo_reader. Os dados de identificação das tabelas e dos complementos operacionais são restritos ao processamento interno. Somente resultados agregados devem sair do notebook.

## Como ler o lote

A lista abaixo documenta os nomes e os dados da **primeira carga histórica**. Na revisão, os seis objetos recebem o sufixo `_20261216_r2` em lugar de `_20261216`, inclusive antes de `_audit`. Nas próximas cargas, o sufixo seguirá a data da versão. Os filtros de ativos e de reservas aplicam-se a essas versões novas.

- **estudo.fat_perfil_br_2026_20261216** preserva os 20 campos da fato interna. Usa todas as participações BR de 01/01 a 16/12 inclusive, pela data final da prova, com status 0, homologadas e concluintes. Mantém tempos zero, nulos e casos sem localidade resolvida. As classificações específicas de desempenho são feitas nas consultas do notebook. A função de gerações usa os quatro argumentos, com nascimento individual quando disponível. A chave da dimensão de data usa o início da prova por compatibilidade. Para os calendários e recortes mensais usar a data final.
- **estudo.edicoes_2025_2026_20261216** congela os calendários completos, os vínculos e as contagens por evento e percurso no mesmo instante da carga. Para detectar duplicidade de edições, considerar o calendário inteiro. Para medir variações, restringir os dois anos à mesma janela usando na_janela. A referência anual de 2025 inclui as provas de 17 a 31/12. Em 2026, os eventos posteriores a 16/12 permanecem disponíveis para controle de unicidade, com resultados nulos. registros_coletados>0 indica ao menos uma linha de qualquer status. concluintes>0 indica resultado elegível. Uma pessoa pode aparecer em várias provas.
- **estudo.vwbi_perfil_br_2026_20261216** preserva o contrato das 52 colunas da BI. **estudo.vw_resultados_2026_20261216** e **estudo.vw_resultados_comparativo_2025_2026_20261216** mantêm os 36 campos dos adaptadores. Rótulos de dimensões, complementos operacionais de 2026 e o lado de 2025 dessa última view continuam vivos. Em particular, a view comparativa inclui linhas de 2025 de qualquer status. Para volumes comparáveis, utilizar as edições congeladas ou aplicar a mesma elegibilidade e data de corte nos dois lados. Congelar os resultados das consultas antes de montar o estudo.
- **estudo.fat_perfil_br_2026_20261216_audit** contém os totais auditados, o horário da transação, o corte de provas, as assinaturas e o identificador do snapshot. source_script_sha256 é a assinatura do original do DBA. ready_for_review indica que os controles de carga passaram. O acesso ao público e a aprovação editorial são etapas separadas.

## Conferência após executar

Esta consulta somente de leitura pode ser salva no notebook do Business após a carga.

~~~sql
SELECT loaded_at,checked_at,cutoff,status,periodos,monthly_rows,quality,snapshot_id
FROM estudo.fat_perfil_br_2026_20261216_r2_audit
~~~

A comparação provisória usa as duas linhas terminadas em 16/12. A linha encerrada em 31/12/2025 serve como contexto anual. Considerar a data da prova mais recente em cada extração e a cobertura da coleta antes de interpretar diferenças entre os anos.

## Comparar edições da mesma prova

O script [pareamento.py](pareamento.py) usa o método da célula 387, revisão 3, execução 329. A partir do Business, depois de conferir a carga, informar a versão e o corte efetivos. Exemplo para o fechamento anual gerado em 02/01/2027. A chamada sem opções lê a carga histórica sem filtro de ativos. O pareamento por data ainda não aceita o sufixo especial da r2.

~~~sh
python3 -B _codex/staging/anual-20261216-carga/pareamento.py --version 2027-01-02 --cutoff 2026-12-31
~~~

O script usa o conector de leitura de comum.py para consultar somente o calendário agregado. As duas saídas locais incluem o resumo em JSON e o SELECT para uma nova célula do notebook. O mapa dos pares usa apenas IDs de provas, o método de vinculação e o indicador de percursos iguais. A execução verifica se as métricas obtidas em Python e no SELECT são equivalentes. Uma alteração dos critérios ou da tabela exige nova geração do mapa. A variação dos volumes nas provas em comum pode refletir mudança na cobertura e na composição da coleta.

## Próxima carga

O comando antigo com apenas versão e corte foi desativado. O gerador exige a nova triagem e a nova decisão sobre duplicidades. Os comandos abaixo são locais, na raiz do Business, e usam variáveis preenchidas a partir das consultas administrativas.

1. Após o término do dia de corte em São Paulo, comparar a rotina original, as assinaturas das funções e views e as células 480 e 481 com as cópias locais. Se o DBA tiver alterado a lógica, revisar o gerador antes de continuar. A triagem 480 usa a data de execução, limitada a 31/12/2026. Em cortes intermediários, se ela já trouxer eventos posteriores ao corte, o gerador interrompe a conferência.
2. Executar e congelar a célula 480 na [seção 70](https://business.roadrunners.run/estudo/?caderno=6&secao=70). Obter o ID e o total de linhas da última execução. A triagem deve estar completa, de 1 a 1.000 pares. Uma saída vazia ou truncada exige rever a cobertura.

~~~sql
SELECT id AS triagem,row_count AS linhas,status,frozen,truncated,started_at
FROM estudo.notebook_runs WHERE cell_id=480 ORDER BY id DESC LIMIT 1
~~~

3. Gerar a proposta para a célula 481. O comando imprime o SELECT com a nova referência. Conferir as diferenças com a versão salva, as provas novas e cada escolha antes de registrar outra revisão no notebook. A proposta mantém as escolhas individuais conhecidas. Casos novos ficam em revisão. Se novos pares forem aprovados ou os critérios mudarem, criar outra versão do modelo local, atualizar a conferência do novo SQL e testar novamente. Manter o histórico da r2.

~~~sh
python3 -B _codex/staging/anual-20261216-carga/build.py --prepare-review \
  --triage-run "$TRIAGEM" --rows "$LINHAS"
~~~

4. Executar e congelar a nova revisão da célula 481. Conferir os pendentes e extrair os parâmetros da última execução. `total` é o volume bruto de todas as reservas, incluindo as que já saem pelo filtro de atividade.

~~~sql
WITH lote AS (
 SELECT * FROM estudo.notebook_runs WHERE cell_id=481 ORDER BY id DESC LIMIT 1
)
SELECT r.id AS execucao,r.cell_version AS revisao,md5(r.result::text) AS digest,
       r.row_count AS linhas,
       (SELECT count(*) FROM jsonb_array_elements(r.result->'rows') x
         WHERE x->>'decisao'='contar_uma_vez') AS pares,
       (SELECT sum((x->>'retirar')::bigint) FROM jsonb_array_elements(r.result->'rows') x) AS total
FROM lote r WHERE r.frozen AND NOT r.truncated AND r.status='ok'
~~~

5. Gerar um novo arquivo, com data de versão posterior ao corte. Para o ano completo, o recibo terá dois períodos anuais. O programa não se conecta ao banco. O SQL gerado exige que os resultados de ambas as células sejam os últimos, congelados na ordem correta e posteriores ao encerramento do corte. Ao executar, ele repete a triagem e o cálculo dos pares na mesma transação da carga. Uma divergência interrompe a operação. Se a triagem ou as decisões mudarem, rever as duas células antes de gerar nova versão.

~~~sh
python3 -B _codex/staging/anual-20261216-carga/build.py \
  --version 2027-01-02 --cutoff 2026-12-31 --triage-run "$TRIAGEM" --rows "$LINHAS" \
  --revision "$REVISAO" --run "$EXECUCAO" --digest "$DIGEST" --pairs "$PARES" --total "$TOTAL"
~~~

6. Executar o novo arquivo no DataGrip. Conferir o recibo e repetir o pareamento com a mesma versão e corte. Validar dezembro, revisar as consultas e congelar os indicadores do lote escolhido. O script não troca apontadores nem remove versões anteriores.

## Verificação local

- Rodar `python3 -B test_revisao.py` nesta pasta. O teste confere o hash da r2, o filtro de ativos nos dois anos, o abatimento único na reserva de Limeira, um novo par em 31/12 e a recusa de revisões vencidas ou de alterações após congelamento.
- O teste test_load.py confere o SQL gerado e utiliza PostgreSQL 16.15 em modo monousuário, sem rede, com base temporária sintética. Os testes substituem as assinaturas dos objetos artificiais apenas em memória, simulam a virada do ano e também verificam que o script sem essa adaptação rejeita objetos divergentes. Exercitam erro nas contagens por edição, rollback, nova execução protegida, colunas das views, valores nulos, tempo zero, eventos fora de janela, permissões e períodos de 16/12 e 31/12. A carga real e o tempo de execução em PostgreSQL 17.6 dependem do DataGrip.
- O teste test_pairs.py usa exemplos sintéticos e os recibos históricos disponíveis para reproduzir as 615 correspondências da execução 329, incluindo os grupos de vínculo e nome, sem acessar o banco.
