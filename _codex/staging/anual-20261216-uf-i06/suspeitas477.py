from filer477 import *
sug=Q/'revisao-categorias-0015.sql'
sqlsus="""-- Complemento · i06 · Uso de M0015 e F0015 sem idade na classificação.
-- Pesquisa todos os eventos ativos. Abrange também categorias já reprocessadas.
-- Evidência conferida por evento e data. Não deduz idade de um código isolado.
-- Sem alteração da origem. Somente contagens, por edição, em ordem de prioridade.
WITH janela AS (
 SELECT DATE '2026-01-01' AS inicio, least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31') AS corte
), fontes(evento,dia,site,homens,mulheres) AS (
 VALUES (46804,DATE '2026-08-23','https://esportecorrida.com.br/v3/resultado_.php?evt=2715',802,260),
        (40541,DATE '2026-03-29','https://esportecorrida.com.br/v3/resultado_.php?evt=2391',69,379)
), provas AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.data_final,e.estado,e.url_resultado,
        count(*) AS conclusoes,count(*) FILTER(WHERE (btrim(r.nome_categoria) IN ('M0015','F0015'))) AS marcados,
        count(*) FILTER(WHERE (btrim(r.nome_categoria) IN ('M0015','F0015')) AND (r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120) IS NOT TRUE) AS sem_nascimento,
        count(*) FILTER(WHERE (btrim(r.nome_categoria) IN ('M0015','F0015')) AND (r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120) AND (2026-extract(year FROM r.data_nascimento))>15) AS acima_de_15,
        count(*) FILTER(WHERE (btrim(r.nome_categoria) IN ('M0015','F0015')) AND r.idade_range=int4range(0,15,'[)')) AS limite_antigo,
        count(*) FILTER(WHERE btrim(r.nome_categoria)='M0015' AND r.sexo='M') AS homens,
        count(*) FILTER(WHERE btrim(r.nome_categoria)='F0015' AND r.sexo='F') AS mulheres
 FROM public.tb_evento_corridas e JOIN public.tb_resultados r USING(id_evento)
 CROSS JOIN janela j
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final BETWEEN j.inicio AND j.corte
   AND r.status_final=0 AND r.concluinte IS TRUE AND r.homologado IS TRUE
 GROUP BY 1,2,3,4,5
 HAVING count(*) FILTER(WHERE (btrim(r.nome_categoria) IN ('M0015','F0015')))>0
), filas AS (
 SELECT p.*, f.site AS referencia,
 CASE WHEN f.evento IS NOT NULL AND f.dia=p.data_final AND p.url_resultado=f.site
         AND p.homens=f.homens AND p.mulheres=f.mulheres
         AND p.conclusoes=p.sem_nascimento AND p.conclusoes=p.homens+p.mulheres
      THEN 'Fonte com idade zero em 16/12. Não inferir idade'
      WHEN f.evento IS NOT NULL THEN 'Revalidar fonte ou carga alterada'
      WHEN p.conclusoes=p.sem_nascimento THEN 'Prova inteira sem outra categoria nem nascimento'
      WHEN p.acima_de_15>0 THEN 'Há idade acima de 15. Conferir cada percurso'
      ELSE 'Uso parcial. Conferir categorias juvenis e regulamento' END AS situacao
 FROM provas p LEFT JOIN fontes f ON f.evento=p.id_evento
), ordenada AS (
 SELECT *,row_number() OVER (PARTITION BY situacao ORDER BY sem_nascimento DESC,marcados DESC,id_evento) AS pos FROM filas
)
SELECT situacao,1+(pos-1)/50 AS lote,count(*) AS provas,sum(marcados) AS marcados,
       sum(sem_nascimento) AS sem_nascimento,sum(limite_antigo) AS limite_antigo,
       jsonb_agg(jsonb_build_object('id_evento',id_evento,'prova',nome_evento,'uf',estado,'data',data_final,
          'conclusoes',conclusoes,'marcados',marcados,'sem_nascimento',sem_nascimento,'acima_de_15',acima_de_15,
          'limite_antigo',limite_antigo,'referencia',referencia) ORDER BY pos) AS itens
FROM ordenada GROUP BY situacao,1+(pos-1)/50 ORDER BY situacao,lote"""
def roda():
 assert not (a477/'classifica.json').exists() and not sug.exists()
 cmd=cfg(dict(sql=sqlsus))+"""
 svc=new estudo.includes.StudyNotebook().init();
 guard=new estudo.includes.SqlReadGuard();
 safe=guard.validate(cfg.sql);
 transaction {
  c=queryExecute("SELECT c.id FROM estudo.notebook_cells c JOIN estudo.notebooks n USING(notebook_id) JOIN estudo.notebook_runs r ON r.cell_id=c.id AND r.cell_version=c.version AND r.id=483 WHERE c.id=509 AND c.notebook_id=70 AND n.caderno_id=6 AND NOT c.archived AND NOT n.archived AND r.sql_text=c.content AND r.frozen AND NOT r.truncated AND (SELECT max(id) from estudo.notebook_runs WHERE cell_id=c.id)=483 AND EXISTS (SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) AND NOT EXISTS (SELECT FROM estudo.notebook_cells a WHERE a.notebook_id=70 AND a.content LIKE '-- Complemento · i06 · Uso de M0015%' AND NOT a.archived) FOR UPDATE OF c,n",{},{datasource='runner_dba'});
  if(c.recordcount!=1)throw(message='Revisar versão ou duplicidade.');
  nova=svc.createCell(70,'code','sql',cfg.sql,139);
  if(compare(nova.content,cfg.sql)!=0)throw(message='Rever SQL novo.');
  report={"id":nova.id,"v":nova.version};
 }"""
 r=cf(cmd);print(r,flush=True);salv('classifica',r);sug.write_text(sqlsus+'\n')
