from tidades import *
from pathlib import Path
import faixa33
res=loadt('idade_sim')
assert res['md']=='de4a4c10962c2a0ff1dc3ba6ed163a3e'
backup='estudo.bkp_idade_range_20261216_477'
applyfile=Q.parent/'2026-12-16_reprocessar_faixas_i06.sql'
rollbackfile=Q.parent/'2026-12-16_reverter_reprocessamento_i06.sql'
ag="""-- Reprocessamento histórico da regra i06 · 16/12/2026 · versão da função já instalada
-- Executar o arquivo inteiro em sessão nova do DataGrip como DBA, com parada no primeiro erro.
-- Não repetir o SQL de criação da função. Este arquivo aplica somente o lote conferido.
-- No erro, executar ROLLBACK. Nenhuma mudança persiste antes do COMMIT final.
-- Apenas conclusões elegíveis do Brasil em 2026 na execução 477 da célula 508.
-- Inclui o teto se a próxima faixa começa no ano seguinte na mesma prova, distância e sexo.
-- Limites em conflito, códigos ambíguos ou sem próxima faixa ficam para revisão.
-- A tabela de reversão guarda IDs e faixas, sem nomes ou datas de nascimento.
-- Não modifica congelamentos. Reexecutar 473, 474 e 508 após a confirmação.
BEGIN ISOLATION LEVEL REPEATABLE READ;
SET LOCAL statement_timeout='8min';
SET LOCAL lock_timeout='3s';
SET LOCAL search_path=pg_catalog,public;
DO $check$
BEGIN
    IF md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')) IS DISTINCT FROM '398b990eeb0e031cd9bd73abee2a1c0b' THEN
        RAISE EXCEPTION 'A definição de extrair_faixa_etaria mudou. Interromper e revisar.';
    END IF;
    IF to_regclass('estudo.bkp_idade_range_20261216_477') IS NOT NULL THEN
        RAISE EXCEPTION 'Já existe um lote de reversão. Não repetir o reprocessamento.';
    END IF;
END;
$check$;

CREATE TEMP TABLE idade_decisoes_477 ON COMMIT DROP AS
"""+base+"""SELECT * FROM decisoes;

SELECT destino, sum(n) AS conclusoes, count(DISTINCT id_evento) AS provas
FROM pg_temp.idade_decisoes_477 GROUP BY destino ORDER BY destino;

CREATE TABLE estudo.bkp_idade_range_20261216_477 AS
SELECT u.id AS id_resultado,d.id_evento,d.categoria,d.anterior,d.nova,d.percurso,d.sexo
FROM pg_temp.idade_decisoes_477 d CROSS JOIN LATERAL unnest(d.ids) AS u(id)
WHERE d.destino='corrigir';
ALTER TABLE estudo.bkp_idade_range_20261216_477 ADD PRIMARY KEY(id_resultado);
REVOKE ALL ON estudo.bkp_idade_range_20261216_477 FROM PUBLIC;
ANALYZE estudo.bkp_idade_range_20261216_477;
"""
guard="""    SELECT count(*), md5(string_agg(id_resultado::text||'/'||id_evento::text||'/'||categoria||'/'||anterior::text||'/'||nova::text,'|' ORDER BY id_resultado))
      INTO quantidade,assinatura FROM estudo.bkp_idade_range_20261216_477;
    IF quantidade<>179611 OR assinatura IS DISTINCT FROM 'de4a4c10962c2a0ff1dc3ba6ed163a3e' THEN
        RAISE EXCEPTION 'O lote não corresponde ao conjunto conferido. Nenhuma atualização autorizada.';
    END IF;
"""
def update(undo=False):
 a,b=('nova','anterior') if undo else ('anterior','nova')
 extra='' if undo else """    IF (SELECT sum(n) FROM pg_temp.idade_decisoes_477) IS DISTINCT FROM 187280 THEN
        RAISE EXCEPTION 'A fila de conferência mudou.';
    END IF;
    PERFORM e.id_evento FROM public.tb_evento_corridas e
    WHERE e.id_evento IN (SELECT id_evento FROM estudo.bkp_idade_range_20261216_477)
      AND e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
    ORDER BY e.id_evento FOR SHARE;
    GET DIAGNOSTICS quantidade = ROW_COUNT;
    IF quantidade<>2042 THEN RAISE EXCEPTION 'Cadastro de eventos divergente'; END IF;
"""
 return """DO $lote$
DECLARE
    quantidade bigint;
    assinatura text;
BEGIN
"""+guard+extra+f"""    UPDATE public.tb_resultados AS r
    SET idade_range=b.{b}
    FROM estudo.bkp_idade_range_20261216_477 b
    WHERE r.id_resultado=b.id_resultado AND r.id_evento=b.id_evento
      AND r.idade_range=b.{a} AND trim(r.nome_categoria)=b.categoria
      AND r.percurso=b.percurso AND r.sexo=b.sexo
      AND r.homologado AND r.concluinte AND r.status_final=0;
    GET DIAGNOSTICS quantidade = ROW_COUNT;
    IF quantidade<>179611 THEN RAISE EXCEPTION 'Total inesperado de atualizações: %', quantidade; END IF;
    IF EXISTS (
        SELECT 1 FROM estudo.bkp_idade_range_20261216_477 b
        LEFT JOIN public.tb_resultados r USING (id_resultado)
        WHERE r.id_evento IS DISTINCT FROM b.id_evento OR r.idade_range IS DISTINCT FROM b.{b}
    ) THEN RAISE EXCEPTION 'Conferência das faixas falhou'; END IF;
END;
$lote$;
COMMIT;
"""
ap=ag+update()
undo="""-- Reverte apenas o lote da execução 477. Mantém a tabela de auditoria.
-- Executar isoladamente, com parada no primeiro erro. Rodar ROLLBACK em caso de erro.
BEGIN ISOLATION LEVEL REPEATABLE READ;
SET LOCAL statement_timeout='8min';
SET LOCAL lock_timeout='3s';
SET LOCAL search_path=pg_catalog,public;
"""+update(True)
def test(db):
 mk="""CREATE SCHEMA estudo;
 CREATE TABLE estudo.notebook_cells(id int,version int,archived bool,notebook_id int,content text);
 CREATE TABLE estudo.notebook_runs(id int,cell_id int,cell_version int,status text,frozen bool,truncated bool,sql_text text,result jsonb);
 CREATE TABLE public.tb_evento_corridas(id_evento int primary key,ativo bool,pais text,data_final date);
 CREATE TABLE public.tb_resultados(id_resultado int primary key,id_evento int,percurso numeric,sexo text,nome_categoria text,idade_range int4range,homologado bool default true,concluinte bool default true,status_final int default 0);
 INSERT INTO public.tb_evento_corridas VALUES (123,true,'BR','2026-04-12');
 INSERT INTO public.tb_resultados(id_resultado,id_evento,percurso,sexo,nome_categoria,idade_range) VALUES
 (1,123,5,'M','M1617','[16,17)'),(2,123,5,'M','M1824','[18,25)'),
 (3,123,5,'F','F3140','[31,40)'),(4,123,5,'F','F4049','[40,50)'),(5,123,5,'F','F4150','[41,50)'),
 (6,123,5,'M','M10 60','[10,60)'),(7,123,5,'M','M6670','[66,70)'),(8,123,5,'F','F7175','[71,76)'),
 (9,123,10,'M','M1617','[16,18)');
 INSERT INTO estudo.notebook_cells VALUES(508,1,false,70,'t');
 INSERT INTO estudo.notebook_runs SELECT 477,508,1,'ok',true,false,'t',jsonb_build_object('rows',jsonb_agg(jsonb_build_object('minimo',lower(idade_range),'maximo',upper(idade_range),'itens',jsonb_build_array(jsonb_build_object('id_evento',id_evento,'categoria',nome_categoria,'total',1))))) FROM public.tb_resultados WHERE id_resultado IN(1,3,6,7);
 """
 db(new.rstrip()+';\n'+mk)
 def adapt(s):return s.replace('92ba8a77881ae91f58fb3ca541065c0d',md('t')).replace(res['md'],md('1/123/M1617/[16,17)/[16,18)')).replace('179611','1').replace('187280','4').replace('2042','1')
 err=db(ap,fail=True)
 assert 'conjunto conferido'in err,err
 def vals():return db('SELECT string_agg(idade_range::text,\'|\' order by id_resultado) FROM tb_resultados;')
 old=vals()
 print(db(adapt(ap)))
 assert vals()==old.replace('[16,17)','[16,18)')
 assert 'Já existe' in db(adapt(ap),fail=True)
 db(adapt(undo))
 assert vals()==old
 print('Lote, proteção do escopo, campo diferente, código ambíguo, vizinha distinta, sobreposição, repetição e reversão OK')
if __name__=='__main__':
 faixa33.regress=test
 faixa33.local()
 for f,txt in [(applyfile,ap),(rollbackfile,undo)]:
  assert not f.exists() or f.read_text()==txt
  f.write_text(txt)
  print(f,md(txt))
