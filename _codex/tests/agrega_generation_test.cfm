<cfprocessingdirective pageencoding="utf-8" />
<!---
  Executar apenas com um cluster PostgreSQL local descartável, vazio e dedicado.
  Copiar este teste, matching.cfm, audit.cfm, analysis.cfm e agrega_review_schema.sql
  para o mesmo diretório. O processo de teste descarta o cluster ao encerrar.
--->
<cfinclude template="matching.cfm" />
<cfinclude template="audit.cfm" />
<cfinclude template="analysis.cfm" />
<cfscript>
function generationCheck(label, passed) {
    if (!passed) throw(type="GenerationTest",message=label);
    arrayAppend(variables.checks,label);
}
function generationSnapshot(maxGroup) {
    return queryExecute("
        SELECT (SELECT CAST(jsonb_agg(to_jsonb(e) ORDER BY id_evento) AS text) FROM tb_evento_corridas e) AS races,
               (SELECT CAST(jsonb_agg(to_jsonb(a) ORDER BY id_agrega_evento) AS text) FROM tb_agrega_eventos a) AS links,
               (SELECT CAST(jsonb_agg(to_jsonb(g) ORDER BY id_evento_agrega_review_group) AS text)
                  FROM tb_evento_agrega_review_groups g WHERE id_evento_agrega_review_group <= :maxGroup) AS groups_snapshot,
               (SELECT CAST(jsonb_agg(to_jsonb(c) ORDER BY id_evento_agrega_review_candidate) AS text)
                  FROM tb_evento_agrega_review_candidates c WHERE id_evento_agrega_review_group <= :maxGroup) AS candidates_snapshot",
        {maxGroup={value=maxGroup,cfsqltype="cf_sql_bigint"}});
}
checks=[];
guard=queryExecute("
    SELECT 1 WHERE current_user='agrega_pair_test' AND current_database()='postgres'
      AND current_setting('cluster_name')='agrega_generation_test' AND inet_server_addr()=CAST('127.0.0.1' AS inet)
      AND NOT EXISTS (SELECT FROM pg_tables WHERE schemaname='public')");
if (!guard.recordCount) throw(message="Este teste exige PostgreSQL descartável em loopback. Execução interrompida.");

queryExecute("CREATE TABLE tb_agrega_eventos(id_agrega_evento int PRIMARY KEY,tipo_agregacao text DEFAULT 'corrida',nome_evento_agregado text)");
queryExecute("CREATE TABLE tb_agregadores(id_agrega_evento_legado int)");
queryExecute("CREATE TABLE tb_evento_corridas(
    id_evento int PRIMARY KEY, nome_evento text NOT NULL, data_inicial date, data_final date,
    id_agrega_evento int REFERENCES tb_agrega_eventos, ativo boolean DEFAULT true,
    cidade text DEFAULT 'São Paulo', estado text DEFAULT 'SP', pais text DEFAULT 'BR',
    tipo_corrida text DEFAULT 'rua', tag text)");
queryExecute("CREATE TABLE tb_resultados(id_evento int,percurso numeric,sexo text,status_final int,homologado boolean,concluinte boolean)");
queryExecute("CREATE TABLE tb_evento_corridas_percursos(id_evento int,percurso_evento numeric,unidade_de_medida text)");
// Usar DDL do módulo, sem executar concessões de permissões.
ddl=fileRead(getDirectoryFromPath(getCurrentTemplatePath()) & "agrega_review_schema.sql","utf-8");
for (statement in listToArray(ddl,";")) {
    if (left(trim(statement),5) EQ "GRANT") break;
    if (len(trim(statement))) queryExecute(statement);
}

queryExecute("INSERT INTO tb_agrega_eventos(id_agrega_evento,nome_evento_agregado) VALUES
    (101,'Lagoa Azul'),(102,'Montanhas Verdes'),(103,'Circuito legado'),(104,'Esmeralda A'),(105,'Esmeralda B')");
queryExecute("INSERT INTO tb_agregadores VALUES (103)");
queryExecute("INSERT INTO tb_evento_corridas(id_evento,nome_evento,data_inicial,id_agrega_evento) VALUES
    (23,'Corrida da Tia Cotinha 2023','2023-05-01',NULL),
    (24,'Corrida da Tia Cotinha 2024','2024-05-01',NULL),
    (25,'1ª Corrida da Tia Cotinha 2025','2025-05-04',NULL),
    (26,'2a Corrida da Tia Cotinha 2026','2026-05-03',NULL),
    (27,'3a corrida da tia cotinha','2027-05-02',NULL),
    (28,'Corrida da Tia Cotinha 2028','2028-05-01',NULL),
    (34,'6ª Corrida da Lagoa Azul','2024-02-29',101),
    (36,'8ª Corrida da Lagoa Azul','2026-02-28',NULL),
    (45,'1ª Corrida da Cantareira','2025-06-04',NULL),
    (47,'3a Corrida da Cantareia','2027-06-05',NULL),
    (55,'Corrida do Bosque Rosa','2025-08-01',NULL),
    (56,'Corrida do Bosque Rosa','2026-08-01',NULL),
    (65,'Corrida dos Paralelos','2025-08-01',NULL),
    (66,'Corrida dos Paralelos','2026-08-01',NULL),
    (75,'Corrida das Ondas','2025-08-01',NULL),
    (76,'Corrida das Ondas','2026-08-01',NULL),
    (85,'Corrida do Laranjal','2025-08-01',NULL),
    (86,'Corrida do Laranjal','2026-08-01',NULL),
    (88,'Volta das Bromélias','2026-11-01',NULL),
    (95,'Corrida Montanhas Verdes','2025-08-01',102),
    (96,'Corrida Montanhas Verdes','2026-08-01',102),
    (105,'Circuito das Pimenteiras','2025-08-01',NULL),
    (106,'Circuito das Pimenteiras','2026-08-01',NULL),
    (115,'Corrida da Esmeralda','2025-08-01',104),
    (116,'Corrida da Esmeralda','2026-08-01',105)");
queryExecute("INSERT INTO tb_resultados VALUES
    (25,5,'F',0,true,true),(25,10,'M',0,true,true),(26,5,'F',0,true,true),(26,10,'F',0,true,true),
    (25,5,'M',0,false,true),(25,10,'F',1,true,true),(25,5,'M',0,true,false),
    (55,5,'F',0,true,true),(56,42.195,'F',0,true,true),(95,5,'F',0,true,true),(96,42.195,'F',0,true,true)");
queryExecute("INSERT INTO tb_evento_corridas_percursos VALUES (25,5000,'metros'),(26,5,'km'),(27,10,'milhas')");
queryExecute("INSERT INTO tb_evento_agrega_review_groups(group_key,normalized_name,cidade,estado,candidate_count,status,suggested_id_agrega_evento)
    VALUES ('manual1','paralelos','São Paulo','SP',2,'applied',NULL),('manual2','ondas','São Paulo','SP',2,'ignored',NULL),
           ('manual3','laranjal','São Paulo','SP',2,'review',NULL),('manual4','pimenteiras','São Paulo','SP',2,'applied',103)");
queryExecute("INSERT INTO tb_evento_agrega_review_candidates(id_evento_agrega_review_group,id_evento,nome_evento,normalized_name,cidade,estado,status)
    SELECT grp,id_evento,nome_evento,nome_evento,cidade,estado,state FROM tb_evento_corridas
    JOIN (VALUES (1,65,'applied'),(1,66,'applied'),(2,75,'ignored'),(2,76,'ignored'),(3,85,'active'),(3,88,'active'),
                 (4,105,'applied'),(4,106,'applied')) AS reviews(grp,id_evento,state) USING (id_evento)");

before=generationSnapshot(4);
calendar=agregaReviewCalendar(2024,2027);
matches=agregaReviewMatchEditions(calendar,2024,2027);
metrics=agregaReviewMetrics(valueList(calendar.id_evento));
generationCheck("Janela completa e inclusiva",calendar.recordCount EQ 23 AND matches.scanned EQ 23);
generationCheck("Prioridade de 2025 e 2026",matches.pairs[1].focus);
generationCheck("Somente chegadas válidas por sexo e percurso",metrics["25"].total EQ 2 AND metrics["25"].female EQ 1
    AND metrics["26"].female EQ 2 AND metrics["26"].distances["5"] EQ 1 AND metrics["56"].distances["42.195"] EQ 1);
generationCheck("Metros e milhas convertidos para quilômetros",metrics["25"].courses["5"] AND metrics["27"].courses["16.093"]);
auditPairs=agregaReviewAudit(agregaReviewCalendar(2024,2027,true),metrics);
generationCheck("Auditoria separada do par vinculado",arrayLen(auditPairs) EQ 1 AND auditPairs[1].aggregateId EQ 102 AND auditPairs[1].risk EQ 3);

plan=agregaReviewEnqueue(matches,metrics,999,true);
generationCheck("Seis pares, quatro no foco, dois com resultados, um conflito",
    plan.inserted EQ 6 AND plan.focus EQ 4 AND plan.both EQ 2 AND plan.conflicts EQ 1);
stored=queryExecute("SELECT g.group_key, g.display_name, g.review_note, g.max_score, g.suggested_id_agrega_evento,
               string_agg(CAST(c.id_evento AS text),',' ORDER BY c.id_evento) AS ids
          FROM tb_evento_agrega_review_groups g JOIN tb_evento_agrega_review_candidates c USING (id_evento_agrega_review_group)
         WHERE g.created_by=999 AND g.status='review' AND c.status='active' AND g.candidate_count=2
         GROUP BY g.id_evento_agrega_review_group ORDER BY min(c.id_evento)");
generationCheck("Reservas, decisões anteriores, série com quatro anos e circuito migrado",
    arrayToList(valueArray(stored.ids),"|") EQ "25,26|34,36|45,47|55,56|105,106|115,116");
generationCheck("Nome, chave e pistas preservados no PostgreSQL",stored.group_key[1] EQ "edicoes-v1:25:26"
    AND stored.display_name[1] EQ "Corrida da Tia Cotinha" AND find("2024",stored.review_note[1]) AND find("2027",stored.review_note[1]));
generationCheck("Lacunas e grafia próxima exigem conferência",stored.group_key[2] EQ "edicoes-v2:34:36"
    AND stored.suggested_id_agrega_evento[2] EQ 101 AND stored.group_key[3] EQ "edicoes-v2:45:47");
generationCheck("Mudança de distâncias impede o atalho",stored.group_key[4] EQ "edicoes-v2:55:56" AND stored.max_score[4] LT 100);
generationCheck("Agregadores divergentes exigem escolha",!len(stored.suggested_id_agrega_evento[6] & ""));
pending=queryExecute("SELECT c.id_evento FROM tb_evento_agrega_review_candidates c
    JOIN tb_evento_agrega_review_groups g USING (id_evento_agrega_review_group)
    WHERE g.status='review' AND c.status='active' GROUP BY c.id_evento HAVING count(*)>1");
generationCheck("Nenhum evento em duas pendências",pending.recordCount EQ 0);

firstPass=generationSnapshot(1000);
rerun=agregaReviewRun(2024,2027);
again=agregaReviewEnqueue(rerun.matches,rerun.metrics,999,true);
secondPass=generationSnapshot(1000);
after=generationSnapshot(4);
generationCheck("Geração idempotente",again.inserted EQ 0 AND compare(firstPass.groups_snapshot[1],secondPass.groups_snapshot[1]) EQ 0
    AND compare(firstPass.candidates_snapshot[1],secondPass.candidates_snapshot[1]) EQ 0);
generationCheck("Histórico intacto",compare(before.groups_snapshot[1],after.groups_snapshot[1]) EQ 0
    AND compare(before.candidates_snapshot[1],after.candidates_snapshot[1]) EQ 0);
generationCheck("Sem alteração de provas, agregadores ou vínculos",compare(before.races[1],after.races[1]) EQ 0 AND compare(before.links[1],after.links[1]) EQ 0);
// Uma prova mudou depois do cálculo. Mesmo o outro par, ainda válido, precisa sair no rollback.
queryExecute("INSERT INTO tb_evento_corridas(id_evento,nome_evento,data_inicial) VALUES
    (125,'Corrida do Vagalume','2025-09-11'),(126,'Corrida do Vagalume','2026-09-12'),
    (135,'Corrida do Horizonte','2025-12-25'),(136,'Corrida do Horizonte','2026-12-27')");
pendingRun=agregaReviewRun(2024,2027);
queryExecute("UPDATE tb_evento_corridas SET ativo=false WHERE id_evento=136");
staleBlocked=false;
try {
    agregaReviewEnqueue(pendingRun.matches,pendingRun.metrics,999,true);
} catch (AgregaReview.Validation e) {
    staleBlocked=findNoCase("cadastro",e.message) GT 0;
}
postConflict=generationSnapshot(1000);
generationCheck("Mudança concorrente cancela toda a gravação",staleBlocked
    AND compare(firstPass.groups_snapshot[1],postConflict.groups_snapshot[1]) EQ 0
    AND compare(firstPass.candidates_snapshot[1],postConflict.candidates_snapshot[1]) EQ 0);
freshRun=agregaReviewRun(2024,2027);
legacyPlan=agregaReviewEnqueue(freshRun.matches,freshRun.metrics,0,false);
legacyCheck=queryExecute("SELECT count(*) AS n FROM tb_evento_agrega_review_groups
    WHERE group_key='edicoes-v1:125:126' AND display_name IS NULL AND created_by IS NULL");
generationCheck("Inserção sem display_name e sem autor",legacyPlan.inserted EQ 1 AND legacyCheck.n[1] EQ 1);
writeOutput(serializeJSON({checks=checks,inserted=plan.inserted,focus=plan.focus,both=plan.both,repeatCount=again.inserted}));
</cfscript>
