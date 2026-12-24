-- Anual 2026 · Cadastro de maratonas · carga física de 17/12 · corte em 16/12
-- 17/12 · Conferência após carga 515 e dedução da execução 502. Fechar contra 503 e 504.
WITH adicionais_pr AS MATERIALIZED (
 SELECT (x->>'manter')::int AS principal, (x->>'reserva')::int AS reserva,
        (x->>'iguais')::int AS n, (x->>'femininas')::int AS mulheres
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=502 AND r.cell_id=519 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=3
 AND x->>'confere'='true' AND x->>'cenario_conclusoes'='6858431'
), valida_pr AS (
 SELECT count(*)=3 AND count(DISTINCT p.principal)=3 AND count(DISTINCT p.reserva)=3
   AND sum(p.n)=973 AND sum(p.mulheres)=547
   AND bool_and((p.principal=43452 AND p.reserva=48389 AND p.n=438)
       OR (p.principal=44174 AND p.reserva=50140 AND p.n=300)
       OR (p.principal=38726 AND p.reserva=50138 AND p.n=235)) AS ok
 FROM adicionais_pr p JOIN estudo.edicoes_2025_2026_20261217 a ON a.id_evento=p.principal
 JOIN estudo.edicoes_2025_2026_20261217 b ON b.id_evento=p.reserva
 WHERE a.na_janela AND b.na_janela AND a.ano=2026 AND b.ano=2026 AND a.ativo AND b.ativo
 AND a.data_final=b.data_final AND a.estado='PR' AND b.estado='PR'
 AND a.concluintes=p.n AND b.concluintes=p.n AND a.feminino=p.mulheres AND b.feminino=p.mulheres
 AND EXISTS (SELECT 1 FROM estudo.fat_perfil_br_2026_20261217_audit audit WHERE audit.snapshot_id='358537186:358537186:' AND audit.status='ready_for_review' AND audit.cutoff=DATE '2026-12-16'
      AND audit.quality->'duplicidades'->>'execucao'='495' AND audit.quality->>'eligible'='6859404')
), calendario_pr AS NOT MATERIALIZED (
 SELECT e.* FROM estudo.edicoes_2025_2026_20261217 e WHERE (SELECT ok FROM valida_pr)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=e.id_evento)
), fato_pr AS NOT MATERIALIZED (
 SELECT f.* FROM estudo.fat_perfil_br_2026_20261217 f WHERE (SELECT ok FROM valida_pr)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=f.id_evento)
)
, -- Anual 2026 em revisão até 16/12. Derivada da célula 364.
-- P12: cadastro e coleta são recortes separados; uma unidade = id_evento distinto.
-- Base revisada: eventos ativos BR/rua, ranking nulo ou diferente de false;
-- Janela equivalente nos dois anos. Cadastro e coleta bruta observados na consulta.
-- Cadastro: percurso de rua em km entre42 e42.2; não usa nome da prova.
-- Bloqueio do percurso não apaga cadastro; informa-se separadamente.
-- Coleta: ao menos uma linha bruta42–42.2km, sem certificar completude.
-- Elegível: status0, homologado, concluinte, tempo positivo, pcd=false,
-- modalidade convencional com exclusão por palavra/tokens, igual regra revisada2026.
-- Resultados sem percurso cadastrado são auditados, não acrescentados ao cadastro.
periodos AS(SELECT column1 AS ano,column2 AS inicio,column3 AS fim FROM(VALUES
 (2025,DATE '2025-01-01',DATE '2025-12-16'),
 (2026,DATE '2026-01-01',DATE '2026-12-16'))t),
