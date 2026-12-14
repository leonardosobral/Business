<cfprocessingdirective pageencoding="utf-8"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/portal/funil/"/>
<cfinclude template="../../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../../includes/backend/require_real_platform_context.cfm"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<!DOCTYPE html>
<html lang="pt-br">
<cfinclude template="../../../includes/estrutura/head.cfm"/>
<link rel="stylesheet" href="/portal/funil/retrospectiva/painel.css?v=20261214-1"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../../includes/estrutura/header.cfm"/>
    <main style="margin-top:-55px"><div class="runpro-main-content">
        <section id="rr-recap" class="business-page py-4" aria-labelledby="recap-title">
            <a class="recap-back" href="/portal/funil/"><i class="fa-solid fa-arrow-left" aria-hidden="true"></i> Funil</a>
            <div class="recap-heading">
                <h1 id="recap-title" class="business-page-title">Retrospectiva na Corrida</h1>
                <span id="recap-updated"></span>
            </div>
            <form id="recap-filters" class="business-panel" aria-label="Filtros da retrospectiva">
                <label>De<input type="date" name="de" required/></label>
                <label>Até<input type="date" name="ate" required/></label>
                <label>Ano do vídeo<select name="ano" required></select></label>
                <label>Atleta verificado<select name="selo" required>
                    <option value="todos">Todos</option>
                    <option value="com">Com selo</option>
                    <option value="sem">Sem selo</option>
                </select></label>
                <label>Ambiente<select name="ambiente" required>
                    <option value="prod">Produção</option>
                    <option value="dev">DEV</option>
                    <option value="beta">Beta</option>
                </select></label>
                <label class="recap-check"><input type="checkbox" name="internos" value="1"/> Incluir internos</label>
                <button type="submit" class="btn btn-warning">Aplicar filtros</button>
            </form>
            <p id="recap-status" role="status" aria-live="polite">Consultando o funil…</p>
            <noscript>Ative o JavaScript para consultar a retrospectiva.</noscript>
            <div id="recap-results" aria-busy="true" hidden>
                <div class="recap-kpis">
                    <article class="business-panel">
                        <h2><i class="fa-solid fa-users" aria-hidden="true"></i> Atletas únicos</h2>
                        <strong data-count="athletes"></strong>
                        <p><span data-count="opened"></span> aberturas do modal</p>
                    </article>
                    <article class="business-panel">
                        <h2><i class="fa-solid fa-film" aria-hidden="true"></i> Vídeos gerados</h2>
                        <strong data-count="success"></strong>
                        <p><span data-count="cachehits"></span> usos de cache à parte</p>
                    </article>
                    <article class="business-panel">
                        <h2><i class="fa-solid fa-download" aria-hidden="true"></i> Downloads acionados</h2>
                        <strong data-count="downloads"></strong>
                        <p>Cliques em Baixar</p>
                    </article>
                    <article class="business-panel">
                        <h2><i class="fa-solid fa-share-nodes" aria-hidden="true"></i> Compartilhamentos acionados</h2>
                        <strong data-count="shares"></strong>
                        <p>Cliques em Compartilhar</p>
                    </article>
                </div>
                <div class="recap-tabs" role="tablist" aria-label="Análises da retrospectiva">
                    <button id="recap-tab-funil" role="tab" aria-controls="recap-funil" aria-selected="true" data-tab="funil">Conversão</button>
                    <button id="recap-tab-diario" role="tab" aria-controls="recap-diario" aria-selected="false" tabindex="-1" data-tab="diario">Por dia</button>
                    <button id="recap-tab-diagnostico" role="tab" aria-controls="recap-diagnostico" aria-selected="false" tabindex="-1" data-tab="diagnostico">Diagnóstico</button>
                </div>
                <section id="recap-funil" role="tabpanel" aria-labelledby="recap-tab-funil" tabindex="0">
                    <div class="recap-split">
                        <article class="business-panel">
                            <div class="recap-heading">
                                <h2>Conversão por abertura</h2>
                                <strong class="recap-rate" data-rate="converted/opened"></strong>
                            </div>
                            <p>Cada abertura conta uma vez por etapa. As barras mostram a parcela do total de aberturas.</p>
                            <ol id="recap-stages"></ol>
                            <p>Gerar vídeo · <span data-count="started"></span> aberturas com início de geração e <span data-count="completed"></span> com conclusão. Em <span data-count="cached"></span> aberturas, o atleta recuperou o vídeo do cache.</p>
                            <p>Após o vídeo ficar pronto, um clique em uma ou nas duas opções conta como uma conversão.</p>
                        </article>
                        <article class="business-panel">
                            <h2>Após o vídeo ficar pronto</h2>
                            <dl>
                                <div><dt>Com clique em Baixar</dt><dd data-count="downloaded"></dd></div>
                                <div><dt>Com clique em Compartilhar</dt><dd data-count="shared"></dd></div>
                                <div><dt>Com os dois cliques</dt><dd id="recap-both"></dd></div>
                                <div><dt>Com pelo menos uma ação</dt><dd data-rate="converted/ready"></dd></div>
                            </dl>
                            <h2>Sem vídeo pronto</h2>
                            <dl>
                                <div><dt>Abandono</dt><dd><span data-count="abandoned"></span> · <span data-rate="abandoned/opened"></span></dd></div>
                                <div><dt>Ainda em aberto</dt><dd data-count="pending"></dd></div>
                            </dl>
                            <p>Conta como abandono fechar o modal ou ficar 30 minutos sem atividade antes de o vídeo ficar pronto. A taxa usa o total de aberturas.</p>
                        </article>
                    </div>
                    <article class="business-panel">
                        <h2>Conversão por selo</h2>
                        <div id="recap-badges"></div>
                        <p>As etapas contam aberturas. Cada atleta conta uma vez por grupo e pode aparecer nos dois grupos se o selo mudar.</p>
                    </article>
                </section>
                <section id="recap-diario" role="tabpanel" aria-labelledby="recap-tab-diario" tabindex="0" hidden>
                    <article class="business-panel">
                        <div class="recap-heading">
                            <h2>Evolução diária</h2>
                            <div class="recap-key"><span>Aberturas</span><span>Conversões</span></div>
                        </div>
                        <p>As ações ficam no dia em que o atleta abriu o modal, mesmo que tenha clicado depois. Um atleta pode aparecer em vários dias.</p>
                        <div id="recap-chart" aria-hidden="true"></div>
                        <div id="recap-days"></div>
                    </article>
                </section>
                <section id="recap-diagnostico" role="tabpanel" aria-labelledby="recap-tab-diagnostico" tabindex="0" hidden>
                    <div class="recap-split">
                        <article class="business-panel">
                            <h2>Geração de novos vídeos</h2>
                            <dl>
                                <div><dt>Tentativas</dt><dd data-count="attempts"></dd></div>
                                <div><dt>Concluídas</dt><dd><span data-count="success"></span> · <span data-rate="success/attempts"></span></dd></div>
                                <div><dt>Canceladas</dt><dd data-count="cancelled"></dd></div>
                                <div><dt>Com erro</dt><dd data-count="failed"></dd></div>
                                <div><dt>Usos de cache, fora das tentativas</dt><dd data-count="cachehits"></dd></div>
                            </dl>
                            <p>Uma abertura pode ter várias tentativas. A taxa de sucesso considera todas as tentativas de gerar um novo vídeo.</p>
                        </article>
                        <article class="business-panel">
                            <h2>Compartilhamento pelo dispositivo</h2>
                            <dl>
                                <div><dt>Cliques em Compartilhar</dt><dd data-count="shares"></dd></div>
                                <div><dt>Retornos de sucesso do sistema</dt><dd data-count="shareok"></dd></div>
                                <div><dt>Cancelamentos</dt><dd data-count="sharecancel"></dd></div>
                                <div><dt>Erros</dt><dd data-count="shareerror"></dd></div>
                            </dl>
                            <p>O retorno de sucesso indica que o sistema aceitou a ação. A entrega ao destinatário depende do aplicativo escolhido.</p>
                        </article>
                    </div>
                    <article class="business-panel">
                        <h2>Motivos dos erros</h2>
                        <p>Prévia da capa · <span data-count="previewerror"></span> &nbsp; Geração · <span data-count="failed"></span> &nbsp; Compartilhamento · <span data-count="shareerror"></span></p>
                        <div id="recap-errors"></div>
                    </article>
                    <article class="business-panel">
                        <h2>Desempenho por dispositivo</h2>
                        <p>Combinações com mais erros aparecem primeiro. A taxa de sucesso mede apenas a geração de vídeos novos.</p>
                        <div id="recap-devices"></div>
                    </article>
                </section>
                <p class="recap-note"><i class="fa-solid fa-circle-info" aria-hidden="true"></i> Os cliques registram a intenção de baixar ou compartilhar. O navegador não confirma se o arquivo foi salvo ou entregue. O traço indica uma taxa sem base de cálculo.</p>
            </div>
        </section>
    </div></main>
    <cfinclude template="../../../includes/estrutura/footer.cfm"/>
    <script src="/portal/funil/retrospectiva/painel.js?v=20261214-1" defer></script>
</body>
</html>
