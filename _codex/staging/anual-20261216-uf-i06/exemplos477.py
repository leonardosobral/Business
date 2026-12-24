from preflight477 import *
querya="""WITH pares(a,b) AS (VALUES (45955,47353),(49526,59171)), cad as materialized (
 SELECT e.id_evento,e.nome_evento,e.estado,e.cidade,e.data_final,e.ativo,e.id_agrega_evento,e.resultado_completo,split_part(e.url_resultado,'?',1) link,
 (select count(*) from public.tb_agregadores_eventos g where g.id_evento=e.id_evento) links
 FROM public.tb_evento_corridas e WHERE e.id_evento in(45955,47353,49526,59171)),
 dados AS MATERIALIZED (SELECT r.id_evento,r.id_resultado,r.percurso,r.sexo,r.num_peito,r.tempo_total,upper(trim(r.nome)) nome,r.data_nascimento,r.nome_categoria,r.idade_range,r.origem_resultado,r.tempo_bruto FROM public.tb_resultados r JOIN cad c USING(id_evento)
 WHERE r.homologado AND r.concluinte AND r.status_final=0),
 confira AS (SELECT p.a,p.b,count(*) AS pares,count(distinct x.id_resultado) na,count(distinct y.id_resultado) nb,
  count(*) filter(where x.data_nascimento is distinct from y.data_nascimento) nasc,
  count(*) filter(where x.tempo_bruto is distinct from y.tempo_bruto) bruto,
  count(*) filter(where x.nome_categoria is distinct from y.nome_categoria OR x.idade_range is distinct from y.idade_range) categoria
 FROM pares p JOIN dados x ON x.id_evento=p.a JOIN dados y ON y.id_evento=p.b AND x.num_peito=y.num_peito AND x.percurso=y.percurso AND x.tempo_total=y.tempo_total AND x.sexo=y.sexo AND x.nome=y.nome
 WHERE x.num_peito>0 AND x.percurso>0 AND x.tempo_total>TIME '00:00:00' AND x.sexo IN ('F','M') AND x.nome<>'' GROUP BY 1,2),
 cats as materialized (select r.id_evento,r.nome_categoria,r.idade_range::text faixa,count(*) as n, count(r.data_nascimento) as nasc
 FROM public.tb_resultados r WHERE r.id_evento in (46804,40541,41495,41064,47201) AND r.homologado AND r.concluinte AND r.status_final=0 GROUP BY 1,2,3)
 SELECT jsonb_build_object('fichas',(select jsonb_agg(to_jsonb(cad)-'link'||jsonb_build_object('url_igual',exists(select 1 from cad o where o.id_evento<>cad.id_evento and o.link=cad.link and cad.link<>''),'dominio',split_part(link,'/',3),'n',(select count(*)from dados d where d.id_evento=cad.id_evento)))from cad),
 'pares',(select jsonb_agg(to_jsonb(c))from confira c),'cats',(select jsonb_agg(to_jsonb(c)) from cats c))::text AS payload"""
if __name__=='__main__':
 d=ler477('exemplos477',querya)
 print(d['fichas'],d['pares'])
 for id in (46804,40541,41495,41064,47201):
  rows=sorted([t for t in d['cats']if t['id_evento']==id],key=lambda x:-x['n'])
  print(id,sum(t['n']for t in rows),sum(t['nasc']for t in rows),[(t['nome_categoria'],t['n'])for t in rows[:7]])
