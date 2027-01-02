<cfinclude template="includes/backend.cfm"/>
<cfset VARIABLES.registrationStep = len(trim(VARIABLES.cadastroSucesso)) ? 3 : (VARIABLES.cadastroGoogleAuthenticated ? 2 : 1)/>
<cfset VARIABLES.registrationSteps = ["Identidade", "Dados", "Análise"]/>

<a href="#solicitacao" class="skip-link">Ir para a solicitação</a>
<header class="site-header">
    <div class="container header-inner">
        <a class="brand" href="/" aria-label="Road Runners Business, voltar ao início">
            <img class="business-wordmark" src="/lib/images/business.svg" alt="Road Runners Business" width="244" height="25"/>
        </a>
        <nav aria-label="Navegação do cadastro" class="cadastro-nav">
            <a href="/" class="cadastro-back">Voltar ao site</a>
            <cfinclude template="/includes/estrutura/theme_switch.cfm"/>
            <a href="/?login=1" class="login-button">Entrar <span aria-hidden="true">↗</span></a>
        </nav>
    </div>
</header>

<main class="hero cadastro-main">
    <div class="container cadastro-layout<cfif VARIABLES.registrationStep EQ 2> has-form</cfif>">
        <div class="cadastro-intro">
            <span class="kicker">Road Runners Business</span>
            <cfif VARIABLES.registrationStep EQ 3>
                <h1>Pedido <em>em análise.</em></h1>
                <p>Acompanhe a solicitação com a mesma conta Google usada no cadastro.</p>
            <cfelse>
                <h1>Solicite acesso <em>ao Business.</em></h1>
                <p>Use seu CPF ou CNPJ para cadastrar um negócio ou pedir acesso a uma conta existente. A solicitação é gratuita e passa por análise.</p>
            </cfif>
            <ol class="cadastro-journey" aria-label="Etapas da solicitação">
                <cfloop from="1" to="3" index="stepNumber">
                    <li class="cadastro-step<cfif stepNumber EQ VARIABLES.registrationStep> is-current<cfelseif stepNumber LT VARIABLES.registrationStep> is-done</cfif>" <cfif stepNumber EQ VARIABLES.registrationStep>aria-current="step"</cfif>>
                        <span aria-hidden="true"><cfif stepNumber LT VARIABLES.registrationStep>✓<cfelse>0<cfoutput>#stepNumber#</cfoutput></cfif></span>
                        <cfoutput>#VARIABLES.registrationSteps[stepNumber]#</cfoutput>
                    </li>
                </cfloop>
            </ol>
        </div>

        <section class="cadastro-panel" id="solicitacao" tabindex="-1" aria-labelledby="cadastro-form-title">
            <cfif len(trim(VARIABLES.cadastroErro))>
                <div class="cadastro-alert alert-danger" role="alert">
                    <cfoutput>#encodeForHTML(VARIABLES.cadastroErro)#</cfoutput>
                </div>
            </cfif>

            <cfif VARIABLES.registrationStep EQ 3>
                <div class="cadastro-success">
                    <h2 id="cadastro-form-title">Solicitação enviada.</h2>
                    <div class="cadastro-alert alert-success" role="status">
                        <cfoutput>#encodeForHTML(VARIABLES.cadastroSucesso)#</cfoutput>
                    </div>
                    <a href="/" class="button button-primary">Voltar ao Business <span aria-hidden="true">↗</span></a>
                    <a class="text-link" href="/cadastro/">Enviar outra solicitação</a>
                </div>
            <cfelseif VARIABLES.registrationStep EQ 1>
                <div class="cadastro-auth-gate" data-cadastro-auth-gate>
                    <svg class="identity-art" aria-hidden="true" viewBox="0 0 144 96">
                        <rect x="18" y="13" width="97" height="62" rx="7" transform="rotate(-9 67 44)" fill="#222" stroke="#535353"/>
                        <rect x="23" y="21" width="98" height="62" rx="7" fill="#292929" stroke="#878787"/>
                        <path d="M23 29q0-8 8-8h82q8 0 8 8v5H23z" fill="#3c3c3c"/>
                        <path d="M75 47h30M75 55h21M75 63h12" stroke="#bdbdbd" stroke-width="2" stroke-linecap="round"/>
                        <circle cx="49" cy="49" r="6" fill="none" stroke="currentColor" stroke-width="2"/>
                        <path d="M36 69a13 11 0 0 1 26 0z" fill="none" stroke="currentColor" stroke-width="2"/>
                        <circle cx="115" cy="76" r="17" fill="currentColor" stroke="#191919" stroke-width="4"/>
                        <path d="m108 76 5 5 9-10" fill="none" stroke="#101010" stroke-width="3"/>
                    </svg>
                    <h2 id="cadastro-form-title">Confirme sua identidade.</h2>
                    <p>Escolha a conta Google que usará no Business. O nome e o e-mail dessa conta ficarão fixos no formulário.</p>
                    <div class="cadastro-google-signin">
                      <div id="g_id_onload"
                           data-nonce="<cfoutput>#encodeForHTMLAttribute(SESSION.businessLoginNonce)#</cfoutput>"
                           data-client_id="<cfoutput>#encodeForHTMLAttribute(VARIABLES.cadastroGoogleClientId)#</cfoutput>"
                           data-callback="handleCadastroCredentialResponse"
                           data-auto_select="false"
                           data-auto_prompt="false">
                      </div>
                      <div class="g_id_signin"
                           data-type="standard"
                           data-size="large"
                           data-theme="outline"
                           data-text="signin_with"
                           data-shape="rectangular"
                           data-logo_alignment="left"
                           data-width="240">
                      </div>
                    </div>

                    <p class="auth-status" role="status" data-auth-status></p>
                    <noscript><p>Ative o JavaScript para continuar com sua conta Google.</p></noscript>
                </div>
            <cfelse>
                <h2 id="cadastro-form-title">Dados da solicitação</h2>
                <div class="cadastro-google-identity">
                    <div>
                        <small>✓ Conta Google confirmada</small>
                        <strong><cfoutput>#encodeForHTML(SESSION.cadastroGoogleIdentity.name)#</cfoutput></strong>
                        <span><cfoutput>#encodeForHTML(SESSION.cadastroGoogleIdentity.email)#</cfoutput></span>
                    </div>
                    <form method="post" action="/cadastro/" class="cadastro-google-change-form">
                        <input type="hidden" name="acao" value="trocar_conta_google"/>
                        <input type="hidden" name="cadastro_csrf" value="<cfoutput>#encodeForHTMLAttribute(SESSION.cadastroGoogleCsrf)#</cfoutput>"/>
                        <button class="cadastro-google-change" type="submit">Trocar conta</button>
                    </form>
                </div>
                <cfinclude template="includes/form.cfm"/>
            </cfif>
            <cfif VARIABLES.registrationStep NEQ 3>
                <p class="cadastro-privacy">
                    <svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
                        <rect x="4" y="10" width="16" height="12" rx="2"/><path d="M7 10V7a5 5 0 0 1 10 0v3m-5 4v4"/>
                    </svg>
                    <cfif VARIABLES.registrationStep EQ 1>O Google não compartilha sua senha com o Business.<cfelse>Usamos seus dados para analisar o pedido e administrar o acesso.</cfif>
                </p>
            </cfif>
        </section>
    </div>
