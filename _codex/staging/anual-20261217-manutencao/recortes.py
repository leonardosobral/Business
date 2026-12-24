from conferir import *
def cobrir(s):
 return s[s.index('fontes(evento,dia,site,homens,mulheres)'):s.index('), provas AS MATERIALIZED')+1]
def analise():
 s=cells()[479]['s']
 assert s==(R/'479.sql').read_text().strip()
 s=s[s.index('WITH bruto AS ('):]
 base=s[s.index(' SELECT f.sexo'):s.index(' GROUP BY 1,2,3')]
 return """-- 17/12 · Controle independente da idade no estudo antes de congelar a nova fato.
-- Mesmo corte da célula 479. Manter os resultados sem nascimento e sem faixa no denominador.
-- A 511 define as cópias. A 512 documenta os cinco casos em que o código não comprova idade.
-- A classificação complementar de Araraquara só vale para a chegada equivalente de 5 km.
WITH mapa AS MATERIALIZED (
 SELECT (x->>'reserva')::int AS reserva
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=495 AND r.cell_id=511 AND r.cell_version=c.version AND r.sql_text=c.content
   AND r.frozen AND NOT r.truncated AND NOT c.archived AND x->>'decisao'='contar_uma_vez'
), sem_idade AS MATERIALIZED (
 SELECT (x->>'id_evento')::int AS id_evento,(x->>'conclusoes')::int AS qtd
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') l CROSS JOIN jsonb_array_elements(l->'itens') x
 WHERE r.id=496 AND r.cell_id=512 AND r.cell_version=c.version AND r.sql_text=c.content
   AND r.frozen AND NOT r.truncated AND NOT c.archived AND l->>'situacao' LIKE 'Idade desconhecida%'
), faixas AS MATERIALIZED (
 SELECT a.id_resultado,b.idade_range FROM public.tb_resultados a JOIN public.tb_resultados b
 ON a.num_peito=b.num_peito AND a.percurso=b.percurso AND a.tempo_total=b.tempo_total AND a.sexo=b.sexo
 AND upper(trim(a.nome))=upper(trim(b.nome))
 WHERE a.id_evento=49526 AND b.id_evento=59171 AND a.percurso=5 AND a.idade_range IS NULL
 AND a.homologado AND b.homologado AND a.concluinte AND b.concluinte AND a.status_final=0 AND b.status_final=0
), bruto AS (
 SELECT r.sexo, CASE WHEN s.id_evento IS NOT NULL AND r.data_nascimento IS NULL AND r.nome_categoria=r.sexo||'0015'
         THEN NULL::int4range ELSE coalesce(a.idade_range,r.idade_range) END AS faixa,
   CASE WHEN r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
        THEN 2026-extract(year FROM r.data_nascimento)::integer END AS idade,
   count(*) AS n
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
 LEFT JOIN sem_idade s ON s.id_evento=e.id_evento LEFT JOIN faixas a ON a.id_resultado=r.id_resultado
 WHERE e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16' AND e.ativo AND e.pais='BR'
 AND r.status_final=0 AND r.homologado AND r.concluinte AND NOT EXISTS(SELECT 1 FROM mapa m WHERE m.reserva=e.id_evento)
 AND (SELECT count(*) FROM mapa)=20 AND (SELECT count(*) FROM sem_idade)=5 AND (SELECT sum(qtd) FROM sem_idade)=2108
 AND (SELECT count(*)=221 AND count(distinct id_resultado)=221 FROM faixas)
"""+s[s.index(' GROUP BY 1,2,3'):]
def testar():
 s=analise()
 write('controle-idades.sql',s)
 a=cell('prev-cel',479,s,novo=True,sec=69)
 rodar('prev-run',a,s,'Anual · pré-carga de 17/12 · Perfil por década','Validação do controle de idade antes da criação da nova versão. Dezembro até o dia 16.',"""
 n=0;ct=0;faixas=0;
 for(x in rows){
  if(x.serie=='idades_geral'){n+=x.contagem;faixas++;if(x.ordem==1)metrics['ate19']=x.contagem;}
  if(x.serie=='cobertura_idades_geral'&&x.ordem==2){ct=x.contagem;metrics['cobertura']=x.percentual;metrics['total']=x.denominador;}
 }
 if(arrayLen(rows)!=42 || n!=ct || faixas!=7 || metrics.total!=6859404)throw(message='Rever população das idades.');
 metrics['identificados']=n;
 """)
if __name__=='__main__':testar()
