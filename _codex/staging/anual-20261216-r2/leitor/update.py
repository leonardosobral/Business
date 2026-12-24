from pathlib import Path
D=Path(__file__).resolve().parent
B=D.parents[3]
f=B/'estudo/anual/index.cfm'
s=(D/f.name).read_text()
def repl(old,new,count=1):
 global s
 assert s.count(old)==count,(old,s.count(old),count)
 s=s.replace(old,new)
def cut(before,after,insert):
 global s
 a=s.index(before)
 b=s.index(after,a)
 s=s[:a]+insert+s[b:]
repl("NOT structKeyExists(URL,'ano')", "NOT structKeyExists(URL,'ano') OR URL.ano NEQ '2026'")
repl("Idades e conferência anual usam eventos ativos até 16/12. Os demais capítulos ainda mostram o histórico até setembro e aguardam recálculo.","Consulta restrita à equipe. Confira a data de corte e as fontes antes de usar os dados.")
repl("20261216-2","20261216-r2")
repl("anual-idades-20261216-1","anual-20261216-r2")
f.write_text(s)
f=B/'estudo/anual/idades.js'
s=(D/f.name).read_text()
repl("'+cut+'. Esse corte vale apenas para este capítulo.'","'+cut+'.'+(data.meta.anual_r2?'':' Esse corte vale apenas para este capítulo.')")
f.write_text(s)
f=B/'estudos/leitor/estudo.js'
s=(D/f.name).read_text()
repl('  const get=id=>A.series(data,id,state.source);',"""  const get=id=>A.series(data,id,state.source);
  const annualCut=()=>document.body.dataset.annualDraft==='true' && data.meta.anual_r2?.corte;
  const cutoff=()=>annualCut()?window.EstudoParcial.date(annualCut()).slice(0,5):(data.meta.escopo_trimestres===3?'30/09':'26/09');
  const registrationCut=()=>annualCut()?window.EstudoParcial.date(annualCut()):(data.meta.escopo_trimestres===3?'30/09/2026':'31/12/2026, incluindo futuras');
  const hasSeries=id=>data.series.some(s=>s.id===id);""")
for old,new in [("(data.meta.escopo_trimestres===3?'30/09':'26/09')","cutoff()"),("(data.meta.escopo_trimestres===3?'30/09/2026':'31/12/2026, incluindo futuras')","registrationCut()")]:
 s=s[:s.index("  const hasSeries")]+s[s.index("  const hasSeries"):].replace(old,new)
repl("    const detailScope=annualAge?", "    const detailScope=annualAge?")
repl("na base.':sets.every(s=>s.id.startsWith('porte_'))?", "na base.':annualCut()?'Rascunho anual até '+esc(window.EstudoParcial.date(annualCut()))+'. Consulte a população e a fonte de cada indicador na tabela.':sets.every(s=>s.id.startsWith('porte_'))?")
repl(":year===2026?'Parcial 2026 · base congelada'",":annualCut()?'Anual em revisão · até '+esc(cutoff()):year===2026?'Parcial 2026 · base congelada'")
repl("note('A soma da barra antiga do Stats contava ","(annualCut()?'':note('A soma da barra antiga do Stats contava ")
repl("do PDF permanecem como referência histórica.'));","do PDF permanecem como referência histórica.')));")
repl("note('Com coleta significa", "note(annualCut()?'Uma prova com coleta tem ao menos uma linha de resultado. Para contar uma conclusão, exigimos status 0, homologação e indicação de conclusão. O calendário considera eventos ativos pela data final, excluindo as cópias confirmadas. Um cadastro por si só não comprova a realização da prova.':'Com coleta significa")
repl("note('Todas as modalidades e rua/trail", "note(annualCut()?'As modalidades são subconjuntos do calendário. Somar esses recortes ao total contaria as mesmas provas mais de uma vez.':'Todas as modalidades e rua/trail")
repl("    const difference=proximity?get('alfa_z_variacao_pp_'+state.generation):null;", "    const difference=proximity && hasSeries('alfa_z_variacao_pp_'+state.generation)?get('alfa_z_variacao_pp_'+state.generation):null;")
repl("const approximate=proximity?", "const approximate=proximity && hasSeries('geracao_criterio_'+year+'_'+state.generation)?")
repl("description:year===2026?'Jan–Set nos dois anos", "description:annualCut()?'De 01/01 a '+cutoff()+' nos dois anos.':year===2026?'Jan–Set nos dois anos")
repl("difference,seriesTiles([difference],['Diferença (p.p.)']", "difference,seriesTiles([difference],[annualCut()?'Pontos percentuais':'Diferença (p.p.)']")
repl("'Diferença em pontos percentuais (p.p.)',difference", "annualCut()?'Mudança na composição em pontos percentuais':'Diferença em pontos percentuais (p.p.)',difference")
repl("    const inDistance=bands.map(x=>({...ordered", "    if(annualCut()&&!bands.every(b=>hasSeries('geracao_dentro_distancia_'+b)))return [];\n    const inDistance=bands.map(x=>({...ordered")
repl("    const generations=['Alfa','Geração Z','Millennials','Geração X','Boomers','Anteriores a 1946'];", "    const generations=['Alfa','Geração Z','Millennials','Geração X','Boomers','Anteriores a 1946'].filter(g=>hasSeries('distancia_dentro_geracao_'+g));\n    if(annualCut() && !generations.length)return [];")
repl("    if(!seasons.available)return [];", """    if(!seasons.available)return [];
    if(annualCut())return [{
      title:'As estações no recorte de 2026.',description:'Participações por estação no ano civil.',
      content:'<div class="grid grid-2">'+card('Participações por estação','Percentual do período coletado',seasons,donut(seasons,palette,'2026','ESTAÇÕES'))+
        card('Meses considerados','Verão dez–fev · outono mar–mai · inverno jun–ago · primavera set–nov',seasons,valueTable([seasons],['Participação'],'Estação'))+'</div>'+
        note('Agrupamos as conclusões de cada mês. O verão reúne janeiro, fevereiro e dezembro de 2026 até '+cutoff()+'. Os percentuais mostram a distribuição no ano civil até o corte.')
    }];""")