def executar():
 c=le('classifica')
 assert sug.read_text().strip()==sqlsus and not (a477/'suspeitas.json').exists()
 cmd=cfg(dict(sql=sqlsus,id=c['id'],v=c['v']))+"""
 svc=new estudo.includes.StudyNotebook().init();
 r=svc.execute(cfg.id,cfg.v,cfg.sql,139);
 if(r.status!='ok' || r.truncated || !r.row_count)throw(message='Verificar consulta. '&r.error_message);
 d=deserializeJSON(r.result_json);
 n=0;old=0;ev={};fontes=0;sn=0;filtro={};
 for(row in d.rows){
   if(row.provas!=arrayLen(row.itens))throw(message='Resultados incompletos.');
   for(t in row.itens){
    if(structKeyExists(ev,toString(t.id_evento)) || t.marcados>t.conclusoes || t.sem_nascimento>t.marcados)throw(message='Grupos inconsistentes.');
    n+=t.marcados;sn+=t.sem_nascimento;old+=t.limite_antigo;ev[toString(t.id_evento)]=true;
    if(left(row.situacao,5)=='Fonte')fontes+=t.marcados;
   }
   if(!structKeyExists(filtro,row.situacao))filtro[row.situacao]=0;
   filtro[row.situacao]+=row.marcados;
 }
 if(old<3455 || fontes!=1510)throw(message='Verificar volume das faixas. '&old&' '&fontes);
 frozen=svc.freeze(r.id,'Manutenção 2026 · Idade zerada e categorias M0015 e F0015','Idade zero confirmada nas classificações de duas provas. Conferir as demais individualmente. O código sozinho não determina uma idade.',139);
 report={"id":r.id,"cell":r.cell_id,"frozen":frozen.frozen,"total":n,"anterior":old,"sem":sn,"provas":structCount(ev),"filtro":filtro};
 """
 d=cf(cmd);print(d,flush=True);salv('suspeitas',d)
if __name__=='__main__':
 if 'add' in sys.argv:roda()
 if 'run' in sys.argv:executar()
