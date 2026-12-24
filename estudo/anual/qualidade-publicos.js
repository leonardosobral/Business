// Q05–Q07. Conferir as séries e os complementos que chegaram na mesma
// resposta. Os controles não consultam o cadastro atual ao abrir um arquivo.
(function () {
  'use strict';

  const number=new Intl.NumberFormat('pt-BR').format;
  const percent=new Intl.NumberFormat('pt-BR',{style:'percent',minimumFractionDigits:2,maximumFractionDigits:2}).format;
  const real=new Intl.NumberFormat('pt-BR',{style:'currency',currency:'BRL'}).format;
  const valid=n=>Number.isSafeInteger(n)&&n>=0;
  const sum=arr=>arr.reduce((n,v)=>n+v,0);
  const pct=(n,d)=>d?(n>0&&n/d<.00005?'<0,005%':percent(n/d)):'—';
  const change=n=>(n>0?'+':n<0?'−':'')+number(Math.abs(n));
  const date=s=>s.split('-').reverse().join('/');
  const years=[2025,2026];
  const km=['5 km','10 km','21 km','42 km','Outras distâncias de rua','Fora do recorte de rua'];
  const indexByBin=[4,0,4,1,4,2,4,4,3,4,5];

  function check(value,message) {
    if (!value) throw new RangeError(message);
  }
  function agreed({data,corte},payload) {
    const id=data.anual_publicacao?.edicao;
    check(valid(id)&&id>0&&payload?.edicao===id&&payload.corte===corte&&data.meta.corte===corte,
      'Conferir a edição e a data de corte dos complementos.');
  }
  // A unidade de cada linha e o respectivo universo acompanham os arquivos.
  const row=(year,label,n,d,unit='chegadas',median=null)=>[year,label,n,d,d?100*n/d:null,unit,median];
  function profile(ctx) {
    const {data,corte}=ctx,p=data.panorama_perfil,ref=data.meta.anual_r2?.pares;
    agreed(ctx,p);
    check(ref?.corte===corte&&ref.referencia===corte.replace(/^2026/,'2025')&&
      data.panorama_crescimento?.edicao===p.edicao&&data.panorama_crescimento.pareamento===data.meta.anual_r2.pares_execucao,
      'Rever o mapa e a equivalência dos períodos.');
    const groups={};
    for(const base of ['brasil','pares','controle']) {
      groups[base]=years.map((year,i)=>{
        const cells=p.linhas.filter(r=>r[0]===base&&r[1]===year);
        const byKm=km.map(()=>0);
        let total=0,missing=0;
        for(const r of cells) {
          check(r.length===13&&valid(r[3])&&r[3]<indexByBin.length&&r.slice(5).every(valid),
            'Conferir a distribuição de idades e distâncias.');
          const n=sum(r.slice(5));
          total+=n;
          missing+=r[12];
          byKm[indexByBin[r[3]]]+=n;
        }
        const events=sum(p.provas[base][i]);
        return {year,total,known:total-missing,missing,events,byKm};
      });
    }
    for(const [i,{year,total,events}] of groups.brasil.entries()) {
      const national=ref.calendario[year];
      check(total===national.participacoes&&events===national.com_concluintes,'Conciliar o perfil com o calendário nacional.');
      const pair=groups.pares[i],control=groups.controle[i];
      check(pair.events===ref.coorte_pareada.pares&&pair.total===ref.coorte_pareada['concluintes_'+year]&&
        control.events<=pair.events&&control.events===groups.controle[0].events&&control.total<=pair.known&&control.missing===0,
        'Rever os pares e o controle de cobertura completa.');
    }
    return groups;
  }

  function ages(ctx) {
    const {data,get,corte}=ctx,m=data.meta,p=data.panorama_perfil;
    const {brasil,pares,controle}=profile(ctx),total=brasil[1].total;
    check(m.idades_anual?.corte===corte&&(p.idades??m.idades_anual.execucao)===m.idades_anual.execucao&&
      m.geracoes_metodo==='proximidade_v2','Conferir as fontes e o método das gerações.');
    const series=(name,base=total)=>{
      const records=get(name).values;
      const counts=Object.fromEntries(records.map(r=>[r.label,r.count]));
      check(records.length===Object.keys(counts).length&&records.every(r=>valid(r.count)&&r.count<=total&&r.denominator===total)&&
        (base===null||sum(Object.values(counts))===base),'Reconciliar as contagens por idade e geração.');
      return counts;
    };
    const q=series('qualidade_idades_geral'),width=series('cobertura_idades_geral',null);
    const generation=series('geracao_criterio_2026_geral'),distribution=series('geracoes_2026_geral');
    const five=width['Faixas de 5 anos'],ten=width['Faixas de 10 anos'],estimated=generation['Faixa atribuída por proximidade'];
    const unknown=generation['Indeterminada ou ausente'];
    check(ten===brasil[1].known&&five<=ten&&q['Nascimento plausível']+q['Faixa da categoria']===ten&&
      q['Faixa ampla']+q['Sem idade informada']+q['Faixa inválida']===total-ten&&
      q['Nascimento plausível']===generation['Nascimento individual']&&valid(estimated)&&
      distribution['Geração indeterminada']+distribution['Sem idade informada']===unknown,
      'Rever a classificação das faixas e a aproximação de gerações.');
    series('idades_geral',ten);
    const [a,b]=pares;
    const lines=[...Object.entries({Brasil:brasil,'Mesmas provas':pares,'Pares com faixa completa':controle})
      .flatMap(([label,list])=>list.map(r=>row(r.year,label+' · '+number(r.events)+' provas',r.known,r.total))),
      ...Object.entries(q).map(([label,n])=>row(2026,'Origem · '+label,n,total)),
      row(2026,'Faixas de 5 anos',five,total),row(2026,'Faixas de 10 anos',ten,total),
      ...Object.entries(generation).map(([label,n])=>row(2026,'Geração · '+label,n,total))];
    return {lines,status:'ressalva',
      summary:`Cobertura por década em ${number(b.events)} pares, de ${pct(a.known,a.total)} para ${pct(b.known,b.total)}. Controle com ${number(controle[1].events)} pares completos.`,
      notes:[
        'Brasil, todos os gêneros. As linhas de Brasil, pares e controle usam faixas de dez anos. As três bases se sobrepõem. A decomposição por origem e geração abaixo vale para 2026.',
        `Nas mesmas provas, o saldo de ${change(b.total-a.total)} chegadas combina ${change(b.known-a.known)} com década identificada e ${change(b.missing-a.missing)} sem classificação. Uma mudança no preenchimento pode alterar os grupos de idade. Os totais agregados não identificam as pessoas que mudaram de grupo.`,
        'Usamos o nascimento até o dia da prova se a idade em 31/12 estiver entre 0 e 120 anos. Quando falta uma data plausível, a categoria precisa caber inteira na faixa. Uma categoria de 30 a 39 anos cabe na década, mas atravessa dois grupos de cinco anos.',
        `A geração foi aproximada em ${number(estimated)} chegadas (${pct(estimated,total)} do Brasil). Para uma faixa finita a partir de 14 anos que atravessa duas gerações, usamos a idade central, a menor no empate. As demais ambiguidades ficam indeterminadas. A categoria de menores de 14 anos tem linha própria. Atribuir geração não determina o ano de nascimento.`
      ]};
  }

  function median(map) {
    if (!map.size) return null;
    const values=[...map.values()].sort((a,b)=>a-b),mid=values.length/2;
    return (values[Math.floor(mid)]+values[Math.ceil(mid)-1])/200;
  }
  function prices(ctx) {
    const {data,eventos,corte}=ctx,p=data.precos_anual,e=data.meta.inscricoes,g=data.meta.inscricoes_geral;
    agreed(ctx,p);
    agreed(ctx,data.territorio);
    check(p.disponivel&&p.entrada===e.execucao&&p.geral===g.execucao&&e.inicio==='2026-01-01'&&g.inicio===e.inicio&&
      e.fim===corte&&g.fim===corte&&/^\d{4}-\d{2}-\d{2}$/.test(p.consulta)&&valid(e.divergencias_json)&&
      valid(p.opcoes)&&p.opcoes>=p.ofertas.length,
      'Conferir as fontes de entrada e categoria geral.');
    const agenda=new Set(p.agenda),entry=new Map(p.valores),general=new Map(),half=new Map();
    const events=eventos.filter(v=>agenda.has(v.id));
    for (const [id,cents,distance] of p.ofertas) {
      check(agenda.has(id)&&valid(cents)&&cents>1,'Conferir os mínimos das ofertas.');
      general.set(id,Math.min(cents,general.get(id)??Infinity));
      if (distance===21) half.set(id,Math.min(cents,half.get(id)??Infinity));
    }
    const n=agenda.size;
    check(n===p.agenda.length&&n===e.calendario&&n===g.calendario&&events.length===n&&new Set(events.map(r=>r.id)).size===n&&
      events.every(r=>r.ano===2026&&r.road&&valid(r.n))&&valid(p.meia)&&p.meia<=g.com_opcoes&&
      g.com_opcoes+g.sem_opcoes===n&&g.sem_geral_identificado+general.size===g.com_opcoes&&
      e.informadas+e.ausentes===n&&e.informadas===entry.size+e.simbolicas+e.negativas+e.zeradas&&
      entry.size===p.valores.length&&entry.size===e.analisadas&&general.size===g.analisadas&&
      [...entry].every(([id,cents])=>agenda.has(id)&&valid(cents)&&cents>1)&&
      (!entry.size||Math.abs(median(entry)-Number(e.mediana))<.0051)&&
      (!general.size||Math.abs(median(general)-Number(g.mediana))<.0051),'Conciliar a agenda, as faixas de preço e as medianas.');
    const both=events.filter(r=>entry.has(r.id)&&general.has(r.id)).length;
    const known=map=>events.filter(r=>r.n>0&&map.has(r.id)).length;
    const line=(label,count,base,price)=>row(2026,label,count,base,'provas',price);
    const lines=[
      line('Entrada informada no calendário',e.informadas,n),
      line('Entrada acima de R$ 0,01 no calendário',entry.size,n,median(entry)),
      line('Com opções no calendário',g.com_opcoes,n),
      line('Com opções e sem geral identificada',g.sem_geral_identificado,g.com_opcoes),
      line('Geral identificada no calendário',general.size,n,median(general)),
      line('Com os dois preços no calendário',both,n),
      line('Com porte entre as que têm entrada',known(entry),entry.size),
      line('Com porte entre as que têm geral',known(general),general.size),
      line('21 km exatos entre as que têm geral',half.size,general.size,median(half)),
      line('Menção excluída entre provas com opções',p.meia,g.com_opcoes)
    ];
    return {lines,status:p.meia?'revisao':'ressalva',
      summary:`Porte observado em ${number(known(general))} de ${number(general.size)} com preço geral. Menção a “meia maratona” entre opções excluídas em ${number(p.meia)} provas.`,
      notes:[
        `O calendário cobre provas de rua elegíveis ao ranking. Uma mesma prova pode entrar em várias linhas. A consulta de ${date(p.consulta)} identificou ${number(p.opcoes)} opções gerais. A mediana usa o menor preço elegível por prova. O porte exige chegadas registradas.`,
        `A entrada do cadastro pode incluir descontos. Em ${number(e.divergencias_json)} provas, o preço resumido difere do menor valor positivo nas opções capturadas. O preço geral exige oferta explícita para o público geral ou adulto.`,
        'A regra exclui preços até R$ 0,01, moeda incompatível, indisponibilidade explícita, descontos, públicos restritos, categorias infantis, exigência de alimentos, modalidades mistas e restrições não interpretadas. As medianas agregam kits e lotes distintos, sem adicionar taxas. O valor pago e o uso de cupons são desconhecidos.',
        `A classificação procura “meia” entre os sinais de desconto. ${p.meia?
          'Em '+number(p.meia)+' provas há pelo menos uma opção com “meia maratona” classificada como desconto ou restrição. As demais ofertas de cada prova podem continuar elegíveis. O total indica casos a verificar, sem comprovar erro em todas as opções.':
          'Nenhuma opção excluída por desconto ou restrição contém a expressão “meia maratona” nesta apuração.'}`,
        `O recorte de 21 km usa a distância exata da oferta, independentemente do nome da prova. ${half.size?'A mediana de '+real(median(half))+' considera '+number(half.size)+' provas com oferta geral de 21 km.':'Sem preço geral identificável para 21 km.'} O arquivo preserva mínimos e contagens. Os textos do cadastro podem mudar, por isso uma revisão dos anúncios precisa de nova conferência na fonte.`
      ]};
  }

  function accounts(ctx) {
    const b=ctx.data.comportamento_anual;
    agreed(ctx,b);
    const {brasil}=profile(ctx);
    check(b.anos.length===2&&/^\d{4}-\d{2}-\d{2}$/.test(b.consulta),'Conferir a consulta dos vínculos.');
    const lines=[],distances=km.map(()=>[]),annual=[];
    for(const [i,year] of years.entries()) {
      const a=b.anos.find(r=>r.ano===year);
      check(a&&a.chegadas===brasil[i].total&&[a.vinculadas,a.contas,a.participacoes,a.uf_informada,a.outra_uf,
        a.excluidas,a.chegadas_excluidas,...a.frequencia].every(valid)&&sum(a.frequencia)===a.contas&&
        a.contas<=a.participacoes&&a.participacoes<=a.vinculadas&&a.vinculadas<=a.chegadas-a.chegadas_excluidas&&
        a.outra_uf<=a.uf_informada&&a.uf_informada<=a.participacoes,'Rever a cobertura nacional dos vínculos.');
      annual.push(a);
      lines.push(row(year,'Brasil · vínculos',a.vinculadas,a.chegadas));
      for(const axis of ['distancia','uf','genero']) {
        const cells=b.cobertura.filter(r=>r.ano===year&&r.eixo===axis);
        check(new Set(cells.map(r=>r.grupo)).size===cells.length&&
          cells.every(r=>valid(r.chegadas)&&valid(r.vinculadas)&&r.vinculadas>=10&&r.vinculadas<=r.chegadas)&&
          sum(cells.map(r=>r.chegadas))===a.chegadas&&sum(cells.map(r=>r.vinculadas))===a.vinculadas,
          'Rever os totais dos vínculos por distância, UF ou gênero.');
        if(axis==='distancia') km.forEach((label,j)=>{
          const cell=cells.find(r=>r.grupo===label);
          check(cell?.chegadas===brasil[i].byKm[j],'Conferir as distâncias com o perfil nacional.');
          distances[j].push(row(year,label,cell.vinculadas,cell.chegadas));
        });
      }
    }
    const [first,last]=annual,r=b.retorno.find(v=>v.grupo==='todos');
    check(valid(last.sem_anterior)&&last.sem_anterior<=last.contas&&r?.pares===ctx.pares.length&&
      [r.base,r.voltaram,r.contas,r.recorrentes].every(valid)&&r.voltaram<=r.base&&r.base<=first.participacoes&&
      r.contas<=first.contas&&r.recorrentes<=r.voltaram&&r.recorrentes<=r.contas&&r.recorrentes<=last.contas-last.sem_anterior,
      'Verificar o universo de retorno e o mapa de pares.');
    lines.push(...distances.flat(),
      ...annual.map(a=>row(a.ano,'Fora da UF declarada',a.outra_uf,a.uf_informada,'participações com UF')),
      row(last.ano,'Sem vínculo no período anterior',last.sem_anterior,last.contas,'contas'),
      row(last.ano,'Retorno à mesma prova',r.voltaram,r.base,'presenças conta-prova'),
      row(last.ano,'Retorno a pelo menos uma prova',r.recorrentes,r.contas,'contas'));
    return {lines,status:'ressalva',
      summary:`A cobertura dos vínculos passou de ${pct(first.vinculadas,first.chegadas)} em 2025 para ${pct(last.vinculadas,last.chegadas)} em 2026, com ${number(last.contas)} contas neste último período.`,
      notes:[
        `Brasil, consulta de ${date(b.consulta)}. Cada linha de distância compara chegadas vinculadas a contas com e-mail verificado com todas as chegadas do mesmo grupo e ano. Usamos a parte inteira dos quilômetros de rua. Os grupos publicados exigem ao menos dez contas.`,
        `${annual.map(a=>number(a.chegadas_excluidas)+' chegadas em '+number(a.excluidas)+' provas de '+a.ano).join(' e ')} permanecem no denominador sem atribuição segura a contas. Os vínculos podem mudar depois da prova. A diferença de cobertura entre anos e distâncias limita a comparação e impede extrapolar o comportamento da amostra para o Brasil.`,
        `Uma participação reúne as chegadas de uma conta na mesma prova. Nos ${number(r.pares)} pares, o retorno compara presenças em 2025 com reencontros na edição de 2026. A última linha conta uma vez cada conta de 2025 que voltou a pelo menos uma dessas provas.`,
        'A falta de vínculo anterior não comprova estreia ou abandono. A UF declarada na consulta pode diferir do local de residência no dia da prova. Só entram nesse indicador participações com UF conhecida.'
      ]};
  }

  const checks=[
    ['Q05','Faixas de idade e gerações','idades-2','idades',ages],
    ['Q06','Elegibilidade dos preços','inscricoes-4','precos',prices],
    ['Q07','Cobertura das contas por distância','comportamento','vinculos',accounts]
  ];
  const files=new Map();
  function render(ctx) {
    files.clear();
    const {root,data,corte,ui:{esc,table,csv}}=ctx;
    return checks.map(([id,title,target,key,build])=>{
      if(!root.getElementById(target)) target=({Q05:'idades',Q06:'inscricoes',Q07:'perfil'})[id];
      const dest=root.getElementById(target)?.querySelector('.page-content');
      let result;
      try {
        result=build(ctx);
      } catch(error) {
        result={status:'revisao',summary:error instanceof RangeError?error.message:'Há campos ausentes ou incompatíveis nesta edição.'};
      }
      const {status,summary,lines,notes}=result;
      if(dest) {
        let body='';
        if(lines) {
          const pricesColumn=id==='Q06',edition=data.anual_publicacao.edicao;
          const headers=['Indicador','Ano','Unidade','Quantidade','Base','Parcela'];
          if(pricesColumn) headers.push('Mediana');
          const rows=lines.map(([year,label,n,d,,unit,v])=>[label,year,unit,number(n),number(d),pct(n,d),
            ...(pricesColumn?[v===null?'—':real(v)]:[])]);
          const note=s=>`<p class="cq-note">${esc(s)}</p>`;
          body=note(notes[0])+table(title+' · edição '+edition+' · corte em '+date(corte),headers,rows)+
            notes.slice(1).map(note).join('')+`<button type="button" class="cq-export" data-cqpc-csv="${id}">${title} · CSV ↓</button>`;
          const source=id==='Q07'?data.comportamento_anual.consulta:id==='Q06'?data.precos_anual.consulta:'';
          const exportRows=[['Edição','Corte','Consulta complementar','Ano','Indicador','Quantidade','Base','Parcela (%)','Unidade',
            ...(pricesColumn?['Mediana (R$)']:[])],...lines.map(line=>[edition,corte,source,...line.slice(0,pricesColumn?7:6)])];
          files.set(id,()=>csv(id.toLowerCase()+'-'+key+'-edicao-'+edition,exportRows));
        }
        dest.insertAdjacentHTML('beforeend',`<details class="cq-extra cq-panel"><summary><span class="cq-kicker">${id} · ${title}</span> ${esc(summary)}</summary>${body}</details>`);
      }
      return {id,title,status,summary,target};
    });
  }
  if(typeof module!=='undefined'&&module.exports) module.exports={ages,prices,accounts,render};
  else {
    window.QualidadePublicos=render;
    // O leitor serializa o fragmento, portanto o clique fica no elemento estável.
    document.getElementById('content').addEventListener('click',event=>{
      const button=event.target.closest('[data-cqpc-csv]');
      if(button) files.get(button.dataset.cqpcCsv)?.();
    });
  }
})();

