-- Road Runners · 17/12/2026 · proposta para o DBA · resumo por modalidade
-- Executar inteiro em conexão nova, parando no primeiro erro. Em caso de erro, ROLLBACK.
-- Manutenção com importações pausadas. Rever antes os filtros exatos de 21 e 42 km.
-- Atua em public.tb_resultados_resumo de todos os anos. Preserva os dados individuais,
-- modalidades, inscritos, concluintes, tipos, tempos, rotinas e o resumo por sexo.
-- O tipo de corrida também merece auditoria quando a distância do cadastro não coincide.
BEGIN;
SET LOCAL search_path = pg_catalog, public, pg_temp;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '150s';
DO $pre$
BEGIN
 IF NOT EXISTS (SELECT FROM pg_attribute WHERE attrelid='public.tb_resultados_resumo'::regclass
    AND attname='percurso' AND atttypid='integer'::regtype AND atttypmod=-1 AND attnotnull AND NOT attisdropped)
 OR NOT EXISTS (SELECT FROM pg_attribute WHERE attrelid='public.tb_resultados'::regclass
    AND attname='percurso' AND atttypid='numeric'::regtype AND atttypmod=-1 AND NOT attisdropped)
 THEN RAISE EXCEPTION 'Tipo inesperado. Confira a versão antes de executar.'; END IF;
 IF md5(replace(pg_get_viewdef('public.vw_evento_corridas'::regclass,false),chr(13),'')) IS DISTINCT FROM '99daa03ed09115d228959b5f0e85f88c'
 OR (SELECT reloptions IS NOT NULL FROM pg_class WHERE oid='public.vw_evento_corridas'::regclass)
 THEN RAISE EXCEPTION 'A view mudou. Revisar a dependência com o DBA.'; END IF;
 IF EXISTS (SELECT FROM pg_trigger WHERE tgrelid='public.tb_resultados_resumo'::regclass AND NOT tgisinternal)
 THEN RAISE EXCEPTION 'Há gatilhos novos no resumo. Revisar com o DBA.'; END IF;
END;
$pre$;
-- O agrupamento considera também os percursos inteiros para recusar colisões.
-- SHARE durante a leitura permite consultas e impede mudanças simultâneas no detalhe.
LOCK TABLE public.tb_resultados IN SHARE MODE;
LOCK TABLE public.tb_resultados_resumo IN SHARE ROW EXCLUSIVE MODE;
CREATE TEMP TABLE resumo_antes ON COMMIT DROP AS TABLE public.tb_resultados_resumo;
ALTER TABLE pg_temp.resumo_antes ADD PRIMARY KEY (id_resultado_resumo);

CREATE TEMP TABLE origens ON COMMIT DROP AS
WITH grupos AS (
 SELECT id_evento, modalidade, percurso, count(*) AS inscritos,
        count(*) FILTER (WHERE homologado AND concluinte AND status_final=0) AS concluintes
 FROM public.tb_resultados
 GROUP BY id_evento, modalidade, percurso
), candidatos AS (
 SELECT g.*, count(*) OVER (PARTITION BY id_evento,modalidade,round(percurso)) AS n
 FROM grupos g
)
SELECT g.*, s.id_resultado_resumo, s.percurso AS anterior,
 CASE WHEN n<>1 THEN 'colisao'
      WHEN s.id_resultado_resumo IS NULL THEN 'sem_par_direto'
      WHEN (s.inscritos,s.concluintes) IS DISTINCT FROM (g.inscritos,g.concluintes) THEN 'volume_divergente'
      ELSE 'corrigir' END AS decisao
FROM candidatos g LEFT JOIN pg_temp.resumo_antes s ON s.id_evento=g.id_evento
 AND s.modalidade=g.modalidade AND s.percurso=round(g.percurso)
