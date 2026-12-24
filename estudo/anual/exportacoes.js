/* Guia · o arquivo local continua sendo produzido pelo próprio quadro. */
(function () {
  'use strict';
  const esc=value=>String(value??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
  const clean=value=>String(value||'').replace(/\s+/g,' ').trim();
  const norm=value=>clean(value).normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase();
  const unique=values=>[...new Set(values.filter(Boolean))].join(' · ');
  const shortDate=day=>day.split('-').reverse().join('/');
  function stamp(data) {
    const edition=data.anual_publicacao?.edicao??data.territorio?.edicao;
    return {edition,cut:data.meta.corte};
  }
  const signature=({edition,cut})=>'Edição '+edition+'   /   Corte em '+shortDate(cut);

  function dictionary(data,rows) {
    const bySeries=new Map();
    for (const r of rows) {
      if (!bySeries.has(r.series)) bySeries.set(r.series,[]);
      bySeries.get(r.series).push(r);
    }
    return data.series.map(s=>{
      const values=bySeries.get(s.id)||[];
      return [s.id,s.ressalva||unique(values.map(v=>v.note)),unique(values.map(v=>v.unit))||s.unidade,
        values.length,values.filter(v=>v.value!=null).length,unique(values.map(v=>v.baseLabel)),
        unique(values.map(v=>v.provenance)),unique(values.map(v=>v.label))];
    });
  }
  function fileRows(type,{data,dict,conclusions,items}) {
    const {edition,cut}=stamp(data);
    let columns,rows;
    if (type==='dicionario') {
      columns=['Indicador','Definição e limites','Unidades','Categorias','Com valor','Base','Fontes','Rótulos'];
      rows=dict;
    } else if (type==='resumo') {
      columns=['Conclusão','Valor','Base','Limite','Período','Confiança','Quadro'];
      rows=conclusions.map(c=>[c.titulo,c.valor,c.base,c.limite,c.periodo,c.confianca,c.alvo]);
    } else {
      columns=['Capítulo','Quadro','Arquivo','Formato','Tipo','Disponível','Âncora','Seleções do quadro'];
      rows=items.map(x=>[x.topic,x.title,x.label,x.format.toUpperCase(),x.kind,x.disabled?'Não':'Sim','#'+x.id,x.filters]);
    }
    return [['Edição','Corte',...columns],...rows.map(row=>[edition,cut,...row])];
  }
  function csv(rows) {
    const field=x=>{
      const s=String(x??'');
      const v=typeof x!=='number' && /^\s*[=+@-]/.test(s)?"'"+s:s;
      return '"'+v.replaceAll('"','""')+'"';
    };
    return '\uFEFF'+rows.map(row=>row.map(field).join(';')).join('\r\n')+'\r\n';
  }

  function scan(container) {
    const list=[];
    for (const section of container.querySelectorAll(':scope > section:not(#exportacoes)')) {
      const title=clean(section.querySelector('h2')?.textContent)||section.dataset.label;
      const topic=clean(section.querySelector('.section-number')?.firstChild?.textContent).replace(/^\d+\s*\/\s*/,'')||section.dataset.topic;
      const filters=unique([...section.querySelectorAll('select,button[aria-pressed="true"]')].map(input=>{
        if (input.tagName==='BUTTON') return clean(input.textContent);
        const selected=clean(input.selectedOptions[0]?.textContent);
        const label=clean(input.getAttribute('aria-label')||input.closest('label')?.firstChild?.nodeValue);
        return label&&selected ? label+' · '+selected : selected;
      }));
      for (const el of section.querySelectorAll('button,canvas[data-chart-rendered="true"]')) {
        const chart=el.tagName==='CANVAS';
        const key=Object.keys(el.dataset).find(k=>/export|save|file|csv|png/i.test(k));
        if (!chart&&!key) continue;
        const format=chart||/png/i.test(key)?'png':'csv';
        const card=el.closest('.chart-card');
        const cardTitle=clean(card?.querySelector('h3')?.textContent);
        const action=clean(el.getAttribute('aria-label')||el.textContent)
          .replace(/^(?:Exportar|Baixar)\s+/i,'').replace(/(?:\s+em)?\s+(?:CSV|PNG)?\s*↓?$/i,'');
        const label=cardTitle||(chart||/^(?:CSV|PNG|↓)?$/i.test(action)?title:action.replace(/↓$/,'').trim())||title;
        const kind=format==='png'?'Gráfico':key==='export'?'Série':'Complemento';
        list.push({id:section.id,topic,title,label,format,kind,filters,disabled:!!el.disabled,el,
          subtitle:clean(card?.querySelector('.chart-subtitle')?.textContent)});
      }
    }
    return list;
  }
  function matches(item,state) {
    return (!state.tema||state.tema===item.topic) && (!state.formato||state.formato===item.format) &&
      (!state.classe||state.classe===item.kind) &&
      (!state.busca||norm([item.topic,item.title,item.label,item.id,item.filters].join(' ')).includes(norm(state.busca)));
  }

  // Copiar só a configuração do gráfico. As funções de formatação e a camada
  // de rótulos originais são usadas também no desenho de alta resolução.
  function copy(value) {
    if (Array.isArray(value)) return value.map(copy);
    if (value && typeof value==='object') return Object.fromEntries(Object.entries(value)
      .filter(([k])=>!k.startsWith('$')&&!k.startsWith('_')).map(([k,v])=>[k,copy(v)]));
    return value;
  }
  function printConfig(chart) {
    const {type,data,options,plugins}=chart.config;
    const legend=type==='doughnut'||data.datasets.some(ds=>ds.label);
    const opts={responsive:false,maintainAspectRatio:false,devicePixelRatio:2,animation:false,
      events:[],locale:'pt-BR',color:'#fff',plugins:{tooltip:{enabled:false},
        legend:{display:legend,position:'bottom',labels:{color:'#f7f7f5',padding:20,boxWidth:18,
          font:{size:15,weight:600,family:'Manrope, Arial, sans-serif'}}}}};
    for (const field of ['cutout','layout','indexAxis','scales']) if (options[field]!=null) opts[field]=copy(options[field]);
    return {type,data:copy(data),options:opts,plugins:[...(plugins||[])]};
  }
  function plot(item,meta,Chart,createCanvas) {
    const source=Chart.getChart(item.el);
    if (!source) throw new Error('Gráfico indisponível');
    const config=printConfig(source);
    // A legenda externa das roscas contém o valor formatado de cada segmento.
    if (config.type==='doughnut') {
      const values=item.el.closest('.study-donut')?.querySelectorAll('.chart-legend strong');
      if (values?.length===config.data.labels.length) {
        config.data.labels=config.data.labels.map((label,i)=>label+' · '+clean(values[i].textContent));
      }
    }
    const horizontal=config.options.indexAxis==='y';
    const canvas=createCanvas(),image=createCanvas();
    canvas.width=1200;
    canvas.height=horizontal?Math.max(540,config.data.labels.length*66+118):630;
    let chart;
    try {
      chart=new Chart(canvas,config);
      image.width=canvas.width+160;
      image.height=canvas.height+490;
      const ctx=image.getContext('2d');
      ctx.fillStyle='#111111';
      ctx.fillRect(0,0,image.width,image.height);
      const text=(value,y,size,color,width=image.width-160,x=80)=>{
        ctx.fillStyle=color;
        ctx.font='700 '+size+'px Manrope, Arial, sans-serif';
        ctx.fillText(value,x,y,width);
      };
      text('ROAD RUNNERS    /    BUSINESS      •      ESTUDO ANUAL',105,36,'#f4b120',1280);
      text(signature(meta),105,34,'#ccc',1000,1480);
      text(item.label,225,72,'#fff');
      text(item.subtitle||item.title,305,37,'#ccc');
      ctx.drawImage(canvas,80,355);
      text(item.topic+'    /    '+item.title,image.height-59,32,'#ccc',2160);
      text('#'+item.id,image.height-59,28,'#f4b120',310,2180);
      return image;
    } finally {
      (chart||Chart.getChart(canvas))?.destroy();
    }
  }
  if (typeof module!=='undefined'&&module.exports) {
    module.exports={csv,fileRows,dictionary,matches,scan,printConfig,plot};
    return;
  }

  const main=document.getElementById('content');
  const empty=()=>({tema:'',formato:'',classe:'',busca:'',page:0});
  const perPage=12;
  let state=empty(),model,now,scheduled=false;
  function render(root,{data,section}) {
    const template=document.createElement('template');
    const content=`<p class="tt-lead">Baixe as séries do estudo ou leve para sua análise os recortes que você selecionou nos capítulos.</p>
      <p class="e16-source">${esc(signature(stamp(data)))}</p>
      <div data-e16-files></div>
      <div class="e16-heading"><h3>Arquivos dos quadros</h3><span data-e16-count></span></div>
      <p class="tt-note">Os arquivos usam a seleção vigente em cada quadro. Abra o quadro para mudar os filtros e volte aqui para baixar o resultado. A data de coleta pode variar entre fontes.</p>
      <div class="e16-controls">
        <label>Buscar arquivo<input type="search" data-e16="busca" placeholder="Ex. participação feminina" autocomplete="off" value="${esc(state.busca)}"></label>
        <label>Capítulo<select data-e16="tema"></select></label>
        <label>Tipo<select data-e16="classe"></select></label>
        <label>Formato<select data-e16="formato"></select></label>
        <button type="button" data-e16-acao="limpar">Limpar</button>
      </div>
      <div class="e16-heading"><span role="status" data-e16-info></span><button type="button" data-e16-acao="inventario">Inventário completo em CSV ↓</button></div>
      <div data-e16-list></div>
      <div class="e16-pages">
        <button type="button" data-e16-acao="anterior">← Anterior</button>
        <span data-e16-page></span>
        <button type="button" data-e16-acao="proxima">Próxima →</button>
      </div>
      <p data-e16-error role="alert"></p>`;
    template.innerHTML=section('exportacoes','00','Central de exportações','',content);
    const page=template.content.firstElementChild;
    page.classList.add('tt-geo','e16-page');
    page.dataset.label='Central de exportações';
    root.append(template.content);
  }
  function files() {
    const actions=[
      ['geral','Séries gerais',model.dict.length+' indicadores · '+model.total+' linhas. Os complementos ficam na lista abaixo.'],
      ['resumo','Resumo executivo',model.conclusions.length+' conclusões com base, período, limites e quadro de origem.'],
      ['dicionario','Dicionário de indicadores','Definição, unidades, categorias e fontes de cada série geral.']
    ];
    return actions.map(([key,title,text])=>`<div><h3>${title}</h3><p>${text}</p>
      <button type="button" data-e16-acao="${key}"${key==='resumo'&&!model.conclusions.length?' disabled':''}
        aria-label="Baixar ${title} em CSV">Baixar CSV ↓</button></div>`).join('');
  }
  const find=name=>now.querySelector('[data-e16-'+name+']');
  function options(name,title,values) {
    const select=now.querySelector(`[data-e16="${name}"]`);
    if (!values.includes(state[name])) state[name]='';
    select.innerHTML=`<option value="">${title}</option>`+values.map(v=>
      `<option value="${esc(v)}"${state[name]===v?' selected':''}>${esc(name==='formato'?v.toUpperCase():v)}</option>`).join('');
  }
  function list() {
    const selected=model.items.map((item,i)=>({item,i})).filter(({item})=>matches(item,state));
    const pages=Math.max(1,Math.ceil(selected.length/perPage));
    state.page=Math.max(0,Math.min(state.page,pages-1));
    const first=state.page*perPage,last=Math.min(first+perPage,selected.length);
    find('info').textContent=selected.length ? `${first+1} a ${last} de ${selected.length} arquivos` : 'Nenhum arquivo encontrado. Tente outro filtro.';
    find('list').innerHTML=selected.slice(first,last).map(({item:x,i})=>`<div class="e16-item">
      <div><small>${esc(x.topic)} · ${x.kind}</small><strong>${esc(x.label)}</strong>
        <a href="#${esc(x.id)}">${esc(x.title)} ↗</a>
        ${x.filters?`<span>Seleção no quadro · ${esc(x.filters)}</span>`:''}</div>
      <button type="button" data-e16-item="${i}" data-e16-tipo="${x.format}"${x.disabled?' disabled':''}
        aria-label="${esc(x.label)} em ${x.format.toUpperCase()}">${x.disabled?'Sem dados':x.format.toUpperCase()+' ↓'}</button>
    </div>`).join('');
    find('page').textContent=`${state.page+1} de ${pages}`;
    now.querySelector('[data-e16-acao="anterior"]').disabled=!state.page;
    now.querySelector('[data-e16-acao="proxima"]').disabled=state.page+1>=pages;
  }
  function refresh() {
    if (!model||!now?.isConnected) return;
    model.items=scan(main);
    const topics=[...new Set(model.items.map(item=>item.topic))];
    const png=model.items.filter(x=>x.format==='png').length;
    find('count').textContent=`${model.items.length-png} CSV  ·  ${png} PNG em alta resolução`;
    options('tema','Todos',topics);
    options('classe','Todos',['Série','Complemento','Gráfico']);
    options('formato','Todos',['csv','png']);
    list();
  }
  function mount({data,A,state:reader}) {
    now=document.getElementById('exportacoes');
    if (!now) return;
    if (model?.data!==data||model.source!==reader.source) {
      const rows=A.exportAll(data,reader.source);
      model={data,source:reader.source,dict:dictionary(data,rows),total:rows.length,
        conclusions:(window.AberturaAnual?.conclusoes(data)||[]).filter(c=>document.getElementById(c.alvo)),items:[]};
    }
    find('files').innerHTML=files();
    refresh();
  }


  function download(blob,name) {
    if (!blob) {find('error').textContent='Não foi possível gerar o arquivo.';return;}
    const {edition,cut}=stamp(model.data);
    const link=document.createElement('a'),url=URL.createObjectURL(blob);
    link.href=url;
    link.download=`anual-${cut}-edicao-${edition}-${name}`;
    document.body.append(link);
    try {link.click();}
    finally {link.remove();setTimeout(()=>URL.revokeObjectURL(url),30000);}
  }
  function local(index) {
    const item=model.items[index];
    if (!item||item.disabled) return;
    if (!item.el.isConnected) {
      refresh();
      find('error').textContent='A seleção mudou. Confira os arquivos atualizados.';
      return;
    }
    if (item.el.tagName==='BUTTON') return item.el.click();
    const image=plot(item,stamp(model.data),window.Chart,()=>document.createElement('canvas'));
    image.toBlob(blob=>download(blob,item.id+'-'+item.el.id+'.png'),'image/png');
  }
  function schedule() {
    if (scheduled) return;
    scheduled=true;
    queueMicrotask(()=>{scheduled=false;refresh();});
  }
  window.addEventListener('hashchange',()=>{if(location.hash==='#exportacoes') schedule();});
  document.addEventListener('cf16change',schedule);
  main.addEventListener('change',e=>{
    const field=e.target.dataset.e16;
    if (['tema','formato','classe'].includes(field)) {
      state[field]=e.target.value;
      state.page=0;
      list();
    } else if (!e.target.closest('#exportacoes')) schedule();
  });
  main.addEventListener('input',e=>{
    if (e.target.dataset.e16==='busca') {
      state.busca=e.target.value;
      state.page=0;
      list();
    }
  });
  main.addEventListener('click',e=>{
    const button=e.target.closest('button');
    if (!button||!model) return;
    if (!button.closest('#exportacoes')) {
      if (!Object.keys(button.dataset).some(key=>/export|save|file|csv|png/i.test(key))) schedule();
      return;
    }
    find('error').textContent='';
    const {e16Acao:key,e16Item:index}=button.dataset;
    if (index!=null) {
      try {local(Number(index));}
      catch {find('error').textContent='Não foi possível gerar o arquivo. Consulte o quadro de origem.';}
    } else if (key==='geral') document.getElementById('export-all').click();
    else if (['resumo','dicionario','inventario'].includes(key)) {
      if (key==='inventario') refresh();
      const rows=fileRows(key,model);
      download(new Blob([csv(rows)],{type:'text/csv;charset=utf-8'}),key+'.csv');
    } else if (key==='limpar') {
      state=empty();
      now.querySelector('[data-e16="busca"]').value='';
      refresh();
    } else if (key==='anterior'||key==='proxima') {
      state.page+=key==='anterior'?-1:1;
      list();
      find('info').scrollIntoView({block:'center'});
    }
  });

  window.ExportacoesAnual={render,mount,refresh,inventory:()=>model?.items||[]};
})();

