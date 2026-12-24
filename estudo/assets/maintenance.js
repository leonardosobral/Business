(() => {
'use strict';
const levels=['BLOQUEIO','REVISÃO','COBERTURA'];
const labels=['Bloqueios','Revisão','Cobertura'];
const coverage=[
 ['a01','País informado',['a01','a02']],
 ['g01','Cidade informada',['g01','g03']],
 ['g02','UF válida',['g02']],
 ['o01','Organizador informado',['o01','o02']],
 ['o03','Organizador padronizado no BI',['o01','o02','o03','o04']],
 ['i01','Categoria com faixa preenchida',['i01','i02','i03','i04','i05','i06','i07','i08','i09','c01','c02']],
 ['i11','Idade em faixas de 5 anos',['i11','i10']],
 ['i10','Idade em faixas de 10 anos',['i10','i03','i05','i06','i08','i09','c01','c02']]
];
const states=new WeakMap();
const yes=v=>v===true || v===1 || v==='1' || v==='true';
const qty=v=>Number(v).toLocaleString('pt-BR');
const date=v=>/^\d{4}-\d\d-\d\d$/.test(v)?v.split('-').reverse().join('/'):v;
const text=v=>v==null?'—':typeof v==='object'?JSON.stringify(v):String(v);
const normalize=v=>String(v).normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase();
function el(tag,cls='',value){
 const n=document.createElement(tag);
 if(cls)n.className=cls;
 if(value!==undefined)n.textContent=value;
 return n;
}
function button(label,action,cls='',name=''){
 const b=el('button',cls,label);b.type='button';
 if(name)b.setAttribute('aria-label',name);
 b.addEventListener('click',action);
 return b;
}
function coverageButton(code,name,entry,active,select){
 const rule=entry?.rule,check=entry?.check;
 const total=Number(rule?.universo),done=Number(rule?.atendidos);
 const known=/^[1-9]\d*$/.test(rule?.universo) && /^\d+$/.test(rule?.atendidos) &&
  Number.isSafeInteger(total) && Number.isSafeInteger(done) && done<=total;
 const warning=!known?'Sem dados':!active?'Desatualizado':!yes(check.frozen)?'Sem congelar':'';
 const complete=!warning && done===total;
 const rounded=Math.round(1000*done/total);
 const value=!known?'—':done===total?'100%':rounded===1000?'>99,9%':done>0 && !rounded?'<0,1%':qty(rounded/10)+'%';
 const ratio=known?qty(done)+' / '+qty(total):'—';
 const status=warning || (complete?'Completo':'Pendente');
 const b=button('',select,'mnt-coverage-row',name+' · '+status+' · '+ratio+' · '+value+'. Ver regras relacionadas');
 b.dataset.filter=code;
 b.title=rule?.corte?status+' até '+date(rule.corte)+' · Ver regras relacionadas':status;
 const mark=el('span','mnt-check'+(complete?' mnt-checked':''));
 mark.setAttribute('aria-hidden','true');
 const title=el('span','mnt-check-name',name);
 if(warning)title.append(el('small','',warning));
 b.append(mark,title,el('span','mnt-ratio',ratio),el('strong',complete?'mnt-good':'',value));
 return b;
}
function readRun(run,cell){
 if(run.status!=='ok' || yes(run.truncated) || String(run.cell_id)!==String(cell.id) ||
    Number(run.cell_version)!==Number(cell.version) || run.sql_text.trim()!==cell.content.trim())
  throw new Error(run.error_message || 'Resultado incompleto ou SQL diferente da célula atual. Confira a execução.');
 const {rows}=StudyData.parse(run.result_json);
 const counts=new Map();
 if(!rows?.length || rows.length!==Number(run.row_count))throw new Error('Resultado sem indicadores completos.');
 for(const r of rows){
  if(!r.codigo || !r.regra || !levels.includes(r.nivel) || !['provas','resultados'].includes(r.unidade) || !r.acao ||
     !/^\d{4}-\d\d-\d\d$/.test(r.corte) || !/^\d+$/.test(r.total) ||
     !(r.impacto===null || /^\d+$/.test(r.impacto)) || !/^[1-9]\d*$/.test(r.lote) ||
     !Array.isArray(r.itens) || r.itens.some(i=>!i || typeof i!=='object' || Array.isArray(i)))
    throw new Error('Confira as colunas da verificação antes de congelar.');
  const signature=JSON.stringify([r.regra,r.nivel,r.unidade,r.total,r.impacto,r.acao,r.corte,r.universo,r.atendidos]);
  const count=counts.get(r.codigo)||{signature,batches:new Set(),items:0};
  if(count.signature!==signature || count.batches.has(Number(r.lote)))throw new Error('Lotes repetidos ou inconsistentes.');
  count.batches.add(Number(r.lote));
  count.items+=r.unidade==='provas'?r.itens.length:r.itens.reduce((n,i)=>n+Number(i.afetados),0);
  counts.set(r.codigo,count);
 }
 for(const r of rows){
  const count=counts.get(r.codigo);
  if(Number(r.lote)>count.batches.size || Number(r.total)!==count.items)throw new Error('Confira os lotes e o detalhamento da consulta.');
 }
 return rows;
}
async function freeze(api,run,cell){
 const rows=readRun(run,cell);
 const result=await api('freeze',{id:run.id,title:'Manutenção · '+date(rows[0].corte)+' · '+cell.source_key.slice(9).replaceAll('-',' '),
  note:'Conferência interna da base em '+date(rows[0].corte)+'. Célula '+cell.id+', revisão '+cell.version+'. A aprovação editorial é separada.'});
 if(!yes(result.frozen))throw new Error('Não foi possível confirmar o congelamento.');
}
function download(items,columns,rule,runId){
 const csv=StudyData.csv(JSON.stringify({columns,rows:items}));
 const url=URL.createObjectURL(new Blob(['\uFEFF'+csv],{type:'text/csv;charset=utf-8'}));
 const a=el('a');a.href=url;a.download='manutencao-'+String(rule.codigo).replace(/[^a-z0-9_-]/gi,'-')+'-'+runId+'.csv';
 a.click();setTimeout(()=>URL.revokeObjectURL(url),1000);
}
function detail(container,items,rule,runId){
 const columns=[...new Set(items.flatMap(i=>Object.keys(i)))];
 const first=['id_evento','prova','nome_evento','data','data_final','cidade','uf','estado','afetados','conclusoes','categoria'];
 columns.sort((a,b)=>(first.includes(a)?first.indexOf(a):first.length)-(first.includes(b)?first.indexOf(b):first.length));
 const tools=el('div','mnt-tools'),search=el('input');
 search.type='search';search.placeholder='Buscar na lista';search.setAttribute('aria-label','Buscar nos detalhes de '+rule.regra);
 const csv=button('Exportar lista completa em CSV',()=>download(items,columns,rule,runId));
 tools.append(search,csv);
 const wrap=el('div','mnt-scroll'),table=el('table'),head=table.createTHead().insertRow(),body=table.createTBody();
 wrap.tabIndex=0;wrap.setAttribute('role','region');wrap.setAttribute('aria-label','Detalhamento de '+rule.regra);
 columns.forEach(key=>{const th=el('th','',key.replaceAll('_',' '));th.scope='col';head.append(th);});
 wrap.append(table);
 const pager=el('div','mnt-tools'),label=el('span','mnt-muted');
 label.setAttribute('aria-live','polite');
 let page=0,filtered=items;
 const prev=button('Anterior',()=>{page--;draw();}),next=button('Próxima',()=>{page++;draw();});
 pager.append(label,prev,next);container.replaceChildren(tools,wrap,pager);
 function draw(){
  const start=page*25,end=Math.min(start+25,filtered.length);
  body.replaceChildren();
  for(const item of filtered.slice(start,end)){
   const row=body.insertRow();
   for(const key of columns){
    const td=row.insertCell(),val=item[key];
    if(key==='id_evento' && /^[1-9]\d{0,9}$/.test(val)){
     const a=el('a','','#'+val+' ↗');a.href='/eventos/?id_evento='+val+'&sessao=dados';a.target='_blank';a.rel='noopener';
     a.setAttribute('aria-label','Abrir evento '+val+' em nova aba');td.append(a);
    }else td.textContent=text(val);
   }
  }
  label.textContent=filtered.length?qty(start+1)+'–'+qty(end)+' de '+qty(filtered.length)+' linhas':'Nenhuma linha encontrada';
  prev.disabled=!page;next.disabled=end===filtered.length;wrap.hidden=!filtered.length;wrap.scrollTop=0;
 }
 search.addEventListener('input',()=>{
  const term=normalize(search.value.trim());
  filtered=term?items.filter(i=>Object.values(i).some(v=>v!=null && normalize(text(v)).includes(term))):items;
  page=0;draw();
 });
 draw();
}
async function mount({box,cells,api,dirty,busy,pending,notice,refresh}){
 const controls=cells.filter(c=>c.source_key?.startsWith('mnt-2026-') && (!c.lang || c.lang==='sql'));
 const marketKey='mnt-2026-organizadores';
 const required=controls.filter(c=>c.source_key!==marketKey);
 const market=controls.find(c=>c.source_key===marketKey);
 const state={filter:states.get(box)?.filter||'open'};
 states.set(box,state);
 const current=()=>states.get(box)===state && box.isConnected;
 const feedback=el('p','mnt-feedback','Lendo as verificações salvas…');
 feedback.setAttribute('role','status');box.replaceChildren(feedback);
 function message(value,error=false){
  feedback.textContent=value;feedback.classList.toggle('mnt-error',error);notice(value,error);
 }
 let data;
 try{data=await api('maintenance',{});}
 catch(err){if(current()){message(err.message,true);box.append(button('Tentar de novo',refresh));}return;}
 if(!current())return;
 const byId=new Map(controls.map(c=>[String(c.id),c]));
 const pairs=data.checks.map(check=>({check,cell:byId.get(String(check.cell_id))}));
 if(!Array.isArray(data.required_keys)){message('Recarregue a página para atualizar a lista de consultas obrigatórias.',true);return;}
 const requiredPairs=pairs.filter(({check})=>check.source_key!==marketKey);
 const sameCell=({check,cell})=>cell && cell.source_key===check.source_key && Number(cell.version)===Number(check.version);
 const matches=required.length>0 && requiredPairs.length===required.length &&
  data.required_keys.length===required.length && data.required_keys.every(key=>required.some(c=>c.source_key===key)) &&
  new Set(requiredPairs.map(p=>p.cell)).size===required.length && requiredPairs.every(sameCell);
 const marketMatches=market && pairs.some(p=>p.cell===market && sameCell(p));
 const valid=check=>yes(check.valid) && check.rows?.length>0;
 const frozen=requiredPairs.filter(({check})=>valid(check) && yes(check.frozen)).length;
 const entries=[];
 for(const {check,cell} of pairs){
  if(!cell || (cell===market && !marketMatches))continue;
  for(const rule of check.rows||[]){
   if(cell===market && rule.nivel===levels[0])continue;
   const previous=check.previous?.find(i=>i.codigo===rule.codigo && i.unidade===rule.unidade);
   entries.push({check,cell,rule,delta:previous?Number(rule.total)-Number(previous.total):null});
  }
 }
 entries.sort((a,b)=>levels.indexOf(a.rule.nivel)-levels.indexOf(b.rule.nivel) ||
  Number(b.rule.total>0)-Number(a.rule.total>0) || Number(b.rule.impacto)-Number(a.rule.impacto) || Number(b.rule.total)-Number(a.rule.total));
 const open=entries.filter(i=>Number(i.rule.total)>0);
 const blocked=open.filter(i=>i.rule.nivel===levels[0]).length;
 const ready=matches && yes(data.ready) && frozen===required.length && !blocked;
 const head=el('div','mnt-head'),intro=el('div');
 intro.append(el('div','mnt-kicker','CONTROLE DE QUALIDADE · 2026'),
  el('h3',ready?'mnt-good':blocked?'mnt-error':'',ready?'Sem bloqueios técnicos':blocked?'Há bloqueios para publicação':'Verificação pendente'));
 intro.append(el('p','mnt-muted',frozen+' de '+data.required_keys.length+' consultas obrigatórias congeladas para o corte atual. A aprovação editorial é separada.'));
 const actions=el('div','mnt-tools');
 const runAll=button('Rodar verificação',()=>execute(required),'mnt-primary');
 const runMarket=button('Atualizar organizadores',()=>execute([market]));
 runAll.disabled=!matches;runMarket.disabled=!marketMatches;
 actions.append(runAll);
 if(market)actions.append(runMarket);
 head.append(intro,actions);
 const description=el('p','mnt-muted','Cada verificação fica no histórico. As regras podem se sobrepor. O impacto conta conclusões. ');
 const register=cells.find(c=>c.source_key==='nota-mnt-2026-registro');
 if(register){
  register.preview.id='registro-manutencao';
  const go=el('a','','Prioridades e fontes ↓');
  go.href='#registro-manutencao';
  description.append(go);
 }
 const summary=el('div','mnt-coverage'),legend=el('p','mnt-muted','Organizadores são de uso interno e não impedem a publicação. País inclui todos os eventos auditados. Os demais dados de cadastro consideram o Brasil. Os três indicadores de idade consideram as conclusões no Brasil. A classificação prioriza o nascimento e aceita a faixa da categoria quando ela cabe inteira no grupo. Selecione uma linha para ver as regras.');
 summary.setAttribute('role','group');summary.setAttribute('aria-label','Cobertura dos dados');
 const filters=el('div','mnt-tools mnt-filters'),list=el('div','mnt-list');
 const related=coverage.filter(([code])=>market || !code.startsWith('o')).map(([code,name,codes])=>{
  const entry=entries.find(i=>i.rule.codigo===code),rows=entries.filter(i=>codes.includes(i.rule.codigo));
  const active=entry && valid(entry.check) && Number(entry.cell.version)===Number(entry.check.version);
  const b=coverageButton(code,name,entry,active,()=>{
   show(code,rows);
   filters.scrollIntoView({block:'start'});
   list.focus({preventScroll:true});
  });
  b.disabled=!rows.length;b.setAttribute('aria-pressed','false');summary.append(b);
  return [code,name,rows];
 });
 feedback.textContent='';box.replaceChildren(head,summary,legend,description,feedback);
 if(!matches)message('A lista de consultas mudou. Recarregue a seção antes de executar.',true);
 async function execute(selected,saved){
  if(pending() || !current())return;
  const isMarket=market && selected.length===1 && selected[0]===market;
  if(!(isMarket?marketMatches:matches) || dirty()){message('Salve ou descarte as alterações e recarregue a seção antes de verificar.',true);return;}
  busy(1);runAll.disabled=true;runMarket.disabled=true;
  let error='',cell;
  try{
   for(const [idx,c] of selected.entries()){
    cell=c;
    message((saved?'Conferindo resultado':'Executando '+(idx+1)+' de '+selected.length)+' · célula '+c.id+'…');
    const run=saved?await api('getRun',{id:saved.id}):await api('run',{cellId:c.id,version:c.version,sql:c.content});
    await freeze(api,run,c);
   }
  }catch(err){error='A verificação parou na célula '+cell.id+'. '+err.message;}
  finally{busy(-1);runAll.disabled=!matches;runMarket.disabled=!marketMatches;}
  if(!current())return;
  await refresh();
  const msg=error||(isMarket?'Organizadores atualizados para análise interna.':'Verificação concluída. Resultados congelados no histórico.');
  notice(msg,!!error);
  const status=box.querySelector('.mnt-feedback');
  if(status && !status.classList.contains('mnt-error')){status.textContent=msg;status.classList.toggle('mnt-error',!!error);}
 }
 function sql(cell){
  const details=cell.card.closest('details');if(details)details.open=true;
  cell.editor.refresh();cell.card.scrollIntoView({block:'start'});cell.editor.focus();
 }
 for(const {check,cell} of pairs){
  if(!cell || (valid(check) && yes(check.frozen)))continue;
  const note=el('div','mnt-tools mnt-alert');
  note.append(el('span','',(cell===market?'Organizadores · consulta opcional · ':'')+'Célula '+cell.id+(valid(check)?' · falta congelar':check.id>0?' · confira a revisão e o corte':' · sem resultado atual')));
  if((cell===market?marketMatches:matches) && valid(check))note.append(button('Congelar resultado',()=>execute([cell],check)));
  note.append(button('Ver SQL',()=>sql(cell)));box.append(note);
 }
 if(!entries.length)return;
 list.tabIndex=-1;
 const groups=[['open','Pendentes',open],...levels.map((v,i)=>[v,labels[i],open.filter(e=>e.rule.nivel===v)]),['ok','Zeradas',entries.filter(i=>Number(i.rule.total)===0)]];
 const choices=[...groups,...related];
 if(!choices.find(g=>g[0]===state.filter)?.[2].length)state.filter=open.length?'open':'ok';
 function show(key,rows){
  state.filter=key;
  for(const b of [...filters.children,...summary.children])b.setAttribute('aria-pressed',String(b.dataset.filter===key));
  list.replaceChildren();
  const selected=related.find(g=>g[0]===key);
  if(selected)list.append(el('h4','mnt-related','Regras relacionadas · '+selected[1]));
  const titles=el('div','mnt-row mnt-titles');
  for(const label of ['Regra','Quantidade','Impacto','Variação','Ações'])titles.append(el('span','',label));
  list.append(titles);
  for(const {rule:r,cell,check,delta} of rows){
   const row=el('div','mnt-row'),summary=el('div'),count=el('div','mnt-number'),impact=el('div','mnt-number'),variation=el('div','mnt-number'),actions=el('div','mnt-tools');
   const cut=el('span','mnt-muted',' · Até '+date(r.corte)+' · #'+check.id+(!valid(check)?' · desatualizada':''));
   if(check.started_at)cut.title='Execução em '+check.started_at;
   summary.append(el('span',Number(r.total)?'mnt-level-'+levels.indexOf(r.nivel):'mnt-good',r.nivel),cut,el('strong','',r.regra),el('span','mnt-muted',r.acao));
   count.append(el('strong','',qty(r.total)),el('span','mnt-muted',Number(r.total)===1?r.unidade.replace(/s$/,''):r.unidade));
   impact.append(el('strong','',r.impacto==null?'—':qty(r.impacto)),el('span','mnt-muted',Number(r.impacto)===1?'conclusão':'conclusões'));
   variation.append(el('strong',delta<0?'mnt-good':'',delta==null?'—':(delta>0?'+':'')+qty(delta)),el('span','mnt-muted',delta==null?'sem referência':'vs. anterior'));
   const panel=el('div','mnt-detail');panel.hidden=true;
   if(Number(r.total)>0){
    const expand=button('Detalhes',async()=>{
     if(pending())return;
     panel.hidden=!panel.hidden;expand.setAttribute('aria-expanded',String(!panel.hidden));
     expand.textContent=panel.hidden?'Detalhes':'Recolher';
     if(panel.hidden || panel.dataset.loaded)return;
     panel.textContent='Carregando detalhes…';busy(1);
     try{
      const run=await api('getRun',{id:check.id});
      const items=StudyData.parse(run.result_json).rows.filter(i=>i.codigo===r.codigo)
       .sort((a,b)=>Number(a.lote)-Number(b.lote)).flatMap(i=>i.itens);
      const count=r.unidade==='provas'?items.length:items.reduce((n,i)=>n+Number(i.afetados),0);
      if(count!==Number(r.total))throw new Error('Detalhamento incompleto. Confira os lotes da consulta.');
      detail(panel,items,r,check.id);panel.dataset.loaded='true';
     }catch(err){panel.textContent=err.message;}finally{busy(-1);}
    },'','Detalhes de '+r.regra);
    expand.setAttribute('aria-expanded','false');actions.append(expand);
   }
   actions.append(button('SQL',()=>sql(cell),'','Ver SQL de '+r.regra));
   row.append(summary,count,impact,variation,actions,panel);list.append(row);
  }
 }
 for(const [key,title,rows] of groups){
  const b=button(title+' · '+rows.length,()=>show(key,rows));b.dataset.filter=key;b.disabled=!rows.length;filters.append(b);
 }
 box.append(filters,list);
 show(state.filter,choices.find(g=>g[0]===state.filter)[2]);
}
window.StudyMaintenance={mount};
})();
