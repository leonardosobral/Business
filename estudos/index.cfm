<cfinclude template="_context.cfm"/>
<!--- Somente os arquivos públicos do catálogo. Produtos anteriores continuam na biblioteca pessoal. --->
<cfset catalogoPaginas="inicio,colecao-2027,brasil-2025,brasil-2026,elas,meias,interior,maratonas,longevidade,calendario,organizadores,precos"/>
<cfset catalogoChave=structKeyExists(url,"produto") ? listFindNoCase(catalogoPaginas,trim(url.produto)) : 1/>
<cfif NOT structKeyExists(url,"interesse") AND catalogoChave GT 0>
  <cfset catalogoPagina=listGetAt(catalogoPaginas,catalogoChave)/>
  <cfif catalogoPagina EQ "colecao-2027"><cfset catalogoPagina="especiais"/></cfif>
  <cfcontent type="text/html; charset=utf-8" file="#expandPath('./colecao/' & catalogoPagina & '.html')#" reset="true" deletefile="false"/>
  <cfabort/>
</cfif>
<cfscript>
avisosEspeciais=structKeyExists(url,'interesse') && compareNoCase(url.interesse,'editorial')==0;
loginReturn=avisosEspeciais ? '/estudos/?interesse=editorial' : '/estudos/?interesse=anual';
</cfscript>
<!--- The Google sign-in frame needs the site origin. Never include the path, query or study URLs. --->
<cfif NOT studyActor><cfheader name="Referrer-Policy" value="strict-origin"/></cfif>
<!doctype html>
<html lang="pt-BR">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <meta name="robots" content="noindex,nofollow">
  <title>Minha biblioteca · Estudos Road Runners</title>
  <link rel="stylesheet" href="biblioteca.css?v=anual-20261216">
</head>
<body class="study-library"<cfif avisosEspeciais> data-tab="especiais"</cfif>>
<header class="top">
  <a href="/estudos/" class="brand"><img src="/estudos/leitor/assets/road-runners.png" width="154" alt="Road Runners"></a>
  <a href="/estudos/">← Catálogo de estudos</a>
</header>
<main>
  <section class="intro">
    <span class="eyebrow">ROAD RUNNERS · ESTUDOS</span>
    <h1>Minha biblioteca</h1>
    <p>Consulte suas leituras e escolha quais avisos de lançamento quer receber.</p>
  </section>
<cfif NOT studyActor>
  <section class="login card">
    <div>
      <cfif avisosEspeciais>
        <span class="tag">ESTUDOS ESPECIAIS</span>
        <h2>Receba os avisos da coleção.</h2>
        <p>Entre com o Google e confirme se quer receber os lançamentos dos estudos especiais. O aviso do Brasil 2026 é uma escolha separada.</p>
      <cfelse>
        <span class="tag">O BRASIL QUE CORRE PROVAS 2026 · PREVISÃO PARA JANEIRO DE 2027</span>
        <h2>Receba o aviso de lançamento.</h2>
        <p>Entre com o Google e registre seu interesse na edição anual. Se você já tem acesso a uma leitura, use a conta que recebeu o convite.</p>
      </cfif>
      <p class="muted">O cadastro é gratuito. Você escolhe se quer receber o aviso por e-mail.</p>
    </div>
    <div class="login-box"><div id="g_id_onload" data-client_id="921450846888-qa9a1alk06v6i0ao4jbiihdfrn8j7528.apps.googleusercontent.com" data-callback="studyGoogleLogin" data-nonce="<cfoutput>#encodeForHTMLAttribute(SESSION.businessLoginNonce)#</cfoutput>" data-auto_select="false" data-auto_prompt="false"></div><div class="g_id_signin" data-type="standard" data-size="large" data-theme="outline" data-text="continue_with" data-shape="rectangular"></div></div>
  </section>
