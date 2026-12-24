-- 18/12/2026 · Revezamentos excluídos por prova | Histórico de 676 → 773 e conferência da origem
-- Só as colunas da carga usam o corte de 16/12 da edição de 17/12. A origem abaixo é lida na hora desta conferência.
-- Geral e especiais entram na contagem individual. O desempenho mantém o critério mais restrito da 490.
-- Ritmo inclui até menos de 43 km. A coluna extra_ritmo não se soma ao desconto de 42 a 42,2 km.
WITH alvos(id_evento,modalidades,fonte,esperado,extra) AS (VALUES
 (35906,'83 duplas e 85 quartetos. Na faixa ampliada há também 53 linhas de quartetos de 42,4 km.','https://apcrono.com.br/maratona-rota-do-sol-nascente-2026/',168,53),
 (42366,'22 quartetos e 31 sextetos. Os 5 km permanecem intactos.','https://resultados.racetag.com.br/onsports/#/farol-fast-marathon-2026-circuito-cortuba',53,0),
 (43078,'D42K e Q42K nesta edição. 124 duplas e 110 quartetos. Preservar a modalidade 42K.','https://maratonadeniteroi.com.br/wp-content/uploads/2026/04/regulamento-maratona-de-niteroi-2026-v1-2.pdf',234,0),
 (48640,'105 duplas na carga. Após recoleta há 211 na origem, incluindo 3 AcD. Recarregar o anual.','https://www.sescpr.com.br/maratona/resultados-2026/',105,0)
), historico AS MATERIALIZED (
 SELECT h.id AS execucao,x->'payload' AS p FROM estudo.notebook_runs h CROSS JOIN jsonb_array_elements(h.result->'rows') x
 WHERE (h.cell_id,h.cell_version,h.id) IN ((490,4,676),(490,5,773),(489,6,675),(489,7,776))
 AND h.frozen AND h.status='ok' AND NOT h.truncated AND h.row_count=1
), maratona AS (
 SELECT (x->>'id_evento')::int AS id_evento,
 max((x->>'elegiveis')::int) FILTER(WHERE execucao=676) AS antes,
 max((x->>'elegiveis')::int) FILTER(WHERE execucao=773) AS depois,
 max((x->>'revezamentos_no_recorte')::int) FILTER(WHERE execucao=773) AS excluidos
 FROM historico CROSS JOIN jsonb_array_elements(p->'auditoria') x WHERE execucao IN(676,773) GROUP BY 1
), ritmo AS (
 SELECT sum((x->>'total')::int * CASE WHEN execucao=675 THEN 1 ELSE -1 END) AS saldo
 FROM historico CROSS JOIN jsonb_array_elements(p->'recortes') x WHERE execucao IN(675,776)
 AND x->>'segmento'='geral' AND x->>'distancia'='42k' AND x->>'indicador'='performance'
), atual AS MATERIALIZED (
 SELECT r.id_evento,r.percurso,r.modalidade, (coalesce(r.modalidade,'') ~* '(^|[^[:alpha:]])(REVEZ[[:alpha:]]*|RELAY[S]?|DUPLAS?|TRIOS?|QUARTETOS?|QUINTETOS?|SEXTETOS?|SEPTETOS?|OCTETOS?|EQUIPES?|TIMES? DE REVEZAMENTO)([^[:alpha:]]|$)|(^|[^[:alnum:]])(2 *[X×] *21|4 *[X×] *10[.,]5)([.,][0-9]+)? *(KM?|QUIL[ÔO]METROS?)?([^[:alnum:]]|$)'
      OR (r.id_evento=43078 AND upper(trim(coalesce(r.modalidade,''))) IN ('D42K','Q42K'))) AS equipe,
 r.pcd IS FALSE AND coalesce(r.modalidade,'') !~* '(CADEIR|DEFICI|ANDANTE|HAND|BIKE|GUIA|(^|[^A-Z0-9])(PCD|ACD|DI|DV|DA|DMAI|DMS|CAD)([^A-Z0-9]|$))' AS geral
 FROM public.tb_resultados r JOIN alvos a USING(id_evento)
 WHERE r.percurso>=42 AND r.percurso<43 AND r.concluinte AND r.homologado AND r.status_final=0 AND r.tempo_total>TIME '00:00'
), origem AS (
 SELECT id_evento,count(*) FILTER(WHERE equipe AND percurso<=42.2) AS duplas_ou_equipes,
 count(*) FILTER(WHERE equipe AND percurso>42.2) AS extra_ritmo,
 count(*) FILTER(WHERE NOT equipe AND percurso<=42.2) AS individuais,
 count(*) FILTER(WHERE NOT equipe AND percurso<=42.2 AND geral) AS desempenho,
 string_agg(DISTINCT modalidade,', ' ORDER BY modalidade) FILTER(WHERE equipe) AS modalidades_excluidas
 FROM atual GROUP BY 1
)
SELECT a.id_evento,e.nome_evento AS prova,m.antes AS carga_antes,m.excluidos AS carga_excluidos,m.depois AS carga_depois,
 a.extra AS carga_extra_ritmo,o.duplas_ou_equipes AS equipes_origem,o.individuais AS individuais_origem,
 o.desempenho AS desempenho_origem,o.modalidades_excluidas,a.modalidades AS motivo,a.fonte,
 coalesce(m.antes-m.depois=a.esperado AND m.excluidos=a.esperado AND a.extra=o.extra_ritmo
 AND o.duplas_ou_equipes=CASE WHEN a.id_evento=48640 THEN 211 ELSE a.esperado END
 AND o.individuais=CASE WHEN a.id_evento=48640 THEN 325 ELSE m.depois END
 AND o.desempenho=CASE WHEN a.id_evento=48640 THEN 312 ELSE m.depois END
 AND (SELECT count(*) FROM maratona WHERE antes IS DISTINCT FROM depois)=4
 AND (SELECT sum(excluidos) FROM maratona)=560 AND (SELECT saldo FROM ritmo)=613,false) AS confere
FROM alvos a LEFT JOIN maratona m USING(id_evento) LEFT JOIN origem o USING(id_evento)
LEFT JOIN public.tb_evento_corridas e ON e.id_evento=a.id_evento
ORDER BY m.excluidos DESC
