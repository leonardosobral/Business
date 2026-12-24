from ops import *
def change(n,changes):
 p=B/n;s=p.read_text()
 assert digest(p.read_bytes())==json.loads((W/'baseline.json').read_text())['business'][n],n
 for a,b in changes:
  assert s.count(a)==1,(n,a)
  s=s.replace(a,b)
 p.write_text(s)
sql=(W/'status.sql').read_text().strip().replace("""AND (c.started_at AT TIME ZONE 'America/Sao_Paulo')::date=(now() AT TIME ZONE 'America/Sao_Paulo')::date""","""AND (c.started_at AT TIME ZONE 'America/Sao_Paulo')::date>=least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31')""")
# Never trust a partial SELECT or a changed contract, and keep the UI usable if a scratch query was executed.
sql=sql.replace("r.result->'rows' AS linhas,", """CASE WHEN r.sql_text=btrim(c.content,chr(32)||chr(9)||chr(10)||chr(13))
     AND r.cell_version=c.version AND r.status='ok' AND NOT r.truncated THEN r.result->'rows' END AS linhas,""")
sql=sql.replace("x->>'codigo' AS codigo,(x-'lote'-'itens') AS resumo,", """x->>'codigo' AS codigo,jsonb_build_object('codigo',x->'codigo','regra',x->'regra','nivel',x->'nivel',
    'unidade',x->'unidade','total',x->'total','impacto',x->'impacto','acao',x->'acao','corte',x->'corte') AS resumo,""")
sql=sql.replace("x-'lote'-'itens' ORDER BY x->>'codigo'", """jsonb_build_object('codigo',x->'codigo','unidade',x->'unidade','total',x->'total','corte',x->'corte') ORDER BY x->>'codigo'""")
sql=sql.replace("AND s.niveis @> c.regras","AND s.niveis @> c.regras AND jsonb_typeof(c.regras)='object' AND c.regras<>'{}'::jsonb")
sql=sql.replace("x->>'lote'='1'","x->>'lote'='1' AND jsonb_typeof(x)='object'")
sql=sql.replace("coalesce(s.linha,'[]'::jsonb) AS rows","CASE WHEN s.valido OR s.niveis @> c.regras THEN s.linha ELSE '[]'::jsonb END AS rows")
sql=sql.replace("AND length(resumo->>'regra')>0","AND jsonb_typeof(resumo->'total')='number' AND length(resumo->>'regra')>0")
sql=sql.replace("AND s.valido AND s.niveis","AND s.valido AND s.niveis")
sql=sql.replace("'final',","'final_cut',")
(W/'status.sql').write_text(sql+'\n')
cfc='''component output=false {
    // Only read notebook metadata and the grouped evidence of the last run.
    // Missing cells, partial SQL, invalid totals and obsolete revisions fail closed.
    public struct function summary() {
        var result=queryExecute("
'''+'\n'.join('            '+x for x in sql.splitlines())+'''
        ",{},{datasource="runner_dba",timeout=12});
        return deserializeJSON(result.payload[1]);
    }
    public void function requireClear() {
        var audit=summary();
        if(!audit.complete)
            throw(type="StudyAccess.Validation",message="Rode e congele todas as consultas da seção Manutenção da base para o corte atual antes de validar esta etapa.");
        if(!audit.ready)
            throw(type="StudyAccess.Validation",message="A manutenção tem "&audit.blocked&" regras com bloqueios. Confira os detalhes no notebook e rode a verificação após corrigir a origem.");
        if(!audit.final_cut)
            throw(type="StudyAccess.Validation",message="O período de 2026 ainda está em andamento. Faça a verificação final após o encerramento de dezembro.");
    }
}
'''
p=B/'estudo/includes/StudyMaintenance.cfc'
assert not p.exists()
p.write_text(cfc)
change('estudo/includes/StudyNotebook.cfc',[
 ('notebook_title AS title,caderno_id,version FROM estudo.notebooks','notebook_title AS title,caderno_id,version,source_key FROM estudo.notebooks'),
 ('SELECT id,cell_order,cell_type,coalesce(lang','SELECT id,cell_order,cell_type,source_key,coalesce(lang')])
