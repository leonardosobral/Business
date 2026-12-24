from checar import *
import notebook17 as nb
nb.P=A
nb.read=load;nb.store=save
nb.cells=lambda:{int(k):v for k,v in load('antes')['fontes'].items()}
saldo="""-- Conciliação da fila i06 com as provas do anual · corte de 16/12 · congelamentos 477, 483 e 506
-- Os motivos podem compartilhar provas. A linha total conta cada ID de evento uma vez.
-- O universo do painel inclui ativos antes da dedução. A edição usa apenas o calendário 506.
-- Uma pendência pode ter nascimento válido ou já estar representada nas lacunas do perfil.
WITH lista AS MATERIALIZED (
 SELECT (z->>0)::int AS evento FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 CROSS JOIN jsonb_array_elements(n.result->'rows') l CROSS JOIN jsonb_array_elements(l->'itens') z
 WHERE n.id=506 AND c.id=523 AND c.version=n.cell_version AND n.frozen AND NOT n.truncated
 AND n.status='ok' AND NOT c.archived AND n.sql_text=trim(c.content) AND (z->>13)::boolean AND (z->>15)::int>0
), original AS (
 SELECT sum((l->>'alertas')::int) AS base FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 CROSS JOIN jsonb_array_elements(n.result->'rows') l
 WHERE n.id=477 AND c.id=508 AND c.version=n.cell_version AND n.frozen AND NOT n.truncated
 AND n.status='ok' AND NOT c.archived AND n.sql_text=trim(c.content)
), pendencias AS (
 SELECT (x->>'id_evento')::int AS evento,(x->>'afetados')::int AS n,(x->>'sem_nascimento')::int AS sem,
 CASE l->>'motivo' WHEN 'Código ambíguo' THEN 'revisar_codigo'
 WHEN 'Outra faixa começa no teto' THEN 'revisar_sobreposicao'
 WHEN 'Faixa seguinte só em outro percurso ou sexo' THEN 'revisar_vizinha'
 WHEN 'Sem faixa seguinte na prova' THEN 'revisar_vizinha' ELSE 'conferir_origem' END AS motivo
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 CROSS JOIN jsonb_array_elements(n.result->'rows') l CROSS JOIN jsonb_array_elements(l->'itens') x
 WHERE n.id=483 AND c.id=509 AND c.version=n.cell_version AND n.frozen AND NOT n.truncated
 AND n.status='ok' AND NOT c.archived AND n.sql_text=trim(c.content)
), resumo AS (
 SELECT coalesce(p.motivo,'total') AS motivo,sum(p.n) AS alertas,count(DISTINCT p.evento) AS provas,
 sum(p.n) FILTER(WHERE a.evento IS NOT NULL) AS alertas_anual,count(DISTINCT a.evento) AS provas_anual,
 sum(p.sem) FILTER(WHERE a.evento IS NOT NULL) AS sem_nascimento_anual,
 CASE WHEN grouping(p.motivo)=1 THEN (SELECT base FROM original)-sum(p.n) END AS corrigidos_origem
 FROM pendencias p LEFT JOIN lista a USING(evento)
 GROUP BY GROUPING SETS ((p.motivo),())
)
SELECT * FROM resumo WHERE (SELECT count(*)=7952 AND count(DISTINCT evento)=7952 FROM lista)
 AND (SELECT base FROM original)=187280 ORDER BY motivo"""
if __name__=='__main__':
 d=query("SELECT jsonb_build_object('fila',jsonb_agg(to_jsonb(s) ORDER BY motivo))::text AS payload FROM ("+saldo+") s")
 print(d);save('por-motivo',d)
 assert [(x['alertas'],x['provas']) for x in d['fila']]==[(13,7),(468,27),(7188,528),(7669,557)]
 a=d['fila'][-1]
 assert a['alertas_anual']==7667 and a['provas_anual']==555 and a['corrigidos_origem']==179611 and a['sem_nascimento_anual']==6086
 c=nb.cell('saldo-cel',509,saldo,novo=True)
 nb.rodar('saldo-run',c,saldo,'Manutenção · i06 no calendário conciliado','Controles 477 e 483. Confere o impacto da seleção de eventos do anual sobre a fila por motivo, sem somar provas de grupos diferentes.',"""
 if(arrayLen(rows)!=4 || rows[4].motivo!='total' || rows[4].alertas!=7669 || rows[4].provas!=557 || rows[4].alertas_anual!=7667 || rows[4].provas_anual!=555 || rows[4].corrigidos_origem!=179611 || rows[4].sem_nascimento_anual!=6086)throw(message="Revisar a seleção de provas.");
 metrics=rows[4];""")