repl("    const headline=get('maratonas_destaques')", "    if(annualCut()&&!hasSeries('maratonas_destaques'))return '';\n    const headline=get('maratonas_destaques')")
repl("'New York':v.note&&year===2026?", "'New York':annualCut()?'Total de concluintes da edição de Nova York em revisão.':v.note&&year===2026?")
repl("current&&headline.values.some(v=>v.label==='New York'&&v.provenance", "current&&headline.values.some(v=>v.label==='New York'&&(!annualCut()||v.value!==null)&&v.provenance")
repl("+(year===2026?(data.meta.maratonas?.floripa", "+(year===2026&&!annualCut()?(data.meta.maratonas?.floripa")
repl("    if(year!==2026||!meta)return '';", "    if(year!==2026||!meta||!hasSeries('maratonas_revisao_situacoes')||!hasSeries('maratonas_revisao_eventos'))return '';")
repl("'16 eventos com resultados marcados como 42 km, sem percurso de rua correspondente no cadastro · janeiro a setembro de 2026.'","meta.casos.length+' eventos com resultados marcados como 42 km, sem percurso de rua correspondente no cadastro · '+(annualCut()?'até '+window.EstudoParcial.date(annualCut()):'janeiro a setembro de 2026')+'.'")
repl("meta.corte||(year===2026?", "meta.corte||annualCut()||(year===2026?")
repl("    numberPages();G.mount();", """    if(annualCut())document.querySelectorAll('.chapter-nav a[href^="#"]').forEach(link=>{
      link.hidden=!document.getElementById(link.getAttribute('href').slice(1));
    });
    numberPages();G.mount();""")
repl("    if(document.body.dataset.annualDraft==='true'){\n      if(data.meta.idades_anual)", """    if(annualCut()){
      document.getElementById('source-description').textContent='Eventos ativos no Brasil de 01/01 a '+window.EstudoParcial.date(annualCut())+'. Última prova com conclusões registradas em '+window.EstudoParcial.date(data.meta.ultima_data_evento)+'. Dados e exportações de uso interno.';
    }else if(document.body.dataset.annualDraft==='true'){
      if(data.meta.idades_anual)""")
repl("a.download='brasil-que-corre-'+year+'-'+state.source", "a.download='brasil-que-corre-'+year+'-'+(annualCut()?'rascunho-'+annualCut():state.source)")
f.write_text(s)
f=B/'estudos/leitor/parcial.js'
s=(D/f.name).read_text()
repl("      document.querySelector('.hero-copy>p').textContent='Edição anual em preparação.", """      if(data.meta.anual_r2) {
        const cutoff=date(data.meta.anual_r2.corte);
        document.querySelector('.annual-draft-banner span').textContent='Eventos ativos até '+cutoff+'. A revisão continua até o fechamento de dezembro.';
        document.querySelector('.hero-copy>p').textContent='O perfil de quem corre, as distâncias e os resultados das provas no Brasil de 01/01 a '+cutoff+'. Compare com o mesmo período de 2025.';
      }else document.querySelector('.hero-copy>p').textContent='Edição anual em preparação.""")
