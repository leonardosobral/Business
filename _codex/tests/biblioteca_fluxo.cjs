// Gera o cenário local para playwright-cli run-code --filename. Nenhum tráfego externo.
const fs=require('node:fs');
const account=fs.readFileSync('estudos/index.cfm','utf8');
const part=(begin,end)=>account.split(begin)[1].split(end)[0];
const client='<!doctype html>'+part('<!doctype html>','<cfif NOT studyActor>').replace(/<cfif avisosEspeciais>.*?<\/cfif>/,'')+
  '<input id="csrf" type="hidden" value="simulado">'+part('SESSION.businessStudyCsrf)#</cfoutput>">','</cfif>')+
  account.slice(account.indexOf('  <aside class="card partner"')).replace(/<\/?cfif[^>]*>/g,'');
const login=client.split('<input id="csrf"')[0]+'<section class="login card">'+
  part('<cfif NOT studyActor>\n  <section class="login card">','</script>')
    .replace(/<cfif avisosEspeciais>[\s\S]*?<cfelse>/,'').replace('</cfif>','')
    .replace(/<cfoutput>#encodeForHTMLAttribute\(SESSION.businessLoginNonce\)#<\/cfoutput>/,'nonce')
    .replace(/<cfoutput>#serializeJSON\(SESSION.businessLoginCsrf\)#<\/cfoutput>/,'"formulario"')
    .replace(/<cfoutput>#serializeJSON\(loginReturn\)#<\/cfoutput>/,'"/estudos/?interesse=anual"')+
  '</script>'+client.slice(client.indexOf('  <aside class="card partner"'));
const assets={'/estudos/':client,'/entrada/':login};
for(const file of ['estudos/biblioteca.js','estudos/biblioteca.css','assets/css/business-ui.css'])assets['/'+file]=fs.readFileSync(file,'utf8');
async function scenario(page,files) {
  const site='https://biblioteca.invalid', base=site+'/estudos/?interesse=anual';
  const errors=[], visits=[], ok=(condition,msg)=>{if(!condition)throw Error(msg)};
  const user={name:'Exemplo',email:'teste@example.org',is_admin:false};
  const data={user,requests:[],products:[],interests:[{kind:'ANUAL',status:'ACTIVE'}]};
  const licenses={ready:true,salesOpen:false,readings:[],managed:[]};
  let unavailable=false, seatConflict=false;
  let conflict=false;
  const get=s=>page.locator(s), go=async hash=>{await page.goto(base+'#'+hash);await get('#identity').waitFor()};
  page.on('pageerror',e=>errors.push(e.message));
  page.setDefaultTimeout(4500);
  await page.route('**/*',async route=>{
    const req=route.request(),path=req.url().slice(site.length).split('?')[0].split('#')[0];
    if(!req.url().startsWith(site+'/'))return route.abort();
    if(files[path])return route.fulfill({body:files[path],contentType:(path.endsWith('.js')?'text/javascript':path.endsWith('.css')?'text/css':'text/html')+'; charset=utf-8'});
    if(path!=='/estudos/api.cfm')return route.abort();
    const fields=req.postDataJSON(),action=fields.action;
    if(req.method()!=='POST'||fields.csrf!=='simulado')errors.push('CSRF');
    visits.push(action);
    if(action==='dashboard')return route.fulfill({json:{ok:true,data}});
    if(action==='myLicenses') {
      if(unavailable)return route.fulfill({status:503,json:{ok:false}});
      return route.fulfill({json:{ok:true,data:licenses}});
    }
    if(action==='assignSeat'||action==='revokeSeat'){
      const team=licenses.managed[0];
      if(fields.accessId!==team.id||fields.expectedVersion!==String(team.version))errors.push('Versão do assento');
      if(action==='assignSeat'){
        if(fields.email!=='ana@example.org')errors.push('E-mail do integrante');
        if(seatConflict)return route.fulfill({status:409,json:{ok:false,message:'A versão da licença mudou.'}});
        team.members=[{id:'33',name:'Ana <b>Teste</b>',email:fields.email}];
      }else{
        if(fields.code!=='33')errors.push('Identificador do assento');
        team.members=[];
      }
      team.used=team.members.length;
      team.version++;
      return route.fulfill({json:{ok:true,data:licenses}});
    }
    if(action==='adminOverview'&&user.is_admin)return route.fulfill({json:{ok:true,data:{requests:data.requests,metrics:{}}}});
    if(action==='annualInquiry'){
      if(conflict)return route.fulfill({status:409,json:{ok:false,message:'A solicitação mudou.'}});
      const payload=JSON.parse(fields.message);
      if(fields.requestId!==(data.requests[0]?.id||'0')||fields.expectedVersion!==(data.requests[0]?.revision_id||'0'))errors.push('revisão');
      if(payload.profile==='INDIVIDUAL' && (payload.company||payload.readers!=='1'))errors.push('individual');
      data.requests=[{id:'76',revision_id:'120',produto_codigo:'anual-2026',status:'PENDING',stage:'PENDING',perfil:payload.profile,empresa:payload.company,mensagem:payload.purpose,readers:payload.readers,profile:payload.profile,name:user.name,email:user.email}];
      return route.fulfill({json:{ok:true,data:{id:'76'}}});
    }
    if(action==='reviewAnnualInquiry'&&user.is_admin){
      if(fields.expectedVersion!=='120'||fields.requestId!=='76')errors.push('versão admin');
      Object.assign(data.requests[0],{reply:fields.note,stage:fields.status,revision_id:'121',reviewer:'Equipe'});
      return route.fulfill({json:{ok:true,data:{id:'76'}}});
    }
    if(action==='interest'&&fields.kind==='EDITORIAL')return route.fulfill({json:{ok:true,data:{}}});
    errors.push('Ação inesperada '+action);return route.abort();
  });
  const responsive=async label=>{
    for(const width of [320,390,1440]){
      await page.setViewportSize({width,height:850});
      const size=await page.evaluate(()=>document.documentElement.scrollWidth);
      ok(size<=width+1,label+' em '+width+' ocupa '+size);
    }
  };
  await go('biblioteca');
  await get('#biblioteca').waitFor();
  const catalog='https://roadrunners.run/estudos/';
  ok(await get('.top a[href="'+catalog+'"]').count()===2,'retorno ao catálogo público no Road Runners');
  ok(await get('a[href="'+catalog+'?produto=colecao-2027"]').count()===2,'amostras públicas no Road Runners');
  ok(!await get('#admin-link').isVisible()&&!await get('#read-link').isVisible(),'permissão indevida');
  ok(await get('#biblioteca .book').count()===2,'biblioteca gratuita');
  await responsive('biblioteca');
  await get('#inquiry-link').click();
  await get('#licencas').waitFor();
  await responsive('licenças');
  await get('#inquiry input[name=company]').fill('Exemplo');
  await get('#inquiry input[name=readers]').fill('3');
  await get('#inquiry textarea').fill('Pesquisa com <b>equipe</b>');
  await get('#inquiry button[type=submit]').click();
  await get('#inquiry-current').waitFor();
  ok(!await get('#inquiry-current .copy b').count(),'texto interpretado como HTML');
  ok(!visits.includes('adminOverview'),'admin antes de autorização');
  await get('#inquiry-current button').click();
  await get('#inquiry select').selectOption('INDIVIDUAL');
  ok(!await get('#company-label').isVisible(),'empresa indevida');
  conflict=true;
  await get('#inquiry button[type=submit]').click();
  await get('#inquiry .inline-notice').filter({hasText:'mudou'}).waitFor();
  conflict=false;
  await get('#inquiry button[type=submit]').click();
  await get('#inquiry-current').filter({hasText:'INDIVIDUAL'}).waitFor();
  user.is_admin=true;
  await page.reload();
  await get('#admin-link').click();
  await get('#admin-inquiries summary').click();
  await responsive('gestão');
  await get('#admin-inquiries select').selectOption('ANSWERED');
  await get('#admin-inquiries button').click();
  await get('#admin-inquiries .inline-notice').filter({hasText:'Escreva'}).waitFor();
  await get('#admin-inquiries textarea').fill('Registro recebido.');
  await get('#admin-inquiries button').click();
  await get('#admin-inquiries .inline-notice').filter({hasText:'atualizado'}).waitFor();
  user.is_admin=false;
  await page.reload();
  await get('#license-link').click();
  await get('#inquiry-current').filter({hasText:'Registro recebido.'}).waitFor();
  data.requests=[]; data.products=[{codigo:'previa-2026-q3',status:'ACTIVE',can_read:true}];
  data.accesses=[{produto_codigo:'previa-anual-2026',titulo:'Prévia',status:'ACTIVE'}];
  data.benefits=[{produto_codigo:'anual-2026',status:'ELIGIBLE',percentual:50}];
  await page.goto(site+'/entrada/#imprensa');
  await get('.login h2').filter({hasText:'imprensa'}).waitFor();
  await responsive('entrada');
  const callback=await page.evaluate(()=>{
    let submitted;
    HTMLFormElement.prototype.submit=function(){submitted=Object.fromEntries(new FormData(this))};
    window.studyGoogleLogin({credential:'simulado'});
    return submitted;
  });
  ok(callback.redirect==='/estudos/?interesse=anual'&&callback.business_login_csrf==='formulario','retorno de login');
  await page.goto(site+callback.redirect);
  await get('#licencas').waitFor();
  ok(await get('#inquiry select').inputValue()==='IMPRENSA','retorno à imprensa');
  ok(await page.evaluate(()=>sessionStorage.getItem('rr-study-return')===null),'retorno consumido');
  await get('#archive-link').click();
  ok(await get('#read-link').isVisible()&&!await get('#my-preview-link').isVisible(),'regra de publicação');
  await get('#special-link').click();
  await get('#editorial-interest input').check();
  await get('#editorial-interest button').click();
  await get('#status').filter({hasText:'especiais'}).waitFor();
  await get('#annual-link').click();
  ok(await get('#interest input').isChecked()&&(await get('#benefits').innerText()).includes('50%'),'benefícios e preferências independentes');
  unavailable=true;
  await page.reload();
  await get('#archive-link').click();
  await get('#delivery-retry').waitFor();
  ok(await get('#read-link').isVisible()&&await get('#biblioteca .book').count()===2,'falha parcial afetou a biblioteca');
  licenses.readings=[
    {releaseId:'42',scope:'anual-2026/915/11',kind:'PERSONAL',expiresOn:'2027-08-19',canPdf:true,canExport:true},
    {releaseId:'43',scope:'anual-2026/917/12',kind:'PRESS',expiresOn:'2027-09-19',canPdf:false,canExport:true},
    {releaseId:'bad&formato=pdf',scope:'anual-2026/919/14',kind:'COMPANY',expiresOn:'2027-09-19',canPdf:true}
  ];
  licenses.managed=[{id:'28',scope:'anual-2026/915/11',company:'Equipe de pesquisa <b>Teste</b>',expiresOn:'2027-08-19',version:4,seats:1,used:0,members:[]}];
  unavailable=false;
  await get('#delivery-retry').click();
  await get('#delivery-list input').waitFor();
  const links=await get('#delivery-list a').evaluateAll(els=>els.map(a=>a.getAttribute('href')));
  const targets=['42','42&formato=pdf','42&formato=export','42&formato=dados','43'].map(id=>'/estudos/entrega/?id='+id);
  ok(JSON.stringify(links)===JSON.stringify(targets),'formatos permitidos '+JSON.stringify(links));
  ok(!await get('#delivery-list b').count()&&!/R\s*\$|checkout|comprar/i.test(await get('#delivery-list').innerText()),'dados indevidos na entrega');
  await responsive('leituras e lugares');
  seatConflict=true;
  await get('#delivery-list input').fill('ana@example.org');
  await get('#delivery-list button[type=submit]').click();
  await get('#delivery-feedback').filter({hasText:'mudou'}).waitFor();
  ok(await get('#delivery-list input').inputValue()==='ana@example.org','rascunho do assento perdido');
  seatConflict=false;
  await get('#delivery-list button[type=submit]').click();
  await get('#delivery-list summary').click();
  ok(!await get('#delivery-list input[type=email]').count()&&!await get('#delivery-list b').count(),'limite de posições ou HTML indevido');
  await responsive('retirar acesso');
  await get('#delivery-list details button').click();
  ok(licenses.managed[0].version===5,'retirada sem confirmação gerou alteração');
  await get('#delivery-list input[type=checkbox]').check();
  await get('#delivery-list details button').click();
  await get('#delivery-feedback').filter({hasText:'Lugar liberado'}).waitFor();
  ok(await get('#delivery-list input').isVisible()&&licenses.managed[0].version===6,'reutilização da posição');
  ok(!errors.length,JSON.stringify(errors));
  return {ok:true,visits};
}
process.stdout.write('async page=>('+scenario.toString()+')(page,'+JSON.stringify(assets)+')');