<script>
function studyGoogleLogin(response){if(!response||!response.credential)return;const form=document.createElement('form');form.method='POST';form.action='/';const fields={action:'googlesignin',credential:response.credential,business_login_csrf:<cfoutput>#serializeJSON(SESSION.businessLoginCsrf)#</cfoutput>,redirect:<cfoutput>#serializeJSON(loginReturn)#</cfoutput>};for(const [name,value]of Object.entries(fields)){const input=document.createElement('input');input.type='hidden';input.name=name;input.value=value;form.append(input)}document.body.append(form);form.submit()}
</script><script src="https://accounts.google.com/gsi/client" async defer></script>
<cfelse>
  <input type="hidden" id="csrf" value="<cfoutput>#encodeForHTMLAttribute(SESSION.businessStudyCsrf)#</cfoutput>">
  <p id="identity" class="identity"></p>
  <nav class="tabs" aria-label="Biblioteca">
    <a href="#anual" id="annual-link">Edição anual</a>
    <a href="#especiais" id="special-link">Especiais</a>
    <a href="#biblioteca" id="archive-link" hidden>Arquivo</a>
    <a href="#gestao" id="admin-link" hidden>Gestão de convites</a>
  </nav>
  <p id="status" class="status" role="status" aria-live="polite"></p>
  <section id="anual" hidden>
    <div class="card" id="preview-panel" hidden>
      <span class="tag">ACESSO ANTECIPADO</span>
      <h2>Prévia pública da edição anual</h2>
      <p id="preview-status"></p>
      <a id="preview-link" class="button" hidden>Abrir prévia anual →</a>
    </div>
    <div class="card publication">
      <div>
        <span class="tag">LANÇAMENTO PREVISTO PARA JANEIRO DE 2027</span>
        <h2>Receba o aviso de lançamento.</h2>
        <p>Vamos avisar quando a edição completa estiver disponível para compra, com o preço e as condições de acesso.</p>
        <div id="benefits"></div>
        <form id="interest">
          <label class="check"><input type="checkbox" name="enabled" value="true">Quero receber por e-mail o aviso de lançamento da edição anual de 2026.</label>
          <button>Salvar minha preferência</button>
        </form>
        <p class="muted">Você pode retirar essa preferência aqui a qualquer momento. O cadastro vale apenas para este lançamento.</p>
      </div>
      <img src="/estudos/colecao/capas/brasil-2026.jpg" alt="O Brasil que Corre Provas 2026" width="225" style="max-width:100%;margin:auto">
    </div>
  </section>
  <section id="especiais" hidden>
    <div class="card">
      <span class="tag">COLEÇÃO ROAD RUNNERS</span>
      <h2>Estudos especiais</h2>
      <p>Receba um e-mail quando saírem novos estudos especiais. Esta preferência é opcional e independente do aviso do Brasil 2026.</p>
      <form id="editorial-interest">
        <label class="check"><input type="checkbox" name="enabled" value="true" disabled>Quero receber os avisos de lançamento dos estudos especiais por e-mail.</label>
        <button disabled>Salvar minha preferência</button>
      </form>
      <p class="muted">Para cancelar, desmarque e salve novamente. Nenhuma compra será feita.</p>
      <a href="/estudos/?produto=colecao-2027">Explorar as amostras gratuitas →</a>
    </div>
  </section>
  <section id="biblioteca" hidden>
    <div class="card">
      <span class="tag">ARQUIVO · JANEIRO A SETEMBRO DE 2026</span>
      <h2>Brasil que Corre Provas</h2>
      <p>Esta leitura permanece disponível na sua conta e cobre os primeiros nove meses do ano.</p>
      <a id="read-link" class="button secondary" hidden>Abrir edição arquivada →</a>
    </div>
  </section>
  <section id="gestao" hidden>
    <div class="card">
      <span class="tag">ADMINISTRAÇÃO</span>
      <h2>Estudos e acessos</h2>
      <p><a class="button secondary" href="/estudos/lancamento/">Central de lançamento →</a></p>
      <div id="metrics" class="metrics"></div>
      <h3>Campanhas da edição anual</h3>
      <div id="campaigns"></div>
      <a href="/estudos/primeiro-acesso/#gestao">Empresas e convites da ABRACEO →</a>
    </div>
    <div class="card">
      <h3>Leituras liberadas</h3>
      <div id="admin-accesses"></div>
      <details>
        <summary>Histórico de campanhas, pedidos e vouchers</summary>
        <p class="muted">A distribuição da edição de janeiro a setembro foi encerrada. Os acessos e benefícios concedidos permanecem válidos. Cada lista mostra até 200 registros.</p>
        <h3>Campanhas da edição arquivada</h3>
        <div id="archived-campaigns"></div>
        <h3>Pedidos</h3>
        <div id="admin-requests"></div>
        <h3>Vouchers</h3>
        <div id="admin-vouchers"></div>
      </details>
    </div>
  </section>
  <script defer src="biblioteca.js?v=colecao-20261221"></script>
</cfif>
  <aside class="card partner" id="partner">
    <div>
      <span class="tag">ABRACEO · PRIMEIRO ACESSO</span>
      <h2>Representa uma empresa associada?</h2>
      <p>Quando a campanha estiver disponível, o resgate dará acesso antecipado à prévia pública e 50% de desconto na compra do estudo anual completo.</p>
    </div>
    <a href="/estudos/primeiro-acesso/" class="button secondary">Consultar primeiro acesso →</a>
  </aside>
  <footer>
    <p>Road Runners Business · Inteligência sobre a corrida</p>
    <a href="https://roadrunners.run/privacidade/">Privacidade</a><cfif studyActor> · <a href="/logout.cfm">Sair da conta</a></cfif>
  </footer>
</main>
</body>
</html>