repl("  function render(h){", """  function annualPairs(revision,events,complete){
    const p=revision.pares;
    if(!p || p.corte!==revision.corte || !Number.isInteger(revision.pares_execucao) || revision.pares_execucao<=0 ||
       p.referencia!=='2025'+revision.corte.slice(4) || !p.metodologia ||
       ![2025,2026].every(year=>Number(p.calendario?.[year]?.cadastradas)===Number(events['cadastradas_'+year]) &&
          Number(p.calendario[year].participacoes)===Number(complete['resultados_'+year])))throw new Error('Calendário do pareamento divergente');
    const c=p.coorte_pareada;
    if(!c || Number(c.pares)!==Number(c.cresceram)+Number(c.cairam)+Number(c.iguais))throw new Error('Distribuição de pares divergente');
    return {coorte:c,metodologia:p.metodologia,execucao:revision.pares_execucao};
  }
  function render(h){""")
repl("    const esc=A.escape,fmt=A.format,b=data.comparativo,w=b.mulheres,complete=b.meses_completos;", """    const esc=A.escape,fmt=A.format,b=data.comparativo,w=b.mulheres,complete=b.meses_completos;
    const r2=draft&&data.meta.anual_r2;
    const has=id=>data.series.some(s=>s.id===id);
    const end=r2?date(r2.corte).slice(0,5):(data.meta.escopo_trimestres===3?'30/09':'26/09');
    const period='01/01–'+end;
    const comparison=r2?period+' nos dois anos.':'';
    const monthTotal=r2?'Até '+end:(data.meta.escopo_trimestres===3?'Jan–Set':'Jan–Ago');
    const partialNote=r2&&b.mensais.some(m=>m.parcial)?' * Dezembro entra no total até '+end+' nos dois anos.':'';
    const lastRace=esc(date(data.meta.ultima_data_evento));""")
repl("    const delta=x=>x===null?'??':(Number(x)>0?'+':'')+percent(x);","""    const delta=x=>x==null?'??':(Number(x)>0?'+':'')+percent(x);
    const pairDelta=x=>x==null?'??':(Number(x)>0?'+':'')+fmt(Number(x),'percentual',2);""")
repl("'Resultados concluintes':'Participações registradas · janeiro a '","'Resultados concluintes':r2?'Participações registradas até '+end+'.':'Participações registradas · janeiro a '")
repl("    const insights=", """    const share=r2?'das participações registradas em 2026. Em 2025, no mesmo período, a participação feminina era de <b>'+esc(percent(w.percentual_2025))+'</b>.':
      'das participações registradas em 2026. No recorte de 2025: <b>'+esc(percent(w.percentual_2025))+'</b> ('+(Number(w.diferenca_pp)>0?'+':'')+esc(fmt(Number(w.diferenca_pp),'numero',2))+' p.p.).';
    const insights=""")
cut("</strong><p>das participações registradas em 2026.", " em ambos os anos; novas importações", "</strong><p>'+share+'</p><small>'+esc(period)+'")
repl("'+(data.meta.escopo_trimestres===3?'JANEIRO A SETEMBRO'", "'+(r2?esc(period):data.meta.escopo_trimestres===3?'JANEIRO A SETEMBRO'")
repl("const generations=revised?revisedGenerations()", "const generations=r2&&!has('geracoes_2026_'+state.generation)?'':revised?revisedGenerations()")
repl("+'<p class=\"chapter-note\">O panorama nacional", "+(r2?note('O ritmo nacional dos 42 km e as faixas do Corrida no Ar têm critérios próprios e estão em revisão.'):'<p class=\"chapter-note\">O panorama nacional")
repl("Conheça os próximos temas ↓</a></p>',false,", "Conheça os próximos temas ↓</a></p>'),false,")
repl("note('Cidades têm coleta própria de '","note(r2?'Usamos cidade e UF da prova, com validação do código do município quando disponível. Os locais sem identificação segura permanecem no denominador nacional. Capital e interior consideram apenas as provas de rua.':'Cidades têm coleta própria de '")
repl("      {title:'Capital e interior.',description:'Corridas de rua em 2026 até '+(data.meta.escopo_trimestres===3?'30/09':'26/09')+' · coleta deste recorte em '+collectionDate(get('capital_interior_Brasil'))+'.',", """      ...(r2&&!has('capital_interior_Brasil')?[]:[{title:'Capital e interior.',description:'Corridas de rua em 2026 até '+end+(r2?'':' · coleta deste recorte em '+collectionDate(get('capital_interior_Brasil')))+'.',""")
repl("diretamente ao ano inteiro de 2025.')}],true);", "diretamente ao ano inteiro de 2025.')}])],true);")
repl("    const monthlyTable=", """    const monthlyFootnote=r2?comparison+partialNote+' A última prova com resultados em 2026 é de '+lastRace+'.':
      (data.meta.escopo_trimestres===3?'Jan–Set nos dois anos. A última prova com resultados em 2026 é de ':'* Setembro: corte nominal até dia 26 nos dois anos. A última prova com resultados em 2026 é de ')+lastRace+'. '+
      (data.meta.escopo_trimestres===3?'A janela de datas está completa; a coleta de resultados pode receber importações tardias.':'O percentual de variação fica pendente enquanto o mês está incompleto.');
    const monthlyTable=""")
