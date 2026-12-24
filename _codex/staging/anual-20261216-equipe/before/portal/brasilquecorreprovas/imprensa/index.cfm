<cfinclude template="_context.cfm"/>
<cfscript>
pressNotice='';pressError='';pressLibrary=[];
if(!listFind('GET,POST',CGI.REQUEST_METHOD)){cfheader(statuscode=405);cfheader(name='Allow',value='GET, POST');abort;}
// Old invitation forms can still be open in a browser; no redemption is needed during the editorial opening.
if(pressPublicPreview && CGI.REQUEST_METHOD=='POST'){cflocation(url='/brasilquecorreprovas/imprensa/',addtoken=false,statuscode=303);abort;}
if(CGI.REQUEST_METHOD=='POST'){
 try{
  if(!structKeyExists(FORM,'csrf')||!isSimpleValue(FORM.csrf)||!pressService.verifyCsrf(FORM.csrf))throw(type='StudyPress.Invalid',message='Recarregue a página e tente novamente.');
  if(structKeyExists(FORM,'action')&&isSimpleValue(FORM.action)&&FORM.action=='sair'){
   pressService.logout();cflocation(url='/brasilquecorreprovas/2026/##imprensa',addtoken=false,statuscode=303);abort;
  }
  if(!structKeyExists(FORM,'action')||!isSimpleValue(FORM.action)||FORM.action!='resgatar'||!structKeyExists(FORM,'code')||!isSimpleValue(FORM.code))throw(type='StudyPress.Invalid',message='Confira o código do convite.');
  pressService.rememberCode(FORM.code);
  if(!REQUEST.Usuario.logado){cflocation(url='/login/?redirect='&encodeForURL('/brasilquecorreprovas/imprensa/'),addtoken=false,statuscode=303);abort;}
  if(structIsEmpty(pressActor)){cflocation(url='entrar.cfm',addtoken=false,statuscode=303);abort;}
  pressService.redeemPending();
  cflocation(url='./?resgate=ok',addtoken=false,statuscode=303);abort;
 }catch(any denied){pressError='Não foi possível resgatar este convite. Confira o código e use a conta Road Runners que recebeu o acesso.';pressStatus=400;if(denied.type=='StudyPress.RateLimit'){pressStatus=429;pressError='Muitas tentativas. Aguarde 15 minutos antes de tentar novamente.';}else if(denied.type=='StudyPress.Csrf'){pressStatus=403;pressError='Recarregue a página e tente novamente.';}cfheader(statuscode=pressStatus);}
}
if(pressPublicPreview || !structIsEmpty(pressActor)){
 try{
  pressLibrary=pressService.catalog();
 }catch(any denied){pressError='Este convite não está disponível para esta conta. Confira o código ou fale com quem enviou seu acesso.';}
}else if(REQUEST.Usuario.logado){
 // Continue a code submitted on the public landing without putting it in a URL.
 if(pressService.hasPendingCode()){cflocation(url='entrar.cfm',addtoken=false,statuscode=302);abort;}
}
pressAllowed=[];for(pressItem in pressLibrary)arrayAppend(pressAllowed,pressItem.scope);
</cfscript>
<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex,nofollow"><title>Área de imprensa · Estudos Road Runners</title><link rel="stylesheet" href="imprensa.css?v=20261019"></head><body>
<header><a class="brand" href="/brasilquecorreprovas/2026/">ROAD RUNNERS <span>INTELIGÊNCIA SOBRE A CORRIDA</span></a><a href="/brasilquecorreprovas/2026/#imprensa">← Hotsite do estudo</a></header>
<main><p class="eyebrow">ACESSO EXCLUSIVO PARA IMPRENSA</p><h1>Os dados por trás<br>da sua próxima história.</h1><p class="intro">Sua área de consulta aos estudos Road Runners. Explore recortes, compare edições e confira as fontes para dar contexto à cobertura da corrida no Brasil.</p>
<cfif len(pressError)><p class="notice error" role="alert"><cfoutput>#encodeForHTML(pressError)#</cfoutput></p></cfif>
<cfif arrayLen(pressAllowed)>
 <cfif pressPublicPreview><div class="welcome"><p><strong>As quatro edições estão disponíveis para consulta.</strong><br>Acesso temporariamente aberto, sem login nem código. Escolha o estudo e o período abaixo.</p></div><cfelse>
 <div class="welcome"><p><strong><cfoutput>#encodeForHTML(pressActor.nome)#</cfoutput>, seu acesso de imprensa está ativo.</strong><br>As edições abaixo estão vinculadas à sua conta. Você não precisa resgatar o código novamente.</p><form method="post"><input type="hidden" name="action" value="sair"><input type="hidden" name="csrf" value="<cfoutput>#encodeForHTMLAttribute(pressService.csrf())#</cfoutput>"><button class="link-button" type="submit">Sair da área de imprensa</button></form></div></cfif>
 <div class="studies">
 <article class="study"><div class="cover main-cover" aria-hidden="true"><small>O BRASIL QUE</small><strong>CORRE<br>PROVAS.</strong><span>2025 / 2026</span></div><div><p class="eyebrow">ESTUDO PRINCIPAL</p><h2>Brasil que Corre Provas</h2><p>Perfil, gerações, distâncias, geografia, calendário e porte das provas. Uma visão ampla do cenário brasileiro.</p><div class="editions"><cfif arrayFind(pressAllowed,'principal-2025')><a class="button secondary" href="principal/?ano=2025&amp;fonte=atual">2025 · Ano completo →</a></cfif><cfif arrayFind(pressAllowed,'principal-2026-q3')><a class="button" href="principal/?ano=2026">2026 · Janeiro–setembro →</a></cfif></div></div></article>
 <article class="study"><div class="cover marathon-cover" aria-hidden="true"><small>MARATONAS</small><strong>42,195<br>KM.</strong><span>2025 / 2026</span></div><div><p class="eyebrow">ESTUDO ESPECIAL</p><h2>Maratonas do Brasil</h2><p>Todas as provas da seleção, concluintes, perfil e desempenho. Comparativos entre edições e contexto dos 42 km na corrida brasileira.</p><div class="editions"><cfif arrayFind(pressAllowed,'maratonas-2025')><a class="button secondary" href="maratonas/?ano=2025">2025 · Ano completo →</a></cfif><cfif arrayFind(pressAllowed,'maratonas-2026-q3')><a class="button" href="maratonas/?ano=2026">2026 · Janeiro–setembro →</a></cfif></div></div></article>
 </div>
 <aside class="citation"><h2>Na hora de publicar</h2><p>Cite <strong>Road Runners — Brasil que Corre Provas</strong> ou <strong>Road Runners — Maratonas do Brasil</strong>, incluindo o ano e o período. Conclusões registradas não representam pessoas únicas. Cada quadro traz seu recorte e suas limitações.</p><a href="/brasilquecorreprovas/2026/kit/">Abrir o kit público de divulgação ↗</a></aside>
