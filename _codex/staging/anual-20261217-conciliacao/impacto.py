from derivar import *
q=excl+""", anterior AS (
 SELECT (x->>'id_evento')::int AS evento,x->>'categoria' AS categoria,
 (l->>'minimo')::int AS ini,(l->>'maximo')::int AS fim,
 (x->>'total')::int AS n,(x->>'total')::int-(x->>'nascimento_valido')::int AS sem
 FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') l
 CROSS JOIN jsonb_array_elements(l->'itens') x WHERE r.id=477 AND r.cell_id=508 AND r.frozen
), restantes AS (
 SELECT (x->>'id_evento')::int AS evento,x->>'categoria' AS categoria,(x->>'minimo')::int AS ini,(x->>'maximo')::int AS fim,
 sum((x->>'afetados')::int) AS n,sum((x->>'sem_nascimento')::int) AS sem
 FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') l
 CROSS JOIN jsonb_array_elements(l->'itens') x WHERE r.id=483 AND r.cell_id=509 AND r.frozen GROUP BY 1,2,3,4
), saldo AS (
 SELECT a.evento,a.ini,a.fim,a.n-coalesce(b.n,0) AS corrigidos,a.sem-coalesce(b.sem,0) AS sem,
 CASE WHEN a.ini<20 THEN 0 ELSE least(7,a.ini/10) END grupo,
 CASE WHEN a.fim<20 THEN 0 ELSE least(7,a.fim/10) END grupo_real,
 CASE WHEN a.fim<=20 THEN 0 ELSE least(7,(a.fim-1)/10) END grupo_antigo
 FROM anterior a LEFT JOIN restantes b USING(evento,categoria,ini,fim)
), rev AS (
 SELECT * FROM saldo WHERE grupo=grupo_antigo AND grupo<>grupo_real AND sem>0 AND evento NOT IN (SELECT reserva FROM exclusoes17)
), atual AS (
 SELECT evento,fim,ini,n,sem FROM restantes WHERE evento NOT IN (SELECT reserva FROM exclusoes17)
)
SELECT jsonb_build_object('antes',(SELECT sum(n) FROM anterior),'apos',(SELECT sum(n) FROM restantes),
 'corrigidos',sum(corrigidos),'a_rever',(SELECT sum(n) FROM atual),'provas',(select count(distinct evento) FROM atual),
 'sem_nasc',(SELECT sum(sem) FROM atual),'mudaram',(SELECT sum(sem) FROM rev),
 'exemplos',(SELECT jsonb_agg(to_jsonb(p)) FROM (SELECT ini,fim,sum(sem) AS n FROM rev GROUP BY 1,2 ORDER BY n DESC LIMIT 4) p),
 'caem',(select count(*) from public.tb_resultados where id_evento=37644),
 'sp',(select count(*) from public.tb_resultados where id_evento=33084 and homologado and concluinte and status_final=0 and id_resultado between 32568528 and 32570086),
 'recibo',to_regclass('estudo.fat_perfil_br_2026_20261217_audit')::text,
 'backup',to_regclass('estudo.bkp_idade_range_20261216_477')::text) ::text AS payload FROM saldo"""
a=query(q);print(a)
assert a['corrigidos']==179611 and a['antes']==187280 and a['apos']==7669 and a['sp']==1559 and not a['caem']
save('impacto',a)