repl("'+(data.meta.escopo_trimestres===3?'Jan–Set':'Jan–Ago')+'","'+esc(monthTotal)+'",3)
cut("<p class=\"detail-note\">'+(data.meta.escopo_trimestres===3?'Jan–Set nos dois anos.", "</p><p class=\"detail-note\">'+esc(b.aviso)", "<p class=\"detail-note\">'+esc(monthlyFootnote)+'")
repl("      const meta=data.meta.comparativo_pareado;\n      if(meta?.status", "      const meta=r2?annualPairs(r2,eventTotals,complete):data.meta.comparativo_pareado;\n      if(!r2&&(meta?.status")
repl("test(meta.coletado_em))throw", "test(meta.coletado_em)))throw")
repl("provas no Brasil pela data final do evento, inclusive cadastros inativos ou cancelados.", "'+(r2?'provas ativas no Brasil pela data final do evento. Duplicidades confirmadas contam uma vez.':'provas no Brasil pela data final do evento, inclusive cadastros inativos ou cancelados.')+'")
repl("esc(paired?delta(paired.variation):'??')","esc(paired?(r2?pairDelta:delta)(paired.variation):'??')")
repl("Todos os cadastros do período, incluindo inativos ou cancelados. São eventos, não a amostra pareada.","'+(r2?'Todo o calendário ativo, incluindo provas sem resultados coletados.':'Todos os cadastros do período, incluindo inativos ou cancelados. São eventos, não a amostra pareada.')+'")
repl("    const pairedMethod=paired?", """    const pairedDistribution=r2&&paired?note('Entre os '+fmt(paired.sample,'provas')+' pares, '+fmt(paired.meta.coorte.cresceram,'provas')+' registraram mais conclusões, '+
      fmt(paired.meta.coorte.cairam,'provas')+' registraram menos e '+fmt(paired.meta.coorte.iguais,'provas')+' mantiveram o volume.'):'';
    const pairedMethod=paired&&r2?pairedDistribution+
      '<details class="data-details comparison-details paired-method"><summary>Como identificamos as mesmas provas</summary><p>'+esc(paired.meta.metodologia)+'</p>'+
      '<p>Consulta 466 do notebook, execução congelada '+esc(paired.meta.execucao)+'. Confira os valores no CSV deste quadro.</p></details>':paired?""")
repl("    const eventSummary=data.meta.escopo_trimestres===3&&!draft?card('Mesmas provas e calendário: duas leituras.',''+", """    const eventSummary=r2||data.meta.escopo_trimestres===3&&!draft?card('Mesmas provas e calendário: duas leituras.',r2?comparison+' As duas medidas têm bases diferentes.':''+""")
repl("eventSummaryCards+note('O pareamento acompanha", "eventSummaryCards+note(r2?'O primeiro percentual compara conclusões em provas com resultados nos dois anos. O segundo mede a variação do número de provas cadastradas. A cobertura da coleta pode mudar entre edições e o cadastro não garante a realização da prova.':'O pareamento acompanha")
repl("    const eventMonthlyTable=", """    const eventFootnote=r2?(comparison+partialNote):(data.meta.escopo_trimestres===3?'Setembro inteiro incluído no total ':'* Setembro parcial até dia 26 em ambos os anos, fora do total ')+monthTotal+'.';
    const eventMonthlyTable=""")
