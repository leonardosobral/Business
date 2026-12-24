WITH referencia AS (
 SELECT * FROM (VALUES
 (50078,DATE '2026-08-23','1ª Corrida Equipe SuperAÇÃO','PE','https://resultados.eventosesportes.com.br/#/superacao-running-1-edicao'),
 (50125,DATE '2026-08-23','Corrida do Soldado 2026','PE','https://resultados.eventosesportes.com.br/#/corrida-do-soldado-2026'),
 (40060,DATE '2026-08-30','Corrida Porto Bracuhy 2026','RJ','https://resultadorun.com.br/prova/porto-bracuhy-2026')
 ) t(evento,dia,prova,uf,fonte)
), rotulos AS (
 SELECT r.evento,r.dia,r.prova,r.uf,r.fonte,s.sexo,v.li,v.ls,
  CASE WHEN evento=40060 THEN s.sexo||'_'||li||'_'||ls
       ELSE CASE s.sexo WHEN 'M' THEN 'Masc ' ELSE 'Fem ' END||li||' à '||ls||' anos' END AS categoria
 FROM referencia r CROSS JOIN (VALUES ('F'),('M')) s(sexo)
 JOIN (VALUES (50078,30,39),(50078,40,49),(50125,27,34),
              (40060,19,25),(40060,26,35),(40060,36,45),(40060,46,55),(40060,56,65),(40060,66,75)) v(id,li,ls)
 ON true WHERE v.id=r.evento
), lote AS MATERIALIZED (
 SELECT r.id_resultado,r.id_evento,r.xmin::text AS rev,int4range(t.li,t.ls+1,'[)')::text AS nova
 FROM rotulos t JOIN public.tb_evento_corridas e ON e.id_evento=t.evento AND e.nome_evento=t.prova AND e.data_final=t.dia AND e.pais='BR' AND e.estado=t.uf AND split_part(e.url_resultado,'?',1)=t.fonte
 JOIN public.tb_resultados r ON r.id_evento=e.id_evento AND r.nome_categoria=t.categoria AND r.sexo=t.sexo
 WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.idade_range IS NULL AND r.data_nascimento IS NULL
 AND ((r.id_evento=40060 AND r.percurso IN (5,10)) OR (r.id_evento=50078 AND r.percurso=6) OR (r.id_evento=50125 AND r.percurso=5))
 AND EXISTS (SELECT FROM estudo.notebook_cells c JOIN estudo.notebook_runs m ON m.cell_id=c.id AND c.version=m.cell_version WHERE m.frozen AND m.id=377 AND c.id=473 AND NOT c.archived AND md5(c.content)='ce7ca48d7f4850b33a7e63f0d57895d2')
)
