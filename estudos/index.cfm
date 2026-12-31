<!--- Só o catálogo público mudou de domínio. Interesse e produtos da biblioteca ficam no Business. --->
<cfset catalogoPaginas="inicio,colecao-2027,brasil-2025,brasil-2026,elas,meias,interior,maratonas,longevidade,calendario,organizadores,precos"/>
<cfset catalogoChave=structKeyExists(url,"produto") ? listFindNoCase(catalogoPaginas,trim(url.produto)) : 1/>
<cfif NOT structKeyExists(url,"interesse") AND catalogoChave GT 0>
  <cfset catalogoPagina=listGetAt(catalogoPaginas,catalogoChave)/>
  <cfset destinoCatalogo="https://roadrunners.run/estudos/"/>
  <cfif catalogoPagina NEQ "inicio"><cfset destinoCatalogo &= "?produto=" & catalogoPagina/></cfif>
  <cfheader name="Cache-Control" value="no-store"/>
  <cfheader name="Referrer-Policy" value="no-referrer"/>
  <cflocation url="#destinoCatalogo#" statuscode="302" addtoken="false"/>
</cfif>
<!--- HEAD atende somente aos redirecionamentos públicos acima. --->
<cfif CGI.request_method NEQ "GET"><cfheader statuscode="403"/><cfabort/></cfif>
<cfinclude template="_context.cfm"/>
<cfscript>
avisosEspeciais=structKeyExists(url,'interesse') && compareNoCase(url.interesse,'editorial')==0;
loginReturn=avisosEspeciais ? '/estudos/?interesse=editorial' : '/estudos/?interesse=anual';
</cfscript>
<!--- The Google sign-in frame needs the site origin. Never include the path, query or study URLs. --->
<cfif NOT studyActor><cfheader name="Referrer-Policy" value="strict-origin"/></cfif>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <meta name="robots" content="noindex,nofollow">
  <title>Minha biblioteca · Estudos Road Runners</title>
  <link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1">
  <link rel="stylesheet" href="biblioteca.css?v=biblioteca-20261227">
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body class="study-library"<cfif avisosEspeciais> data-tab="especiais"</cfif>>
<div class="business-theme-standalone"><cfinclude template="/includes/estrutura/theme_switch.cfm"/></div>
<header class="top">
  <a href="https://roadrunners.run/estudos/" class="brand"><img src="/estudos/leitor/assets/road-runners.png" width="154" alt="Road Runners"></a>
  <a href="https://roadrunners.run/estudos/">← Catálogo de estudos</a>
