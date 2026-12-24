(function () {
  'use strict';
  const ages={'19':'Até 19 anos','20':'20–29','30':'30–39','40':'40–49','50':'50–59','60':'60–69','70+':'70+','50+':'50+','60+':'60+'};
  const ranges=['19','20','30','40','50','60','70+'];
  const older=['50+','60+','70+','50','60'];
  const bands=['other','5','other','10','other','21','other','other','42','other','out'];
  const sizes=['1 a 99','100 a 499','500 a 999','1.000 a 4.999','5.000 ou mais'];
  const bases={brasil:'Base nacional',pares:'Mesmas provas',controle:'Pares com faixa completa'};
  const sexes={F:'Feminino',M:'Masculino',X:'Fora de F/M'};
  const kmLabels={5:'5 km',10:'10 km',21:'21 km · meias',42:'42 km · maratonas',other:'Outras distâncias de rua',out:'Fora do recorte de rua'};
  const integer=n=>Number.isSafeInteger(n)&&n>=0;
  const ratio=(n,d)=>d?100*n/d:null;
  const diff=(a,b)=>a==null||b==null?null:b-a;
  const blank=()=>Array(8).fill(0);
  const sum=arr=>arr.reduce((s,x)=>s+x,0);
  const add=(a,b)=>{for(let i=0;i<8;i++) a[i]+=b[i];};
  const nAge=(counts,age)=>age==='50+'?counts[4]+counts[5]+counts[6]:
    age==='60+'?counts[5]+counts[6]:counts[ranges.indexOf(age)];
  const sizeOf=n=>String([100,500,1000,5000].filter(k=>n>=k).length);

  function prepare({eventos,pares,data,corte}) {
    const p=data.panorama_perfil,g=data.panorama_crescimento,edition=data.anual_publicacao?.edicao;
    if (!edition||p?.edicao!==edition||g?.edicao!==edition||corte!==p.corte||corte!==data.meta.corte||
        !p.idades||p.idades!==data.meta.idades_anual?.execucao||!g.pareamento||g.pareamento!==data.meta.anual_r2?.pares_execucao||
        !Array.isArray(p.publicos)||!p.publicos.length) return null;
    const index=new Map(),regions=new Set();
    for (const e of eventos) {
      if (!e.n) continue;
      if (index.has(e.id)||![2025,2026].includes(e.ano)) return null;
      const region=e.region||'Sem região';
      regions.add(region);
      index.set(e.id,{e,region,counts:blank(),female:0,cells:[],size:sizeOf(e.n),dist:new Set()});
    }
    for (const entry of p.publicos) {
      if (!Array.isArray(entry)||entry.length!==11) return null;
      const [id,bin,sex,...counts]=entry,r=index.get(id);
      if (!r||!integer(bin)||bin>=bands.length||!Object.hasOwn(sexes,sex)||!counts.every(integer)||
        r.cells.some(c=>c.bin===bin&&c.sex===sex)) return null;
      const n=sum(counts);
      if (sex==='F') r.female+=n;
      add(r.counts,counts);
      r.cells.push({bin,sex,km:bands[bin],counts});
      if (n) r.dist.add(bands[bin]);
    }
    const rows=Array.from(index.values()),pairs=[],control=[];
    if (rows.some(r=>r.e.n!==sum(r.counts)||r.e.f!==r.female)) return null;
    for (const [left,right] of pares) {
      const a=index.get(left.id),b=index.get(right.id);
      if (!a||!b||a.partner||b.partner||a.e.ano!==2025||b.e.ano!==2026||a.e.uf!==b.e.uf) return null;
      a.partner=b;b.partner=a;
      a.initial=b.initial=a.size;
      pairs.push(a,b);
      if (!a.counts[7]&&!b.counts[7]) control.push(a,b);
    }
    const samples={brasil:rows,pares:pairs,controle:control};
    if (p.provas) for (const [base,list] of Object.entries(samples)) {
      const tally=[sizes.map(()=>0),sizes.map(()=>0)];
      for (const r of list) tally[r.e.ano-2025][base==='brasil'?r.size:r.initial]++;
      if (tally.some((v,i)=>v.some((n,j)=>n!==p.provas[base]?.[i]?.[j]))) return null;
    }
    return {samples,regions:[...regions].sort(),edition,corte,cache:new Map()};
  }

  // A cobertura e o número de provas são calculados antes de escolher a faixa etária.
  function measure(model,{base='brasil',age='50+',sex='',region='',size='',km='',both=false}) {
    const key=[base,sex,region,size,km,both].join('|');
    let result=model.cache.get(key);
    if (!result) {
      result=[2025,2026].map(year=>({year,count:0,counts:blank()}));
      for (const r of model.samples[base]) {
        if (region&&r.region!==region||size!==''&&(base==='brasil'?r.size:r.initial)!==size) continue;
        if (km&&(!r.dist.has(km)||(both&&base!=='brasil'&&!r.partner.dist.has(km)))) continue;
        const target=result[r.e.ano-2025];
        if (!km&&!sex) {
          target.count++;
          add(target.counts,r.counts);
          continue;
        }
        let counted=false;
        for (const c of r.cells) {
          if ((sex&&sex!==c.sex)||(km&&km!==c.km)||!sum(c.counts)) continue;
          add(target.counts,c.counts);
          counted=true;
        }
        if (counted) target.count++;
      }
      model.cache.set(key,result);
    }
    return result.map(({year,count,counts})=>{
      const n=nAge(counts,age),total=sum(counts),known=total-counts[7];
      return {year,count,n,total,known,coverage:ratio(known,total),share:ratio(n,total),identified:ratio(n,known)};
    });
  }

  // A identidade é exata antes de arredondar. Peso médio × mudança da parcela
  // e parcela média × mudança do peso usam as mesmas provas nos dois períodos.
  function decompose(model,{age='50+',region='',size=''}) {
    const list=model.samples.controle.filter(r=>r.e.ano===2025&&(!region||region===r.region)&&
      (size===''||r.initial===size));
    const x=sum(list.map(r=>r.e.n)),y=sum(list.map(r=>r.partner.e.n));
    let up=0,down=0,equal=0;
    const rows=list.map(r=>{
      const a=r.e,b=r.partner.e,na=nAge(r.counts,age),nb=nAge(r.partner.counts,age);
      const p=ratio(na,a.n),q=ratio(nb,b.n),u=a.n/x,v=b.n/y;
      const sign=nb*a.n-na*b.n;
      if (sign>0) up++;else if(sign<0) down++;else equal++;
      return {a,b,na,nb,p,q,u,v,within:(u+v)*(q-p)/2,weight:(p+q)*(v-u)/2};
    });
    const first=ratio(sum(rows.map(r=>r.na)),x),last=ratio(sum(rows.map(r=>r.nb)),y);
    return {n:list.length,rows,first,last,change:diff(first,last),up,down,equal,
      within:x?sum(rows.map(r=>r.within)):null,weight:x?sum(rows.map(r=>r.weight)):null};
  }

  function generations(data,sex) {
    if(data.meta.geracoes_metodo!=='proximidade_v2'||!Array.isArray(data.comparacoes)) return null;
    const read=(serie,label)=>data.comparacoes.find(v=>v.serie===serie+'_'+sex&&v.categoria===label)?.atual;
    const alpha=read('geracoes_2026','Alfa'),z=read('geracoes_2026','Geração Z');
    const approx=read('geracao_criterio_2026','Faixa atribuída por proximidade');
    const change=read('alfa_z_variacao_pp','Versus 2025');
    const total=change?.denominador;
    if (!integer(total)||!total||change.valor==null||String(change.valor).trim()===''||
        [alpha,z,approx,change].some(v=>v?.denominador!==total||!integer(v.contagem)||v.contagem>total)||
        alpha.contagem+z.contagem!==change.contagem) return null;
    const delta=Number(change.valor),b=ratio(change.contagem,total),a=b-delta;
    if (!Number.isFinite(delta)||a<0||a>100) return null;
    return {a,b,delta,alpha:alpha.contagem,z:z.contagem,approx:approx.contagem,total};
  }
  if (typeof module!=='undefined'&&module.exports) {
    module.exports={prepare,measure,decompose,generations};
    return;
  }

  let model,source,ui,filters,files;
  const main=document.getElementById('content');
  const decimals=new Intl.NumberFormat('pt-BR',{minimumFractionDigits:2,maximumFractionDigits:2});
  const pct=n=>n==null?'—':decimals.format(n)+'%';
  const delta=(n,suffix='')=>n==null?'—':(n<0?'−':n>0?'+':'')+decimals.format(Math.abs(n))+suffix;
  const arrow=(a,b,fmt=ui.fmt)=>fmt(a)+' → '+fmt(b);
  const growth=(a,b)=>ratio(b.n-a.n,a.n);
  const totals=(a,b)=>[arrow(a.n,b.n),ui.signed(b.n-a.n),delta(growth(a,b),'%'),
    arrow(a.share,b.share,pct),delta(diff(a.share,b.share)),
    arrow(a.identified,b.identified,pct),delta(diff(a.identified,b.identified))];
  const columns=['Chegadas 2025 → 2026','Saldo','Variação','% do total','Δ p.p.','% com faixa¹','Δ p.p.¹'];
  const numbers=(a,b)=>[a.count,b.count,a.total,b.total,a.known,b.known,a.total-a.known,b.total-b.known,
    a.coverage,b.coverage,a.n,b.n,b.n-a.n,growth(a,b),a.share,b.share,diff(a.share,b.share),
    a.identified,b.identified,diff(a.identified,b.identified)];
  const headers=['Provas','Total','Com faixa','Sem faixa','Cobertura %','Chegadas da faixa']
    .flatMap(h=>[h+' 2025',h+' 2026']).concat(['Saldo','Variação %','% total 2025','% total 2026','Δ total p.p.',
      '% entre classificadas 2025','% entre classificadas 2026','Δ classificadas p.p.']);
  const denominators=()=>ui.note('¹ Participação entre as chegadas com faixa conhecida. O total inclui também as sem faixa. As variações em pontos percentuais (p.p.) usam valores antes do arredondamento. O traço indica taxa sem base de cálculo.');
  const baseInfo=()=>ui.note('A base nacional inclui todas as provas com chegadas. As mesmas provas são os pares vinculados da comparação anual. O último grupo exige faixa conhecida em todas as chegadas das duas edições, antes de qualquer filtro. É um subconjunto e pode ter outro perfil.');
  const stats=items=>`<div class="tt-metrics" aria-live="polite">${items.map(([x,y])=>ui.metric(x,y)).join('')}</div>`;
  const choices=(key,values,current)=>`<div class="tt-tabs">${Object.entries(values).map(([k,label])=>
    `<button type="button" data-pu-key="${key}" value="${k}" aria-pressed="${current===k}">${ui.esc(label)}</button>`).join('')}</div>`;
  const download=(key,label,rows)=>{
    files[key]=rows;
    return `<button type="button" data-pu-csv="${key}">${label} · CSV ↓</button>`;
  };
  const bars=(title,rows)=>{
    const scale=Math.max(0.01,...rows.map(([,n])=>Math.abs(n||0)));
    return `<figure><figcaption>${title}<span>Variação em p.p. · 2025 → 2026</span></figcaption>${rows.map(([label,n])=>
      `<div class="tt-delta"><span>${ui.esc(label)}</span><i aria-hidden="true"><u class="${n<0?'left':''}" style="width:${50*Math.abs(n||0)/scale}%"></u></i><strong>${delta(n)}</strong></div>`).join('')}</figure>`;
  };
  function overview() {
    const {base}=filters[0];
    const entries=Object.keys(bases).map(k=>[k,...measure(model,{base:k})]);
    const [a,b]=measure(model,{base});
    const group=age=>measure(model,{base,age});
    const full=entries[2],nat=entries[0];
    const split=(a,b)=>a.identified==null||b.identified==null?[null,null]:[
      (b.coverage-a.coverage)*(a.identified+b.identified)/200,
      (b.identified-a.identified)*(a.coverage+b.coverage)/200];
    const [coverage,profile]=split(a,b);
    const csv=[['Base','Faixa',...headers,'Cobertura p.p.','Perfil entre classificadas p.p.']];
    for (const k of Object.keys(bases)) for (const age of older) {
      const pair=measure(model,{base:k,age});
      csv.push([bases[k],ages[age],...numbers(...pair),...split(...pair)]);
    }
    return `<p class="tt-lead">No Brasil, as chegadas de pessoas com 50 anos ou mais passaram de <b>${ui.fmt(nat[1].n)} para ${ui.fmt(nat[2].n)}</b>.
      ${full[1].count?`Nos ${ui.fmt(full[1].count)} pares com faixa etária completa, passaram de <b>${ui.fmt(full[1].n)} para ${ui.fmt(full[2].n)}</b>.`:'Ainda não há pares com faixa completa.'}
      Cada chegada conta uma vez. Uma pessoa pode concluir várias provas.</p>
      ${ui.note(ui.period()+'. Compare as três bases abaixo. Elas se sobrepõem.')}
      ${choices('base',bases,base)}
      ${stats([[ui.fmt(b.n),'Chegadas 50+ em 2026'],[ui.signed(b.n-a.n),'Saldo 50+ desde 2025'],
        [pct(b.share),'50+ sobre o total em 2026'],[pct(b.identified),'50+ entre as classificadas em 2026']])}
      ${ui.table(bases[base]+' · faixas acumuladas e separadas',['Idade',...columns],
        older.map(age=>[ages[age],...totals(...group(age))]))}
      <p class="tt-read">Some apenas <b>50–59, 60–69 e 70+</b> para obter 50+. Quem tem 70 anos ou mais entra também em 60+ e 50+.</p>
      ${denominators()}
      <div class="tt-split">${bars('Participação no total',older.slice(0,3).map(age=>{
        const [x,y]=group(age);return [ages[age],diff(x.share,y.share)];
      }))}
      <div class="tt-comparison"><h3>Quanto muda com a cobertura?</h3>
      ${coverage==null?ui.note('Faltam chegadas classificadas em pelo menos um ano.') :
        `<p class="tt-read">A cobertura passou de <b>${pct(a.coverage)} para ${pct(b.coverage)}</b>. A parcela de 50+ no total variou <b>${delta(diff(a.share,b.share),' p.p.')}</b>.
        A mudança da cobertura responde por <b>${delta(coverage,' p.p.')}</b> na conta e a mudança do perfil entre as classificadas, por <b>${delta(profile,' p.p.')}</b>.</p>`}
      ${ui.note('A parcela no total é a cobertura multiplicada pela parcela entre classificadas. Para separar os dois termos, cada variação é multiplicada pela média do outro fator. A idade de quem ficou sem faixa continua desconhecida.')}</div></div>
      <details><summary>Comparar a cobertura de idade nas três bases</summary>
      ${ui.table('Cobertura por base · 2025 → 2026',['Base','Provas','Total de chegadas','Com faixa','Sem faixa','Cobertura'],
        entries.map(([k,x,y])=>[bases[k],arrow(x.count,y.count),arrow(x.total,y.total),arrow(x.known,y.known),
          arrow(x.total-x.known,y.total-y.known),arrow(x.coverage,y.coverage,pct)]))}</details>
      ${baseInfo()}
      <div class="tt-actions">${download('faixas','Três bases',csv)}<a href="#panorama-12">Cobertura no Panorama</a></div>`;
  }


  const initial=()=>[{base:'brasil'},{base:'controle',age:'50+',sex:'',km:'',region:'',size:'',both:false,axis:'km'},
    {age:'50+',region:'',size:''},{sex:'geral'}];
  const dimensions={km:'Distância',sex:'Gênero',region:'Região',size:'Porte'};
  const byAge=()=>[...older,'19','20','30','40'].map(key=>[key,ages[key]]);
  const regions=()=>model.regions.map(k=>[k,k]);
  const fields=(f,names)=>{
    const options={base:Object.entries(bases),age:byAge(),region:[['','Todas'],...regions()],
      size:[['','Todos'],...Object.entries(sizes)],sex:[['','Todos'],...Object.entries(sexes)],
      km:[['','Todas'],...Object.entries(kmLabels)]};
    const labels={...dimensions,age:'Faixa etária',base:'Base',size:f.base==='brasil'?'Porte em cada ano':'Porte em 2025'};
    return `<div class="tt-query">${names.map(k=>`<label>${labels[k]}<select data-pu-key="${k}">${
      options[k].map(([key,text])=>ui.option(key,text,f[k])).join('')}</select></label>`).join('')}</div>`;
  };
  const reset='<button type="button" data-pu-reset>Restaurar filtros</button>';
  const byDimension=(f,key)=>({region:regions(),size:Object.entries(sizes),sex:Object.entries(sexes),
    km:Object.entries(kmLabels)})[key].filter(([value])=>!f[key]||value===f[key]);
  function cross() {
    const f=filters[1],age=ages[f.age];
    const [a,b]=measure(model,f);
    const canMatch=f.base!=='brasil'&&['5','10','21','42'].includes(f.km);
    let offer='';
    if (canMatch) {
      const [x,y]=measure(model,{...f,both:false});
      const [m,n]=measure(model,{...f,both:true});
      offer=ui.note(`Nos ${f.km} km, o saldo de ${age} é <b>${ui.signed(y.n-x.n)}</b> ao incluir as provas que ganharam ou perderam essa distância. ${
        m.total&&n.total?`Ao exigir a distância nos dois anos, o saldo é <b>${ui.signed(n.n-m.n)}</b> e a participação passa de ${pct(m.share)} para ${pct(n.share)}.`:
        'Faltam chegadas para comparar esse recorte mantendo a distância nos dois anos.'}`);
    }
    const context=[bases[f.base],age,sexes[f.sex]||'Todos',f.region||'Todas',sizes[f.size]||'Todos',kmLabels[f.km]||'Todas',
      f.both?'Nos dois anos':'Em cada ano'];
    const rows=byDimension(f,f.axis).map(([key,label])=>[label,...measure(model,{...f,[f.axis]:key})]);
    const csv=[['Base','Idade','Gênero','Região','Porte','Distância','Oferta','Detalhe','Recorte',...headers],
      [...context,'Seleção','Total',...numbers(a,b)],
      ...rows.map(([label,x,y])=>[...context,dimensions[f.axis],label,...numbers(x,y)])];
    return `<p class="tt-lead">Cruze gênero, região, porte e distância para ver onde cada faixa ganhou chegadas e onde ganhou participação. Nos pares, selecione 5, 10, 21 ou 42 km para conferir o que muda ao exigir a distância nos dois anos.</p>
      ${fields(f,['base','age','sex','region','size','km'])}
      <div class="tt-actions pu-tools">${canMatch?`<label><input type="checkbox" data-pu-key="both" ${f.both?'checked':''}> Com ${f.km} km nos dois anos</label>`:''}${reset}</div>
      ${stats([[ui.fmt(a.n),age+' em 2025'],[ui.fmt(b.n),age+' em 2026'],[ui.signed(b.n-a.n),'Saldo de chegadas'],[delta(diff(a.share,b.share)),'Variação no total em p.p.']])}
      ${!a.total||!b.total?ui.note('Sem chegadas no recorte em '+(!a.total&&!b.total?'ambos os anos':!a.total?'2025':'2026')+'. A participação desse período fica indefinida.') :
        `<p class="tt-read">A parcela do grupo <b>${age}</b> passou de <b>${pct(a.share)} para ${pct(b.share)}</b> no total selecionado. ${
          a.known&&b.known?`Entre as chegadas com faixa, passou de <b>${pct(a.identified)} para ${pct(b.identified)}</b>.`:
          'Faltam idades classificadas para comparar os dois anos.'}</p>`}
      ${offer}
      ${ui.table('Base da seleção · '+ui.period(),['Ano','Provas','Chegadas','Com faixa','Sem faixa','Cobertura'],
        [a,b].map(x=>[x.year,ui.fmt(x.count),ui.fmt(x.total),ui.fmt(x.known),ui.fmt(x.total-x.known),pct(x.coverage)]))}
      ${choices('axis',dimensions,f.axis)}
      ${ui.table(age+' por '+dimensions[f.axis].toLocaleLowerCase('pt-BR')+' · 2025 → 2026',[dimensions[f.axis],'Provas',...columns,'Cobertura','Total de chegadas'],
        rows.map(([label,x,y])=>[label,arrow(x.count,y.count),...totals(x,y),arrow(x.coverage,y.coverage,pct),arrow(x.total,y.total)]))}
      ${denominators()}
      <details><summary>Quais provas e percursos entram nesta comparação?</summary>
        ${baseInfo()}
        <p>As linhas respeitam todos os filtros. A região é a da UF da prova e o porte usa as chegadas do evento inteiro. Cada prova com chegadas no recorte conta uma vez por ano e pode aparecer em mais de uma linha. Incluímos os registros fora de F/M no total.</p>
        <p>Nos 5, 10, 21 e 42 km de rua, vale do km indicado até antes do inteiro seguinte. Meias e maratonas seguem essas janelas, sem exigir certificação. As demais distâncias positivas de rua ficam em “Outras”. Fora da rua ou sem distância válida, a chegada entra no último grupo.</p>
        <p>Conferimos a presença da distância nas duas edições antes de filtrar gênero. A quantidade de provas do recorte ainda pode mudar se o gênero escolhido só tiver chegadas em um ano. Poucas provas podem concentrar o resultado.</p>
      </details>
      <div class="tt-actions">${download('recortes','Seleção e linhas',csv)}<a href="#meias">Meias</a><a href="#maratonas">Maratonas</a></div>`;
  }


  function composition() {
    const f=filters[2],d=decompose(model,f),age=ages[f.age];
    const all=d.rows;
    const more=all.filter(r=>r.nb>r.na),gain=more.filter(r=>r.nb*r.a.n>r.na*r.b.n);
    const csv=[['Idade','Região selecionada','Porte 2025','UF','Prova 2025','Nome 2025','Data 2025','Prova 2026',
      'Nome 2026','Data 2026','Total 2025','Total 2026','Faixa 2025','Faixa 2026','Saldo','% 2025','% 2026',
      'Δ p.p.','Peso % 2025','Peso % 2026','Dentro p.p.','Peso p.p.'],
      ...all.map(({a,b,na,nb,p,q,u,v,within,weight})=>[age,f.region||'Todas',sizes[sizeOf(a.n)],a.uf,a.id,a.nome,a.data,b.id,b.nome,b.data,
        a.n,b.n,na,nb,nb-na,p,q,q-p,u*100,v*100,within,weight])];
    const results=byAge().map(([key,label])=>[label,key===f.age?d:decompose(model,{...f,age:key})]);
    return `<p class="tt-lead">A parcela de uma faixa pode mudar dentro de cada prova. Também pode variar se as provas em que ela é mais frequente passam a concentrar mais chegadas.</p>
      ${fields(f,['age','region','size'])}
      ${ui.note('Somente provas com faixa conhecida em todas as chegadas dos dois anos. Cada par vale um voto na contagem abaixo. O cálculo da participação conjunta dá mais peso às provas com mais chegadas.')}
      ${stats([[ui.fmt(d.n),'Pares com faixa completa'],[ui.fmt(d.up),'Ganharam participação'],[ui.fmt(d.equal),'Mantiveram a parcela'],[ui.fmt(d.down),'Perderam participação']])}
      ${d.n?`<div class="tt-split"><figure>
        <figcaption>Parcela de ${age}<span>Variação em p.p. · 2025 → 2026</span></figcaption>
        ${window.VisuaisAnual.balance([['Dentro das provas',d.within],['Peso das provas',d.weight]],d.change,delta,'Variação conjunta')}</figure>
        <div class="tt-comparison"><h3>Volume e participação</h3>
          <p class="tt-read">Em <b>${ui.fmt(more.length)}</b> provas houve mais chegadas de ${age}. Destas, <b>${ui.fmt(gain.length)}</b> também tiveram aumento da parcela dessa faixa.</p>
          ${ui.note(`Juntas, as ${ui.fmt(d.n)} provas passaram de ${pct(d.first)} para ${pct(d.last)} de ${age}. O peso de cada prova é sua fração de todas as chegadas do conjunto selecionado.`)}
        </div></div>
        ${ui.table('Todas as faixas no mesmo conjunto de provas',['Idade','Ganharam','Iguais','Perderam','% em 2025 → 2026','Dentro (p.p.)','Peso (p.p.)','Δ p.p.'],
          results.map(([label,r])=>[label,ui.fmt(r.up),ui.fmt(r.equal),ui.fmt(r.down),arrow(r.first,r.last,pct),delta(r.within),delta(r.weight),delta(r.change)]))}
        <details><summary>Como separar a mudança dentro das provas da mudança de peso?</summary>
        <p>Em cada par, multiplicamos a variação da participação da faixa pelo peso médio da prova nos dois anos. Para o outro componente, multiplicamos a variação do peso pela participação média da faixa. Somamos as contribuições de todos os pares. Os dois componentes recompõem a variação conjunta antes do arredondamento.</p>
        <p>A cobertura integral de faixa se refere aos resultados disponíveis. O conjunto de distâncias pode mudar. A análise descreve a composição das chegadas e não identifica causas nem acompanha pessoas.</p></details>`:
        ui.note('Nenhuma prova com faixa completa nos dois anos para este recorte. Amplie a região ou o porte.')}
      <div class="tt-actions">${reset}${d.n?download('provas','Contribuição de cada prova',csv):''}</div>`;
  }

  function young() {
    const {sex}=filters[3],g=generations(source,sex);
    const selected={geral:'Geral',F:'Feminino',M:'Masculino'};
    const f={sex:sex==='geral'?'':sex};
    const lines=Object.keys(bases).flatMap(base=>['20','40','19'].map(age=>[base,age,...measure(model,{...f,age,base})]));
    const csv=[['Gênero','Base','Idade',...headers],...lines.map(([k,key,a,b])=>[selected[sex],bases[k],ages[key],...numbers(a,b)])];
    const control=lines.filter(([base])=>base==='controle');
    const [youth,adult]=control;
    const changeByAge=control.map(([,key,a,b])=>[ages[key],diff(a.share,b.share)]);
    const [,,nationalA,nationalB]=lines[0];
    const generationRows=[['Gênero','Total 2025','Total 2026','Alfa 2026','Z 2026','Alfa + Z 2026','% Alfa + Z 2025 (pela variação)',
      '% Alfa + Z 2026','Variação p.p.','Por proximidade em todas as gerações 2026','% por proximidade 2026']];
    if (g && g.total===lines[0][3].total) generationRows.push([selected[sex],lines[0][2].total,g.total,g.alpha,g.z,g.alpha+g.z,g.a,g.b,g.delta,g.approx,ratio(g.approx,g.total)]);
    return `<p class="tt-lead">Quem tem de 20 a 29 anos em 2026 pertence a um conjunto de anos de nascimento diferente do de 2025. Já a geração Z mantém os mesmos anos de nascimento e fica um ano mais velha.</p>
      ${choices('sex',selected,sex)}
      ${ui.note(`${ui.period()}. Os destaques abaixo usam os pares com faixa completa. Com o filtro atual, há ${ui.fmt(youth[2].count)} provas com chegadas em 2025 e ${ui.fmt(youth[3].count)} em 2026.`)}
      ${stats([youth,adult].flatMap(([,key,a,b])=>[[ui.signed(b.n-a.n),'Saldo de '+ages[key]+' anos'],[delta(diff(a.share,b.share)),'Variação de '+ages[key]+' em p.p.']]))}
      <div class="tt-split">
        ${bars('Nos pares com faixa completa',changeByAge)}
        <div class="tt-comparison"><h3>20–29 anos no Brasil</h3>
          <p class="tt-read">Na base nacional, o saldo foi de <b>${ui.signed(nationalB.n-nationalA.n)}</b> chegadas. A parcela no total variou <b>${delta(diff(nationalA.share,nationalB.share),' p.p.')}</b>.</p>
          ${ui.note('Compare com as mesmas provas. Mudanças na oferta de provas e na cobertura de idade podem alterar até o sinal do saldo.')}
        </div></div>
      ${ui.table('Idade ao fim de cada ano',['Idade e base',...columns,'Cobertura','Total de chegadas'],
        lines.map(([base,key,a,b])=>[ages[key]+' · '+bases[base],...totals(a,b),arrow(a.coverage,b.coverage,pct),arrow(a.total,b.total)]))}
      ${denominators()}
      <div class="tt-split"><div class="tt-comparison"><h3>Quem entra na faixa?</h3>
        <p class="tt-read">Nos 20–29 anos, saem os nascidos em 1996 e entram os de 2006. Nos 40–49, saem os de 1976 e entram os de 1986.</p>
        ${ui.note('Usamos a idade em 31 de dezembro. Se faltar nascimento válido, a categoria precisa caber inteira na faixa. Caso contrário, a chegada fica sem faixa. Esses saldos não medem estreantes ou abandono.')}
      </div><div class="tt-comparison"><h3>Alfa e Z no Brasil · ${selected[sex]}</h3>
        ${generationRows.length>1?`<p class="tt-read">Juntas, passaram de <b>${pct(g.a)} para ${pct(g.b)}</b> de todas as chegadas (${delta(g.delta,' p.p.')}). Em 2026 foram <b>${ui.fmt(g.alpha+g.z)}</b> de ${ui.fmt(g.total)}, com ${ui.fmt(g.alpha)} da Alfa e ${ui.fmt(g.z)} da Z.</p>
          ${ui.note(`O percentual conjunto de 2025 vem da variação publicada. A abertura por geração está disponível para 2026. Nesse ano, ${ui.fmt(g.approx)} chegadas (${pct(ratio(g.approx,g.total))} do total) foram classificadas por proximidade, considerando todas as gerações.`)}`:
          ui.note('Série nacional de gerações indisponível para esta seleção.')}</div></div>
      <p class="tt-read">A geração Z nasceu de 1997 a 2009 e passa de 16–28 para 17–29 anos. A Alfa começa em 2010. Com o mínimo de 14 anos, entram em 2026 os nascidos em 2012.</p>
      ${ui.note('Para gerações, uma categoria fechada que começa a partir dos 14 anos e cruza duas gerações pode ser atribuída pela idade central, escolhendo a menor no empate. A regra difere da usada nas faixas etárias. Os grupos se sobrepõem e não devem ser somados.')}
      <div class="tt-actions">${download('jovens','Idade nas três bases',csv)}
        ${generationRows.length>1?download('geracoes','Alfa e Z',generationRows):''}<a href="#geracoes-2">Método das gerações</a></div>`;
  }


  const pages=[
    ['Como evoluíram os públicos 50+, 60+ e 70+?','Evolução dos 50+, 60+ e 70+',overview],
    ['Onde cada faixa ganhou espaço?','Idade por gênero, região, porte e distância',cross],
    ['O que mudou dentro das provas?','Idade e peso das provas',composition],
    ['Como os jovens se comparam ao grupo de 40 a 49 anos?','Jovens, 40–49 e gerações',young]
  ];

  function update(el) {
    const panel=el.closest('[data-pu-panel]'),i=Number(panel.dataset.puPanel);
    const key=el.dataset.puKey;
    const query=!key?'[data-pu-reset]':`[data-pu-key="${key}"]`+(el.tagName==='BUTTON'?`[value="${el.value}"]`:'');
    if (!key) filters[i]=initial()[i];
    else {
      const f=filters[i];
      f[key]=el.type==='checkbox'?el.checked:el.value;
      if (i===1&&(f.base==='brasil'||!['5','10','21','42'].includes(f.km))) f.both=false;
    }
    const y=el.getBoundingClientRect().top;
    panel.innerHTML=pages[i][2]();
    const next=panel.querySelector(query);
    if (next) {
      next.focus({preventScroll:true});
      window.scrollBy({top:next.getBoundingClientRect().top-y,behavior:'instant'});
    }
  }
  main.addEventListener('change',e=>{
    if (e.target.matches('select[data-pu-key],input[data-pu-key]')) update(e.target);
  });
  main.addEventListener('click',e=>{
    const el=e.target.closest('button[data-pu-key],button[data-pu-reset],button[data-pu-csv]');
    if (!el) return;
    const key=el.dataset.puCsv;
    if (key) ui.csv('publicos-'+key+'-'+model.edition,files[key]);
    else update(el);
  });

  window.PublicosAnual=function(context) {
    const {root,section,data}=context;
    const target=root.getElementById('idades-2')||root.getElementById('idades');
    if (!target) return;
    ui=context.ui;
    if (source!==data||model?.edition!==data.anual_publicacao?.edicao||model?.corte!==context.corte) {
      source=data;
      model=prepare(context);
      filters=initial();
      files={};
    }
    if (!model) return;
    const template=document.createElement('template');
    template.innerHTML=pages.map(([title,,draw],i)=>section(i?'publicos-'+(i+1):'publicos','02',title,'',
      `<div data-pu-panel="${i}">${draw()}</div>`)).join('');
    Array.from(template.content.children).forEach((el,i)=>{
      el.classList.add('tt-geo','pub-study');
      el.dataset.label=pages[i][1];
    });
    target.after(template.content);
  };
})();
