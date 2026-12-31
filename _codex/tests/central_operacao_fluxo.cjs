// Gera um cenário para playwright-cli run-code --filename=review.js.
// Execute em uma sessão nova e temporária, com about:blank. O arquivo gerado
// contém o catálogo administrativo local e deve ficar fora da raiz web.
// Não envia requisições à aplicação. As respostas simulam dados de revisão.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const read = file => fs.readFileSync(path.resolve(__dirname,'../..',file),'utf8');
const base = 'estudo/central/';
const catalog = JSON.parse(read(base+'catalogo.cfm').match(/<script[^>]*id="sh-catalog"[^>]*>([\s\S]*?)<\/script>/)[1]);
for (const key of Object.keys(catalog.prices)) catalog.prices[key]=0;
const css = ['mdb.min','style','cores_admin','business-ui'].map(name=>'assets/css/'+name+'.css');
const head = '<head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'+
  css.map(file=>'<link rel="stylesheet" href="/'+file+'">').join('')+'</head>';
const markup = read(base+'index.cfm').split('<!doctype html>')[1]
  .replace(/<cfoutput>.*?<\/cfoutput>/g,'mock-csrf')
  .replace('<cfinclude template="catalogo.cfm"/>',()=>'<script type="application/json" id="sh-catalog">'+JSON.stringify(catalog).replaceAll('<','\\u003c')+'</script>')
  .replace(/<cfinclude[^>]*>/g,'')
  .replace('<main style="margin-top:-55px">','<main>').replace('<body',head+'<body');