</header>
<main>
  <section class="intro">
    <span class="eyebrow">ROAD RUNNERS · ESTUDOS</span>
    <h1>Minha biblioteca</h1>
    <p>Consulte suas leituras, acompanhe solicitações e escolha quais avisos de lançamento quer receber.</p>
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
// O retorno do login aceita apenas as rotas já permitidas pelo Business.
// Preserve, por aba, somente o destino interno, sem identidade ou credenciais.
function studyLoginView() {
  const labels={
    '#biblioteca':['Consultar meus estudos','Use a conta que recebeu o convite para consultar as suas leituras e benefícios.'],
    '#licencas':['Solicitar uma proposta','Entre para informar a modalidade e o tamanho da equipe ou acompanhar uma solicitação.'],
    '#imprensa':['Solicitar acesso de imprensa','Entre para apresentar sua pauta e acompanhar a resposta da equipe.'],
    '#gestao':['Gestão de convites','Entre com sua conta de administração do Business.']
  };
  const target=labels[location.hash];
  if(target){
    document.querySelector('.login h2').textContent=target[0];
    document.querySelector('.login p').textContent=target[1];
    document.querySelector('.login .tag').textContent='ROAD RUNNERS BUSINESS';
  }
}
studyLoginView();
function studyGoogleLogin(response){if(!response||!response.credential)return;
try {
  sessionStorage.removeItem('rr-study-return');
  if(['#anual','#especiais','#biblioteca','#licencas','#imprensa','#gestao'].includes(location.hash)) {
    sessionStorage.setItem('rr-study-return',JSON.stringify([location.hash,Date.now()]));
  }
} catch(ignore){}
const form=document.createElement('form');form.method='POST';form.action='/';const fields={action:'googlesignin',credential:response.credential,business_login_csrf:<cfoutput>#serializeJSON(SESSION.businessLoginCsrf)#</cfoutput>,redirect:<cfoutput>#serializeJSON(loginReturn)#</cfoutput>};for(const [name,value]of Object.entries(fields)){const input=document.createElement('input');input.type='hidden';input.name=name;input.value=value;form.append(input)}document.body.append(form);form.submit()}
</script><script src="https://accounts.google.com/gsi/client" async defer></script>
<cfelse>
  <input type="hidden" id="csrf" value="<cfoutput>#encodeForHTMLAttribute(SESSION.businessStudyCsrf)#</cfoutput>">
  <p id="identity" class="identity"></p>
  <nav class="tabs" aria-label="Biblioteca">
    <a href="#biblioteca" id="archive-link">Meus estudos</a>
    <a href="#licencas" id="license-link">Licenças e imprensa</a>
    <a href="#anual" id="annual-link">Edição anual</a>
    <a href="#especiais" id="special-link">Especiais</a>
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
      <a href="https://roadrunners.run/estudos/?produto=colecao-2027">Explorar as amostras gratuitas →</a>
    </div>
  </section>
  <section id="biblioteca" hidden>
    <section id="my-deliveries" class="card" aria-labelledby="delivery-title" hidden>
      <h2 id="delivery-title">Leituras e licenças</h2>
      <p class="inline-notice" id="delivery-feedback" role="status" tabindex="-1"></p>
      <div id="delivery-list"></div>
      <button type="button" id="delivery-retry" class="secondary" hidden>Atualizar licenças</button>
    </section>
    <div id="archive-panel" class="card" hidden>
      <span class="tag">ARQUIVO · JANEIRO A SETEMBRO DE 2026</span>
      <h2>Brasil que Corre Provas</h2>
      <p>Esta leitura permanece disponível na sua conta e cobre os primeiros nove meses do ano.</p>
      <a id="read-link" class="button secondary" hidden>Abrir edição arquivada →</a>
    </div>
    <div id="my-preview" class="card" hidden>
      <span class="tag">ACESSO ANTECIPADO</span>
      <h2>Prévia da edição anual de 2026</h2>
      <p id="my-preview-status"></p>
      <a id="my-preview-link" class="button" hidden>Abrir prévia anual →</a>
    </div>
    <div class="shelf-grid">
      <article class="card book">
        <img src="/estudos/colecao/capas/brasil-2025.png" alt="" width="136">
        <div>
          <span class="tag">LEITURA GRATUITA</span>
          <h2>O Brasil que Corre Provas 2025</h2>
          <p>Compare os dados publicados com a série recalculada. O download exige identificação no Road Runners.</p>
          <div class="book-actions">
            <a class="button" href="https://roadrunners.run/brasilquecorreprovas/web/">Ler estudo</a>
            <a href="https://roadrunners.run/brasilquecorreprovas/">Página do PDF ↗</a>
          </div>
        </div>
      </article>
      <article class="card book">
        <img src="/estudos/colecao/capas/brasil-2026.jpg" alt="" width="136">
        <div>
          <span class="tag">EM PREPARAÇÃO</span>
          <h2>O Brasil que Corre Provas 2026</h2>
          <p id="my-interest">Acompanhe o lançamento e consulte as opções de acesso para você ou sua equipe.</p>
          <div class="book-actions">
            <a class="button" href="#anual" id="notice-link">Aviso de lançamento</a>
            <a href="#licencas" id="inquiry-link">Solicitar proposta →</a>
          </div>
        </div>
      </article>
    </div>
    <p class="muted" id="my-access"></p>
    <h2 class="explore-title">Explore também</h2>
    <div class="discover">
      <a href="https://roadrunners.run/estudos/?produto=colecao-2027"><strong>Estudos especiais ↗</strong>Veja as oito amostras da coleção de 2027.</a>
      <a href="/ads/"><strong>Publicidade ↗</strong>Conheça os espaços para sua marca nas corridas.</a>
      <a href="/eventos/"><strong>Eventos ↗</strong>Cadastre sua primeira prova ou gerencie seus eventos.</a>
    </div>
    <p class="muted">Os serviços de publicidade e eventos dependem das permissões da sua conta no Business.</p>
  </section>
  <section id="licencas" hidden>
    <div class="card">
      <span class="tag">O BRASIL QUE CORRE PROVAS 2026</span>
      <h2 id="inquiry-title">Licenças e imprensa</h2>
      <p>A edição completa está em preparação. Informe o uso previsto para solicitar uma proposta ou a avaliação de um acesso de imprensa. Acompanhe a resposta nesta página.</p>
      <p class="muted">A solicitação é gratuita. Não gera cobrança, acesso ao conteúdo ou vínculo com a empresa.</p>
      <div id="inquiry-current" hidden></div>
      <form id="inquiry" hidden>
        <div class="form-grid">
          <label>Tipo de solicitação
            <select name="profile" required>
              <option value="EMPRESA">Licença empresarial</option>
              <option value="INSTITUICAO">Licença institucional</option>
              <option value="INDIVIDUAL">Licença individual</option>
              <option value="IMPRENSA">Imprensa e criadores</option>
            </select>
          </label>
          <label id="company-label"><span>Empresa ou instituição</span>
            <input name="company" autocomplete="organization" required maxlength="160">
          </label>
          <label id="readers-label">Quantas pessoas precisam de acesso?
            <input name="readers" type="number" value="1" min="1" max="999999" step="1" required inputmode="numeric">
          </label>
        </div>
        <label>Como pretende usar o estudo?
          <textarea name="purpose" required maxlength="1200" rows="4" placeholder="Descreva o projeto, a finalidade da pesquisa ou a pauta."></textarea>
        </label>
        <p class="muted">Use apenas informações sobre o projeto. Evite dados pessoais, documentos e informações de pagamento. A equipe verá o nome e o e-mail da sua conta.</p>
        <div class="book-actions">
          <button type="submit">Enviar solicitação</button>
          <button type="button" id="inquiry-cancel" class="secondary" hidden>Cancelar edição</button>
        </div>
        <p class="inline-notice" role="status"></p>
      </form>
    </div>
    <div class="card">
      <h3>Leituras e benefícios</h3>
      <div id="my-entitlements"></div>
      <a href="/estudos/primeiro-acesso/">Consultar primeiro acesso da ABRACEO →</a>
    </div>
    <div class="card">
      <h3>Materiais de imprensa</h3>
      <a href="https://roadrunners.run/brasilquecorreprovas/imprensa/">Abrir a sala de imprensa no Road Runners ↗</a>
    </div>
  </section>
  <section id="gestao" hidden>
    <div class="card">
      <span class="tag">ADMINISTRAÇÃO</span>
      <h2>Estudos e acessos</h2>
      <p class="book-actions"><a class="button" href="/estudo/central/?aba=clientes">Central de estudos →</a><a class="button secondary" href="/estudo/central/?aba=lancamentos">Cronograma de lançamento →</a></p>
      <div id="metrics" class="metrics"></div>
      <h3>Licenças e imprensa · anual de 2026</h3>
      <p class="muted">A resposta fica disponível ao solicitante na biblioteca. Este fluxo não envia e-mail, cria vínculos ou concede acesso.</p>
      <div id="admin-inquiries"></div>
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
  <script defer src="biblioteca.js?v=biblioteca-20261228-licencas"></script>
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
