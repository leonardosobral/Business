// O link contém identificadores da edição e opções públicas de quadros.
// Nunca copiar a query recebida, o nome da conta ou campos de digitação livre.
(function () {
  'use strict';
  const routes = {
    organizador:['Organizador','Qual porte buscar e quando realizar a próxima prova?',[
      'panorama-3','panorama-9','comparador','distancias-9','inscricoes-geral','calendario-7','impacto']],
    marca:['Marca esportiva','Em que públicos e distâncias vale concentrar a oferta?',[
      'panorama-13','panorama-15','publicos-2','geografia-4','distancias-2','comportamento-4']],
    patrocinador:['Patrocinador','Onde há volume, afinidade de público e espaço para crescer?',[
      'panorama','panorama-11','mulheres-3','organizadores-2','mercados','geografia-6','comportamento']],
    prefeitura:['Prefeitura','Como situar o calendário local na região?',[
      'mercados-4','geografia-9','mercados-2','geografia-8','calendario-7','impacto-4']],
    assessoria:['Assessoria esportiva','Como o perfil e a recorrência orientam a oferta de treinos?',[
      'idades','perfil','comportamento','comportamento-2','comportamento-3','comportamento-4','meias']],
    imprensa:['Imprensa','Como checar, ilustrar e citar um resultado?',[
      'resumo','metodologia','panorama','mapeamento','exportacoes','edicoes']]
  };
  const regions=['Centro-Oeste','Nordeste','Norte','Sudeste','Sul'];
  const states='AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO'.split(' ');
  const fmt=n=>Number.isFinite(n)?n.toLocaleString('pt-BR'):'—';
  const date=value=>value?.split('-').reverse().join('/')||'—';
  const available=(value,list)=>list.includes(value)?value:'';
  const routeKey=k=>Object.hasOwn(routes,k)?k:'';
  const delta=(value,prior)=>Number.isFinite(value)&&Number.isFinite(prior)
    ?(value===prior?'sem alteração':(value>prior?'+':'−')+fmt(Math.abs(value-prior))):'sem base comum';
  const fields=[['participacoes','Chegadas'],['cadastradas','Cadastradas'],['com_coleta','Com coleta'],['com_concluintes','Com chegadas'],['pares','Pares']];
  const sources=[['mapa','Pareamento'],['idade','Idades'],['maratonas','Maratonas'],['entrada','Entrada'],['geral','Geral']];
  function difference(row,prior,revisao=true) {
    if (!prior) return 'Primeira edição disponível no acervo.';
    const a={...row.base,pares:row.pares}, b={...prior.base,pares:prior.pares};
    const changes=fields.filter(([key])=>a[key]!==b[key]).map(([key,label])=>label+' '+delta(a[key],b[key]));
    const inputs=sources.filter(([k])=>row[k]!==prior[k]).map(([k,label])=>label+' '+(prior[k]??'—')+' → '+(row[k]??'—'));
    if (row.corte!==prior.corte) changes.unshift('corte de '+date(prior.corte)+' para '+date(row.corte));
    if (revisao) {
      if (row.correcao!==prior.correcao) changes.push('revisão R09 alterada');
      else if (row.nota!==prior.nota) changes.push('nota editorial alterada');
    }
    return 'Desde a edição '+prior.edicao+' · '+[changes.join(' · ')||'Mesmos volumes e cobertura', ...(revisao?inputs:[])].join(' · ')+'.';
  }
  function address(base,ed,hash,{local,rota,confronto,selecao,revisao}={}) {
    const result=new URL(base);
    result.username=result.password=result.search=result.hash='';
    const p=result.searchParams;
    p.set('ano','2026');
    if (revisao===true) p.set('revisao','1');
    if(ed) {
      p.set('edicao',ed.edicao);
      if(ed.pacote) p.set('pacote',ed.pacote);
    }
    if (available(local,[...states,...regions])) p.set('local',local);
    if (routeKey(rota)) p.set('rota',rota);
    if (/^(uf|cidade|porte|km)\.[A-Z0-9]{1,7}\.[A-Z0-9]{1,7}$/.test(confronto)) p.set('confronto',confronto);
    if (/^[A-Za-z0-9_-]{1,1400}$/.test(selecao||'')) p.set('selecao',selecao);
    if (/^[a-z][a-z0-9-]*$/.test(hash)) result.hash=hash;
    return result.href;
  }
  function encode(rows) {
    if (!rows.length) return '';
    const bytes=new TextEncoder().encode(JSON.stringify(rows));
    if(bytes.length>1050) return '';
    return btoa(String.fromCharCode(...bytes)).replaceAll('+','-').replaceAll('/','_').replace(/=+$/,'');
  }
  function decode(token) {
    if (!/^[A-Za-z0-9_-]{1,1400}$/.test(token||'')) return [];
    try {
      const bytes=Uint8Array.from(atob(token.replaceAll('-','+').replaceAll('_','/')),ch=>ch.charCodeAt(0));
      const items=JSON.parse(new TextDecoder().decode(bytes));
      if (Array.isArray(items)&&items.length<=40&&items.every(r=>Array.isArray(r)&&r.length===3&&r.every(s=>typeof s==='string'&&s.length<=180))) return items;
    } catch { /* o leitor avisa quando não consegue reaplicar um recorte */ }
    return [];
  }

  if(typeof module!=='undefined'&&module.exports) {
    module.exports={routes,address,encode,decode,difference};
    return;
  }

  const $=id=>document.getElementById(id);
  const main=$('content'), dialog=$('guia-painel'), tools=$('guia-ferramentas');
  const args=new URL(location.href).searchParams;
  const revisao=window.LeituraAnual?.revisao===true;
  const local=available(args.get('local'),[...states,...regions]);
  const uf=states.includes(local);
  const saved=decode(args.get('selecao'));
  const esc=window.EstudoData.escape;
  let route=routeKey(args.get('rota')), stops=[], live, cut, current, ready=false;
  const pinned=()=>live.estado==='fixada'?live:null;
  const sections=()=>[...main.querySelectorAll(':scope > section')];
  const section=id=>$(id)?.closest('#content > section');
  const label=page=>page.dataset.label||page.querySelector('h2').textContent.replace(/\.$/,'');
  const stamp=()=>`Edição ${live.edicao} · ${revisao?'pacote '+live.pacote+' · ':''}corte em ${date(cut)}`;
  const link=(target,text)=>`<a href="#${esc(target)}">${esc(text)}</a>`;
  function editions() {
    return `<div class="gd16"><div class="gd16-intro"><p>${pinned()?'Referência fixada':'Leitura automática'} · ${stamp()}. ${revisao?'Cada link abaixo fixa os dados e o pacote de quadros daquela publicação. Pacotes antigos podem ter menos análises. A apresentação do leitor continua evoluindo.':'Use o link fixo para citar os números de uma edição. Versões anteriores podem ter menos análises.'}</p>
      <a class="gd16-btn" href="${esc(address(location.href,null,'resumo',{revisao}))}">Abrir a mais recente ↗</a></div>
      <p>Compare o período e a cobertura antes de interpretar diferenças. ${revisao?'Os números das fontes identificam as apurações usadas em cada edição. ':''}Uma revisão pode alterar um resultado mesmo com o mesmo corte.</p>
      <div class="gd16-history">${live.edicoes.map((item,i,rows)=>{
        const here=item.edicao===live.edicao&&item.pacote===live.pacote;
        const values={...item.base,pares:item.pares};
        return `<article ${here?'aria-current="true"':''}>
          <div class="gd16-ed"><h3>Edição ${item.edicao} ${here?'<small>Em leitura</small>':''}</h3>
          <span>Consolidada em ${date(item.data)}${revisao?' · pacote '+item.pacote:''}${item.pacote>=8?' · com comparador':''} · 01/01 a ${date(item.corte)} · última prova com chegadas em ${date(item.base.ultima_prova)}</span></div>
          <dl>${fields.map(([key,name])=>`<div><dt>${name}</dt><dd>${fmt(values[key])}</dd></div>`).join('')}</dl>
          <p class="gd16-delta">${esc(difference(item,rows[i+1],revisao))}</p>
          ${revisao?`<p>${esc(item.nota||'Sem nota adicional nesta edição.')}</p>
          <p>Fontes · ${sources.map(([k,l])=>esc(l+' '+(item[k]??'—'))).join(' · ')}</p>`:''}
          <a class="gd16-btn" href="${esc(address(location.href,item,'resumo',{revisao}))}">Abrir edição ${item.edicao} fixada ↗</a>
          <button type="button" data-gd-cite="${i}">Copiar referência</button>
        </article>`;
      }).join('')}</div><p role="status" class="gd16-result"></p></div>`;
  }
  function render(root,{data,section:page}) {
    live=data.anual_publicacao;
    if (!live?.edicoes) return;
    cut=data.meta.corte;
    // Nas versões anteriores ao comparador, manter a indicação do destino
    // e explicar por que esse quadro ainda não pode ser aberto neste pacote.
    if(!root.getElementById('comparador')) {
      for(const a of root.querySelectorAll('a[href="#comparador"]')) {
        a.textContent='Provas semelhantes · veja as edições com comparador →';
        a.setAttribute('href','#edicoes');
      }
    }
    const template=document.createElement('template');
    template.innerHTML=page('edicoes','00','Histórico de edições.','O que mudou entre as consolidações e como citar uma versão específica.',editions());
    root.append(template.content);
    const cards=Object.entries(routes).map(([key,[name,question,list]])=>{
      const ids=list.filter(id=>root.getElementById(id));
      return `<article data-gd-route="${key}"><h3>${name}</h3><p>${question}</p>
        <ol>${ids.map(id=>`<li>${link(id,label(root.getElementById(id)))}</li>`).join('')}</ol>
        ${ids.length<list.length?'<p>Roteiro adaptado aos quadros desta edição.</p>':''}
        ${ids.length?`<a class="gd16-btn" href="#${ids[0]}">Começar roteiro →</a>`:''}</article>`;
    });
    template.innerHTML=page('roteiros','00','Roteiros de leitura.','Escolha a decisão que deseja apoiar. Cada parada tem atalhos para avançar, voltar e abrir o sumário.',
      `<div class="gd16"><div class="gd16-intro"><p>Use Ferramentas na barra para levar uma UF ou região aos quadros compatíveis e compartilhar o recorte.</p><button type="button" data-gd-open>Filtros e links</button></div>
      <div class="gd16-grid">${cards.join('')}</div></div>`);
    root.append(template.content);
  }

  // Reutiliza somente seletores enumerados pelo próprio quadro. A chave vem do
  // DOM e é comparada literalmente, nunca interpolada como seletor CSS.
  const attrs=['pc','rp','pg','cp','omKey','hxKey','puKey','bh','wm','dx','hm','tt','mk','cc','idFilter','prFilter','cq'];
  function field(el) {
    if(el.id==='region') return 'region';
    if(el.matches('.dr-select,.cal-select')) return 'lista';
    if(el.dataset.cpKm) return 'km.'+el.dataset.cpKm;
    const attr=attrs.find(k=>el.dataset[k]);
    return attr?attr+'.'+el.dataset[attr]:'';
  }
  function controls(page) {
    return [...page.querySelectorAll('select,input[type=checkbox]')].filter(el=>field(el)&&!el.disabled);
  }
  const place=page=>controls(page).find(el=>uf
    ?/\.(uf|cityUf)$/.test(field(el))||['tt.scope','mk.state'].includes(field(el))
    :/(^|\.)(region|regiao)$/.test(field(el)));
  const option=(el,v)=>[...el.options].some(o=>o.value===v&&!o.disabled);
  function set(el,v) {
    if(!el) return false;
    if(el.type==='checkbox') {
      if(!['0','1'].includes(v)) return false;
      if(el.checked===(v==='1')) return true;
      el.checked=v==='1';
    } else {
      if(el.value===v) return true;
      if(!option(el,v)) return false;
      el.value=v;
    }
    el.dispatchEvent(new Event('change',{bubbles:true}));
    return true;
  }
  // Alguns resultados estão na seção seguinte à dos filtros que os geram.
  function context(page) {
    const ids=[page.id];
    if (page.id.startsWith('comparador-')) ids.unshift('comparador');
    if (page.id.startsWith('impacto-')) ids.unshift('impacto');
    return ids.map(section).filter(Boolean);
  }
  function selection(page) {
    const list=[];
    for(const p of context(page)) {
      for (const el of controls(p)) {
        const key=field(el);
        if(key==='cp.extra'||(key.startsWith('km.')&&!el.checked&&!['5','10','21','42'].includes(el.dataset.cpKm))) continue;
        list.push([p.id,key,el.type==='checkbox'?Number(el.checked).toString():el.value]);
      }
      for(const b of p.querySelectorAll('[data-control][aria-pressed=true]')) list.push([p.id,'control.'+b.dataset.control,b.dataset.value]);
    }
    return list;
  }
  function restore(page) {
    if(!page||!saved.length) return false;
    const pages=context(page);
    return saved.every(([id,key,value])=>{
      const p=pages.find(x=>x.id===id);
      if(!p) return false;
      if(key.startsWith('control.')) return [...p.querySelectorAll('[data-control][aria-pressed=true]')]
        .some(b=>'control.'+b.dataset.control===key&&b.dataset.value===value);
      const elements=controls(p);
      const el=elements.find(e=>field(e)===key);
      if(!el&&key.startsWith('km.')&&value==='1') return set(elements.find(e=>field(e)==='cp.extra'),key.slice(3));
      return key!=='cp.extra'&&set(el,value);
    });
  }
  // O leitor compartilhado redesenha todas as seções ao trocar estes campos.
  // Inicializá-los antes do primeiro desenho evita recriar o livro no meio da restauração.
  function prepare({state}) {
    if(ready) return;
    if(local&&!uf) state.region=local;
    for (const [id,key,value] of saved) {
      if (id!==location.hash.slice(1)) continue;
      if(key==='region'&&id==='geografia-4'&&regions.includes(value)) state.region=value;
      if(/^control\.(age|generation|performance)$/.test(key)&&['F','M','geral'].includes(value)) state[key.slice(8)]=value;
    }
  }

  function placeLabel(page) {
    if(!local) return '';
    const el=context(page).map(place).find(Boolean);
    if(!el) return `${local} salvo · este quadro mantém a própria base.${page.id==='confronto'?' Escolha os dois lados separadamente.':''}`;
    if(el.value===local) return `${uf?'UF':'Região'} aplicada · ${local}`;
    if(!option(el,local)) return `${local} indisponível neste quadro · confira o recorte local.`;
    return `Recorte local · ${el.selectedOptions[0]?.textContent||'todos'} · ${local} salvo no guia`;
  }
  function refresh() {
    const pages=sections();
    stops=route?routes[route][2].filter(id=>section(id)):[];
    for (const card of main.querySelectorAll('[data-gd-route]'))
      card.classList.toggle('gd16-chosen',card.dataset.gdRoute===route);
    for (const page of pages) {
      const idx=stops.indexOf(page.id);
      const message=placeLabel(page);
      const parts=[];
      if(message) parts.push(`<button type="button" data-gd-open>${esc(message)} ↗</button>`);
      if(route&&(idx>=0||page.id==='roteiros')) {
        parts.push(link('roteiros',routes[route][0]+(idx>=0?` · ${idx+1} de ${stops.length}`:'')));
        if(idx>0) parts.push(link(stops[idx-1],'← Voltar'));
        parts.push(link(stops[idx+1]||'roteiros',idx===stops.length-1?'Ver roteiros':'Avançar →'),
          '<button type="button" data-index>Sumário</button><button type="button" data-gd-stop>Sair do roteiro</button>');
      }
      const bar=page.querySelector('.gd16-bar');
      if(!parts.length) {bar?.remove();continue;}
      const html=parts.join('');
      if(bar) bar.innerHTML=html;
      else page.querySelector('.chapter-heading')?.insertAdjacentHTML('afterend',
        `<nav class="gd16-bar" aria-label="Filtros e roteiro">${html}</nav>`);
    }
    tools.classList.toggle('gd16-active',!!(route||local));
    tools.querySelector('span').textContent=local||'Ferramentas';
  }
  function chooseRoute(key) {
    route=routeKey(key);
    const url=new URL(location.href);
    if(route) url.searchParams.set('rota',route);
    else url.searchParams.delete('rota');
    history.replaceState(history.state,'',url);
    refresh();
  }
  const citation=(item,target,url)=>`Road Runners. O Brasil que Corre · Provas 2026. ${target}. Edição ${item.edicao}, versão ${item.pacote}, dados até ${date(item.corte)}. ${url}`;
  async function copy(text,area) {
    try {
      await navigator.clipboard.writeText(text);
      area.textContent='Copiado.';
    } catch {
      area.innerHTML='<label>Selecione e copie o texto<textarea rows="4" readonly></textarea></label>';
      const input=area.querySelector('textarea');
      input.value=text;
      input.select();
    }
  }
  function open(page) {
    const id=page.id;
    const items=selection(page), token=encode(items);
    const options={local,rota:route,selecao:token,confronto:window.ConfrontoAnual?.selection()};
    const fixed=address(location.href,live,id,options);
    const latest=address(location.href,null,id,options);
    const dropdown=list=>list.map(n=>`<option ${n===local?'selected':''}>${n}</option>`).join('');
    dialog.innerHTML=`<div class="gd16"><div class="index-head"><h2 id="guia-titulo">Ferramentas</h2>
      <button type="button" aria-label="Fechar ferramentas" data-gd-close autofocus>×</button></div>
      <strong>${esc(label(page))}</strong><p>${pinned()?'Fixada':'Automática'} · ${stamp()}</p>
      <div class="gd16-field"><label>Levar um recorte para outros quadros
        <select id="guia-local"><option value="">Sem recorte comum</option>
        <optgroup label="Regiões">${dropdown(regions)}</optgroup><optgroup label="UFs">${dropdown(states)}</optgroup></select></label>
        <button type="button" id="guia-aplicar" class="gd16-btn">Aplicar</button></div>
      <p>${esc(placeLabel(page))} Aplicar reabre esta seção com o novo território nos filtros compatíveis e reinicia os demais seletores. O confronto mantém suas duas escolhas.</p>
      <a id="guia-limpar" href="${esc(address(location.href,pinned(),id,{revisao}))}">Restaurar seleção inicial e sair do roteiro</a>
      <h3>Compartilhar este quadro</h3>
      <p>O link fixo preserva os dados e os quadros da edição. O automático acompanha as próximas atualizações. Ambos exigem acesso ao estudo.</p>
      <p>${items.length&&!token?'Seleção extensa demais para o link. Os seletores locais ficarão de fora.':'Seguem os seletores do quadro, o recorte comum, o roteiro e o confronto.'} Buscas, simulações digitadas, abas e páginas de tabelas ficam de fora.</p>
      <div class="gd16-actions"><button type="button" data-gd-copy="fixed" class="gd16-btn">Copiar link fixo</button>
        <button type="button" data-gd-copy="latest">Copiar link automático</button>
        <button type="button" data-gd-copy="citation">Copiar referência</button></div>
      <p class="gd16-result" role="status"></p>
      <div class="gd16-actions">${link('roteiros',route?routes[route][0]:'Roteiros')}${link('confronto','Confronto')}${link('exportacoes','Exportações')}${link('edicoes','Edições')}</div></div>`;
    $('guia-limpar').onclick=event=>{
      // Com o mesmo endereço, a navegação por fragmento não reinicia os controles.
      if (event.currentTarget.search===location.search) {
        event.preventDefault();
        history.replaceState(history.state,'',event.currentTarget.href);
        location.reload();
      }
    };
    $('guia-aplicar').onclick=()=>{
      const url=address(location.href,pinned(),id,{...options,revisao,local:$('guia-local').value,selecao:''});
      if(location.href===url) location.reload();
      else location.assign(url);
    };
    const values={fixed,latest,citation:citation({...live,corte:cut},label(page),fixed)};
    dialog.querySelectorAll('[data-gd-copy]').forEach(b=>b.onclick=()=>copy(values[b.dataset.gdCopy],dialog.querySelector('.gd16-result')));
    dialog.showModal();
  }


  function mount({data},getPage) {
    if(!data.anual_publicacao?.edicoes) return;
    current=getPage;
    tools.disabled=false;
    if(ready) { refresh();return; }
    ready=true;
    const target=location.hash.slice(1);
    const page=target&&section(target);
    const warnings=[];
    if(args.has('local')&&!local) warnings.push('Território indisponível.');
    if(local) {
      for(const item of sections()) {
        const el=place(item);
        if(el&&el.id!=='region') set(el,local);
      }
    }
    if(args.has('confronto')&&!window.ConfrontoAnual?.restore(args.get('confronto')))
      warnings.push('Confronto indisponível nesta edição.');
    if(args.has('selecao')&&!restore(page))
      warnings.push('Alguns filtros não estão disponíveis nesta edição. Confira os seletores.');
    if(target&&!$(target)) warnings.push('Quadro indisponível nesta edição. Consulte o sumário.');
    refresh();
    if(warnings.length) {
      const first=page||$('resumo');
      first.querySelector('.chapter-heading').insertAdjacentHTML('afterend',`<p class="gd16-warning" role="status">${esc(warnings.join(' '))}</p>`);
    }
    // Muitos controles locais preservam o foco via requestAnimationFrame.
    // Voltar ao quadro citado depois de todos esses ajustes de altura.
    if(args.has('selecao')||local||args.has('confronto')||warnings.length)
      requestAnimationFrame(()=>{
        const anchor=$(target)||(warnings.length?$('resumo'):$('capa'));
        anchor.scrollIntoView({block:'start',behavior:'instant'});
        page?.focus({preventScroll:true});
      });
  }
  tools.onclick=()=>open(current()||$('resumo'));
  dialog.addEventListener('click',e=>{
    if(e.target.closest('[data-gd-close],a')) dialog.close();
  });
  main.addEventListener('click',e=>{
    const start=e.target.closest('[data-gd-route] a');
    if(start&&!e.ctrlKey&&!e.metaKey&&!e.shiftKey) chooseRoute(start.closest('article').dataset.gdRoute);
    if(e.target.closest('[data-gd-stop]')) chooseRoute('');
    if(e.target.closest('[data-gd-open]')) open(e.target.closest('section'));
    const button=e.target.closest('[data-gd-cite]');
    if(button) {
      const item=live.edicoes[button.dataset.gdCite];
      let result=button.parentElement.querySelector('.gd16-result');
      if(!result) {
        button.insertAdjacentHTML('afterend','<p class="gd16-result" role="status"></p>');
        result=button.nextElementSibling;
      }
      copy(citation(item,'Resumo executivo',address(location.href,item,'resumo')),result);
    }
  });
  // Recalcular o aviso se o leitor substituir filtros ou usar uma limpeza local.
  let scheduled=false;
  function afterInput(e) {
    if(!local||scheduled||!e.target.closest('button,select,input')) return;
    scheduled=true;
    queueMicrotask(()=>{scheduled=false;refresh();});
  }
  main.addEventListener('change',afterInput);
  main.addEventListener('click',afterInput);
  window.GuiaAnual={prepare,render,mount};
})();
