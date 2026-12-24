from install import *
from testar03 import test
p=Q/'impacto-duplicidades.sql'
orig=(W/'antes04'/p.name).read_text()
src=(W/'escopo04.sql').read_text()
s="""-- Complemento · Impacto mensal de inativos e duplicidades em 2026. Mês zero = total até 16/12.
-- A triagem lê inclusive as fichas inativas para identificar sobreposição. Só os ativos entram no estudo.
-- Para a primeira base de 16/12, exigimos que todos os IDs da janela ainda existam na mesma data.
"""+src+""", linhas AS (
 SELECT extract(month FROM b.data_final)::int AS mes,b.id_evento,b.concluintes,b.registros_coletados,
        b.feminino,r.id_evento AS reserva, a.id_evento IS NOT NULL AS ativa,e.id_evento IS NOT NULL AS entra
 FROM estudo.edicoes_2025_2026_20261216 b
 LEFT JOIN validas a USING(id_evento) LEFT JOIN escopo e USING(id_evento) LEFT JOIN reservas r USING(id_evento)
 WHERE b.ano=2026 AND b.na_janela AND (SELECT ok FROM controle_ativo)
 AND NOT EXISTS (SELECT 1 FROM estudo.edicoes_2025_2026_20261216 t LEFT JOIN public.tb_evento_corridas v
    ON t.id_evento=v.id_evento AND v.pais='BR' AND t.data_final=v.data_final
    WHERE t.ano=2026 AND t.na_janela AND (v.id_evento IS NULL OR t.ativo IS DISTINCT FROM v.ativo))
), painel AS (
 SELECT coalesce(mes,0) AS mes,count(*) AS fichas,count(*) FILTER(WHERE NOT ativa) AS inativas,
   count(*) FILTER(WHERE ativa) AS ativas,count(reserva) FILTER(WHERE ativa) AS copias_ativas,
   count(*) FILTER(WHERE entra) AS provas_revisadas,
   count(*) FILTER(WHERE registros_coletados>0 AND entra) AS com_coleta_revisadas,
   count(*) FILTER(WHERE concluintes>0 AND entra) AS com_conclusoes_revisadas,
   sum(concluintes) AS conclusoes,coalesce(sum(concluintes) FILTER(WHERE NOT ativa),0) AS por_inatividade,
   coalesce(sum(concluintes) FILTER(WHERE reserva IS NOT NULL AND NOT ativa),0) AS copias_ja_inativas,
   coalesce(sum(concluintes) FILTER(WHERE reserva IS NOT NULL AND ativa),0) AS por_duplicidade_adicional,
   sum(concluintes) FILTER(WHERE entra) AS conclusoes_revisadas,
   sum(feminino) FILTER(WHERE entra) AS femininas_revisadas
 FROM linhas GROUP BY GROUPING SETS (mes,())
)
SELECT mes,fichas,inativas,ativas,copias_ativas,provas_revisadas,com_coleta_revisadas,com_conclusoes_revisadas,
       conclusoes,por_inatividade,copias_ja_inativas,por_duplicidade_adicional,conclusoes_revisadas,
       femininas_revisadas,round(100.0*femininas_revisadas/nullif(conclusoes_revisadas,0),2) AS percentual_feminino
FROM painel WHERE fichas>0 AND conclusoes=por_inatividade+por_duplicidade_adicional+conclusoes_revisadas ORDER BY mes
"""
assert p.read_text() in (orig,s)
p.write_text(s)
test('impacto-duplicidades')
