<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/portal/runtv/"/>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/require_real_platform_context.cfm"/>
<!DOCTYPE html>
<html lang="pt-br">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<link rel="stylesheet" href="/portal/runtv/runtv.css?v=20261218-2"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top:-55px"><div class="runpro-main-content">
        <section id="rt-quotes" class="business-page py-4" aria-labelledby="rt-title">
            <div class="business-page-header mb-3">
                <div class="business-label">Marketing e audiência / Audiência e relacionamento</div>
                <h1 class="business-page-title mb-1" id="rt-title">RunTV</h1>
                <p class="mb-0">Pedidos de orçamento</p>
            </div>

            <details id="rt-options" class="business-panel mb-3" open>
                <summary>Busca e filtros<span id="rt-count"></span></summary>
                <form id="rt-filters" method="post" role="search" autocomplete="off">
                    <label class="rt-search">Buscar
                        <input name="busca" type="search" maxlength="120" placeholder="Evento, nome, e-mail ou telefone"/>
                    </label>
                    <label>Produto
                        <select name="produto">
                            <option value="todos">Todos</option>
                            <option value="runtv">RunTV</option>
                            <option value="pacote">Pacote RunTV</option>
                        </select>
                    </label>
                    <label>Recebido de<input name="de" type="date"/></label>
                    <label>Até<input name="ate" type="date"/></label>
                    <div class="rt-actions">
                        <button type="submit" class="btn btn-warning">Filtrar</button>
                        <button id="rt-clear" type="button" class="btn btn-outline-light">Limpar</button>
                    </div>
                </form>
            </details>

            <div class="business-kpi-grid mb-3" aria-label="Resumo dos pedidos filtrados">
                <div class="business-kpi"><small>Total de pedidos</small><strong class="business-kpi-value" id="rt-total">—</strong></div>
                <div class="business-kpi"><small>RunTV</small><strong class="business-kpi-value" id="rt-runtv">—</strong></div>
                <div class="business-kpi"><small>Pacote RunTV</small><strong class="business-kpi-value" id="rt-pacote">—</strong></div>
                <div class="business-kpi"><small>Últimos 7 dias</small><strong class="business-kpi-value" id="rt-recentes">—</strong></div>
            </div>

            <section class="business-panel" aria-labelledby="rt-list-title">
                <div class="rt-toolbar">
                    <div>
                        <h2 id="rt-list-title" class="h5 mb-1" tabindex="-1">Pedidos recebidos</h2>
                        <div id="rt-status" class="business-meta small" role="status">Consultando pedidos…</div>
                    </div>
                    <div class="rt-actions">
                        <label class="small"><input id="rt-auto" type="checkbox" checked/> Atualizar a cada minuto</label>
                        <button id="rt-refresh" class="btn btn-outline-warning" type="button">
                            <i class="fa-solid fa-rotate-right me-2" aria-hidden="true"></i>Atualizar
                        </button>
                    </div>
                </div>
                <div id="rt-results" aria-busy="true">
                    <p id="rt-message" hidden></p>
                    <table id="rt-table" hidden aria-labelledby="rt-list-title">
                        <thead><tr>
                            <th scope="col">Recebido em</th>
                            <th scope="col">Produto</th>
                            <th scope="col">Evento</th>
                            <th scope="col">Data prevista</th>
                            <th scope="col">Contato</th>
                            <th scope="col">Envio e entrega de e-mails</th>
                        </tr></thead>
                        <tbody></tbody>
                    </table>
                    <nav id="rt-pager" aria-label="Páginas de pedidos" hidden>
                        <button type="button" class="btn btn-outline-light" id="rt-prev">Anterior</button>
                        <span id="rt-page" class="small"></span>
                        <button type="button" class="btn btn-outline-light" id="rt-next">Próxima</button>
                    </nav>
                </div>
                <noscript>Ative o JavaScript para consultar os pedidos.</noscript>
            </section>
        </section>
    </div></main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <script src="/portal/runtv/runtv.js?v=20261218-2" defer></script>
</body>
</html>
