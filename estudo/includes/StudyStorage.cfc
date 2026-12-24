component output=false {
    // Somente leitura. A autorização administrativa fica nos dois templates consumidores.
    public struct function inventory() {
        var q = queryExecute("
          WITH RECURSIVE catalogo AS MATERIALIZED (
              SELECT oid,relname::text AS nome,relkind,greatest(reltuples,0)::bigint AS linhas,
                     CASE WHEN relkind IN ('r','m') THEN pg_total_relation_size(oid) ELSE 0 END AS bytes,
                     CASE WHEN relkind IN ('r','m') THEN pg_indexes_size(oid) ELSE 0 END AS indices
              FROM pg_catalog.pg_class
              WHERE relnamespace='estudo'::regnamespace AND relkind IN ('r','p','m','v')
          ), objetos AS MATERIALIZED (
              SELECT *,substring(nome FROM '([0-9]{8}(_r[0-9]+)?)(_audit)?$') AS versao
              FROM catalogo
              WHERE nome ~ '^(fat_perfil_br_[0-9]{4}|edicoes_[0-9]{4}_[0-9]{4}|vwbi_perfil_br_[0-9]{4}|vw_resultados_[0-9]{4}|vw_resultados_comparativo_[0-9]{4}_[0-9]{4})_[0-9]{8}(_r[0-9]+)?(_audit)?$'
          ), leitor AS (
              SELECT r.id,r.result->'rows'->0->'payload'->'meta'->'bi_fonte_versionada'->>'relacao' AS fonte
              FROM estudo.notebook_cells c JOIN estudo.notebook_runs r ON r.cell_id=c.id
              WHERE c.source_key='bqc-2026-anual-output' AND NOT c.archived
                AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=1
                AND r.result->'columns'=jsonb_build_array('payload') AND jsonb_array_length(r.result->'rows')=1
              ORDER BY r.frozen_at DESC,r.id DESC LIMIT 1
          ), produtos AS (
              SELECT p.codigo,r.result->'rows'->0->'payload'->'meta'->'bi_fonte_versionada'->>'relacao' AS fonte
              FROM estudo.produtos p JOIN estudo.web_publicacoes w ON w.id=p.publicacao_id
              JOIN estudo.notebook_runs r ON r.id=w.run_id
          ), dependentes(versao,oid) AS (
              SELECT versao,oid FROM objetos
              UNION
              SELECT a.versao,w.ev_class
              FROM dependentes a JOIN pg_catalog.pg_depend d
                ON d.refclassid='pg_class'::regclass AND d.refobjid=a.oid AND d.classid='pg_rewrite'::regclass
              JOIN pg_catalog.pg_rewrite w ON w.oid=d.objid
              WHERE w.ev_class<>a.oid
          ), referencias AS (
              SELECT a.versao,format('%I.%I',n.nspname,c.relname) AS destino
              FROM dependentes a JOIN pg_catalog.pg_class c ON c.oid=a.oid
              JOIN pg_catalog.pg_namespace n ON n.oid=c.relnamespace
              WHERE NOT EXISTS (SELECT FROM objetos o WHERE a.versao=o.versao AND a.oid=o.oid)
              UNION
              SELECT a.versao,'Chave estrangeira · '||f.conrelid::regclass::text||' · '||f.conname
              FROM objetos a JOIN pg_catalog.pg_constraint f ON f.confrelid=a.oid AND f.contype='f'
              WHERE NOT EXISTS (SELECT FROM objetos o WHERE a.versao=o.versao AND f.conrelid=o.oid)
              UNION
              SELECT a.versao,'Função · '||d.objid::regprocedure::text
              FROM dependentes a JOIN pg_catalog.pg_depend d ON d.refclassid='pg_class'::regclass
                AND d.refobjid=a.oid AND d.classid='pg_proc'::regclass
              UNION
              SELECT a.versao,'Produto · '||p.codigo FROM objetos a JOIN produtos p ON p.fonte='estudo.'||a.nome
          ), celulas AS MATERIALIZED (
              SELECT c.id,n.notebook_id,n.caderno_id,n.notebook_title,lower(c.content) AS texto
              FROM estudo.notebook_cells c JOIN estudo.notebooks n ON n.notebook_id=c.notebook_id
              WHERE NOT n.archived AND NOT c.archived AND c.cell_type='code' AND c.lang='sql'
          ), mencoes AS (
              SELECT DISTINCT o.versao,c.id,c.notebook_id,c.caderno_id,c.notebook_title
              FROM celulas c JOIN objetos o ON position(o.nome IN c.texto)>0
                AND c.texto ~ ('(^|[^a-z0-9_])'||o.nome||'([^a-z0-9_]|$)')
          ), cargas AS (
              SELECT versao,row_number() OVER (ORDER BY left(versao,8) DESC,
                  coalesce(nullif(split_part(versao,'_r',2),''),'1')::numeric DESC,versao DESC) AS ordem,
                  sum(bytes) AS bytes,sum(indices) AS indices,
                  max(linhas) FILTER (WHERE nome LIKE 'fat%' AND right(nome,6)<>'_audit') AS linhas,
                  bool_or('estudo.'||nome=coalesce((SELECT fonte FROM leitor),'')) AS leitura,
                  bool_or(nome LIKE 'fat%' AND right(nome,6)='_audit') AS auditoria,
                  bool_or(relkind='p') AS particionada,
                  jsonb_agg(jsonb_build_object('name','estudo.'||nome,'bytes',bytes,'indexes',indices,
                     'kind',CASE relkind WHEN 'v' THEN 'View' WHEN 'm' THEN 'View materializada' ELSE 'Tabela' END)
                      ORDER BY bytes DESC,nome) AS itens
              FROM objetos GROUP BY versao
          ), detalhes AS (
              SELECT a.*,NOT bool_or(leitura) OVER () AS sem_fonte,
                  ARRAY(SELECT destino FROM referencias r WHERE r.versao=a.versao ORDER BY destino) AS usos,
                  coalesce((SELECT jsonb_agg(jsonb_build_object('id',m.id,'section',m.notebook_id,
                     'book',m.caderno_id,'title',m.notebook_title) ORDER BY m.notebook_id,m.id)
                     FROM mencoes m WHERE m.versao=a.versao),'[]'::jsonb) AS consultas
              FROM cargas a
          ), parecer AS (
              SELECT *,array_remove(ARRAY[
                  CASE WHEN leitura THEN 'Fonte da execução congelada em uso pelo leitor anual.' END,
                  CASE WHEN ordem=1 THEN 'É a carga mais recente.' END,
                  CASE WHEN ordem=2 THEN 'Reserva sugerida para retorno à versão anterior.' END,
                  CASE WHEN cardinality(usos)>0 THEN 'Há dependências externas vinculadas a esta versão.' END,
                  CASE WHEN sem_fonte THEN 'A fonte do leitor não foi localizada no inventário.' END,
                  CASE WHEN linhas IS NULL OR NOT auditoria OR particionada THEN 'Estrutura incompleta ou particionada. Conferir com o DBA.' END
              ],NULL) AS bloqueios
              FROM detalhes
          )
          SELECT jsonb_build_object(
              'at',to_char(statement_timestamp() AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI'),
              'db_bytes',pg_database_size(current_database()),'schema_bytes',(SELECT sum(bytes) FROM catalogo),
              'notebook_bytes',(SELECT bytes FROM catalogo WHERE nome='notebook_runs'),
              'runs',(SELECT count(*) FROM estudo.notebook_runs),'frozen',(SELECT count(*) FROM estudo.notebook_runs WHERE frozen),
              'reader_run',coalesce((SELECT id FROM leitor),0),'reader_source',coalesce((SELECT fonte FROM leitor),''),
              'total_bytes',coalesce(sum(bytes),0),
              'versions',coalesce(jsonb_agg(jsonb_build_object(
                  'key',versao,'label',substring(versao,7,2)||'/'||substring(versao,5,2)||'/'||left(versao,4)||
                      CASE WHEN length(versao)>8 THEN ' · '||upper(substring(versao,10)) ELSE '' END,
                  'bytes',bytes,'indexes',indices,'rows',coalesce(linhas,0),'tables',itens,
                  'uses',usos,'cells',consultas,'reader',leitura,'latest',ordem=1,'recent',ordem=2,
                  'protect',cardinality(bloqueios)>0,
                  'reasons',CASE WHEN jsonb_array_length(consultas)>0
                      THEN array_append(bloqueios,'Confira as menções nas células SQL ativas antes de retirar qualquer objeto.')
                      ELSE bloqueios END
              ) ORDER BY ordem),'[]'::jsonb)
          )::text AS payload FROM parecer
        ", {}, {datasource="runner_dba",timeout=10});
        return deserializeJSON(q.payload[1]);
    }
}
