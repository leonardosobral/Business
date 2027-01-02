<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>

<cfprocessingdirective pageencoding="utf-8"/>
<cfinclude template="includes/backend/backend_login.cfm"/>

<head>
    <meta charset="utf-8"/>
    <meta name="viewport" content="width=device-width, initial-scale=1"/>
    <title>Road Runners Business | Gestão de provas e campanhas</title>
    <meta name="description" content="Gerencie provas e percursos, divulgue eventos no Road Runners e acompanhe campanhas com o Road Runners Business, a plataforma de negócios do RunnerHub."/>
    <meta name="author" content="RunnerHub"/>
    <link rel="canonical" href="https://business.roadrunners.run/"/>
    <link rel="shortcut icon" href="/favicon.ico"/>

    <meta property="og:type" content="website"/>
    <meta property="og:locale" content="pt_BR"/>
    <meta property="og:title" content="Road Runners Business | Gestão de provas e campanhas"/>
    <meta property="og:description" content="Gerencie provas e percursos, divulgue eventos no Road Runners e acompanhe campanhas com o Road Runners Business, a plataforma de negócios do RunnerHub."/>
    <meta property="og:url" content="https://business.roadrunners.run/"/>
    <meta property="og:image" content="https://business.roadrunners.run/assets/img/business-social.png"/>
    <meta property="og:image:width" content="1200"/>
    <meta property="og:image:height" content="630"/>
    <meta property="og:image:alt" content="Road Runners Business — Gestão de provas e campanhas."/>

    <meta name="twitter:card" content="summary_large_image"/>
    <meta name="twitter:title" content="Road Runners Business | Gestão de provas e campanhas"/>
    <meta name="twitter:description" content="Gerencie provas e percursos, divulgue eventos no Road Runners e acompanhe campanhas com o Road Runners Business, a plataforma de negócios do RunnerHub."/>
    <meta name="twitter:image" content="https://business.roadrunners.run/assets/img/business-social.png"/>

    <meta name="twitter:image:alt" content="Road Runners Business — Gestão de provas e campanhas."/>

    <link rel="preload" href="/assets/fonts/runpro-public/display.woff2" as="font" type="font/woff2" crossorigin/>
    <link rel="preload" href="/assets/fonts/runpro-public/body.woff2" as="font" type="font/woff2" crossorigin/>
    <link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1"/>
    <link rel="stylesheet" href="/assets/css/runpro-public.css?v=20270102-1"/>
    <script src="/assets/js/runpro-public.js?v=20261206" defer></script>
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body>
    <a class="skip-link" href="#conteudo">Ir para o conteúdo</a>
    <header class="site-header" data-site-header>
        <div class="container header-inner">
            <a href="#inicio" class="brand" aria-label="Road Runners Business, início"><img class="business-wordmark" src="/lib/images/business.svg" alt="Road Runners Business" width="244" height="25"/></a>
            <button class="menu-toggle" type="button" aria-label="Menu" aria-controls="menu" aria-expanded="false" data-menu-toggle><span></span></button>
            <nav id="menu" aria-label="Navegação principal" data-main-nav>
                <a href="#solucoes">Soluções</a>
                <a href="#como-comecar">Como começar</a>
                <a href="#ecossistema">Ecossistema</a>
                <a href="#faq">Dúvidas</a>
                <cfinclude template="/includes/estrutura/theme_switch.cfm"/>
            </nav>
            <button type="button" class="login-button" data-login-open>Entrar <span aria-hidden="true">↗</span></button>
        </div>
    </header>

    <main id="conteudo">
        <section id="inicio" class="hero">
            <div class="container hero-grid">
                <div class="hero-copy">
                    <span class="kicker"><span class="hero-audience">Para organizadores e marcas</span><span class="hero-signature">Road Runners Business</span></span>
                    <h1>Gerencie provas<br/>e campanhas em<br/><em>um só lugar.</em></h1>
                    <p>Organize percursos, divulgue eventos no Road Runners e acompanhe o desempenho das suas campanhas.</p>
                    <div class="actions">
                        <a class="button button-primary" href="/cadastro/">Solicitar acesso <span aria-hidden="true">↗</span></a>
                        <a class="text-link" href="#solucoes">Ver o painel em ação <span aria-hidden="true">↓</span></a>
                    </div>
                    <p class="note">Solicitação gratuita com conta Google e CPF ou CNPJ.<br/>A liberação depende de análise.</p>
                </div>

                <figure class="route-preview" aria-labelledby="demo-title">
                    <figcaption><span class="preview-section">Eventos <b>›</b> Percursos</span><span class="demo-label">Demonstração</span></figcaption>
                    <div class="preview-header">
                        <strong id="demo-title">Corrida da Orla</strong>
                        <div class="distances" role="group" aria-label="Escolha um percurso de exemplo">
                            <button type="button" aria-pressed="false" data-route="5">5 km</button>
                            <button type="button" aria-pressed="true" data-route="10">10 km</button>
                            <button type="button" aria-pressed="false" data-route="21">21 km</button>
                        </div>
                    </div>
                    <svg class="route-map" viewBox="0 0 620 310" role="img" aria-label="Mapa ilustrativo de um circuito com largada e chegada na orla">
                        <path class="route-line" id="route-line" d="M162 111L208 98Q222 94 237 100Q265 110 292 103L363 82Q382 77 398 82L452 96L375 194L200 244Z"/>
                        <path id="route-arrows" d="M325 85l10 5-6 9M291 210l-7 10 11 5"/>
                        <circle class="start" cx="162" cy="111" r="9"/>
                        <g transform="translate(162 111)">
                            <path fill="#fff" d="M-20-54h40v34H6l-6 7-6-7h-14z"/>
                            <path fill="#151515" d="M-10-47h2v22h-2zm2 0h6v6h-6zm12 0h6v6H4zm-6 6h6v6h-6zm-6 6h6v6h-6zm12 0h6v6H4z"/>
                        </g>
                    </svg>
                    <div class="route-stats" aria-live="polite" aria-atomic="true">
                        <div>Distância<strong id="distance">10 km</strong></div>
                        <div>Ganho de elevação<strong id="gain">48 m</strong></div>
                        <div>Altimetria
                            <svg viewBox="0 0 200 40" preserveAspectRatio="none" aria-hidden="true">
                                <defs><linearGradient id="chart" x2="0" y2="1" gradientUnits="objectBoundingBox">
                                    <stop stop-color="#f4b120" stop-opacity=".55"/><stop offset="1" stop-color="#f4b120" stop-opacity="0"/>
                                </linearGradient></defs>
                                <path id="altitude" d="M0 35L8 33 13 34 22 28 31 31 42 25 52 27 64 19 71 21 79 11 84 13 94 3 101 7 109 17 116 16 128 28 139 30 148 27 160 29 170 25 184 32 192 31 200 35"/>
                            </svg>
                        </div>
                    </div>
                </figure>
            </div>
        </section>

        <section class="section" id="solucoes">
            <div class="container" id="para-quem">
                <span class="kicker">Soluções por perfil</span>
                <h2>O que você faz na corrida?</h2>
                <div class="profiles" role="tablist" aria-label="Perfil de atuação">
                    <button type="button" role="tab" aria-selected="true" tabindex="0" aria-controls="evento" id="tab-evento"><svg aria-hidden="true" viewBox="0 0 24 24"><path d="M5 21V4m0 1c4-4 10 4 15 0v11c-5 4-11-4-15 0"/></svg>Organizadores</button>
                    <button type="button" role="tab" aria-selected="false" tabindex="-1" aria-controls="midia" id="tab-midia"><svg aria-hidden="true" viewBox="0 0 24 24"><path d="M4 9h5l11-5v16L9 15H4zm5 0v6m-4 0 2 5h4l-2-5"/></svg>Marcas e agências</button>
                    <button type="button" role="tab" aria-selected="false" tabindex="-1" aria-controls="canais" id="tab-conteudo"><svg aria-hidden="true" viewBox="0 0 24 24"><path d="M2 4h20v16H2zM2 9h20M6 13h5m-5 3h11"/></svg>Canais e criadores</button>
                    <button type="button" role="tab" aria-selected="false" tabindex="-1" aria-controls="conta" id="tab-conta"><svg aria-hidden="true" viewBox="0 0 24 24"><path d="M3 7h18v14H3zM8 7V3h8v4M3 12l9 2 9-2m-9 0v4"/></svg>Assessorias e fornecedores</button>
                </div>
                <div class="profile" role="tabpanel" tabindex="0" id="evento" aria-labelledby="tab-evento">
                    <div class="profile-copy">
                        <h3>Sua prova no Road Runners</h3>
                        <p>Solicite o vínculo do evento para administrar as informações da prova. Com as permissões liberadas, revise o percurso e mantenha os atletas informados.</p>
                        <ul><li>Dados e datas da prova</li><li>Mapas GPX e altimetria</li><li>Comunicação com atletas e CRM</li></ul>
                        <a class="text-link" href="/cadastro/">Solicitar acesso <span aria-hidden="true">↗</span></a>
                    </div>
                    <figure class="screen">
                        <img src="/assets/img/runpro-public/evento.webp" srcset="/assets/img/runpro-public/evento-sm.webp 480w, /assets/img/runpro-public/evento.webp 960w" sizes="(max-width: 500px) 92vw, (max-width: 800px) 90vw, 540px" width="960" height="720" loading="lazy" decoding="async" alt="Busca da Corrida da Orla com a opção de solicitar o vínculo."/>
                        <figcaption>Painel do Business · Dados de demonstração</figcaption>
                    </figure>
                </div>
                <div class="profile" role="tabpanel" tabindex="0" id="midia" aria-labelledby="tab-midia">
                    <div class="profile-copy">
                        <h3>Acompanhe o retorno da mídia</h3>
                        <p>Escolha onde anunciar, defina o orçamento e acompanhe a entrega. Agências podem gerenciar anúncios e banners de clientes que autorizaram o acesso.</p>
                        <ul><li>Impressões, cliques e taxa de cliques</li><li>Investimento por período</li><li>Campanhas e desafios de marca</li></ul>
                        <a class="text-link" href="/cadastro/">Solicitar acesso <span aria-hidden="true">↗</span></a>
                    </div>
                    <figure class="screen">
                        <img src="/assets/img/runpro-public/midia.webp" srcset="/assets/img/runpro-public/midia-sm.webp 480w, /assets/img/runpro-public/midia.webp 960w" sizes="(max-width: 500px) 92vw, (max-width: 800px) 90vw, 540px" width="960" height="720" loading="lazy" decoding="async" alt="Campanha com 44.950 impressões, 899 cliques e taxa de cliques de 2%."/>
                        <figcaption>Painel do Business · Dados de demonstração</figcaption>
                    </figure>
                </div>
                <div class="profile" role="tabpanel" tabindex="0" id="canais" aria-labelledby="tab-conteudo">
                    <div class="profile-copy">
                        <h3>Publique a agenda no seu site</h3>
                        <p>Selecione as provas que fazem sentido para o seu público. Confira a prévia e incorpore a agenda no domínio autorizado do seu canal.</p>
                        <ul><li>Seleção de eventos</li><li>Datas, cidades e distâncias</li><li>Distribuição de conteúdo no seu canal</li></ul>
                        <a class="text-link" href="/cadastro/">Solicitar acesso <span aria-hidden="true">↗</span></a>
                    </div>
                    <figure class="screen">
                        <img src="/assets/img/runpro-public/conteudo.webp" srcset="/assets/img/runpro-public/conteudo-sm.webp 480w, /assets/img/runpro-public/conteudo.webp 960w" sizes="(max-width: 500px) 92vw, (max-width: 800px) 90vw, 540px" width="960" height="720" loading="lazy" decoding="async" alt="Prévia de uma agenda com duas provas, locais, datas e distâncias."/>
                        <figcaption>Painel do Business · Dados de demonstração</figcaption>
                    </figure>
                </div>
                <div class="profile" role="tabpanel" tabindex="0" id="conta" aria-labelledby="tab-conta">
                    <div class="profile-copy">
                        <h3>Peça acesso para sua equipe</h3>
                        <p>Descreva seus serviços e informe com quais eventos ou empresas trabalha. A equipe avalia quais ferramentas e permissões liberar para o seu perfil.</p>
                        <ul><li>Cadastro como profissional ou empresa</li><li>Solicitação de acesso a uma conta</li><li>Acompanhamento da análise pelo painel</li></ul>
                        <a class="text-link" href="/cadastro/">Solicitar acesso <span aria-hidden="true">↗</span></a>
                    </div>
                    <figure class="screen">
                        <img src="/assets/img/runpro-public/conta.webp" srcset="/assets/img/runpro-public/conta-sm.webp 480w, /assets/img/runpro-public/conta.webp 960w" sizes="(max-width: 500px) 92vw, (max-width: 800px) 90vw, 540px" width="960" height="720" loading="lazy" decoding="async" alt="Painel com o protocolo da solicitação e o status de conta em análise."/>
                        <figcaption>Painel do Business · Dados de demonstração</figcaption>
                    </figure>
                </div>
            </div>
        </section>

        <section class="section shaded" id="como-comecar">
            <div class="container">
                <span class="kicker">Como começar</span>
                <h2>Da primeira prova à campanha.</h2>
                <p>Veja como um organizador pode preparar a divulgação da Corrida da Orla.</p>
                <ol class="steps">
                    <li><h3>Solicite o acesso</h3><p>Entre com o Google, informe CPF ou CNPJ e descreva sua atuação. Se a conta já existe, aguarde a liberação da equipe.</p></li>
                    <li><h3>Encontre a prova</h3><p>Com acesso provisório a uma nova conta, busque a Corrida da Orla no Road Runners e solicite o vínculo durante a análise.</p></li>
                    <li><h3>Prepare a campanha</h3><p>Após o pedido, escolha onde anunciar, defina o orçamento e salve o rascunho. A veiculação é paga e depende das aprovações.</p></li>
                </ol>
                <a class="text-link" href="/cadastro/">Solicitar acesso <span aria-hidden="true">↗</span></a>
            </div>
        </section>

        <section class="section" id="ecossistema">
            <div class="container">
                <span class="kicker">Ecossistema RunnerHub</span>
                <h2>Da agenda à transmissão.</h2>
                <div class="products">
                    <a href="https://roadrunners.run/"><strong>Road Runners</strong><span>Divulgue a prova na agenda e aproxime-se da comunidade de corredores.</span></a>
                    <a href="https://openresults.run/"><strong>Open Results</strong><span>Consulte resultados de provas, rankings e o histórico de desempenho dos atletas.</span></a>
                    <a href="https://runnerhub.run/runtv/"><strong>RunTV</strong><span>Leve posições, parciais e patrocinadores à transmissão ao vivo da prova.</span></a>
                </div>
                <a class="text-link" href="https://runnerhub.run/">Conhecer o RunnerHub <span aria-hidden="true">↗</span></a>
            </div>
        </section>

        <section class="section shaded" id="faq">
            <div class="container faq-grid">
                <div>
                    <span class="kicker">Dúvidas e contato</span>
                    <h2>Antes de começar.</h2>
                    <a class="text-link" href="https://wa.me/message/6ZP5S5ZDJNGWE1" target="_blank" rel="noopener noreferrer">Falar com o comercial no WhatsApp <span aria-hidden="true">↗</span></a>
                </div>
                <div class="faq-list">
                    <details><summary>O que é gratuito?</summary>
                        <p>A solicitação de acesso é gratuita. Mídia, serviços e determinados módulos têm condições comerciais próprias. Confira o orçamento antes de enviar uma campanha.</p>
                    </details>
                    <details><summary>Preciso ter uma empresa?</summary>
                        <p>Você pode solicitar acesso com CPF ou CNPJ. Use sua conta Google e informe seu perfil de atuação. Os recursos disponíveis dependem da análise da conta e das suas permissões.</p>
                    </details>
                    <details><summary>Posso vincular uma prova durante a análise?</summary>
                        <p>Se a nova conta tiver acesso provisório, você já pode pedir o vínculo e, em seguida, preparar uma campanha em rascunho. O pedido depende de aprovação. Quem solicita acesso a uma conta existente precisa aguardar a liberação.</p>
                    </details>
                    <details id="inteligencia"><summary>Quais indicadores posso consultar? E o Run BI?</summary>
                        <p>Quem gerencia campanhas pode consultar impressões e cliques. Organizadores com acesso a percursos podem conferir distância e elevação. A integração do Run BI ao Business está em desenvolvimento, com liberação gradual.</p>
                    </details>
                    <details><summary>Já tenho acesso. Como peço ajuda?</summary>
                        <p><a href="/?login=1&amp;redirect=%2Fsuporte%2F">Entre para acessar o suporte</a> com a conta Google que você usa no Business. Se não conseguir entrar, fale com a equipe pelo WhatsApp.</p>
                    </details>
                </div>
            </div>
        </section>
        <section class="section closing">
            <div class="container"><h2>Comece a usar o Business.</h2>
                <div class="actions"><a class="button button-primary" href="/cadastro/">Solicitar acesso <span aria-hidden="true">↗</span></a>
                    <button type="button" class="text-link" data-login-open>Já tenho acesso <span aria-hidden="true">↗</span></button>
                </div>
            </div>
        </section>
    </main>
    <footer>
        <div class="container">
            <div><a href="#inicio" class="brand" aria-label="Road Runners Business, voltar ao início"><img class="business-wordmark" src="/lib/images/business.svg" alt="Road Runners Business" width="218" height="22"/></a>
                <span>© <cfoutput>#year(now())#</cfoutput> <a href="https://runnerhub.run/">RunnerHub</a></span>
            </div>
            <nav aria-label="Ajuda"><a href="#faq">Dúvidas</a><a href="/?login=1&amp;redirect=%2Fsuporte%2F">Entrar para acessar o suporte</a></nav>
            <nav aria-label="Redes sociais">
                <a href="https://www.instagram.com/runnerhub.run/">Instagram</a>
                <a href="https://www.linkedin.com/company/runnerhub/">LinkedIn</a>
                <a href="https://www.facebook.com/runnerhub.run">Facebook</a>
                <a href="https://www.strava.com/clubs/runnerhub">Strava</a>
            </nav>
        </div>
    </footer>

    <cfset VARIABLES.loginResearchRedirect = isDefined("URL.redirect")
        AND left(trim(URL.redirect & ""), 10) EQ "/pesquisa/"
        AND left(trim(URL.redirect & ""), 2) NEQ "//"
        AND NOT find("\", URL.redirect & "")
        AND NOT find(chr(10), URL.redirect & "")
        AND NOT find(chr(13), URL.redirect & "")/>
    <cfset VARIABLES.loginHealthRedirect = isDefined("URL.redirect")
        AND left(trim(URL.redirect & ""), len("/saude-eventos/central/")) EQ "/saude-eventos/central/"
        AND left(trim(URL.redirect & ""), 2) NEQ "//"
        AND NOT find("\", URL.redirect & "")
        AND NOT find(chr(10), URL.redirect & "")
        AND NOT find(chr(13), URL.redirect & "")/>
    <cfif VARIABLES.loginResearchRedirect>
        <cfset SESSION.researchLoginRedirect = trim(URL.redirect & "")/>
    </cfif>
    <div class="login-modal" aria-hidden="true" data-login-modal>
        <div class="login-backdrop" data-login-close></div>
        <div class="login-dialog" role="dialog" aria-modal="true" aria-labelledby="login-title">
            <button class="modal-close" type="button" aria-label="Fechar" data-login-close>
                <span aria-hidden="true">×</span>
            </button>
            <img class="business-wordmark login-logo" src="/lib/images/business.svg" alt="Road Runners Business" width="218" height="22"/>
            <cfif VARIABLES.loginResearchRedirect>
                <span class="login-kicker">Conta Road Runners</span>
                <h2 id="login-title">Entre para continuar a entrevista.</h2>
                <p>Use sua conta Google. Depois do login, você voltará automaticamente para a pesquisa.</p>
            <cfelseif VARIABLES.loginHealthRedirect>
                <span class="login-kicker">Central de Saúde</span>
                <h2 id="login-title">Entre para acessar a operação médica.</h2>
                <p>Depois do login, você voltará a esta Central. Se ainda não possuir permissão, poderá solicitar o perfil Médico.</p>
            <cfelseif structKeyExists(URL,"redirect") AND URL.redirect EQ "/suporte/">
                <span class="login-kicker">Suporte do Business</span>
                <h2 id="login-title">Entre para pedir ajuda.</h2>
                <p>Use a conta Google autorizada a acessar o painel. Se não conseguir entrar, <a href="https://wa.me/message/6ZP5S5ZDJNGWE1" target="_blank" rel="noopener noreferrer">fale com a equipe do RunnerHub pelo WhatsApp</a>.</p>
            <cfelse>
                <span class="login-kicker">Acesso ao Business</span>
                <h2 id="login-title">Bem-vindo de volta.</h2>
                <p>Use a mesma conta Google da sua solicitação de acesso.</p>
            </cfif>

            <div class="google-login-wrap">
                <cfif structKeyExists(URL,"auth_error")>
                    <p class="text-danger" role="alert">Não foi possível confirmar seu login. Tente novamente com o Google.</p>
                </cfif>
                <div id="g_id_onload"
                     data-client_id="921450846888-qa9a1alk06v6i0ao4jbiihdfrn8j7528.apps.googleusercontent.com"
                     data-callback="handleCredentialResponse"
                     data-nonce="<cfoutput>#encodeForHTMLAttribute(SESSION.businessLoginNonce)#</cfoutput>"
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

            <cfif NOT VARIABLES.loginResearchRedirect AND NOT VARIABLES.loginHealthRedirect>
                <div class="login-divider"><span>ou</span></div>
                <p class="login-new">Ainda não tem acesso?</p>
                <a class="button button-primary" href="/cadastro/">Solicitar acesso gratuito</a>
                <small>O cadastro passa por uma análise da equipe RunnerHub.</small>
            </cfif>
        </div>
    </div>

    <script>
        function handleCredentialResponse(response) {
            if (window.location.search.indexOf("logout=1") >= 0 && response && response.select_by === "auto") {
                return;
            }

            document.cookie = "rr_logged_out=; Expires=Thu, 01 Jan 1970 00:00:00 GMT; Max-Age=0; Path=/; SameSite=Lax; Secure";
            if (!response || !response.credential) return;
            var callbackForm = document.createElement("form");
            callbackForm.method = "POST";
            callbackForm.action = "/";
            var callbackFields = {action: "googlesignin", credential: response.credential, runpro_home: "1",
                business_login_csrf: <cfoutput>#serializeJSON(SESSION.businessLoginCsrf)#</cfoutput>};
            var requestedRedirect = new URLSearchParams(window.location.search).get("redirect") || "";
            if (requestedRedirect.indexOf("/") === 0 && requestedRedirect.indexOf("//") !== 0 && requestedRedirect.indexOf("\\") < 0) {
                callbackFields.redirect = requestedRedirect;
            }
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

        function signOut(event) {
            if (event && typeof event.preventDefault === "function") {
                event.preventDefault();
            }

            try {
                if (window.google && google.accounts && google.accounts.id) {
                    google.accounts.id.disableAutoSelect();
                }
            } catch (error) {
                console.warn("Google signOut indisponível, usando logout local.", error);
            }

            window.location.href = "/logout.cfm";
            return false;
        }
    </script>
    <script src="https://accounts.google.com/gsi/client" async></script>
</body>
</html>