<cfelse>
 <div class="entry-grid"><section class="entry"><p class="eyebrow">CREDENCIAL PESSOAL</p><h2>Seu convite abre a leitura.</h2><p>O código é reservado ao e-mail que recebeu o convite. Após a confirmação, os estudos ficam disponíveis nesta área.</p>
 <cfif NOT REQUEST.Usuario.logado><a class="button" href="/login/?redirect=%2Fbrasilquecorreprovas%2Fimprensa%2F">Entrar na minha conta Road Runners →</a><p class="note">Se você acabou de informar o código, ele será mantido durante a entrada.</p>
 <cfelseif structIsEmpty(pressActor)><a class="button" href="entrar.cfm">Confirmar minha conta e continuar →</a><p class="note">Confirme a mesma conta Google usada no Road Runners. Nenhuma conta no Business será criada.</p>
 <cfelse><p class="account">Conta confirmada: <cfoutput>#encodeForHTML(pressActor.email)#</cfoutput></p></cfif>
 <form method="post"><input type="hidden" name="action" value="resgatar"><input type="hidden" name="csrf" value="<cfoutput>#encodeForHTMLAttribute(pressService.csrf())#</cfoutput>"><label for="code">Seu código de acesso</label><input id="code" name="code" required minlength="8" maxlength="64" autocomplete="off" autocapitalize="none" spellcheck="false" placeholder="Digite o código do convite"><button class="button" type="submit">Acessar meus estudos →</button></form>
 </section><aside class="invitation"><p class="eyebrow">PARA CONSULTAR E APROFUNDAR</p><h2>Do panorama<br>ao detalhe.</h2><p>Brasil que Corre Provas<br><strong>2025 + prévia de 2026</strong></p><p>Maratonas do Brasil<br><strong>2025 + prévia de 2026</strong></p><p class="note">As prévias de 2026 cobrem janeiro a setembro. O convite editorial não inclui a futura edição anual de 2026.</p><a href="/brasilquecorreprovas/2026/kit/">Consultar o kit público ↗</a></aside></div>
</cfif>
</main><footer>Road Runners · Inteligência sobre a corrida · Área de imprensa</footer></body></html>