WHERE g.percurso<>round(g.percurso);
-- Backup compacto. CREATE falha se este lote já existir.
CREATE TABLE estudo.bkp_resumo_km_20261217 (
 id_resultado_resumo integer PRIMARY KEY, id_evento integer NOT NULL, modalidade varchar NOT NULL,
 anterior integer NOT NULL, novo numeric NOT NULL, inscritos integer NOT NULL, concluintes integer NOT NULL,
 CHECK (round(novo)=anterior AND novo<>anterior), UNIQUE (id_evento,novo,modalidade)
);
REVOKE ALL ON estudo.bkp_resumo_km_20261217 FROM PUBLIC;
INSERT INTO estudo.bkp_resumo_km_20261217
 SELECT id_resultado_resumo,id_evento,modalidade,anterior,percurso,inscritos,concluintes
 FROM pg_temp.origens WHERE decisao='corrigir';
DO $lote$
BEGIN
 IF NOT EXISTS (SELECT FROM estudo.bkp_resumo_km_20261217) THEN RAISE EXCEPTION 'Lote vazio.'; END IF;
END;
$lote$;
-- A coluna é usada em um JSON de vw_evento_corridas. A projeção intermediária
-- conserva nomes e tipos e nunca fica visível fora desta transação.
-- Não remover a view, nem em cascata. O OID e as permissões precisam continuar iguais.
DO $tipo$
DECLARE
 v oid := 'public.vw_evento_corridas'::regclass;
 t oid := 'public.tb_resultados_resumo'::regclass;
 definicao text := pg_get_viewdef(v,false);
 colunas text;
BEGIN
 IF md5(replace(definicao,chr(13),'')) IS DISTINCT FROM '99daa03ed09115d228959b5f0e85f88c'
 THEN RAISE EXCEPTION 'Definição da view divergente.'; END IF;
 SELECT string_agg(format('NULL::%s AS %I',format_type(atttypid,atttypmod),attname),', ' ORDER BY attnum)
 INTO colunas FROM pg_attribute WHERE attrelid=v AND attnum>0 AND NOT attisdropped;
 EXECUTE 'CREATE OR REPLACE VIEW public.vw_evento_corridas AS SELECT '||colunas||' WHERE false';
 ALTER TABLE public.tb_resultados_resumo ALTER COLUMN percurso TYPE numeric USING percurso::numeric;
 EXECUTE 'CREATE OR REPLACE VIEW public.vw_evento_corridas AS '||definicao;
 IF v <> 'public.vw_evento_corridas'::regclass OR t <> 'public.tb_resultados_resumo'::regclass
 OR pg_get_viewdef(v,false) IS DISTINCT FROM definicao THEN
    RAISE EXCEPTION 'A estrutura original da view não foi preservada.';
 END IF;
END;
$tipo$;
UPDATE public.tb_resultados_resumo s SET percurso=b.novo
 FROM estudo.bkp_resumo_km_20261217 b WHERE s.id_resultado_resumo=b.id_resultado_resumo;
DO $confere$
BEGIN
 IF EXISTS (
   SELECT 1 FROM pg_temp.resumo_antes a FULL JOIN public.tb_resultados_resumo s USING(id_resultado_resumo)
   LEFT JOIN estudo.bkp_resumo_km_20261217 b ON b.id_resultado_resumo=a.id_resultado_resumo
   WHERE (to_jsonb(s)-'percurso') IS DISTINCT FROM (to_jsonb(a)-'percurso')
      OR s.percurso IS DISTINCT FROM coalesce(b.novo,a.percurso)
 ) THEN RAISE EXCEPTION 'Dados do resumo divergiram. Executar ROLLBACK.'; END IF;
END;
$confere$;
SELECT decisao,count(*) AS grupos,count(DISTINCT id_evento) AS eventos,sum(concluintes) AS conclusoes
 FROM pg_temp.origens GROUP BY decisao ORDER BY decisao;
SELECT id_evento,modalidade,percurso,decisao,inscritos,concluintes FROM pg_temp.origens
 WHERE decisao<>'corrigir' ORDER BY id_evento,percurso,modalidade;
SELECT id_evento,modalidade,percurso,concluintes FROM public.tb_resultados_resumo
 WHERE id_evento IN (46854,59878) ORDER BY 1,3,2;
COMMIT;