eventos AS MATERIALIZED(
 SELECT p.ano,p.fim AS corte,e.id_evento,e.nome_evento,e.data_final,
 EXISTS(SELECT 1 FROM public.tb_evento_corridas_percursos d WHERE d.id_evento=e.id_evento AND lower(trim(d.unidade_de_medida))='km' AND d.tipo_corrida='rua' AND d.percurso_evento BETWEEN 42 AND 42.2) AS cadastrado,
 EXISTS(SELECT 1 FROM public.tb_evento_corridas_percursos d WHERE d.id_evento=e.id_evento AND lower(trim(d.unidade_de_medida))='km' AND d.tipo_corrida='rua' AND d.percurso_evento BETWEEN 42 AND 42.2 AND d.percurso_bloqueado) AS bloqueado,
 EXISTS(SELECT 1 FROM public.tb_evento_corridas_percursos d WHERE d.id_evento=e.id_evento AND lower(trim(d.unidade_de_medida))='km' AND d.percurso_evento>0) AS distancia_informada
 FROM calendario_pr e JOIN periodos p ON e.data_final BETWEEN p.inicio AND p.fim
 WHERE e.ativo IS TRUE AND e.na_janela AND e.tipo_corrida='rua' AND(e.ranking IS NULL OR e.ranking<>'false')
), brutos AS (
 SELECT r.id_evento,count(*) AS linhas_brutas,
 count(*) FILTER(WHERE e.ano=2025 AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.tempo_total>TIME '00:00:00' AND r.pcd IS FALSE AND NOT(coalesce(r.modalidade,'') ~* '(CADEIR|DEFICI|ANDANTE|HAND|BIKE|GUIA|(^|[^A-Z0-9])(PCD|ACD|DI|DV|DA|DMAI|DMS|CAD)([^A-Z0-9]|$))')) AS elegiveis_2025
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 WHERE r.percurso BETWEEN 42 AND 42.2 GROUP BY r.id_evento
), elegiveis_2026 AS (
 SELECT r.id_evento,count(*) AS n FROM fato_pr r JOIN eventos e USING(id_evento)
 LEFT JOIN public.tb_resultados x ON x.id_resultado=r.id_resultado AND x.id_evento=r.id_evento
 WHERE e.ano=2026 AND r.resultado_homologado IS TRUE AND r.percurso BETWEEN 42 AND 42.2 AND r.tempo_total>TIME '00:00:00' AND r.pcd IS FALSE AND NOT(coalesce(x.modalidade,'') ~* '(CADEIR|DEFICI|ANDANTE|HAND|BIKE|GUIA|(^|[^A-Z0-9])(PCD|ACD|DI|DV|DA|DMAI|DMS|CAD)([^A-Z0-9]|$))')
 GROUP BY r.id_evento
), resultados AS MATERIALIZED(
 SELECT e.id_evento,b.linhas_brutas,
        CASE WHEN e.ano=2025 THEN b.elegiveis_2025 ELSE t.n END AS elegiveis
 FROM eventos e LEFT JOIN brutos b USING(id_evento) LEFT JOIN elegiveis_2026 t USING(id_evento)
), resumo AS(
 SELECT e.ano,e.corte,count(*) AS calendario,
 count(*) FILTER(WHERE distancia_informada) AS distancia_informada,
 count(*) FILTER(WHERE cadastrado) AS cadastradas,
 count(*) FILTER(WHERE cadastrado AND bloqueado) AS com_percurso_bloqueado,
 count(*) FILTER(WHERE cadastrado AND coalesce(r.linhas_brutas,0)>0) AS cadastradas_coletadas,
 count(*) FILTER(WHERE cadastrado AND coalesce(r.elegiveis,0)>0) AS cadastradas_elegiveis,
 count(*) FILTER(WHERE coalesce(r.linhas_brutas,0)>0) AS coletadas_total,
 count(*) FILTER(WHERE coalesce(r.elegiveis,0)>0) AS elegiveis_total,
 count(*) FILTER(WHERE NOT cadastrado AND coalesce(r.linhas_brutas,0)>0) AS coletadas_sem_cadastro,
 count(*) FILTER(WHERE NOT cadastrado AND coalesce(r.elegiveis,0)>0) AS elegiveis_sem_cadastro,
 coalesce(sum(r.elegiveis),0) AS participacoes_elegiveis,
 (count(*) FILTER(WHERE cadastrado)*100.0/NULLIF(count(*),0))::text AS fracao_percentual
 FROM eventos e LEFT JOIN resultados r USING(id_evento) GROUP BY e.ano,e.corte
)
SELECT jsonb_build_object('coletado_em',current_timestamp,'regra','Eventos ativos BR/rua; ranking nulo ou diferente de false; data_final dentro do período. Cadastro = percurso rua/km de42 a42.2. Coleta = linha bruta da mesma distância. Elegíveis = regra revisada convencional de2026; não certifica realização ou completude. Contagem por id_evento, sem inferir maratona pelo nome; percursos bloqueados continuam cadastrados. Fração divide cadastradas por todos os eventos da mesma base; cadastro de distâncias incompleto pode subestimar.',
 'linhas',(SELECT jsonb_agg(to_jsonb(resumo) ORDER BY ano) FROM resumo),
 'auditoria',(SELECT jsonb_agg(jsonb_build_object('ano',e.ano,'id_evento',e.id_evento,'nome_evento',e.nome_evento,'data_final',e.data_final,'cadastrado',e.cadastrado,'bloqueado',e.bloqueado,'linhas_brutas',coalesce(r.linhas_brutas,0),'elegiveis',coalesce(r.elegiveis,0)) ORDER BY e.ano,e.id_evento) FROM eventos e LEFT JOIN resultados r USING(id_evento) WHERE e.cadastrado OR coalesce(r.linhas_brutas,0)>0)) AS payload
