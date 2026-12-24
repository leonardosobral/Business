(function () {
  'use strict';
  const root=document.getElementById('content');
  const {escape:esc}=window.EstudoData;
  const axes={genero:'Gênero',distancia:'Distância',uf:'UF da prova'};
  const groups={
    todos:['Todas as provas comparáveis','Inclui as provas em que só foi possível observar vínculos em um dos anos.'],
    duas_bases:['Provas com vínculos nos dois anos','Exige pelo menos uma chegada vinculada na prova em cada ano, mesmo que sejam contas diferentes.'],
    mesmos_percursos:['Provas com os mesmos percursos','Restringe a comparação às provas que mantiveram as distâncias do mapa de percursos.'],
    ambos_anos:['Contas observadas nos dois anos','Considera apenas as contas que também aparecem em alguma prova em 2026. Esse filtro seleciona quem continuou visível na base.']
  };
  const bands=['1 prova','2 provas','3 a 5 provas','6 a 9 provas','10 ou mais'];
  const state={ano:'',eixo:'distancia',frequencia:'',grupo:'todos',progresso:''};
  let data;
  const num=n=>Number.isFinite(n)?n.toLocaleString('pt-BR'):'—';
  const rate=(n,d)=>d>0 && Number.isFinite(n)?100*n/d:null;
  function share(n,d,p=1) {
    const value=rate(n,d);
    return value==null?'—':value.toLocaleString('pt-BR',{minimumFractionDigits:p,maximumFractionDigits:p})+'%';
  }
  const date=s=>/^\d{4}-\d\d-\d\d$/.test(s)?s.split('-').reverse().join('/'):'—';
  const period=year=>date(year+data.corte.slice(4));
  const years=()=>Object.fromEntries(data.anos.map(a=>[a.ano,a.ano]));
  const selected=key=>data.anos.find(a=>String(a.ano)===state[key]);
  const unavailable='<p class="pc-note">A amostra disponível não permite calcular este indicador.</p>';
  const km='As distâncias de rua de 5, 10, 21 e 42 km incluem as frações até o próximo quilômetro inteiro. Assim, 21,1 km entra em 21 km.';
  const method='A cobertura varia entre anos e provas. A ausência de vínculo pode esconder outra participação.';
  function filter(key,label,options) {
    return `<label>${label}<select data-bh="${key}">${Object.entries(options).map(([id,name])=>
      `<option value="${esc(id)}"${state[key]===id?' selected':''}>${esc(String(name))}</option>`).join('')}</select></label>`;
  }
  const download=(key,title)=>`<button class="pc-save" type="button" data-bh-csv="${key}">${title} em CSV</button>`;
  const line=(label,value,detail='')=>`<div><span>${label}${detail?`<small>${detail}</small>`:''}</span><b>${value}</b></div>`;
  const big=(n,d,precision=1)=>`<strong class="pc-big">${share(n,d,precision)}</strong>`;
  function coverage() {
    const a=selected('ano');
    const rows=data.cobertura.filter(c=>c.ano===a.ano && c.eixo===state.eixo);
    if (state.eixo==='distancia') {
      const order=['5 km','10 km','21 km','42 km','Outras distâncias de rua','Fora do recorte de rua'];
      rows.sort((x,y)=>order.indexOf(x.grupo)-order.indexOf(y.grupo));
    }
    const other=data.anos.find(b=>b!==a);
    return `<div class="pc-grid">
      <div class="pc-copy">${big(a.vinculadas,a.chegadas,2)}
        <p>das chegadas até ${period(a.ano)} têm vínculo com uma conta. São <b>${num(a.vinculadas)}</b> de ${num(a.chegadas)} chegadas. Os resultados vinculados pertencem a <b>${num(a.contas)} contas</b>.</p>
        <p>Até ${period(other.ano)}, a cobertura foi de <b>${share(other.vinculadas,other.chegadas,2)}</b> (${num(other.vinculadas)} de ${num(other.chegadas)} chegadas).</p>
      </div>
      <figure><figcaption>Cobertura por ${axes[state.eixo].toLowerCase().replace('uf','UF')} <span>${a.ano} · ${num(a.provas)} provas com vínculo no ano</span></figcaption>
      ${rows.length?`<div class="pc-scroll bh-table" role="region" aria-label="Cobertura por grupo em ${a.ano}" tabindex="0"><table>
        <thead><tr><th scope="col">${axes[state.eixo]}</th><th scope="col">Chegadas</th><th scope="col">Vinculadas</th><th scope="col">Cobertura</th></tr></thead>
        <tbody>${rows.map(c=>`<tr><th scope="row">${esc(c.grupo)}</th><td>${num(c.chegadas)}</td><td>${num(c.vinculadas)}</td><td>${share(c.vinculadas,c.chegadas,2)}</td></tr>`).join('')}</tbody>
      </table></div>`:unavailable}
      </figure></div>
      ${a.uf_informada?`<p class="bh-highlight"><b>${share(a.outra_uf,a.uf_informada)}</b> das participações com UF identificada ocorreram fora do estado informado na conta (${num(a.outra_uf)} de ${num(a.uf_informada)}). A comparação usa o perfil na data da consulta. Ele pode ter mudado desde a prova e, por si só, não comprova viagem.</p>`:''}
      <p class="pc-note">Os próximos quadros descrevem apenas as contas vinculadas. Uma conta pode reunir várias chegadas. A consulta de ${date(data.consulta)} inclui vínculos feitos depois da prova, inclusive para resultados de anos anteriores. A diferença de cobertura entre anos impede interpretar uma queda nas contagens como perda de corredores.</p>
      <details class="pc-details"><summary>Como identificamos uma conta</summary>
      <p>Consideramos resultados oficiais homologados de concluintes ligados a contas com e-mail verificado. Excluímos associações contestadas. Não aproximamos grafias de nomes. A contagem aqui exige uma chegada elegível no Brasil no período de cada ano. O quadro de perfis da plataforma tem outro universo.</p>
      ${data.anos.filter(y=>y.excluidas).map(y=>`<p>Em ${y.ano}, ${num(y.excluidas)} provas passaram por revisões que impedem atribuir com segurança as chegadas a uma conta. Suas ${num(y.chegadas_excluidas)} chegadas continuam no total nacional e ficam fora das contagens de vínculos.</p>`).join('')}
      <p>Agrupamos UFs de menor cobertura e reunimos o gênero sem informação com o masculino para não expor grupos com menos de dez contas. ${km}</p></details>`;
  }
  function frequency() {
    const a=selected('frequencia');
    if (!a.contas || a.frequencia.length!==bands.length ||
        !a.frequencia.every(n=>Number.isSafeInteger(n)&&n>=0) || a.frequencia.reduce((s,n)=>s+n,0)!==a.contas) return unavailable;
    const repeated=a.contas-a.frequencia[0];
    return `<div class="pc-grid">
      <div class="pc-copy">${big(repeated,a.contas)}
        <p>das contas aparecem em pelo menos duas provas até ${period(a.ano)}. São <b>${num(repeated)} de ${num(a.contas)} contas</b>, com ${num(a.participacoes)} participações no conjunto da amostra.</p>
        ${a.com_intervalo && a.intervalo>0?`<p>Entre as ${num(a.com_intervalo)} contas com chegadas em dias diferentes, a mediana entre a primeira e a segunda data foi de <b>${num(a.intervalo)} dias</b>.</p>`:unavailable}
      </div>
      <figure><figcaption>Provas por conta <span>${a.ano} · contas e participação no total</span></figcaption>
        <div class="bh-composition" aria-hidden="true">${a.frequencia.map(n=>
          `<i style="width:${rate(n,a.contas)}%"></i>`).join('')}</div>
        <ul class="bh-key">${a.frequencia.map((n,i)=>
          `<li><span>${bands[i]}</span><small>${num(n)} contas</small><strong>${share(n,a.contas)}</strong></li>`).join('')}</ul>
      </figure></div>
      ${Number.isFinite(a.sem_anterior)?`<p class="bh-highlight"><b>${num(a.sem_anterior)} contas (${share(a.sem_anterior,a.contas)})</b> aparecem em 2026 sem chegada vinculada no período equivalente de 2025. Elas podem ter competido antes desse período ou ter resultados ainda sem vínculo. Por isso, não é possível classificá-las como estreantes.</p>`:''}
      <p class="pc-note">Cada conta entra em uma única faixa. Dois percursos na mesma edição contam como uma participação. Provas diferentes no mesmo dia contam separadamente, mas o intervalo exige duas datas distintas. ${method}</p>`;
  }
  function returns() {
    const r=data.retorno.find(r=>r.grupo===state.grupo);
    if (!r?.base) return unavailable;
    return `<div class="pc-grid">
      <div class="pc-copy">${big(r.voltaram,r.base)}
        <p>das participações vinculadas de 2025 tiveram retorno à mesma prova em 2026. Encontramos <b>${num(r.voltaram)} retornos</b> em ${num(r.base)} combinações de conta e prova.</p>
        <p>Contando cada conta uma única vez, <b>${num(r.recorrentes)} de ${num(r.contas)}</b> voltaram a pelo menos uma das provas em que apareceram no ano anterior (${share(r.recorrentes,r.contas)}).</p>
      </div>
      <figure><figcaption>O percurso de quem voltou <span>Até ${period(2026)} e a mesma data de 2025</span></figcaption>
        <div class="pc-ledger">
          ${line('Participações de 2025',num(r.base),`${num(r.pares_base)} de ${num(r.pares)} pares com vínculo na origem`)}
          ${line('Retornos em 2026',num(r.voltaram),`${num(r.pares_ambos)} pares com vínculos nos dois anos`)}
          ${line('Repetiram a distância',num(r.mesma),share(r.mesma,r.voltaram)+' dos retornos')}
          ${line('Sem distância igual identificada',num(r.voltaram-r.mesma),share(r.voltaram-r.mesma,r.voltaram)+' dos retornos')}
        </div>
      </figure></div>
      <p class="pc-note">${groups[r.grupo][1]} Os recortes se sobrepõem. Um retorno exige a mesma conta nas duas edições de um par do Panorama. Basta uma distância registrada igual, inclusive nas casas decimais, para contar a repetição. ${method} O indicador mede retorno observado e não permite estimar a fidelização de todo o público.</p>`;
  }
  function progress() {
    const p=state.progresso==='2026'?data.progressao_atual:data.progressao;
    if (!p?.base) return unavailable;
    const distances=data.cobertura.filter(c=>c.eixo==='distancia' && c.ano===+state.progresso);
    const five=distances.find(c=>c.grupo==='5 km'),full=distances.find(c=>c.grupo==='42 km');
    const outcomes=[['Outra chegada em qualquer distância',p.outra],['10 km de rua',p.dez],['Meia maratona',p.meia],['Maratona',p.maratona]];
    return `<div class="pc-grid">
      <div class="pc-copy">${big(p.outra,p.base)}
        <p>das <b>${num(p.base)} contas</b> com 5 km de rua na primeira data observada no ano voltaram a aparecer em até ${num(p.dias)} dias. São ${num(p.outra)} contas com outra chegada.</p>
        ${p.intervalo>0?`<p>Para quem voltou, o intervalo mediano até a próxima chegada foi de <b>${num(p.intervalo)} dias</b>.</p>`:unavailable}
      </div>
      <figure><figcaption>Distâncias nos ${num(p.dias)} dias seguintes <span>Percentual sobre as ${num(p.base)} contas iniciais</span></figcaption>
        <div class="bh-follow">${outcomes.map(([label,n])=>
          `<div><span>${label} <small>· ${num(n)}</small></span><strong>${share(n,p.base)}</strong>
            <i aria-hidden="true">${Number.isFinite(n)?`<b style="left:${rate(n,p.base)}%"></b>`:''}</i></div>`).join('')}</div>
        <div class="bh-scale" aria-hidden="true"><span>0%</span><span>50%</span><span>100%</span></div>
      </figure></div>
      ${five && full?`<p class="bh-highlight">Em ${state.progresso}, <b>${share(full.vinculadas,full.chegadas,2)}</b> das chegadas de 42 km e <b>${share(five.vinculadas,five.chegadas,2)}</b> das de 5 km têm vínculo. Essa diferença de cobertura limita o que podemos concluir sobre a mudança de distância no conjunto dos corredores.</p>`:''}
      <p class="pc-note">Incluímos primeiras datas entre ${date(p.inicio)} e ${date(p.fim)} para dar a todas as contas a mesma janela de acompanhamento, a partir do dia seguinte. A primeira chegada do ano pode ser de alguém experiente. A mesma conta pode aparecer em várias distâncias, em qualquer ordem. ${km} ${method}</p>`;
  }

  function rows(key) {
    const years=data.anos;
    if (key==='cobertura') return [
      ['Ano','Recorte','Grupo','Chegadas','Vinculadas','Cobertura (%)'],
      ...years.map(a=>[a.ano,'Brasil','Total',a.chegadas,a.vinculadas,rate(a.vinculadas,a.chegadas)]),
      ...data.cobertura.map(c=>[c.ano,axes[c.eixo],c.grupo,c.chegadas,c.vinculadas,rate(c.vinculadas,c.chegadas)])];
    if (key==='frequencia') return [
      ['Ano','Contas','Participações','Provas com vínculo','Provas apenas no denominador por revisão','Chegadas dessas provas',...bands,'Duas ou mais provas (%)','Contas com duas ou mais datas','Mediana entre as duas primeiras datas (dias)','Participações com UF identificada','Em outra UF','Fora do estado (%)','Sem chegada vinculada em igual período de 2025'],
      ...years.map(a=>[a.ano,a.contas,a.participacoes,a.provas,a.excluidas,a.chegadas_excluidas,...a.frequencia,rate(a.contas-a.frequencia[0],a.contas),a.com_intervalo,a.intervalo,a.uf_informada,a.outra_uf,rate(a.outra_uf,a.uf_informada),a.sem_anterior])];
    if (key==='retorno') return [
      ['Recorte','Pares','Com vínculo em 2025','Com vínculo nos dois anos','Contas × provas em 2025','Retornos em 2026','Retorno (%)','Mesma distância','Contas em 2025','Contas com retorno','Contas com retorno (%)'],
      ...data.retorno.map(r=>[groups[r.grupo][0],r.pares,r.pares_base,r.pares_ambos,r.base,r.voltaram,rate(r.voltaram,r.base),r.mesma,r.contas,r.recorrentes,rate(r.recorrentes,r.contas)])];
    return [
      ['Início','Fim de ingresso','Dias de observação','Contas com 5 km','Outra chegada','Outra chegada (%)','10 km','21 km','42 km','Mediana até a próxima chegada (dias)'],
      ...[data.progressao,data.progressao_atual].map(p=>[p.inicio,p.fim,p.dias,p.base,p.outra,rate(p.outra,p.base),p.dez,p.meia,p.maratona,p.intervalo])];
  }
  function save(key) {
    const cell=v=>{
      const text=Number.isFinite(v)?String(+v.toFixed(3)).replace('.',','):String(v??'').replace(/^(?=\s*[=+@-])/,"'");
      return '"'+text.replaceAll('"','""')+'"';
    };
    const csv=rows(key).map((r,i)=>[...(i?[data.edicao,data.corte]:['Edição','Corte']),...r].map(cell).join(';')).join('\r\n');
    const link=document.createElement('a');
    link.href=URL.createObjectURL(new Blob(['\uFEFF',csv],{type:'text/csv;charset=utf-8'}));
    link.download='contas-'+key+'-'+data.corte+'.csv';
    link.click();
    setTimeout(()=>URL.revokeObjectURL(link.href),1500);
  }
  const views={cobertura:coverage,frequencia:frequency,retorno:returns,progressao:progress};
  function page(key,label,title,filters,csv) {
    return {title,label,body:`<div class="pc-filters bh-filters">${filters}${download(key,csv)}</div>
      <div data-bh-view="${key}" aria-live="polite">${views[key]()}</div>`};
  }
  root.addEventListener('change',event=>{
    const key=event.target.dataset.bh;
    if (!Object.hasOwn(state,key)) return;
    const panel=event.target.closest('section').querySelector('[data-bh-view]');
    state[key]=event.target.value;
    panel.innerHTML=views[panel.dataset.bhView]();
  });
  root.addEventListener('click',event=>{
    const button=event.target.closest('[data-bh-csv]');
    if (button) save(button.dataset.bhCsv);
  });
  window.ComportamentoAnual={
    render(fragment,helpers) {
      const target=Array.from(fragment.querySelectorAll('section[id^="perfil"]')).at(-1) || fragment.getElementById('idades');
      data=helpers.data.comportamento_anual;
      if (!target || !data || data.corte!==helpers.data.meta.corte || data.edicao!==helpers.data.panorama_crescimento?.edicao) return;
      for (const key of ['ano','frequencia','progresso']) if (!selected(key)) state[key]='2026';
      const pages=[
        page('cobertura','Cobertura dos vínculos','Quantas chegadas têm <em>uma conta vinculada?</em>',
          filter('ano','Ano',years())+filter('eixo','Abrir por',axes),'Cobertura'),
        page('frequencia','Provas por conta','Quantas provas a mesma conta <em>registra no ano?</em>',
          filter('frequencia','Ano',years()),'Frequência'),
        page('retorno','Retorno à mesma prova','Quem voltou à mesma prova <em>no ano seguinte?</em>',
          filter('grupo','Recorte',Object.fromEntries(Object.entries(groups).map(([k,v])=>[k,v[0]]))),'Retornos'),
        page('progressao','Depois dos 5 km','Quais distâncias aparecem <em>depois dos 5 km?</em>',
          filter('progresso','Ano da primeira chegada observada',years()),'Distâncias')
      ];
      const template=document.createElement('template');
      template.innerHTML=pages.map((p,i)=>helpers.section(i?'comportamento-'+(i+1):'comportamento','02',p.title,'',p.body)).join('');
      Array.from(template.content.children).forEach((section,i)=>{
        section.classList.add('pc991','bh-sample');
        section.dataset.label=pages[i].label;
      });
      target.after(template.content);
    }
  };
})();