cut("<p class=\"detail-note\">'+(data.meta.escopo_trimestres===3?'Setembro inteiro", "esc(events.aviso)", "<p class=\"detail-note\">'+esc(eventFootnote)+' '+")
repl("'O ano, mês a mês.',''+", "'O ano, mês a mês.',r2?comparison:''+")
repl("'Resultados, mês a mês.',description:''+","'Resultados, mês a mês.',description:r2?comparison+partialNote:''+")
repl("'Percentual das participações de janeiro a setembro',","r2?'Percentual das participações até '+end:'Percentual das participações de janeiro a setembro',")
repl("'Terceiro trimestre até '+(data.meta.escopo_trimestres===3?'30/09':'26/09')+''","(r2?'Quarto trimestre até ':'Terceiro trimestre até ')+end")
repl("note('A base desta distribuição tem '", "note(r2?'As '+fmt(calendarBase,'participacoes')+' participações incluem provas encerradas até '+end+'. Novas importações podem alterar as contagens de qualquer mês.':'A base desta distribuição tem '")
repl("    const count=get('maratonas_concluintes')", """    const marathonMeta=data.meta.maratonas;
    const marathons=r2&&!has('maratonas_concluintes')?'':marathonPages();
    function marathonPages(){
    const count=get('maratonas_concluintes')""")
repl("    const marathonMeta=data.meta.maratonas,marathonExtended=", "    const marathonExtended=")
repl("    const marathonReview=marathonMeta?", """    const marathonReview=r2?note('As dez maiores por conclusões elegíveis até '+end+'. '+(floripaRestored?'Floripa usa a revisão da RaceTag para volume, composição e tempos. ':'')+
      (marathonMeta?.bloqueadas?.length?'Desempenho em revisão em '+marathonMeta.bloqueadas.join(', ')+'.':'Todas as provas seguem os filtros deste capítulo.')):marathonMeta?""")
repl("    const marathons=section('maratonas'", "    return section('maratonas'")
repl("note(marathonMeta?'A mediana divide", "note(r2?'Metade dos tempos fica abaixo ou no valor da mediana. A seleção é provisória e varia com os resultados disponíveis.':marathonMeta?'A mediana divide")
repl("description:marathonMeta.elegiveis_podio+' provas elegíveis", "description:marathonMeta?.elegiveis_podio+' provas elegíveis")
repl("    const profile=section('perfil',String(9+extra).padStart(2,'0'),'Além da linha de chegada.','Indicadores dos usuários Road Runners.',[{content:h.profileContent()},{title:'O que fazemos além de correr.',description:'Atividades da plataforma em 2026, de 01/01 a '+(data.meta.escopo_trimestres===3?'30/09':'26/09')+'.',content:sportsContent()}],true);", """    }
    const profilePages=[];
    if(has('perfil_cards'))profilePages.push({content:h.profileContent()});
    if(has('outros_esportes'))profilePages.push({title:'O que fazemos além de correr.',description:'Atividades da plataforma em 2026, de 01/01 a '+end+'.',content:sportsContent()});
    const profile=profilePages.length?section('perfil',String(9+extra).padStart(2,'0'),'Além da linha de chegada.','Indicadores dos usuários Road Runners.',profilePages,true):'';""")
repl("    const methods='<section class=\"method-section\"", """    const methods=r2?'<section class="method-section" id="fontes"><div class="wrap method-grid"><div><span class="section-number">SOBRE O RASCUNHO ANUAL</span><h2>Fontes e critérios</h2></div><div>'+
      '<h3>Período e unidade de contagem</h3><p>Consideramos eventos ativos no Brasil de 01/01 a '+esc(date(r2.corte))+' pela data final da prova. As cópias confirmadas contam uma única vez. O comparativo usa o mesmo intervalo de 2025. A última prova com conclusões registradas em 2026 é de '+lastRace+'.</p>'+
      '<p>Uma participação corresponde a uma conclusão homologada com status 0. Uma pessoa pode ter participado de mais de uma prova. O total inclui todas as modalidades e idades. As distâncias e o ritmo usam as provas de rua.</p>'+
      '<h3>Como interpretar os recortes</h3><p>Idades e gerações usam 31 de dezembro como referência. Participações sem faixa classificável permanecem no denominador. Nas estações, agrupamos os meses até o corte do calendário.</p>'+
      (profile?'<p>As contas e atividades da plataforma são outra população. O perfil usa informações disponíveis na coleta, com a base indicada por métrica.</p>':'')+
      '<p>As fontes e ressalvas constam em “Ver valores e fonte” e nas exportações. <b>??</b> indica um valor pendente de revisão. Os números ficam congelados no notebook até a próxima atualização.</p>'+
      '<h3>Limites da comparação</h3><p>'+esc(b.aviso)+'</p><p>O calendário e a cobertura da coleta podem mudar. A comparação entre edições da mesma prova reduz a influência de novos cadastros, mas ainda depende da completude dos resultados.</p></div></div></section>':
      '<section class="method-section\"""")