change('estudo/api.cfm',[('case "editionCatalog":','case "maintenance": data=new estudo.includes.StudyMaintenance().summary();break;\n        case "editionCatalog":')])
change('estudos/includes/StudyAccess.cfc',[('if(prior.completed!=completed) {','''if(prior.completed!=completed) {
                // The draft, earlier checks, partner track and reopening a step stay independent.
                if(completed && listFind("aprovacao-anual,antecipacao-anual,abertura-anual",stepKey))
                    new estudo.includes.StudyMaintenance().requireClear();''')])
change('estudos/lancamento/index.cfm',[('<!doctype html>','''<cftry>
  <cfset launchMaintenance=new estudo.includes.StudyMaintenance().summary()/>
  <cfcatch type="any"><cfset launchMaintenance={complete=false,ready=false,blocked=0,final_cut=false}/></cfcatch>
</cftry>
<!doctype html>'''),('  <a href="#materiais">','  <a href="/estudo/?caderno=6&amp;secao=70">Manutenção da base ↗</a>\n  <a href="#materiais">'),
 ('<section id="cronograma" class="launch-panel" aria-labelledby="cronograma-title">','''<section id="cronograma" class="launch-panel" aria-labelledby="cronograma-title">
  <p class="note"><a href="/estudo/?caderno=6&amp;secao=70"><strong>Manutenção da base</strong></a> ·
    <cfif NOT launchMaintenance.complete>Conferência pendente. Rode a verificação para o corte atual.
    <cfelseif NOT launchMaintenance.ready><cfoutput>#val(launchMaintenance.blocked)#</cfoutput> regras com bloqueios. Corrija a origem e rode a verificação novamente.
    <cfelseif NOT launchMaintenance.final_cut>Corte parcial sem bloqueios. Repetir após fechar dezembro.
    <cfelse>Sem bloqueios técnicos. Revise as ressalvas antes da aprovação.</cfif>
    A aprovação, a antecipação e a abertura anual exigem a conferência completa com os bloqueios zerados.</p>''')])
change('estudo/index.cfm',[('<script src="/estudo/assets/notebook.js?v=anual-20261216"></script>','''<link rel="stylesheet" href="/estudo/assets/maintenance.css?v=20261216-1"/>
<script src="/estudo/assets/maintenance.js?v=20261216-1"></script>
<script src="/estudo/assets/notebook.js?v=manutencao-20261216-1"></script>''')])
change('estudo/assets/notebook.js',[
 ('async function loadBooks(preferred){','async function loadBooks(preferred,section){'),
 ('state.book.id;await loadSections();','state.book.id;await loadSections(section);'),
 ("await loadBooks(params.get('caderno'));if(params.get('secao'))await loadSections(params.get('secao'));","await loadBooks(params.get('caderno'),params.get('secao'));"),
 (" if(!$('panel-runs').hidden)await loadRuns();",""" if(data.source_key==='bqc-manutencao-2026'){
  const box=el('div');box.id='study-maintenance';
  $('study-cells').prepend(box);
  for(const c of state.cells){
   if(!c.source_key?.startsWith('mnt-2026-'))continue;
   const fold=el('details','study-maintenance-code'),summary=el('summary','',c.content.split('\\n',1)[0].replace(/^--\\s*/, '').split('|')[0]+' · SQL '+c.id);
   c.card.before(fold);fold.append(summary,c.card);
   fold.addEventListener('toggle',()=>{if(fold.open)c.editor.refresh();});
  }
  await refreshMaintenance();
 }
 if(!$('panel-runs').hidden)await loadRuns();"""),
 ("function compose(title,fields,submit){","""async function refreshMaintenance(){
 const box=$('study-maintenance');
 if(!box || state.section?.source_key!=='bqc-manutencao-2026')return;
 await StudyMaintenance.mount({box,cells:state.cells,api,dirty,busy,pending:()=>state.pending,notice,refresh:refreshMaintenance});
}
function compose(title,fields,submit){"""),
 ("actions.append(button('Salvar',()=>save(c),","actions.append(button('Salvar',async()=>{await save(c);if(c.lang==='sql')await refreshMaintenance();},"),
 ("finally{b.textContent='Executar';}","finally{b.textContent='Executar';await refreshMaintenance();}"),
 ("renderResult(frozen,target);notice('Resultado congelado.","renderResult(frozen,target);await refreshMaintenance();notice('Resultado congelado."),
 ("[['Fechamento anual',69],","[['Manutenção da base',70],['Fechamento anual',69],")])
