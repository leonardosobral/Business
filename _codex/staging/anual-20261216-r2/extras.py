"""Deriva consultas administrativas de dezembro sem executar ou alterar o caderno."""
from common import src, write

ED = "estudo.edicoes_2025_2026_20261216_r2"
FAT = "estudo.fat_perfil_br_2026_20261216_r2"
AUD = FAT + "_audit"
IDS = (359, 378, 361, 362, 363, 364, 366, 367, 368)


def once(text, old, new):
    if text.count(old) != 1:
        raise ValueError("Revisar a célula original antes de renovar " + old[:80])
    return text.replace(old, new)


def span(text, left, right, new):
    start = text.index(left)
    end = text.index(right, start + len(left))
    return once(text, text[start:end], new)


def geography(i, sql):
    # Preserva validação por cidade/UF/código e dimensões da fonte.
    sql = sql[sql.index("WITH eventos AS"):]
    rua = " AND upper(tipo_corrida)='RUA'" if i == 378 else ""
    return span(sql, "FROM public.tb_evento_corridas", "cidades AS", f"""FROM {ED}
 WHERE ativo IS TRUE AND na_janela AND concluintes>0{rua}
), contagens AS (
 SELECT e.id_evento,d.concluintes AS n
 FROM eventos e JOIN {ED} d USING(id_evento)
), """)


def profile(sql):
    # Contas até o corte, mantendo o histórico de uso de cada conta em qualquer ano e país.
    sql = once(sql, "WITH cortes AS", f"""-- Associações e agenda consideram eventos ativos, sem as cópias removidas no estudo.
WITH eventos_ativos AS MATERIALIZED (
 SELECT e.id_evento,e.data_final FROM public.tb_evento_corridas e
 WHERE e.ativo IS TRUE AND NOT EXISTS (
   SELECT 1 FROM {AUD} a
   CROSS JOIN jsonb_array_elements(a.quality->'duplicidades'->'mapa') d
   WHERE (d->>'reserva')::int=e.id_evento
 )
), cortes AS""")
    sql = once(sql, "JOIN public.tb_evento_corridas e", "JOIN eventos_ativos e")
    return once(sql, "FROM public.tb_evento_corridas_checkin WHERE",
                "FROM public.tb_evento_corridas_checkin JOIN eventos_ativos USING(id_evento) WHERE")


def activities(sql):
    # 362 fornece a população, 377 a regra de exclusão. Uma só leitura para o período.
    if "sum(total-deleted)" not in src(377) or "aspect='delete'" not in src(365):
        raise ValueError("Rever critério de exclusão de atividades")
    sql = once(sql, ",activity_source FROM", " FROM")
    return sql[:sql.index("a AS (SELECT")] + """-- Atividades excluídas pelo Strava ficam fora do numerador e do denominador.
a AS (
 SELECT type,count(*) AS brutos,count(*) FILTER(WHERE aspecto='delete') AS com_indicacao_delete
 FROM base GROUP BY type
), b AS (
 SELECT sum(brutos) AS registros_no_periodo,
        coalesce(sum(brutos) FILTER(WHERE type IS NULL),0) AS tipo_nulo,
        sum(brutos-com_indicacao_delete) FILTER(WHERE type IS NOT NULL) AS denominador
 FROM a
)
SELECT a.type,a.brutos-a.com_indicacao_delete AS total,a.com_indicacao_delete,b.*,
       (a.brutos-a.com_indicacao_delete)*100.0/nullif(b.denominador,0) AS percentual
FROM a CROSS JOIN b WHERE a.type IS NOT NULL ORDER BY total DESC,a.type"""


def mapping(sql):
    sql = sql[sql.index("WITH calendario"):]
    sql = once(sql, "e.id_evento,extract(year FROM e.data_final)::integer AS ano,",
               "d.id_evento,d.ano,d.registros_coletados,")
    sql = span(sql, "FROM public.tb_evento_corridas e", "), classes AS(", f"""FROM {ED} d LEFT JOIN public.tb_evento_corridas e USING(id_evento)
 WHERE d.ativo IS TRUE AND d.na_janela AND EXISTS(SELECT 1 FROM public.tb_uf uf WHERE uf.uf=d.estado)
""")
    sql = once(sql, "EXISTS(SELECT 1 FROM public.tb_resultados r WHERE r.id_evento=c.id_evento)",
               "c.registros_coletados>0")
    # Não publicar os textos livres das observações.
    sql = once(sql, "coalesce(e.obs_resultado,'') AS observacao",
               "nullif(btrim(e.obs_resultado),'') IS NOT NULL AS com_observacao")
    sql = once(sql, "ano,observacao,count(*)", "ano,com_observacao,count(*)")
    sql = once(sql, "GROUP BY ano,observacao", "GROUP BY ano,com_observacao")
    return once(sql, "DESC,observacao", "DESC,com_observacao")