repl("work.temas.map(t=>", "(work.temas||[]).map(t=>")
repl("t.celulas.map(Number)", "(t.celulas||[]).map(Number)")
repl("note('Este plano e as fontes", "note(r2?'Os dados e o plano de revisão vêm do notebook. O fechamento depende da carga de dezembro e da aprovação editorial.':'Este plano e as fontes")
repl("      const rhythm=get('performance_42k_'+state.performance);","      const rhythm=has('performance_42k_'+state.performance)?get('performance_42k_'+state.performance):null;")
repl("      const rhythmPage=section(", "      const rhythmPage=!rhythm?'':section(")
repl("      const cna=section(", "      const cna=!['5k','10k','21k','42k'].every(d=>has('cna_'+d))?'':section(")
repl("    return draft?html.replaceAll", "    if(r2)return html;\n    return draft?html.replaceAll")
f.write_text(s)
repl("    return {coorte:c,metodologia:p.metodologia,execucao:revision.pares_execucao};", """    const extras=[['Todos os pares',c],['Vínculo no portal',p.somente_vinculo_cadastrado],['Nome normalizado',p.somente_nome_normalizado],['Mesmas distâncias',p.coorte_mesmos_percursos]];
    const consistent=extras.every(([,g])=>g&&Number.isInteger(g.pares)&&g.pares>0&&g.pares<=c.pares&&g.concluintes_2025>0&&g.concluintes_2026>0&&
      Math.abs(100*(g.concluintes_2026/g.concluintes_2025-1)-Number(g.variacao_pct))<1e-8)&&
      ['pares','concluintes_2025','concluintes_2026'].every(k=>p.somente_vinculo_cadastrado[k]+p.somente_nome_normalizado[k]===c[k]);
    return {coorte:c,metodologia:p.metodologia,execucao:revision.pares_execucao,groups:consistent?extras:[]};""")
repl("    const pairedMethod=paired&&r2?pairedDistribution+", """    const groupTable=r2&&paired?.meta.groups.length?h.tableDetails(
      '<div class="table-scroll" tabindex="0" role="region" aria-label="Comparação por grupo de provas"><table class="data-table"><thead><tr><th scope="col">Provas</th><th scope="col">Pares</th><th scope="col">Conclusões 2025</th><th scope="col">Conclusões 2026</th><th scope="col">Variação</th></tr></thead><tbody>'+
      paired.meta.groups.map(([group,g])=>'<tr><th scope="row">'+esc(group)+'</th><td>'+esc(fmt(g.pares,'provas'))+'</td><td>'+esc(fmt(g.concluintes_2025,'participacoes'))+'</td><td>'+esc(fmt(g.concluintes_2026,'participacoes'))+'</td><td>'+esc(pairDelta(g.variacao_pct))+'</td></tr>').join('')+
      '</tbody></table></div>'+note('Cada par foi identificado pelo vínculo cadastrado ou pelo nome normalizado. A última linha reúne pares dos dois grupos que mantiveram o mesmo conjunto de distâncias cadastradas.'),'Comparar os pares por vínculo e por distância'):'';
    const pairedMethod=paired&&r2?pairedDistribution+groupTable+""")