</main>

<footer class="cadastro-footer">
    <div class="container">
        <span>© <cfoutput>#year(now())#</cfoutput> <a href="https://runnerhub.run/">RunnerHub</a></span>
        <nav aria-label="Ajuda">
            <a href="/#faq">Dúvidas</a>
            <a href="/?login=1&amp;redirect=%2Fsuporte%2F">Suporte</a>
            <a href="https://wa.me/message/6ZP5S5ZDJNGWE1" target="_blank" rel="noopener noreferrer">WhatsApp comercial ↗</a>
        </nav>
    </div>
</footer>

<cfif VARIABLES.registrationStep EQ 1>
<script>
  function cadastroGoogleError() {
    document.querySelector("[data-cadastro-auth-gate]").classList.add("has-auth-error");
    document.querySelector("[data-auth-status]").textContent = "Não foi possível continuar com o Google. Atualize a página e tente novamente.";
  }

  function handleCadastroCredentialResponse(response) {
    var authGate = document.querySelector("[data-cadastro-auth-gate]");

    if (!response || !response.credential) {
      cadastroGoogleError();
      return;
    }

    if (authGate) {
      authGate.classList.remove("has-auth-error");
      authGate.classList.add("is-authenticating");
      authGate.setAttribute("aria-busy", "true");
      document.querySelector("[data-auth-status]").textContent = "Confirmando sua identidade…";
    }

    document.cookie = "rr_logged_out=; Expires=Thu, 01 Jan 1970 00:00:00 GMT; Max-Age=0; Path=/; SameSite=Lax; Secure";

    var callbackForm = document.createElement("form");
    callbackForm.method = "POST";
    callbackForm.action = "/";
    var callbackFields = {action: "googlesignin", credential: response.credential,
      business_login_csrf: <cfoutput>#serializeJSON(SESSION.businessLoginCsrf)#</cfoutput>};
    Object.keys(callbackFields).forEach(function (name) {
      var input = document.createElement("input");
      input.type = "hidden";
      input.name = name;
      input.value = callbackFields[name];
      callbackForm.appendChild(input);
    });
    document.body.appendChild(callbackForm);
    callbackForm.submit();
  }
</script>
<script src="https://accounts.google.com/gsi/client" async onerror="cadastroGoogleError()"></script>
</cfif>
