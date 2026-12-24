(function () {
  'use strict';
  // O mapa de percursos é da própria edição. Nunca completar uma versão antiga
  // com ranking, modalidade ou classificação observados depois do congelamento.
  const sum=(a,fn)=>a.reduce((s,x)=>s+fn(x),0);
  const whole=n=>Number.isSafeInteger(n)&&n>=0;
  const yes=v=>v?'Sim':'Não';
  const sizes=['1–99','100–499','500–999','1.000–4.999','5.000+'];
  const size=n=>sizes[[100,500,1000,5000].filter(x=>n>=x).length];
  const colors=['Mestre','Preta','Marrom','Vermelha','Azul','Amarela','Laranja','Branca'];
  // Limites em minutos da célula de desempenho. CNA usa teto exclusivo.
  const rules=[
    [5,5,[15,17,20,22,25,27,30],['Até 20min','20–25min','25–30min','30+min']],
    [10,10,[35,40,42,45,50,55,60],['Até 40min','40–50min','50–60min','60+min']],
    [21,21.1,[80,85,90,100,105,110,120],['Até 1:30','1:30–2:00','2:00–2:30','2:30+']],
    [42,42.2,[150,165,180,195,210,225,240],['Até 3:00','3:00–3:30','3:30–4:00','4:00–4:30','4:30+']]
  ];
  const clock=n=>Math.floor(n/60)+'h'+String(n%60).padStart(2,'0');
  const interval=(cuts,i)=>i===0?'Abaixo de '+clock(cuts[i]):i===cuts.length?'A partir de '+clock(cuts[i-1]):
    clock(cuts[i-1])+' a menos de '+clock(cuts[i]);
  // O leitor serializa o fragmento antes de montar a página. Delegar o clique
  // e renovar as funções a cada renderização para nunca baixar a edição anterior.
  const files=new Map();
  document.getElementById('content').addEventListener('click',event=>{
    const el=event.target.closest('[data-cq-provas-csv]');
    if (el) files.get(el.dataset.cqProvasCsv)?.();
  });

  const cases=[
    ['Q02','Rua e porte','porte','q02-rua-porte','Elegibilidade por prova'],
    ['Q03','Maratonas','maratonas-revisao','q03-maratonas','Cadastro e elegibilidade dos 42 km'],
    ['Q04','Tempos e faixas','faixas','q04-tempos-faixas','Critérios e contagens por faixa']
  ];
  function requireData(ok,why) {
    if (!ok) throw new RangeError(why);
  }

  function routes(data,eventos,year) {
    const {panorama_crescimento:g,territorio:t}=data;
    if (!g.escopo || !t.comparador) return null;
    const flags=new Map(),groups=new Map(),ids=new Set();
    for (const [kind,ranking,,list] of g.escopo) {
      if (typeof ranking!=='boolean'||!kind) return null;
      for (const id of list) {
        if (flags.has(id)) return null;
        flags.set(id,{kind,ranking});
      }
    }
    for (const [id,,km] of t.comparador) {
      if (groups.has(id)||!Array.isArray(km)||!km.length||
          !km.every(([k,n])=>Number.isFinite(k)&&k>0&&whole(n))||
          new Set(km.map(([k])=>k)).size!==km.length) return null;
      groups.set(id,km);
    }
    const rows=[];
    for (const e of eventos) {
      if (!flags.has(e.id)||ids.has(e.id)) return null;
      ids.add(e.id);
      if (e.ano!==year) continue;
      const km=groups.get(e.id)||[];
      if (sum(km,r=>r[1])!==e.n||!whole(e.n)) return null;
      groups.delete(e.id);
      rows.push({...flags.get(e.id),id:e.id,name:e.nome,uf:e.uf,date:e.data,n:e.n,km});
    }
    return flags.size===ids.size&&!groups.size&&rows.length?rows:null;
  }

  window.QualidadeProvas=function ({root,data,get,eventos,corte,ui}) {
    files.clear();
    const {esc,fmt,table,csv,signed}=ui;
    const {meta,anual_publicacao:publication,panorama_crescimento:g,territorio:t}=data;
    const edition=publication?.edicao,year=meta?.ano;
    const same=!!edition&&g?.edicao===edition&&t?.edicao===edition&&t?.corte===corte&&meta?.corte===corte&&
      g?.pareamento===Number(meta.anual_r2?.pares_execucao);
    const note=text=>'<p class="cq-note">'+text+'</p>';
    const available=new Set(data.series.map(s=>s.id));
    const values=id=>{
      requireData(available.has(id),'Falta a série '+id+' nesta edição.');
      const {values:rows}=get(id);
      requireData(rows.length&&rows.every(v=>whole(v.count)&&v.value!=null)&&new Set(rows.map(v=>v.label)).size===rows.length,
        'Há contagens ausentes ou categorias repetidas em '+id+'.');
      return rows;
    };
    function distribution(id,labels) {
      const list=values(id),total=sum(list,v=>v.count);
      requireData(total>0&&list.every(v=>v.denominator===total&&Math.abs(v.value-100*v.count/total)<=0.0001)&&
        (!labels||labels.length===list.length&&labels.every(label=>list.some(v=>v.label===label))),
        'As categorias, a soma ou os percentuais de '+id+' divergem da base informada.');
      return {list,total,source:list[0].provenance,at:label=>list.find(v=>v.label===label)?.count};
    }
    let map;
    const getMap=()=>map===undefined?(map=routes(data,eventos,year)):map;

    function road() {
      const p=meta.porte,distance=distribution('distancias_detalhe');
      const count=distribution('porte_provas',sizes),volume=distribution('porte_participacoes',sizes);
      requireData(p?.fim===corte&&count.total===p.provas&&volume.total===p.participacoes,
        'O corte ou os totais de Porte divergem das distribuições por faixa.');
      const diff=distance.total-volume.total,rows=getMap();
      const head=note('Distâncias conta chegadas em provas de rua com percurso positivo. Porte soma as chegadas da prova de rua inteira e exige ranking ativo ou sem exclusão explícita. Cadastros sem chegada ficam fora das faixas de porte.');
      if (!rows) return {status:'revisao',summary:fmt(diff)+' chegadas de diferença. Mapa por prova e percurso indisponível.',
        html:head+note('Esta edição permite comparar os totais, sem atribuir a diferença a uma prova.')};
      const street=rows.filter(e=>e.kind==='rua'),ranked=street.filter(e=>e.ranking),active=ranked.filter(e=>e.n);
      const excluded=street.filter(e=>!e.ranking&&e.n);
      const floors=new Map(distance.list.map(v=>[v.label,0]));
      for (const e of street) for (const [k,n] of e.km) {
        const label=Math.floor(k)+' km',key=floors.has(label)?label:'Outras';
        floors.set(key,(floors.get(key)||0)+n);
      }
      const ordered=active.map(e=>e.n).sort((a,b)=>b-a),N=ordered.length,top=Math.ceil(N/10);
      const bins=sizes.map(name=>{
        const list=active.filter(e=>size(e.n)===name);
        return [name,list.length,sum(list,e=>e.n),count.at(name),volume.at(name)];
      });
      const checks=[
        [distance.list.every(v=>floors.get(v.label)===v.count),'distâncias por quilômetro inteiro'],
        [sum(street,e=>e.n)===distance.total&&sum(excluded,e=>e.n)===diff,'chegadas de rua e diferenças'],
        [ranked.length===p.calendario&&N===count.total&&sum(active,e=>e.n)===volume.total,'cadastros e chegadas de Porte'],
        [bins.every(([,a,b,c,d])=>a===c&&b===d),'faixas de porte'],
        [top===p.maiores_provas&&sum(ordered.slice(0,top),n=>n)===p.maiores_participacoes&&
          (ordered[(N-1)>>1]+ordered[N>>1])/2===Number(p.mediana)&&Math.abs(volume.total/N-Number(p.media))<1e-6,'média, mediana e concentração']
      ];
      const issues=checks.filter(([ok])=>!ok).map(([,name])=>name);
      const split=e=>e.km.map(([k,n])=>String(k).replace('.',',')+' km · '+fmt(n)).join(' / ');
      const rowsForCsv=()=>[['Edição','Corte','Mapa','ID','Prova','UF','Data','Tipo','Ranking elegível','Chegadas em Distâncias','Chegadas em Porte','Fora de Porte','Porte','Motivo operacional','Percursos e chegadas'],
        ...street.map(e=>[edition,corte,g.pareamento,e.id,e.name,e.uf,e.date,e.kind,yes(e.ranking),e.n,e.ranking?e.n:0,e.ranking?0:e.n,
          e.ranking&&e.n?size(e.n):'',!e.ranking?'Ranking marcado como falso':!e.n?'Sem chegada':'Rua elegível com chegadas',split(e)])];
      const explanation=excluded.length?table('Fora do ranking com chegadas'+(excluded.length>10?' · primeiras dez':''),
        ['ID','Prova','UF','Percursos','Chegadas'],excluded.slice(0,10).map(e=>['#'+e.id,e.name,e.uf,split(e),fmt(e.n)]))+
        note('O cadastro marcou o ranking como falso. A justificativa administrativa não consta do mapa. O CSV inclui todos os cadastros de rua e a regra aplicada a cada ID.'):'';
      return {status:issues.length?'revisao':excluded.length?'ressalva':'conferido',
        summary:issues.length?'Divergência em '+issues.join(', ')+'.':fmt(distance.total)+' chegadas de rua, '+fmt(volume.total)+' em Porte e '+fmt(diff)+' fora do ranking.',
        html:head+note('Mapa '+esc(g.pareamento)+' · '+fmt(street.length)+' cadastros de rua, '+fmt(ranked.length)+' elegíveis ao ranking e '+fmt(N)+' destes com chegadas. Veja também <a href="#distancias">Distâncias</a>.')+
          explanation+table('Porte recalculado por ID',['Faixa','Provas no mapa','Chegadas no mapa','Provas em Porte','Chegadas em Porte'],
            bins.map(([label,...v])=>[label,...v.map(fmt)])),rowsForCsv};
    }

    function marathon() {
      const {maratonas_cadastro:c,maratonas:m,maratonas_revisao:r}=meta;
      const base=c?.linhas?.find(v=>v.ano===year);
      requireData(base&&[c.corte,base.corte,m?.corte,r?.corte].every(v=>v===corte)&&r.fonte_auditoria===c.execucao&&
        data.maratonas_panorama?.edicao===edition,'O cadastro, a revisão e o panorama não têm a mesma referência.');
      const audit=c.auditoria.filter(v=>v.ano===year),ids=new Map(audit.map(v=>[v.id_evento,v]));
      const cases=new Map(r.casos.map(v=>[v.id_evento,v])),flagged=audit.filter(v=>!v.cadastrado&&v.linhas_brutas);
      const raw=sum(audit,v=>v.elegiveis),f=m.floripa,top=values('maratonas_concluintes');
      const women=values('maratonas_feminino'),men=values('maratonas_masculino');
      const name=v=>v.nome_evento+' · '+v.data_final.slice(5).split('-').reverse().join('/');
      const issues=[];
      const check=(ok,label)=>{if(!ok)issues.push(label);};
      check(ids.size===audit.length&&audit.every(v=>whole(v.elegiveis)&&whole(v.linhas_brutas)&&v.elegiveis<=v.linhas_brutas)&&
        audit.filter(v=>v.cadastrado).length===base.cadastradas&&audit.filter(v=>v.linhas_brutas).length===base.coletadas_total&&
        audit.filter(v=>v.cadastrado&&v.linhas_brutas).length===base.cadastradas_coletadas&&
        audit.filter(v=>v.bloqueado).length===base.com_percurso_bloqueado&&audit.filter(v=>v.cadastrado&&v.elegiveis).length===base.cadastradas_elegiveis&&
        audit.filter(v=>v.elegiveis).length===base.elegiveis_total&&base.elegiveis_total===m.eventos&&raw===base.participacoes_elegiveis,'cadastro e coleta');
      check(flagged.length===r.total&&cases.size===r.total&&r.casos.length===r.total&&flagged.length===base.coletadas_sem_cadastro&&
        flagged.filter(v=>v.elegiveis).length===r.com_elegiveis&&r.com_elegiveis===base.elegiveis_sem_cadastro&&
        sum(flagged,v=>v.elegiveis)===r.linhas_por_regra&&sum(flagged,v=>v.linhas_brutas)===r.linhas_brutas&&
        flagged.every(v=>cases.get(v.id_evento)?.elegiveis===v.elegiveis&&cases.get(v.id_evento)?.linhas_brutas===v.linhas_brutas),'triagem por ID');
      // Na carga antiga, a referência oficial identifica Floripa pelo nome e pelo
      // total operacional. A substituição só vale com correspondência única.
      const matched=audit.filter(v=>f&&v.elegiveis===f.concluintes_operacionais&&
        (f.id_evento!=null?v.id_evento===f.id_evento:/\bFloripa\b/i.test(v.nome_evento)));
      const unique=matched.length===1&&whole(f.concluintes)&&f.concluintes>0;
      const adjusted=v=>unique&&v===matched[0]?f.concluintes:v.elegiveis;
      const ranked=audit.filter(v=>v.elegiveis).sort((a,b)=>adjusted(b)-adjusted(a)||a.id_evento-b.id_evento);
      const corrected=sum(ranked,adjusted);
      check(unique&&corrected===m.concluintes&&corrected===data.maratonas_panorama.perfil?.total,'substituição oficial ou total do especial');
      const leaders=ranked.slice(0,10);
      check(top.length===leaders.length&&women.length===top.length&&men.length===top.length&&
        sum(leaders,adjusted)===m.top10_concluintes&&leaders.every((v,i)=>{
          const row=top[i],w=women.find(x=>x.label===name(v)),h=men.find(x=>x.label===name(v));
          return row?.label===name(v)&&row.count===adjusted(v)&&w?.count+h?.count===row.count&&
            w.denominator===row.count&&h.denominator===row.count;
        }),'classificação das maiores por data, prova e volume');
      const map=getMap(),band=distribution('distancias_detalhe').at('42 km');
      let bridge='',national;
      if (map) {
        national=new Map();
        let all=0,range=0;
        for (const e of map) if (e.kind==='rua') for (const [k,n] of e.km) {
          if (k<42||k>=43) continue;
          all+=n;
          if (k>42.2) continue;
          range+=n;
          if (e.ranking) national.set(e.id,(national.get(e.id)||0)+n);
        }
        const before=sum([...national.values()],n=>n);
        check(all===band&&[...national.keys()].every(id=>ids.has(id))&&audit.every(v=>v.elegiveis<=(national.get(v.id_evento)||0)),'percursos do mapa');
        const changed=audit.filter(v=>v.elegiveis!==(national.get(v.id_evento)||0));
        bridge=table('Dos percursos de rua à base de desempenho',['Recorte','Chegadas','Variação'],
          [['De 42 a menos de 43 km',fmt(all),'—'],['De 42 a 42,2 km',fmt(range),signed(range-all)],
            ['Com ranking elegível',fmt(before),signed(before-range)],['Com os filtros do especial',fmt(raw),signed(raw-before)],
            ['Após a substituição oficial',unique?fmt(corrected):'A conferir',unique?signed(corrected-raw):'—']])+
          note('Em '+fmt(changed.length)+' provas, o volume entre 42 e 42,2 km muda com os filtros de tempo positivo, indicação de deficiência e modalidade. A edição não separa a contribuição individual de cada filtro.');
      } else bridge=note('Sem mapa completo por percurso, a conferência começa no cadastro de 42 a 42,2 km.');
      const adjustment=unique?note('Floripa #'+esc(matched[0].id_evento)+' · '+fmt(f.concluintes_operacionais)+' na seleção operacional e '+fmt(f.concluintes)+
        ' em geral e elite na RaceTag (execução '+esc(f.execucao)+'). A substituição entra uma vez no especial. Não se reaplica a Ritmo ou CNA.'):
        note('Falta uma correspondência única para o ajuste de Floripa. O CSV deixa o valor ajustado em aberto.');
      const rowsForCsv=()=>[['Edição','Corte','Cadastro','Especial','ID','Prova','Data','Percurso cadastrado','Percurso bloqueado','Linhas brutas','Rua e ranking 42 a 42,2 km','Elegíveis','Diferença após filtros','Ajuste oficial','Após ajuste','Posição por volume','Situação da triagem'],
        ...audit.map(v=>{const n=national?(national.get(v.id_evento)||0):null;
          return [edition,corte,c.execucao,m.execucao,v.id_evento,v.nome_evento,v.data_final,yes(v.cadastrado),yes(v.bloqueado),v.linhas_brutas,
            n,v.elegiveis,n==null?'':v.elegiveis-n,unique?adjusted(v)-v.elegiveis:'',unique?adjusted(v):'',
            unique&&v.elegiveis?ranked.indexOf(v)+1:'',cases.get(v.id_evento)?.situacao||''];})];
      return {status:issues.length||r.total?'revisao':'ressalva',
        summary:issues.length?'Rever '+issues.join(', ')+'.':fmt(raw)+' chegadas elegíveis e '+fmt(corrected)+' após Floripa, com '+fmt(r.total)+' casos na triagem.',
        html:bridge+adjustment+note('Cadastro '+esc(c.execucao)+' · '+fmt(base.cadastradas)+' provas com percurso cadastrado, '+fmt(base.cadastradas_elegiveis)+
          ' com chegadas elegíveis. Outras '+fmt(r.com_elegiveis)+' sem percurso cadastrado já contribuem com '+fmt(r.linhas_por_regra)+' chegadas. A triagem não acrescenta essas linhas ao total.')+
          note('Especial '+esc(m.execucao)+' · '+fmt(ranked.length)+' provas. A distância informada não comprova o terreno nem a conclusão individual. Reprocessar a classificação por modalidade, separar equipes e revalidar Foz do Iguaçu antes de fechar o ano. A manutenção posterior fica fora desta edição.')+
          table('Maiores provas por chegadas após o ajuste',['Prova','ID','Posição','Recalculado','No quadro'],
            leaders.map((v,i)=>[v.nome_evento,'#'+v.id_evento,i+1,unique?fmt(adjusted(v)):'—',fmt(top.find(x=>x.label===name(v))?.count)])),rowsForCsv};
    }

    function performance() {
      const map=getMap(),dist=distribution('distancias_detalhe'),issues=[];
      const views=rules.map(([km,max,cuts,labels])=>{
        const [overall,f,m]=['geral','F','M'].map(key=>distribution('performance_'+km+'k_'+key,labels));
        const color=distribution('cna_'+km+'k',colors);
        const unknown=overall.total-f.total-m.total;
        const floor=dist.at(km+' km');
        let road=0,street=0,trail=0,other=0,base=null;
        if (map) {
          for (const e of map) for (const [k,n] of e.km) {
            if (k<km||k>=km+1) continue;
            if (e.kind==='rua'&&(km>10||k===km)) road+=n;
            if (k>max||!e.ranking) continue;
            if (e.kind==='rua') street+=n;
            else if (e.kind==='trail') trail+=n;
            else other+=n;
          }
          base=street+trail+other;
        }
        if (!whole(floor)||overall.total>floor||unknown<0||labels.some(l=>overall.at(l)<f.at(l)+m.at(l))||
            !overall.source||[f,m,color].some(s=>s.source!==overall.source)||
            (map&&(overall.total>road||floor<road||color.total>base))) issues.push(km+' km');
        return {km,max,cuts,labels,overall,f,m,color,unknown,floor,road,street,trail,other,base};
      });
      const lines=views.map(v=>[v.km+' km',fmt(v.floor),map?fmt(v.road):'—',fmt(v.overall.total),fmt(v.base),fmt(v.color.total),signed(v.color.total-v.overall.total)]);
      const breakdown=map?table('Base CNA antes do filtro de tempo e da marcação de deficiência',
        ['Percurso','Rua','Trail','Outros códigos','Base','Base menos CNA'],
        views.map(v=>[v.km+' km',fmt(v.street),fmt(v.trail),fmt(v.other),fmt(v.base),fmt(v.base-v.color.total)])):
        note('Sem o mapa detalhado, esta edição não permite separar o efeito do percurso e do tipo de prova.');
      const boundaries=table('Limites de tempo na consulta CNA',['Faixa',...views.map(v=>v.km+' km')],
        colors.map((name,i)=>[name,...views.map(v=>interval(v.cuts,i))]));
      const rowsForCsv=()=>[['Edição','Corte','Km','Série','Faixa','Intervalo CNA','Contagem','Denominador','Distâncias','Rua no percurso de Ritmo','Ritmo','Ritmo F','Ritmo M','Ritmo fora de F/M','Rua CNA antes dos filtros','Trail CNA antes dos filtros','Outros códigos CNA antes dos filtros','Base CNA antes dos filtros','CNA','Fonte'],
        ...views.flatMap(v=>[['Ritmo',v.overall],['Ritmo F',v.f],['Ritmo M',v.m],['CNA',v.color]].flatMap(([key,s])=>
          s.list.map(row=>[edition,corte,v.km,key,row.label,key==='CNA'?interval(v.cuts,colors.indexOf(row.label)):'',row.count,row.denominator,v.floor,
            map?v.road:null,v.overall.total,v.f.total,v.m.total,v.unknown,map?v.street:null,map?v.trail:null,map?v.other:null,v.base,v.color.total,row.provenance])))];
      const last=views.at(-1);
      return {status:'revisao',summary:issues.length?'Conferir contagens e fontes em '+issues.join(', ')+'.':
        'Nos 42 km, '+fmt(last.overall.total)+' chegadas em Ritmo e '+fmt(last.color.total)+' em CNA, com critérios distintos.',
        html:note('Distâncias agrupa pelo quilômetro inteiro. Ritmo usa rua, sem filtro de ranking ou deficiência. Exige 5 e 10 km exatos, de 21 a menos de 22 km ou de 42 a menos de 43 km. O total geral inclui registros sem indicação F ou M.')+
          table('Da chegada ao tempo classificado',['Faixa','Distâncias','Rua no percurso de Ritmo','Ritmo','Base CNA','CNA','CNA menos Ritmo'],lines)+
          note('A consulta CNA admite outros terrenos. Exige ranking sem exclusão explícita, 5 ou 10 km exatos, 21 a 21,1 km ou 42 a 42,2 km, com extremos incluídos. Só entram registros marcados como sem deficiência. A marcação ausente também fica de fora.')+
          breakdown+note('As duas consultas exigem tempo líquido registrado positivo (tempo_total), sem substituir pelo bruto. A diferença entre a base e CNA reúne efeitos de tempo e elegibilidade. Não mede o número de pessoas com deficiência.')+
          boundaries+note('Em Ritmo o limite superior entra na faixa. Na CNA, o limite abre a faixa seguinte. Uma marca de 4h exatas nos 42 km entra em até 4h em Ritmo e na Branca em CNA. A tabela reproduz a regra do estudo. A confirmação externa e a revisão das modalidades e revezamentos exigem as classificações individuais.')+
          note('Fontes por distância · '+views.map(v=>v.km+' km — '+esc(v.overall.source)).join(' · ')+'.'),rowsForCsv};
    }

    return cases.map(([id,title,target,file,label],i)=>{
      const block=root.getElementById(target)?.querySelector('.page-content');
      let result;
      try {
        requireData(same,'A edição ou o corte das fontes diverge. Conferência suspensa.');
        result=[road,marathon,performance][i]();
      } catch (error) {
        result={status:'revisao',summary:error instanceof RangeError?error.message:'Há campos ausentes ou incompatíveis nesta edição.'};
      }
      const {status,summary,html='',rowsForCsv}=result;
      if (block) {
        block.insertAdjacentHTML('beforeend','<details class="cq-extra cq-panel"><summary><span class="cq-kicker">'+id+' · '+title+'</span> '+esc(summary)+'</summary>'+
          html+(rowsForCsv?'<button class="cq-export" type="button" data-cq-provas-csv="'+file+'">'+label+' · CSV ↓</button>':'')+'</details>');
        if (rowsForCsv) files.set(file,()=>csv(file,rowsForCsv()));
      }
      return {id,title,status,summary,target};
    });
  };
})();
