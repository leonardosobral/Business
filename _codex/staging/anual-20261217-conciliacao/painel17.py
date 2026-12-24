"""Candidato local para a conferência anual no Business. Nunca edita o runtime.

python3 -B painel17.py CEL_MES RUN_MES CEL_QUAL RUN_QUAL CEL_PARES RUN_PARES CEL_FILA RUN_FILA
Cada par identifica uma nova célula SQL de revisão 1 da seção 69 e seu congelamento.
"""
from hashlib import sha256
from pathlib import Path
import argparse

HERE = Path(__file__).resolve().parent
SOURCE = HERE.parents[2] / 'estudo/anual/carga.cfm'
TARGET = HERE / 'carga.cfm'
BASE = 'aae5ec41c6d476367fdb9996e541b94c742e457aeab5f32e84ac145aca8bc540'


def ids(entrada):
    if not isinstance(entrada, (tuple, list)) or len(entrada) != 2:
        raise ValueError('Informe uma célula e sua execução.')
    if not all(str(i).isascii() and str(i).isdigit() and 0 < int(i) <= 2**63-1 for i in entrada):
        raise ValueError('Os identificadores precisam ser inteiros positivos.')
    return tuple(map(int, entrada))


def gerar(mes, qual, pares, fila):
    (cm, rm), (cq, rq), (cp, rp), (cf, rf) = map(ids, (mes, qual, pares, fila))
    if len({cm, cq, cp, cf, 513, 519, 520}) != 7 or len({rm, rq, rp, rf, 497, 502, 503}) != 7:
        raise ValueError('Use quatro novas células e quatro execuções distintas.')
    s = SOURCE.read_text(encoding='utf-8')
    if sha256(s.encode()).hexdigest() != BASE:
        raise ValueError('O arquivo de origem foi alterado. Revisar antes de gerar.')

    def sub(a, b):
        nonlocal s
        if s.count(a) != 1:
            raise ValueError('Trecho ausente ou repetido: ' + a[:80])
        s = s.replace(a, b, 1)

    def bloco(inicio, fim, texto):
        sub(s[s.index(inicio):s.index(fim, s.index(inicio))], texto)

    bloco('// A fixed notebook', 'function cargaNumero', """// Congelamentos da edição interna de 17/12. O recibo compara os valores anteriores
// à dedução do Paraná. A página não lê resultados individuais nem executa as células.
""")
    bloco('    cargaControle=queryExecute(', '    for(cargaAno in cargaAnos)', f"""
    cargaControle=queryExecute("
        WITH fontes AS (
            SELECT r.id,r.result->'rows' AS linhas,r.frozen_at
            FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
            JOIN estudo.notebooks n ON n.notebook_id=c.notebook_id
            WHERE n.caderno_id=6 AND NOT n.archived AND NOT c.archived
              AND c.version=1 AND r.cell_version=c.version AND r.sql_text=trim(c.content)
              AND r.frozen AND r.status='ok' AND NOT r.truncated
              AND jsonb_array_length(r.result->'rows')=r.row_count
              AND ((r.id=497 AND c.id=513 AND c.notebook_id=69 AND r.row_count=24
                        AND md5(r.result::text)='ce7271d108a0464553fa447a954df2f2')
                OR (r.id=502 AND c.id=519 AND c.notebook_id=70 AND r.row_count=3
                        AND md5(r.result::text)='945a18392f76b2908cc08bcd137b5dfe')
                OR (r.id=503 AND c.id=520 AND c.notebook_id=69 AND r.row_count=24
                        AND md5(r.result::text)='5f6c6ad53076b88fd8bd7f03106d46ad')
                OR (r.id={rm} AND c.id={cm} AND c.notebook_id=69 AND r.row_count=24))
        )
        SELECT CAST(r.linhas AS text) AS meses_json, CAST(b.linhas AS text) AS bruto_json,
            to_char(m.frozen_at AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI') AS congelado,
            to_regclass('estudo.fat_perfil_br_2026_20261217_audit') IS NOT NULL AS tem_recibo
        FROM fontes r JOIN fontes m ON m.id={rm} AND m.linhas=r.linhas
        JOIN fontes b ON b.id=497 JOIN fontes pr ON pr.id=502
        WHERE r.id=503",{{}},cargaOpcoes);
    if(cargaControle.recordCount!=1) throw(type="Study.Missing",message="Conferir congelamentos e controles.");
    cargaLinhas=deserializeJSON(cargaControle.meses_json[1]);
    cargaAntes=deserializeJSON(cargaControle.bruto_json[1]);
    cargaTotaisAntes={{}};
""")
    sub('        for(cargaMes=1;cargaMes<=12;cargaMes++) {\n            cargaItem=', '''        cargaResumoAntes=duplicate(cargaResumo);
        for(cargaMes=1;cargaMes<=12;cargaMes++) {
            cargaItem=''')
    sub('            for(cargaCampo in cargaResumo) cargaResumo[cargaCampo]+=cargaItem[cargaCampo];', '''            // Somente maio e agosto de 2026 mudam. Os valores são comparados, nunca deduzidos na tela.
            cargaOrigem=cargaAntes[(cargaAno-2025)*12+cargaMes];
            cargaAjuste={provas=0,participacoes=0,femininas=0};
            if(cargaAno==2026 && cargaMes==5) cargaAjuste={provas=1,participacoes=235,femininas=126};
            if(cargaAno==2026 && cargaMes==8) cargaAjuste={provas=2,participacoes=738,femininas=421};
            if(cargaOrigem.ano!=cargaAno || cargaOrigem.mes!=cargaMes || compare(cargaOrigem.corte,cargaItem.corte)!=0
                || compare(cargaOrigem.ultima_prova,cargaItem.ultima_prova)!=0
                || cargaOrigem.cadastradas-cargaItem.cadastradas!=cargaAjuste.provas
                || cargaOrigem.coletadas-cargaItem.coletadas!=cargaAjuste.provas
                || cargaOrigem.com_conclusoes-cargaItem.com_conclusoes!=cargaAjuste.provas
                || cargaOrigem.participacoes-cargaItem.participacoes!=cargaAjuste.participacoes
                || cargaOrigem.femininas-cargaItem.femininas!=cargaAjuste.femininas)
                throw(type="Study.Invalid",message="Conferir a dedução das três cópias no Paraná.");
            for(cargaCampo in cargaResumo) {
                cargaResumo[cargaCampo]+=cargaItem[cargaCampo];
                cargaResumoAntes[cargaCampo]+=cargaOrigem[cargaCampo];
            }''')
    sub('        cargaTotais[cargaAno]=cargaResumo;\n    }', '''        cargaTotais[cargaAno]=cargaResumo;
        cargaResumoAntes.ultima_prova=cargaOrigem.ultima_prova;
        cargaTotaisAntes[cargaAno]=cargaResumoAntes;
    }
    if(cargaTotaisAntes[2026].participacoes-cargaTotais[2026].participacoes!=973
        || cargaTotaisAntes[2026].femininas-cargaTotais[2026].femininas!=547
        || cargaTotaisAntes[2026].cadastradas-cargaTotais[2026].cadastradas!=3)
        throw(type="Study.Invalid",message="Totais da revisão divergentes.");''')

    # O recibo da 515 comprova 497. As cópias do Paraná ainda estão na tabela física.
    sub('estudo.fat_perfil_br_2026_20261216_r2_audit', 'estudo.fat_perfil_br_2026_20261217_audit')
    sub("->>'execucao'='393'", "->>'execucao'='495'")
    sub('f92be1b5229ec7c357455bdedbf3bd34', 'e9bad3b23e4a246b06f729124a5c31c9')
    sub('            cargaResumo=cargaTotais[cargaAno];', '            cargaResumo=cargaTotaisAntes[cargaAno];')
    sub('cargaRecibo.total_fato[1]!=cargaTotais[2026]', 'cargaRecibo.total_fato[1]!=cargaTotaisAntes[2026]')
    sub('cargaMesesFisicos[cargaMes].rows!=cargaLinhas[12+cargaMes]', 'cargaMesesFisicos[cargaMes].rows!=cargaAntes[12+cargaMes]')

    bloco('// Each comparison', '        if(cargaAnalise.recordCount', f"""// A análise depende dos congelamentos conferidos e independe da existência do recibo.
cargaAnaliseOK=false;
if(cargaControleOK) {{
    try {{
        cargaAnalise=queryExecute("
            SELECT CAST(r.result->'rows'->0 AS text) AS indicador,r.row_count
            FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
            JOIN estudo.notebooks n ON n.notebook_id=c.notebook_id
            WHERE n.caderno_id=6 AND n.notebook_id=69 AND NOT n.archived
              AND r.cell_version=1 AND c.version=r.cell_version AND NOT c.archived
              AND r.sql_text=trim(c.content) AND r.frozen AND r.status='ok' AND NOT r.truncated
              AND jsonb_array_length(r.result->'rows')=r.row_count
              AND ((r.id={rq} AND r.cell_id={cq} AND r.row_count=1)
                OR (r.id={rp} AND r.cell_id={cp} AND r.row_count=1)
                OR (r.id={rf} AND r.cell_id={cf} AND r.row_count>0))
            ORDER BY CASE r.id WHEN {rq} THEN 1 WHEN {rp} THEN 2 WHEN {rf} THEN 3 END",{{}},cargaOpcoes);
""")
    sub('cargaRecorte.fonte=="estudo.edicoes_2025_2026_20261216_r2" && cargaRecorte.referencia=="2025-12-16" && cargaMesmas.pares==cargaGrupos[2].pares+cargaGrupos[3].pares;', '''cargaRecorte.referencia=="2025-12-16" && cargaMesmas.pares==cargaGrupos[2].pares+cargaGrupos[3].pares
            && cargaMesmas.pares==cargaMesmas.cresceram+cargaMesmas.cairam+cargaMesmas.iguais
            && cargaMesmas.concluintes_2025==cargaGrupos[2].concluintes_2025+cargaGrupos[3].concluintes_2025
            && cargaMesmas.concluintes_2026==cargaGrupos[2].concluintes_2026+cargaGrupos[3].concluintes_2026;''')

    sub('Confira a seção 69 do notebook, célula 460, execução 406. São necessários 12 meses válidos em cada ano.', f'Confira as execuções 497, 503 e {rm} na seção 69 e a 502 na seção 70. Os 24 meses precisam fechar com as deduções do Paraná.')
    sub('Eventos ativos · controle do notebook', 'Eventos ativos · consolidado de 17/12')
    sub('Seção 69 · Célula 460 · Execução 406', f'Seção 69 · Célula 520, execução 503 · Conferência pela célula {cm}, execução {rm}')
    sub('Em 2026, saíram 34 fichas inativas e 17 cópias ainda ativas. A edição inativa de Limeira já saiu no primeiro filtro.', 'Entram apenas eventos ativos no Brasil. Cada edição com duplicidade confirmada conta uma vez.')
    sub('<section class="receipt #cargaEstado#" aria-labelledby="receipt-title">', '''<section class="receipt" aria-labelledby="adjustment-title">
<h2 id="adjustment-title">Três cópias a menos no Paraná</h2>
<p>A célula 519, execução 502, confirmou 973 conclusões repetidas. O notebook passou de <strong>#cargaNumero(cargaTotaisAntes[2026].participacoes)#</strong> para <strong>#cargaNumero(cargaTotais[2026].participacoes)#</strong> conclusões em 2026. A tabela acima já inclui o ajuste.</p>
<p class="note">Em maio, saiu uma cópia com 235 conclusões, 126 femininas. Em agosto, saíram duas com 738 conclusões, 421 femininas. Os demais meses de 2026 e todo o recorte de 2025 permaneceram iguais.</p>
</section>
<section class="receipt #cargaEstado#" aria-labelledby="receipt-title">''')
    sub('Carga física r2 · aguardando recibo','Carga física de 17/12 · aguardando recibo')
    sub('O recibo da R2 não foi encontrado. Confira a versão da tabela de auditoria e as permissões de leitura.', 'O banco ainda não disponibilizou o recibo da carga de 17/12. Os números desta página vêm dos controles congelados no notebook. A conferência da tabela física está pendente.')
    sub('Carga física r2 · recibo indisponível','Carga física de 17/12 · recibo indisponível')
    sub('A tabela de auditoria existe. Confira as permissões e os períodos do recibo antes de prosseguir.', 'A tabela de auditoria existe, mas o recibo não pôde ser validado. Confira as permissões, os períodos e a versão das decisões. O consolidado do notebook continua disponível.')
    sub('Carga física R2 · <cfif', 'Carga física de 17/12 · <cfif')
    sub('O calendário da R2 e o controle independente conferem nos 24 meses das duas edições. O recibo confirma os totais até 16/12 e os 12 volumes mensais de 2026.', 'O recibo confere com a célula 513, execução 497, nos totais de ambos os anos até 16/12 e nas 12 contagens mensais de 2026.')
    sub('<div class="table-wrap" tabindex="0" role="region" aria-label="Recibo da carga física">','''<p class="note">Valores físicos antes da dedução das três cópias do Paraná.</p>
<div class="table-wrap" tabindex="0" role="region" aria-label="Recibo da carga física">''')
    sub('A conferência da carga é interna. O leitor anual usa uma saída própria do notebook e depende de revisão e publicação separadas.', 'A conferência é interna. A aprovação editorial e a publicação têm etapas próprias.')
    sub('Execução 438.', f'Execução {rp}.')
    sub('A lista abaixo reflete a carga R2 de 16/12.', 'A lista considera o consolidado de 17/12 com corte em 16/12.')
    sub('Os totais de conclusões e de participações femininas conferem por prova nas duas tabelas de 2026. As execuções 437 e 439 da R2', f'Os totais de conclusões e de participações femininas conferem por prova nas consultas de 2026. As execuções {rq} e {rf}')
    sub('célula 467 →', f'célula {cf} →')
    sub('<cfelseif cargaEstado EQ "matched" OR cargaEstado EQ "pending">', '<cfelse>')
    sub('execuções 437 a 439', f'execuções {rq}, {rp} e {rf}')
    sub('Os dados mensais vêm da execução 406, conferida com a 440 sobre a R2. O recibo usa apenas as linhas com término em 16/12 de cada ano.', f'Os dados mensais vêm da execução 503, conferida com a {rm}. A conferência do recibo usa os valores da execução 497 até 16/12 de cada ano, antes de descontar as cópias do Paraná.')
    if any(marker in s for marker in ('20261216_r2', ' R2', ' r2 ', 'r.cell_version=3', 'célula 460', 'ORDER BY r.id')):
        raise ValueError('Referência antiga no candidato.')
    TARGET.write_text(s, encoding='utf-8')
    return s


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('refs', type=int, nargs=8)
    refs = parser.parse_args().refs
    result = gerar(*zip(refs[::2], refs[1::2]))
    print(TARGET, sha256(result.encode()).hexdigest())