repl("Confira os valores no CSV deste quadro.","O CSV do quadro traz os totais da comparação principal.")
repl("    const annual=section('edicao-anual'", "    const annual=draft?'':section('edicao-anual'")
repl("    const profilePages=[];", "    const profilePages=[];")
repl("    const sourceGaps=data.comparacoes.some", "    const sourceGaps=data.comparacoes.some")
repl("esc(monthlyFootnote)","esc(monthlyFootnote)")
repl(" A última prova com resultados em 2026 é de '+lastRace+'.':"," A última prova com resultados em 2026 é de '+date(data.meta.ultima_data_evento)+'.':")
repl("')+lastRace+'. '+","')+date(data.meta.ultima_data_evento)+'. '+")
repl("    const end=r2?date(r2.corte).slice(0,5)", "    const end=r2?date(r2.corte).slice(0,5)")
repl("    const floripaRestored=marathonMeta?.floripa?.status==='restaurado';", "    const floripaRestored=marathonMeta?.floripa?.status==='restaurado';")
repl("description:marathonMeta?.elegiveis_podio+' provas elegíveis neste congelamento; não é o ranking final do ano.'","description:marathonMeta?.elegiveis_podio!=null?marathonMeta.elegiveis_podio+' provas elegíveis neste congelamento. A seleção pode mudar até o fechamento.':'A seleção pode mudar até o fechamento.'")
repl("    const methods=r2?", "    const floripaRestored=marathonMeta?.floripa?.status==='restaurado';\n    const methods=r2?")
repl("      const work=data.meta.edicao_trabalho;", "      const work=data.meta.edicao_trabalho;")
repl("      workPlan=section('plano-anual','00','O anual continua daqui.','Base disponível até '+date(data.meta.corte)", "      workPlan=section('plano-anual','00','O anual continua daqui.','Base disponível até '+date(r2?r2.corte:data.meta.corte)")
repl('    const html=[workPlan,overview,','    const html=[r2?\'\':workPlan,overview,')
repl("workChapters,profile,draft?", "workChapters,profile,r2?workPlan:'',draft?")
repl("Dados de trabalho preservados para evolução do anual. Conferir as pendências no início; não divulgar estes recortes como conclusões aprovadas.", "Confira as pendências antes de divulgar os números. Estes recortes dependem de aprovação editorial.")
repl("    const marathons=r2&&!has('maratonas_concluintes')?'':marathonPages();", "    const marathons=r2&&!has('maratonas_concluintes')?'':marathonPages();")
# Align the marathon helper body with its block.
start=s.index('    function marathonPages(){\n')+len('    function marathonPages(){\n')
end=s.index('    }\n    const profilePages=[];',start)
s=s[:start]+''.join('  '+line for line in s[start:end].splitlines(keepends=True))+s[end:]
f.write_text(s)
f=B/'estudos/leitor/estudo.js'
s=f.read_text()
repl("+'/2026. Os 67,6% do Business eram a cobertura das provas futuras, um recorte diferente.'));", "+'/2026.'+(annualCut()?'':' Os 67,6% do Business eram a cobertura das provas futuras, um recorte diferente.')));")
repl("    document.getElementById('source-description').textContent=year===2026?", "    if(!annualCut())document.getElementById('source-description').textContent=year===2026?")
repl("    if(data.publicacao)document.getElementById", "    if(!annualCut()&&data.publicacao)document.getElementById")
repl("note('Selecionamos 10% do número de provas", "note(annualCut()?'Ordenamos por número de conclusões e usamos o identificador da prova para desempatar. Consideramos 10% do total de provas, arredondando para cima.':'Selecionamos 10% do número de provas")
repl("    return section('porte',year===2026&&(data.meta.inscricoes||data.meta.inscricoes_geral)?'09':'08'", "    return section('porte',!annualCut()&&year===2026&&(data.meta.inscricoes||data.meta.inscricoes_geral)?'09':'08'")
repl("    return section('inscricoes-geral','08'", "    return section('inscricoes-geral',annualCut()?'10':'08'")
repl("    return generalCosts()+section('inscricoes','08'", "    return generalCosts()+section('inscricoes',annualCut()?'10':'08'")
repl("    if(annualCut())document.querySelectorAll('.chapter-nav a[href^=\"#\"]').forEach(link=>{\n      link.hidden=!document.getElementById(link.getAttribute('href').slice(1));\n    });", """    if(annualCut()){
      const nav=document.querySelector('.chapter-nav');
      // Keep the order of the chapter menu in sync with the sections available in this draft.
      const links=new Map([...nav.querySelectorAll('a[href^="#"]')].map(link=>[link.getAttribute('href').slice(1),link]));
      document.querySelectorAll('#content > section').forEach(page=>{
        const link=links.get(page.id);
        if(link){nav.append(link);links.delete(page.id);}
      });
      links.forEach(link=>link.remove());
    }""")