if(/<cf\w/.test(markup))throw Error('Revisar modelo CFML');
const assets = Object.fromEntries(Array.from(markup.matchAll(/(?:src|href)="\/([\w/.-]+\.(?:css|js))\b/g),([,file])=>['/'+file,read(file)]));
const steps = Array.from(read('estudos/includes/StudyAccess.cfc').matchAll(/"key":"([^"]+)","track":"([^"]+)","day":"([^"]+)","period":"([^"]+)","title":"([^"]+)",\s*"description":"([^"]+)"/g),
  ([,key,track,day,period,title,description])=>({key,track,day,period,title,description,version:'0',details_version:'0',responsible:'Equipe',notes:'Observação inicial',due:'',completed:false}));
if(steps.length!==11)throw Error('Conferir cronograma de lançamento');
const selected={edicao:889,pacote:11,corte:'2026-12-26',data:'2026-12-27',pares:1665,mapa:858,pacotes:[11],nota:'Corte de teste',base:{participacoes:1400,cadastradas:222,com_concluintes:178,ultima_prova:'2026-12-20'}};
const scope='anual-2026/889/11';
const previous={...selected,edicao:850,corte:'2026-11-30'};
const panel={
  index:{edicao:889,recente:889,edicoes:[selected,previous]},scope,selected,today:'2026-12-28',partnerready:false,
  sections:[{id:70,title:'Manutenção'}],
  assets:['editorial','resumo','tendencias-2027'].map(slug=>({slug,web:true,pdf:true,edicao:800,pacote:11,webhash:'a'.repeat(64),pdfhash:'b'.repeat(64)})),
  audit:{complete:true,ready:false,final:false,blocked:1,rules:[{required:true,current:true,nivel:'BLOQUEIO',codigo:'G01',regra:'Ajustar municípios',acao:'Conferir origem',total:1,unidade:'provas'}]},
  history:[{item:'q03',state:'revisao',owner:'Equipe',due:'2026-12-27',evidence:'Conferência de exemplo',version:'v12',author:'Pessoa teste',changed:'2026-12-26'}],
  market:{anual:3,editorial:4,produtos:[{codigo:'anual-2026',titulo:'Estudo anual',licencas:2,imprensa:1,status:'DRAFT',leitores:0}]},
  launch:{steps,release:'mock',completed:0,total:9,partner_completed:0,partner_total:2},
  readiness:{scope,ready:false,blockers:[{id:'q03',label:'Conferir',detail:'Verificar'}],approvals:[],signatures:{}}
};

async function scenario(page,{panel,markup,assets,tabs}){
  const origin='https://central.invalid';
  const launch=panel.launch;
  const problems=[],calls=[],views=[];
  const check=(condition,label)=>{if(!condition)problems.push(label)};
  const row=selector=>page.locator(selector);
  page.setDefaultTimeout(4000);
  page.on('pageerror',e=>problems.push(e.message));
  page.on('dialog',dialog=>dialog.accept());
  const snapshot={...panel.selected,temas:[],controles:Array.from({length:10},(_,i)=>({
    id:'Q'+String(i+1).padStart(2,'0'),title:'Controle simulado',summary:'Dados',target:'controle-q'+i,status:'revisao'
  }))};
  let revision=0, reply='',simulateApproved=false,saveConflict=true;
  await page.context().route('**/*',async route=>{
    const r=route.request(), u=r.url(), key=u.slice(origin.length).split('?')[0];
    if(!u.startsWith(origin+'/'))return route.abort();
    const send=(body,contentType)=>route.fulfill({status:200,contentType:contentType+'; charset=utf-8',body});
    const json=(data,status=200)=>route.fulfill({status,json:{ok:status===200,data,message:status===409?'Conflito de versão':''}});
    if(key==='/estudo/central/')return send('<!doctype html>'+markup,'text/html');
    if(key==='/estudo/anual/'&&u.includes('revisao=1'))
      return send('<script>window.QualidadeAnual={snapshot:()=>('+JSON.stringify({...snapshot,...panel.index.edicoes[u.includes('edicao=850')?1:0]})+')}</script>','text/html');
    if(assets[key])return send(assets[key],key.endsWith('.js')?'application/javascript':'text/css');
    if(key!=='/estudo/central/dados.cfm'){
      if(['document','fetch','xhr','script'].includes(r.resourceType()))problems.push('Rota não prevista '+key);
      return route.abort();
    }
    const p=r.postDataJSON();
    check(r.method()==='POST'&&p.csrf==='mock-csrf'&&p.product==='anual-2026','Contrato do painel');
    calls.push(p.operation);
    switch(p.operation){
      case 'panel':
        if(p.edition==='850')return json({...panel,history:[],selected:panel.index.edicoes[1],scope:'anual-2026/850/11'});
        if(simulateApproved)return json({...panel,readiness:{...panel.readiness,ready:true,blockers:[]}});
        return json(panel);
      case 'save':{
        check(p.scope===panel.scope&&p.item==='q03'&&p.state==='conferido'&&p.expected==='v12','Referência da revisão');
        if(saveConflict){saveConflict=false;return json(null,409);}
        panel.history.unshift({item:p.item,owner:p.owner,state:p.state,evidence:p.evidence,due:p.due,version:'v13',author:'Pessoa teste'});
        panel.readiness.blockers=[];
        return json(panel.history);
      }
      case 'launchDetails': {
        const s=launch.steps.find(s=>s.key===p.step);
        check(p.release===launch.release,'Campanha incorreta');
        if(++revision!==2){
          s.details_version=String(8+revision);s.notes='Nota remota '+revision;
          return json(launch,409);
        }
        check(p.expectedVersion==='9'&&p.responsible==='Pessoa da equipe'&&p.notes==='Minha nota'&&p.due==='2026-12-25','Reaplicação do rascunho');
        Object.assign(s,{details_version:'10',notes:p.notes,due:p.due,responsible:p.responsible});
        return json(launch);
      }
      case 'launchValidate':{
        const s=launch.steps.find(s=>s.key===p.step);
        check(p.expectedVersion===s.version&&p.release===launch.release,'Versão da validação');
        s.completed=p.completed==='true';s.version=String(Number(s.version)+1);
        for(const [track,k] of [['anual','completed'],['abraceo','partner_completed']])
          launch[k]=launch.steps.filter(s=>s.track===track&&s.completed).length;
        return json(launch);
      }
      case 'inquiries':return json({matches:27,requests:[{id:p.page==='2'?'56':'55',revision_id:'1',stage:reply?'ANSWERED':'PENDING',status:'PENDING',
        kind:p.kind==='EDITORIAL'?'EDITORIAL':'PROFISSIONAL',profile:'EMPRESA',name:'Pessoa de teste',email:'tester@example.invalid',empresa:'Exemplo',mensagem:'Minha solicitação',readers:2,reply}]});
      case 'licenses':return json({ready:true,licenses:[],releases:simulateApproved?[{id:'12',scope:panel.scope},{id:'9',scope:'anual-2026/850/11'}]:[],history:[]});
      case 'reviewInquiry':
        check(p.status==='ANSWERED'&&p.note==='Recebemos seu pedido.'&&p.requestId==='55','Resposta ao pedido');
        reply=p.note;
        return json({});
      case 'indicators':return json({portal:[{page:'Vitrine',action:'estudo_visita',total:15}],portalready:true,rightsready:true,rights:[],submitted:3,press:1,answered:1,hours:3,deliveries:0,users:0,readers:0,paid:0,refunds:0});
      default:problems.push(p.operation);return json({},400);
    }
  });

  async function layout(label){
    const result=await page.evaluate(()=>{
      const overflow=document.documentElement.scrollWidth-innerWidth;
      const first=[...document.querySelectorAll('#study-hub :is(h1,h2,h3,input,button,select,textarea,summary,a)')].find(el=>{
        const r=el.getBoundingClientRect();
        return r.width&&(r.left<-1||r.right>innerWidth+1)&&!el.closest('[hidden]');
      });
      return {overflow,first:first&&first.tagName+' '+(first.id||first.getAttribute('name')||''),width:innerWidth};
    });
    views.push(label+'@'+result.width);
    check(result.overflow<2&&!result.first,views.at(-1)+' '+JSON.stringify(result));
  }
  const shot=name=>page.screenshot({path:'output/playwright/'+name+'.png'});
  const visit=(tab,hash='')=>page.goto(origin+'/estudo/central/?aba='+tab+hash);
  try{
    await page.setViewportSize({width:1440,height:940});
    await visit('lancamentos','#etapa-base-anual');
    const f=row('form[data-step="base-anual"]');
    await f.waitFor();
    check(await row('#cronograma form').count()===9&&await row('#abraceo form').count()===2,'Cronograma completo');
    await shot('cronograma');
    await f.locator('[name=responsible]').fill('Pessoa da equipe');
    await f.locator('[name=due]').fill('2026-12-25');
    await f.locator('[name=notes]').fill('Minha nota');
    await f.locator('[data-validate]').click();
    check(!calls.includes('launchValidate')&&(await f.locator('[role=status]').innerText()).includes('Salve'),'Validação com alterações pendentes');
    await row('.sh-subnav [href="#abraceo"]').click();
    await row('#etapa-acordo-abraceo summary').click();
    await row('#etapa-acordo-abraceo [data-validate]').click();
    await row('#abraceo-progress[value="1"]').waitFor();
    check(await row('#anual-progress').getAttribute('value')==='0','Progresso independente');
    await row('.sh-subnav [href="#cronograma"]').click();
    check(await f.locator('[name=notes]').inputValue()==='Minha nota','Preservar rascunho entre painéis');
    await f.locator('button[type=submit]').click();
    await f.locator('[data-conflict]').waitFor();
    check((await f.locator('[data-conflict]').innerText()).includes('Nota remota 1'),'Mostrar versão concorrente');
    await page.setViewportSize({width:390,height:844});
    await layout('conflito');await f.locator('[data-conflict]').scrollIntoViewIfNeeded();await shot('conflito');
    await f.locator('[data-reapply]').click();
    await f.locator('[data-conflict]').waitFor({state:'hidden'});
    check((await row('#etapa-base-anual [data-step-owner]').innerText()).includes('Prazo vencido'),'Sinalizar prazo vencido');
    await f.locator('[data-validate]').click();
    await row('#anual-progress[value="1"]').waitFor();
    await f.locator('[data-validate]').click();
    await row('#anual-progress[value="0"]').waitFor();
    await f.locator('[name=notes]').fill('Descartar');
    await f.locator('button[type=submit]').click();
    await f.locator('[data-load]').click();
    check(await f.locator('[name=notes]').inputValue()==='Nota remota 3','Carregar versão da equipe');
    await row('.sh-subnav [href="#materiais"]').click();
    await row('#maratonas').waitFor();
    await layout('materiais');
    await visit('lancamentos','#historico');
    await row('#historico[open] a[href*="arquivo.cfm?doc=execucao-v7"]').waitFor();
    await visit('lancamentos','#etapa-acordo-abraceo');
    await row('#etapa-acordo-abraceo form').waitFor();
    await layout('abraceo');
    for(const width of [1440,390,320]){
      await page.setViewportSize({width,height:width===1440?940:844});
      for(const tab of tabs){
        await row('#sh-menu a[href*="aba='+tab+'&"]').click();
        await row('#sh-menu a[aria-current][href*="aba='+tab+'&"]').waitFor();
        if(tab==='inicio'){
          await row('#sh-checks').getByText('Controles da edição').waitFor();
          await row('#sh-queue summary').click();
          await row('#sh-queue select').selectOption('late');
          check(await row('#sh-queue [data-group]:visible').count()===2,'Vencidos em '+width);
          await row('#sh-queue input').fill('Pessoa da equipe');
          check(await row('#sh-queue [data-group]:visible a[href*="#etapa-base-anual"]').count()===1,'Filtro do responsável em '+width);
          if(width===390){await row('#sh-queue').scrollIntoViewIfNeeded();await shot('fila');}
        }
        if(tab==='qualidade'){
          await row('#sh-checks [data-item=q03]').waitFor();
          check(await row('#sh-checks [data-item^=q]').count()===10,'Controles de qualidade');
        }
        if(tab==='documentacao'){
          const search=row('input[placeholder="Buscar no plano"]');
          await row('summary').filter({hasText:'Plano, critérios'}).click();
          await search.fill('metodologia');
          check(await row('#sh-page [data-search]').first().locator('[data-group]:visible').count()>0,'Busca no plano');
          check(await row('a[href*="arquivo.cfm?doc="]').count()>0,'Acervo');
        }
        if(tab==='editorial')check(await row('[data-item^=operacao-]').count()===10&&await row('[data-item^=sub-]').count()>0,'Etapas e subitens');
        if(tab==='lancamentos')await row('#etapa-base-anual summary').click();
        if(tab==='clientes'||tab==='imprensa'){
          await row('#pedido-55').waitFor();
          check(await row('[data-op="grantLicense"]').count()===0,'Convites em edição pendente');
          if(tab==='imprensa')check(await row('#sh-clients [name=kind]').inputValue()==='EDITORIAL','Escopo de imprensa');
          if(tab==='clientes'&&width===390){
            await row('button[data-page="1"]').click();
            await row('#pedido-56').waitFor();
            await row('button[data-page="-1"]').click();
            await row('#pedido-55 summary').first().click();
            await layout('resposta');
            const editor=row('#pedido-55 [data-op=reviewInquiry]');
            await editor.locator('[name=status]').selectOption('ANSWERED');
            await editor.locator('[name=note]').fill('Recebemos seu pedido.');
            await editor.locator('button[type=submit]').click();
            await row('#sh-message').filter({hasText:'registrada'}).waitFor();
            check((await row('#pedido-55').innerText()).includes('Última resposta'),'Exibir resposta do pedido');
            await row('#pedido-55').scrollIntoViewIfNeeded();await shot('clientes');
          }
        }
        if(tab==='indicadores')await row('#sh-events').getByText('Pedidos recebidos',{exact:true}).waitFor();
        await layout(tab);
      }
    }
    await visit('inicio');
    await row('#sh-checks').getByText('Controles da edição').waitFor();
    await row('#sh-queue summary').click();
    await row('#sh-queue [data-item=q03]').click();
    const review=row('#sh-form');
    await review.locator('[name=state]').selectOption('conferido');
    await review.locator('[name=evidence]').fill('Fonte simulada validada.');
    await layout('revisao');
    await review.locator('button[type=submit]').click();
    await row('#sh-feedback').filter({hasText:'Conflito de versão'}).waitFor();
    check(await review.locator('[name=evidence]').inputValue()==='Fonte simulada validada.','Decisão preservada após conflito');
    await review.locator('button[type=submit]').click();
    await row('#sh-notice').filter({hasText:'Revisão registrada'}).waitFor();
    await row('#sh-queue details:not([open])').waitFor();
    check(await row('#sh-queue [data-item=q03]').count()===0,'Retirar revisão concluída da fila');
    await row('#sh-version').selectOption('850/11');
    await row('#sh-notice').filter({hasText:'Referência fixa'}).waitFor();
    await row('#sh-checks').getByText('Controles da edição').waitFor();
    check((await row('#sh-read').getAttribute('href')).includes('edicao=850&pacote=11'),'Leitura fixa');
    await row('#sh-menu a[href*="aba=lancamentos&"]').click();
    await row('#anual-progress').waitFor();
    check(page.url().includes('edicao=850&pacote=11')&&await row('#abraceo-progress').getAttribute('value')==='1','Edição anterior e campanha compartilhada');
    await row('#sh-version').selectOption('');
    await row('#sh-notice').filter({hasText:'Edição automática'}).waitFor();
    check(!(await row('#sh-read').getAttribute('href')).includes('edicao='),'Retorno à edição automática');
    simulateApproved=true;
    for(const area of ['clientes','imprensa']){
      const press=area==='imprensa';
      await visit(area,'#pedido-55');
      await row('#pedido-55 summary').last().click();
      const invitation=row('#pedido-55 [data-op=grantLicense]');
      await invitation.waitFor();
      check((await row('#sh-clients [name=term]').inputValue())==='55','Pedido por âncora');
      check((await invitation.locator('[name=releaseId] option').count())===2&&
        await invitation.locator('[name=releaseId] option[value="12"]').count()===1,'Versão do convite');
      check(await invitation.locator('[name=allowExport]').count()===(press?0:1)&&
        await invitation.locator('[name=embargoOn]').count()===(press?1:0),'Direitos por modalidade');
      await layout('convite-'+area);
    }
    check(!calls.includes('grantLicense'),'Nenhum convite enviado');
  }catch(e){
    problems.push((e.stack||String(e)).slice(0,500));
    problems.push((await row('#sh-notice').textContent({timeout:250}).catch(()=>''))?.slice(0,150));
    await shot('falha');
  }
  return {problems,views:views.length,last:views.at(-1),calls:[...new Set(calls)]};
}
process.stdout.write('async page=>('+scenario.toString()+')(page,'+JSON.stringify({panel,markup,assets,tabs:Object.keys(catalog.menu)})+')\n');