def registry(sql):
    sql = once(sql, "data_final em 2025 completo / 2026 até30/09. Inclui cancelados cadastrados.",
               "Janela equivalente nos dois anos. Cadastro e coleta bruta observados na consulta.")
    sql = once(sql, "FROM public.tb_evento_corridas e JOIN periodos p", f"FROM {ED} e JOIN periodos p")
    sql = once(sql, "e.pais='BR'", "e.na_janela")
    # O adaptador R2 não inclui as linhas sem conclusão. Coleta bruta exige a fonte operacional.
    # Para 2026 as elegíveis vêm da fato congelada, com modalidade operacional pelo ID da conclusão.
    rule = sql[sql.index("r.tempo_total>TIME"):sql.index(") AS elegiveis\n")]
    return span(sql, "), resultados AS MATERIALIZED(", "), resumo AS(", f"""), brutos AS (
 SELECT r.id_evento,count(*) AS linhas_brutas,
 count(*) FILTER(WHERE e.ano=2025 AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND {rule}) AS elegiveis_2025
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 WHERE r.percurso BETWEEN 42 AND 42.2 GROUP BY r.id_evento
), elegiveis_2026 AS (
 SELECT r.id_evento,count(*) AS n FROM {FAT} r JOIN eventos e USING(id_evento)
 LEFT JOIN public.tb_resultados x ON x.id_resultado=r.id_resultado AND x.id_evento=r.id_evento
 WHERE e.ano=2026 AND r.resultado_homologado IS TRUE AND r.percurso BETWEEN 42 AND 42.2 AND {rule.replace('r.modalidade','x.modalidade')}
 GROUP BY r.id_evento
), resultados AS MATERIALIZED(
 SELECT e.id_evento,b.linhas_brutas,
        CASE WHEN e.ano=2025 THEN b.elegiveis_2025 ELSE t.n END AS elegiveis
 FROM eventos e LEFT JOIN brutos b USING(id_evento) LEFT JOIN elegiveis_2026 t USING(id_evento)
""")


def prices(i, sql):
    fields = "d.id_evento,d.nome_evento," + ("d.data_final,e.valor_inscricao," if i == 366 else "") + "e.precos"
    sql = span(sql, "WITH eventos AS MATERIALIZED (", "), opcoes AS (" if i == 366 else "), raw AS (",
               f"""WITH eventos AS MATERIALIZED (
 SELECT {fields}
 FROM {ED} d LEFT JOIN public.tb_evento_corridas e USING(id_evento)
 WHERE d.ativo IS TRUE AND d.na_janela AND d.ano=2026 AND d.tipo_corrida='rua'
 AND (d.ranking IS NULL OR d.ranking<>'false')
""")
    # A saída anual só contém agregados. As opções originais permanecem no cadastro.
    last = " 'auditoria'," if i == 366 else " 'provas',"
    return sql[:sql.index(last)].rstrip().removesuffix(",") + ") AS payload"


def sizes(sql):
    sql = sql[sql.index("-- Porte observado"):]
    sql = span(sql, "eventos AS MATERIALIZED (", "), ordenadas AS (", f"""eventos AS MATERIALIZED (
 SELECT e.ano,e.id_evento,e.concluintes
 FROM {ED} e
 WHERE e.na_janela AND e.ativo IS TRUE AND e.tipo_corrida='rua' AND (e.ranking IS NULL OR e.ranking<>'false')
), por_prova AS MATERIALIZED (
 SELECT ano,id_evento,concluintes AS participacoes FROM eventos WHERE concluintes>0
""")
    sql = once(sql, "Ano completo de 2025 e parcial até 30/09/2026 não representam crescimento comparável. Coleta própria não altera os comparativos anteriores.",
               "Janelas de 01/01 a 16/12 nos dois anos. Alterações na coleta podem afetar a comparação.")
    # Listas de IDs permanecem no calendário, evitando exceder o limite de leitura do driver.
    return span(sql, ",'provas',(SELECT coalesce(jsonb_agg", ") FROM resumo r)) AS payload", ")")


def build(i):
    source = src(i)
    if i in (359, 378):
        sql = geography(i, source)
    elif i in (366, 367):
        sql = prices(i, source)
    else:
        sql = {361: profile, 362: activities, 363: mapping, 364: registry, 368: sizes}[i](source)
    sql = sql.replace("2026-10-01", "2026-12-17").replace("2026-09-30", "2026-12-16")
    sql = sql.replace("2025-12-31", "2025-12-16").replace("30/09", "16/12")
    if i not in (361, 362):
        assert ED in sql and "na_janela" in sql and "ativo IS TRUE" in sql
    assert "vw_resultados_comparativo" not in sql and "2026-09" not in sql
    return f"-- Anual 2026 em revisão até 16/12. Derivada da célula {i}.\n" + sql


if __name__ == "__main__":
    statements = {i: build(i) for i in IDS}
    for i, text in statements.items():
        write(i, text)
        print(i, len(text))
