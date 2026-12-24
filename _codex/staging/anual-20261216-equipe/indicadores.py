from comum import *
p=B/'estudo/anual/carga.cfm'
s=p.read_text()
assert 'cargaAnaliseOK' not in s
pos=s.index('</cfscript>')
s=s[:pos]+'''// Each comparison is bound to a reviewed cell version, never the most recent live query.
cargaAnaliseOK=false;
if(cargaControleOK && cargaEstado=="matched") {
    try {
        cargaAnalise=queryExecute("
            SELECT CAST(r.result->'rows'->0 AS text) AS indicador,r.row_count
            FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
            WHERE c.notebook_id=69 AND r.cell_version=1 AND r.frozen AND r.status='ok' AND NOT r.truncated
              AND ((r.id=362 AND r.cell_id=465 AND r.row_count=1)
                OR (r.id=363 AND r.cell_id=466 AND r.row_count=1)
                OR (r.id=364 AND r.cell_id=467 AND r.row_count>0))
            ORDER BY r.id",{},cargaOpcoes);
        if(cargaAnalise.recordCount!=3) throw(type="Study.Missing",message="Conferir análises congeladas.");
        cargaQualidade=deserializeJSON(cargaAnalise.indicador[1]);
        cargaRecorte=deserializeJSON(cargaAnalise.indicador[2]).payload;
        cargaMesmas=cargaRecorte.coorte_pareada;
        cargaGrupos=[cargaMesmas,cargaRecorte.somente_vinculo_cadastrado,cargaRecorte.somente_nome_normalizado,cargaRecorte.coorte_mesmos_percursos];
        cargaRotulos=["Todas as provas pareadas","Por vínculo cadastrado","Por nome normalizado","Com as mesmas distâncias"];
        cargaAnaliseOK=cargaQualidade.divergencias==0 && cargaQualidade.provas==cargaTotais[2026].com_conclusoes
            && cargaQualidade.participacoes==cargaTotais[2026].participacoes && cargaRecorte.totais[2026]==cargaTotais[2026].participacoes
            && cargaRecorte.totais[2025]==cargaTotais[2025].participacoes && cargaRecorte.corte=="2026-12-16"
            && cargaRecorte.referencia=="2025-12-16" && cargaMesmas.pares==cargaGrupos[2].pares+cargaGrupos[3].pares;
    } catch(any cargaErroAnalise) {
        cargaAnaliseOK=false;
    }
}
function variacaoCarga(required numeric anterior,required numeric atual) {
    if(!arguments.anterior) return "—";
    return (arguments.atual>arguments.anterior?"+":"") & replace(numberFormat((arguments.atual/arguments.anterior-1)*100,"0.00"),".",",") & "%";
}
'''+s[pos:]
s=s.replace('.summary strong{display:block;', '.summary strong{display:block;text-decoration:none;')
s=s.replace('<section aria-labelledby="months-title">','''<cfif cargaAnaliseOK>
<section aria-labelledby="comparison-title" id="pares">
<h2 id="comparison-title">O calendário e as mesmas provas</h2>
<p class="note">Comparação provisória entre 1º de janeiro e 16 de dezembro de cada ano. Execução 363.</p>
<div class="cards summary">
  <div class="card"><span>CALENDÁRIO CADASTRADO</span><strong>#variacaoCarga(cargaTotais[2025].cadastradas,cargaTotais[2026].cadastradas)#</strong><p>De #cargaNumero(cargaTotais[2025].cadastradas)# para #cargaNumero(cargaTotais[2026].cadastradas)# provas. A cobertura do cadastro pode mudar.</p></div>
  <div class="card"><span>PROVAS COM COLETA</span><strong>#variacaoCarga(cargaTotais[2025].coletadas,cargaTotais[2026].coletadas)#</strong><p>De #cargaNumero(cargaTotais[2025].coletadas)# para #cargaNumero(cargaTotais[2026].coletadas)# provas com pelo menos um resultado registrado.</p></div>
  <div class="card"><span>CONCLUSÕES NAS MESMAS PROVAS</span><strong>#variacaoCarga(cargaMesmas.concluintes_2025,cargaMesmas.concluintes_2026)#</strong><p>#cargaNumero(cargaMesmas.pares)# pares. Em #cargaNumero(cargaMesmas.cresceram)# houve aumento, em #cargaNumero(cargaMesmas.cairam)# houve queda e em #cargaNumero(cargaMesmas.iguais)# o total ficou igual.</p></div>
</div>
<div class="table-wrap" tabindex="0" role="region" aria-label="Comparativo por método de pareamento">
<table aria-label="Conclusões em provas pareadas">
<thead><tr><th scope="col">Recorte</th><th scope="col">Pares</th><th scope="col">2025</th><th scope="col">2026</th><th scope="col">Variação</th></tr></thead>
<tbody>
<cfloop from="1" to="#arrayLen(cargaGrupos)#" index="cargaIndice">
<cfset cargaGrupo=cargaGrupos[cargaIndice]/>
<tr><th scope="row">#cargaRotulos[cargaIndice]#</th><td>#cargaNumero(cargaGrupo.pares)#</td><td>#cargaNumero(cargaGrupo.concluintes_2025)#</td><td>#cargaNumero(cargaGrupo.concluintes_2026)#</td><td>#variacaoCarga(cargaGrupo.concluintes_2025,cargaGrupo.concluintes_2026)#</td></tr>
</cfloop>
</tbody></table>
</div>
<p class="note">Cada par reúne duas edições da mesma prova com conclusões nos dois anos. Somamos as conclusões de cada ano antes de calcular a variação. A última linha reúne um subconjunto dos dois métodos. Diferenças na captura de resultados também influenciam a comparação.</p>
</section>
<section class="receipt" id="pendencias" aria-labelledby="quality-title">
<h2 id="quality-title">O que revisar antes do fechamento</h2>
<p>Os totais de conclusões e de participações femininas conferem por prova nas duas tabelas de 2026. As execuções 362 e 364 identificaram pendências em #cargaNumero(cargaAnalise.row_count[3])# provas distintas.</p>
<ul>
<li><strong>Geografia</strong> · #cargaNumero(cargaQualidade.sem_localidade)# participações em #cargaNumero(cargaQualidade.provas_sem_localidade)# provas ficaram sem vínculo de localidade no BI. Dessas participações, #cargaNumero(cargaQualidade.com_cidade_uf)# têm cidade e UF preenchidas no cadastro.</li>
<li><strong>Ritmo</strong> · #cargaNumero(cargaQualidade.tempo_zero)# participações de #cargaNumero(cargaQualidade.provas_tempo_zero)# provas têm tempo zerado. Preservar no panorama e conferir antes dos cálculos de desempenho.</li>
</ul>
<a href="/estudo/?caderno=6&amp;secao=69">Consultar e exportar a lista de provas no notebook · célula 467 →</a>
</section>
<cfelseif cargaEstado EQ "matched">
<p class="note">Análises complementares indisponíveis. Conferir as execuções 362 a 364 na seção 69.</p>
</cfif>
<section aria-labelledby="months-title">''')
p.write_text(s)
