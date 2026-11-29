<cfscript>
// Execute the actual candidate selection and view against the isolated test DB.
// Only remote HTTP/source discovery and result writes are outside this test.
candidateSource=fileRead(testRoot & 'racetag/form.cfm');
fileWrite(testRoot & 'racetag-functions.cfm',left(candidateSource,find('</cfscript>',candidateSource)+10));
candidateStart=find('<cfif VARIABLES.raceTagAnalyzed>',candidateSource);
candidateEnd=find('<cfif NOT VARIABLES.raceTagStandaloneAllowed',candidateSource,candidateStart);
candidateInitStart=find('<cfset qRaceTagCandidates',candidateSource);
candidateInitEnd=find('<cfif len(trim(FORM.url_resultado))',candidateSource,candidateInitStart);
fileWrite(testRoot & 'racetag-selection.cfm',mid(candidateSource,candidateInitStart,candidateInitEnd-candidateInitStart) & mid(candidateSource,candidateStart,candidateEnd-candidateStart));
viewStart=find('<label for="inputRoadRunnersEvent"',candidateSource);
viewEnd=find('<cfif VARIABLES.raceTagCanProcess',candidateSource,viewStart);
viewStart=find('<div class="mb-3">',candidateSource,viewStart-35);
fileWrite(testRoot & 'racetag-selection-view.cfm',mid(candidateSource,viewStart,viewEnd-viewStart));
include 'racetag-functions.cfm';
transaction {
    queryExecute('CREATE EXTENSION IF NOT EXISTS unaccent');
    queryExecute('CREATE EXTENSION IF NOT EXISTS pg_trgm');
    queryExecute('CREATE TABLE tb_cidades (nome_cidade text NOT NULL, uf text NOT NULL)');
    queryExecute("INSERT INTO tb_cidades VALUES ('Olho d''Água das Flores','AL'),('Bom Jesus','PI'),('Bom Jesus','RS')");
    queryExecute('ALTER TABLE tb_evento_corridas ADD COLUMN data_final date');
    queryExecute("INSERT INTO tb_evento_corridas(id_evento,nome_evento,cidade,estado,data_inicial,data_final,ativo) VALUES
        (101,'Dia anterior','BANANEIRAS','PB','2026-09-11','2026-09-11',true),
        (102,'Mesmo dia','PATOS','PB','2026-09-12','2026-09-12',true),
        (103,'Dia posterior','BANANEIRAS','PB','2026-09-13','2026-09-13',true),
        (104,'Muito cedo','BANANEIRAS','PB','2026-09-10','2026-09-10',true),
        (105,'Muito tarde','BANANEIRAS','PB','2026-09-14','2026-09-14',true),
        (106,'Outra UF','BANANEIRAS','PE','2026-09-12','2026-09-12',true),
        (107,'Inativo','BANANEIRAS','PB','2026-09-12','2026-09-12',false),
        (108,'Varios dias','BANANEIRAS','PB','2026-09-09','2026-09-11',true),
        (109,'Fora da janela','BANANEIRAS','PB','2026-09-15','2026-09-15',true),
        (110,'Virada de ano','BANANEIRAS','PB','2025-12-31','2025-12-31',true)");
    raceTagAnalyzed=true;
    raceTagUnscopedAccess=true;
    raceTagSubmissionCanProcess=true;
    FORM.id_evento='';
    evento={startDate='2026-09-12',endDate='2026-09-12',place='BANANEIRAS-PB'};
    include 'racetag-selection.cfm';
    check(listSort(valueList(qRaceTagCandidates.id_evento),'numeric') EQ '101,102,103,108',
        'Candidates must include previous/same/next day and overlapping multi-day events, but exclude outside dates, foreign UF and inactive events. Got: ' & valueList(qRaceTagCandidates.id_evento));
    check(qRaceTagCandidates.id_evento[1] EQ 103 AND qRaceTagCandidates.id_evento[4] EQ 102,'Exact city priority is preserved');
    check(!raceTagCanProcess,'More candidate dates do not automatically select or process an event');
    savecontent variable='candidateView' { include 'racetag-selection-view.cfm'; }
    check(find('value="101"',candidateView)>0 AND find('11/09/2026',candidateView)>0,'Previous-day event is visible in the real selector');
    check(find('/eventos/?id_evento=0',candidateView)>0,'Internal admin can open the official creation form without a likely match');
    raceTagUnscopedAccess=false;
    savecontent variable='candidateView' { include 'racetag-selection-view.cfm'; }
    check(find('/eventos/?id_evento=0',candidateView) EQ 0,'External operator does not get the creation action');
    fileWrite(testRoot & 'racetag-candidates.html','<!doctype html><html lang="pt-br"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="stylesheet" href="/assets/css/mdb.min.css"><link rel="stylesheet" href="/assets/css/business-ui.css"></head><body data-mdb-theme="dark" class="bg-dark-subtle"><main class="container-fluid p-4">' & candidateView & '</main></body></html>');
    evento.endDate='2026-09-13';
    include 'racetag-selection.cfm';
    check(listSort(valueList(qRaceTagCandidates.id_evento),'numeric') EQ '101,102,103,105,108','Multi-day source keeps its full interval plus one day on either side');
    structDelete(evento,'endDate');
    include 'racetag-selection.cfm';
    check(listSort(valueList(qRaceTagCandidates.id_evento),'numeric') EQ '101,102,103,108','Missing end date uses the start date');
    FORM.id_evento='109';
    include 'racetag-selection.cfm';
    check(listFind(valueList(qRaceTagCandidates.id_evento),'109') AND raceTagCanProcess,'Explicit existing linkage outside the window remains available');
    FORM.id_evento='107';
    include 'racetag-selection.cfm';
    check(!listFind(valueList(qRaceTagCandidates.id_evento),'107') AND !raceTagCanProcess,'Explicit inactive event remains denied');
    FORM.id_evento='';evento={startDate='2026-01-01',place='BANANEIRAS-PB'};
    include 'racetag-selection.cfm';
    check(valueList(qRaceTagCandidates.id_evento) EQ '110','Previous day crosses month and year boundaries');
    evento={startDate='invalid',place='BANANEIRAS-PB'};
    qRaceTagCandidates=queryNew('id_evento');
    include 'racetag-selection.cfm';
    check(qRaceTagCandidates.recordcount EQ 0,'Invalid date without an explicit linkage cannot broaden the search');
    queryExecute("INSERT INTO tb_evento_corridas(id_evento,nome_evento,cidade,estado,data_inicial,data_final) VALUES
        (201,'Emancipação de Olho d''Água das Flores Run 2026','Olho d''Água das Flores','AL','2026-11-28','2026-11-28'),
        (202,'3ª Corrida da Primavera 5km 2026','Olho d''Água das Flores','AL','2026-11-29','2026-11-29'),
        (203,'Corrida de Emancipação de Olho d''Água das Flores','Outra cidade','PE','2026-11-28','2026-11-28'),
        (204,'2ª Corrida 5km 2026','Olho d''Água das Flores','AL','2026-11-28','2026-11-28')");
    evento={startDate='2026-11-28',place='OLHO DÁGUA DAS FLORES',name='2ª Corrida de Emancipacao Olho Dágua das Flores'};
    raceTagUnscopedAccess=true;
    include 'racetag-selection.cfm';
    check(raceTagEventPlace.state EQ 'AL' AND !listFind(valueList(qRaceTagCandidates.id_evento),'203'),'Infer a unique municipality UF despite accent/apostrophe differences');
    check(qRaceTagCandidates.id_evento[1] EQ 201 AND valueList(qRaceTagCandidates.match_group) EQ '1,2,2','Near title outranks newer unrelated candidates; generic race terms do not qualify');
    check(!raceTagCanProcess AND FORM.id_evento EQ '','Approximate suggestions never select the event');
    savecontent variable='candidateView' { include 'racetag-selection-view.cfm'; }
    check(find('Nomes parecidos',candidateView) LT find('Outros eventos no período',candidateView) AND find('Nomes parecidos',candidateView)>0,'Ranked suggestions appear in the first group');
    check(find('/eventos/?id_evento=0',candidateView) EQ 0,'Creation shortcut only appears in the absence of a name suggestion');
    evento.name='2ª Corrida 5km 2026';
    include 'racetag-selection.cfm';
    check(!raceTagHasNameSuggestion,'Even identical generic names do not qualify as a suggestion');
    evento.place='Bom Jesus';
    include 'racetag-selection.cfm';
    check(raceTagEventPlace.state EQ '','Unknown UF remains unrestricted for an ambiguous municipality');
    check(raceTagPlace('Olho d''Água das Flores, AL').state EQ 'AL' AND raceTagPlace('Olho d''Água das Flores (AL)').state EQ 'AL','Comma and parenthesis UF formats are recognized');
    transaction action='rollback';
}
writeOutput('PASS: RaceTag candidate date window, boundaries, multi-day overlap, UF, active status, explicit selection and rendered option. ');
</cfscript>
