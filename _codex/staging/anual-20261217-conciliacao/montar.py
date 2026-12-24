"""Gera a consulta de leitura da célula 418 a partir da versão lida do caderno."""
from origem import *
import datetime as dt


def montar(run, recibo=None) -> str:
    sql = src(418)
    anterior = {cell: prior(i) for i, cell in keymap.items() if i != 418}
    atuais = {cell: run(i) for i, cell in keymap.items() if i != 418}
    for cell, r in atuais.items():
        if r["status"] != "ok" or r["trunc"] or int(r["rows"]) <= 0:
            raise ValueError(f"Conferir execução para a origem {cell}")
        if int(r["key"]) not in (362, 3621, 3622, 3623, 334) and int(r["id"]) == int(anterior[cell]["id"]):
            raise ValueError(f"Falta o novo congelamento para a origem {cell}")
        if int(r["key"]) != int(anterior[cell]["key"]):
            raise ValueError(f"Origem trocada em {cell}")
    if len({int(r["id"]) for r in atuais.values()}) != len(atuais):
        raise ValueError("Execuções repetidas")

    def ref(r):
        return dict(celula=int(r["cell"]), revisao=int(r["version"]),
                    execucao=int(r["id"]), coletado_em=str(r["date"]))

    def payload(i):
        return atuais[keymap[i]]["data"][0]["payload"]

    def uma(original, novo):
        nonlocal sql
        if sql.count(original) != 1:
            raise ValueError("Conferir a versão do caderno antes de mudar " + original[:65])
        sql = sql.replace(original, novo, 1)

    def condicao(r):
        n = int(r["rows"])
        return (f"WHERE id={int(r['id'])} AND cell_id={int(r['cell'])} AND cell_version={int(r['version'])} "
                f"AND frozen AND status='ok' AND NOT truncated AND row_count={n} "
                f"AND jsonb_array_length(result->'rows')={n}")

    # As demais fontes são dependências transitivas. Preservar a célula 251 (ordem e
    # unidades) e a 402 (RaceTag). Substituir as referências em uma passagem única.
    diretas = set(anterior) - {keymap[i] for i in (354, 467, 3621, 3622, 3623)}
    troca = {condicao(anterior[c]): condicao(atuais[c]) for c in diretas}
    if any(sql.count(t + ")") != 1 for t in troca):
        raise ValueError("Conferir as fontes SQL da célula 418")
    sql = re.sub("(?:" + "|".join(map(re.escape, troca)) + r")(?=\))",
                 lambda m: troca[m[0]], sql)

    controles = []
    for c, e in [(511, 495), (519, 502), (520, 503), (521, 504)]:
        a = load("antes")["fontes"][str(c)]
        if not a["ok"] or int(a["run"]) != e or int(a["v"]) != 1:
            raise ValueError(f"Conferir controle {e}")
        controles.append(dict(celula=c, revisao=1, execucao=e))

    origem_bi = dict(controles=controles)
    if recibo is None:
        origem_bi.update(relacao=None, status="agregados_congelados",
                         nota="Reprocessamento pelas consultas do notebook. Cada agregado foi congelado na sua execução, sem uma nova tabela física comum.")
    else:
        for k in ("status", "snapshot_id", "loaded_at", "source_script_sha256"):
            if not recibo.get(k):
                raise ValueError("Recibo incompleto em " + k)
            origem_bi[k] = recibo[k]
        origem_bi.update(relacao="estudo.fat_perfil_br_2026_20261217",
                         nota="Carga de 17/12 com desconto das cópias confirmadas do Paraná nas consultas do notebook.")

    # O número operacional pode mudar. O resultado oficial afeta apenas o desempenho.
    floripa, = [int(v["concluintes"]) for v in payload(353)["top10"]
                if str(v["id_evento"]) == "34529"]
    numero = f"{floripa:,}".replace(",", ".")
    triagem = payload(405)
    ultima = dt.date.fromisoformat(str(payload(343)["ultima_data_evento"])[:10])
    uma("-- Rascunho anual de 2026, revisão R2. Somente resultados congelados.",
        "-- Rascunho anual de 2026, conciliação de 17/12. Somente resultados congelados.\n"
        "-- Corte de 16/12 nos dois anos. Contagem única pelos controles 495 e 502. "
        "Conferência com 503 (calendário) e 504 (idades).")
    uma("f->>'concluintes'='3608'", f"f->>'concluintes'='{floripa}'")
    uma("'pares_execucao',438,", f"'pares_execucao',{int(atuais[keymap[466]]['id'])},")
    sql = sql.replace("Há 16 registros a mais na base operacional.",
                      f"A base operacional registra {numero} conclusões.")

    def conferir(c, v, e):
        old = ref(anterior[c])
        if (old["revisao"], old["execucao"]) != (v, e):
            raise ValueError(f"Referência alterada na fonte {c}")
        return ref(atuais[c])

    def atualizar(obj):
        if "celula" in obj and "execucao" in obj:
            c = obj["celula"]
            if c == 402 and obj["execucao"] == 210:
                if "concluintes_operacionais" in obj:
                    obj["concluintes_operacionais"] = floripa
            else:
                obj.update(conferir(c, obj["revisao"], obj["execucao"]))
        if "fonte_celula" in obj:
            r = conferir(obj["fonte_celula"], obj["fonte_revisao"], obj["fonte_execucao"])
            obj.update({"fonte_" + k: r[k] for k in ("celula", "revisao", "execucao")})
        if "notebook_fontes" in obj:
            if obj["corte"] != "2026-12-16" or obj["estado"] != "rascunho":
                raise ValueError("Conferir corte e estado da edição")
            if {x["execucao"] for x in obj["notebook_fontes"]} != {int(r["id"]) for r in atuais.values()} | {210}:
                raise ValueError("Conferir inventário de fontes")
            obj["versao"] += 1
            obj["metodologia"] = "concluintes_anual_2026_20261217"
            obj["bi_fonte_versionada"] = dict(origem_bi, auditoria=ref(atuais[keymap[465]]))
            ed = obj["edicao_trabalho"]
            ed["aviso"] = (f"Rascunho interno de 01/01 a 16/12. Última prova de 2026 com conclusões em {ultima:%d/%m}. "
                           "Dezembro parcial nos dois anos. Cópias confirmadas descontadas uma única vez.")
            for tema in ed["temas"]:
                tema["celulas"] = [int(atuais[c]["cell"]) if c in atuais else c for c in tema["celulas"]]
                if tema["id"] == "idade_anual":
                    tema["pendencia"] = ("Conferir as categorias que ainda não permitem identificar a idade. "
                                         "Manter o denominador completo e recalcular no fechamento de dezembro.")
                if tema["id"] == "maratonas":
                    tema["pendencia"] = (f"Revisar {int(triagem['total'])} provas com resultado sem percurso correspondente. "
                                         f"{int(triagem['sem_historico'])} aguardam a primeira análise.")
                if tema["id"] == "floripa":
                    tema["pendencia"] = (f"Conferir as {numero} conclusões da base com as 3.592 da RaceTag. "
                                         "Os quadros de desempenho usam a fonte oficial.")
        return obj

    def json_sql(m):
        obj = json.loads(m[1].replace("''", "'"), object_hook=atualizar)
        return "'" + json.dumps(obj, ensure_ascii=False, separators=(",", ":")).replace("'", "''") + "'::jsonb"

    sql = re.sub(r"'(\{(?:[^']|'')*\})'::jsonb", json_sql, sql)

    def credito(m):
        r = conferir(*map(int, m.groups()))
        dia = dt.date.fromisoformat(r["coletado_em"][:10])
        return (f"Notebook · célula {r['celula']} rev{r['revisao']} · congelamento {r['execucao']} "
                f"· coleta {dia:%d/%m/%Y}")

    sql = re.sub(r"Notebook · célula (\d+) rev(\d+) · congelamento (\d+) · coleta \d{2}/\d{2}/\d{4}", credito, sql)

    # Impede uma linha final em caso de mudança no universo entre execuções.
    sql += f"""
 AND (SELECT p->>'fonte_auditoria' FROM revisao)='{int(atuais[keymap[364]]["id"])}'
 AND (SELECT sum(e26) FROM pairmonths)=(SELECT (rows->0->>'provas')::bigint FROM quality)
 AND (SELECT rows->0->>'provas' FROM quality)='7952' AND g.p->>'resultados'='6858431'
 AND (SELECT rows FROM calendar)=(SELECT result->'rows' FROM estudo.notebook_runs
      WHERE id=503 AND cell_id=520 AND cell_version=1 AND frozen AND status='ok' AND NOT truncated AND row_count=24)
 AND (SELECT rows FROM ageDec)=(SELECT result->'rows' FROM estudo.notebook_runs
      WHERE id=504 AND cell_id=521 AND cell_version=1 AND frozen AND status='ok' AND NOT truncated AND row_count=42)"""
    return sql