f.write_text(s)
f=B/'estudos/leitor/parcial.js'
s=f.read_text()
repl("section('ritmo42-trabalho','00'", "section('ritmo42-trabalho',r2?'11':'00'")
repl("section('faixas','00'", "section('faixas',r2?'12':'00'")
repl("section('perfil',String(9+extra)", "section('perfil',r2?'13':String(9+extra)")
repl("section('plano-anual','00','O anual continua daqui.','Base disponível até '","section('plano-anual',r2?'14':'00',r2?'O que falta para o fechamento.':'O anual continua daqui.','Base disponível até '")
f.write_text(s)
repl("description:marathonMeta?.elegiveis_podio!=null?marathonMeta.elegiveis_podio+' provas elegíveis neste congelamento. A seleção pode mudar até o fechamento.':'A seleção pode mudar até o fechamento.'", "description:!r2?marathonMeta.elegiveis_podio+' provas elegíveis neste congelamento; não é o ranking final do ano.':marathonMeta?.elegiveis_podio!=null?marathonMeta.elegiveis_podio+' provas elegíveis neste congelamento. A seleção pode mudar até o fechamento.':'A seleção pode mudar até o fechamento.'")
repl("      const notice='<div class=\"annual-work-warning\"><b>EM REVISÃO · USO INTERNO</b><p>Confira as pendências antes de divulgar os números. Estes recortes dependem de aprovação editorial.</p></div>';", """      const notice='<div class="annual-work-warning"><b>EM REVISÃO · USO INTERNO</b><p>'+(r2?'Confira as pendências antes de divulgar os números. Estes recortes dependem de aprovação editorial.':'Dados de trabalho preservados para evolução do anual. Conferir as pendências no início; não divulgar estes recortes como conclusões aprovadas.')+'</p></div>';""")
repl("    const end=r2?", "    if(r2&&!/^2026-12-(?:0[1-9]|[12][0-9]|3[01])$/.test(r2.corte))throw new Error('Corte anual inválido');\n    const end=r2?")
repl("    const marathons=r2&&!has('maratonas_concluintes')?", "    const marathons=r2&&!has('maratonas_concluintes')?")
repl("    const profilePages=[];", "    const profilePages=[];")
repl("    const delta=x=>x==null?", "    const delta=x=>x==null?")
repl("    const end=r2?date(r2.corte).slice(0,5)", "    const end=r2?date(r2.corte).slice(0,5)")
repl("    const annual=draft?", "    const annual=draft?")
repl("      const cna=!", "      const cna=!")
repl("      const work=data.meta.edicao_trabalho;", "      const work=data.meta.edicao_trabalho;")
repl("    const monthTotal=r2?", "    const monthTotal=r2?")
repl("    const marathons=r2&&!has('maratonas_concluintes')?", "    const marathons=r2&&!has('maratonas_concluintes')?")
repl("    const sourceGaps=data.comparacoes.some", "    const sourceGaps=data.comparacoes.some")
repl("    const marathons=r2&&!has('maratonas_concluintes')?", "    const marathons=r2&&!has('maratonas_concluintes')?")
repl("    const methods=r2?", "    const methods=r2?")
repl("    const html=[r2?'':workPlan", "    const html=[r2?'':workPlan")
f.write_text(s)
f=B/'estudos/leitor/estudo.js'
s=f.read_text()
repl("    const nyrr=current&&headline.values.some(v=>v.label==='New York'&&(!annualCut()||v.value!==null)&&v.provenance&&v.note)?", """    const nyrr=annualCut()&&headline.values.some(v=>v.label==='New York'&&v.value!==null)?
      '<p class="chart-note"><a href="https://prod.nyrr.org/media-center/news/2026/11/02/2026-tcs-new-york-city-marathon-becomes-the-first-marathon-ever-to-exceed-60000-finisher-mark" target="_blank" rel="noopener noreferrer">NYRR · Nova York 2026 ↗</a> · Total preliminar de 01/11, sujeito à revisão da cronometragem.</p>':
      current&&!annualCut()&&headline.values.some(v=>v.label==='New York'&&v.provenance&&v.note)?""")
repl("    const years=year===2026?[2026]:state.generation", "    const years=year===2026?[2026]:state.generation")
repl("    const difference=proximity && hasSeries", "    const difference=proximity && hasSeries")
repl("    const approximate=proximity && hasSeries", "    const approximate=proximity && hasSeries")
repl("title:'Alfa e Z ao longo dos anos.',description:annualCut()?", "title:annualCut()?'Alfa e Z em 2025 e 2026.':'Alfa e Z ao longo dos anos.',description:annualCut()?")
repl("note('Fórmula: percentual de participações Alfa + Z", "note(annualCut()?'Subtraímos a participação de Alfa e Z em 2025 da participação dos dois grupos em 2026. O denominador inclui todas as conclusões do gênero selecionado, inclusive quando falta a idade. Uma mudança de 16% para 17% corresponde a um ponto percentual. A cobertura da idade também pode variar entre os anos.':'Fórmula: percentual de participações Alfa + Z")
f.write_text(s)
