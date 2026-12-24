<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"/><cfabort/></cfif>
<link rel="stylesheet" href="/administracao/fila-strava/fila.css?v=20261224-1">
<section id="sq" class="business-page" aria-labelledby="sq-title">
    <header class="sq-heading">
        <div>
            <div class="sq-eyebrow"><i class="fa-brands fa-strava" aria-hidden="true"></i> Sincronização de atividades</div>
            <h1 id="sq-title">Fila Strava</h1>
            <div class="sq-sub" id="sq-fresh" aria-live="polite">Consultando a fila…</div>
        </div>
        <div class="sq-tools">
            <label class="sq-switch"><input type="checkbox" id="sq-auto" checked> A cada minuto</label>
            <button class="sq-btn sq-primary" id="sq-refresh" type="button"><i class="fa-solid fa-rotate" aria-hidden="true"></i> Atualizar</button>
        </div>
    </header>
    <div id="sq-alert" role="alert" hidden></div>
    <div id="sq-feedback" role="status" hidden></div>
    <div class="sq-metrics">
        <div class="sq-metric">
            <div>Atletas na fila</div><strong id="sq-total">—</strong><small id="sq-pending">Avisos e percursos</small>
        </div>
        <div class="sq-metric">
            <div>Espera média</div><strong id="sq-avg">—</strong><small id="sq-hour">Por atleta</small>
        </div>
        <div class="sq-metric">
            <div>Maior espera</div><strong id="sq-max">—</strong><small id="sq-oldest">Pendência mais antiga</small>
        </div>
        <div class="sq-quota">
            <div><b>Cota disponível</b><span id="sq-sample">Último lote</span></div>
            <div class="sq-meter"><span>15 min</span><progress id="sq-window-meter" max="600" aria-label="Saldo de 15 minutos"></progress><b id="sq-window">—</b></div>
            <div class="sq-meter"><span>Dia</span><progress id="sq-day-meter" max="30000" aria-label="Saldo diário"></progress><b id="sq-day">—</b></div>
            <small>Menor saldo entre as cotas geral e de leitura.</small>
        </div>
    </div>
    <div class="sq-panel">
        <div class="sq-nav">
            <nav aria-label="Visão da sincronização">
                <a href="?aba=fila" id="sq-queue-tab" aria-current="page">Atletas <span id="sq-badge">—</span></a>
                <a href="?aba=lotes" id="sq-runs-tab">Últimos lotes</a>
            </nav>
            <span class="sq-job" id="sq-job">Horário de Brasília</span>
        </div>
        <section id="sq-queue" aria-label="Atletas aguardando">
            <div class="sq-filters">
                <label class="sq-search"><i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i>
                    <input id="sq-q" type="search" maxlength="100" placeholder="Buscar por nome ou ID" aria-label="Buscar por nome ou ID">
                </label>
                <select id="sq-challenge" aria-label="Desafio ou origem">
                    <option value="">Todos os desafios</option><option value="tsd">Todo Santo Dia</option>
                    <option value="go">GoRunners</option><option value="foco">Foco</option><option value="legacy">Foco anterior</option>
                </select>
                <select id="sq-age" aria-label="Espera mínima">
                    <option value="0">Qualquer espera</option><option value="15">A partir de 15 min</option>
                    <option value="60">A partir de 1 h</option><option value="180">A partir de 3 h</option>
                </select>
                <button type="button" class="sq-link" id="sq-reset">Limpar</button>
            </div>
            <div class="sq-info"><span id="sq-results" role="status"></span><span>Todo Santo Dia → GoRunners → Foco · Maior espera primeiro em cada grupo</span></div>
            <table aria-label="Fila de sincronização por atleta">
                <thead><tr><th>Posição</th><th>Atleta</th><th>Desafio ou origem</th><th>Itens</th><th>Espera</th><th>Ação</th></tr></thead>
                <tbody id="sq-athletes"></tbody>
            </table>
            <div id="sq-empty" class="sq-empty">Carregando atletas…</div>
            <div class="sq-footer">
                <span id="sq-note"></span>
                <div class="sq-pages">
                    <button class="sq-btn" type="button" id="sq-prev" disabled aria-label="Página anterior">‹</button>
                    <span id="sq-page">—</span>
                    <button class="sq-btn" type="button" id="sq-next" disabled aria-label="Próxima página">›</button>
                </div>
            </div>
        </section>
        <section id="sq-runs" aria-label="Execuções recentes" hidden>
            <div class="sq-info"><span>Horários de Brasília · Até 12 execuções</span>
                <a href="/administracao/cron-jobs/?aba=historico&amp;historico_job_id=6#historico-recente">Histórico completo ↗</a></div>
            <table aria-label="Lotes recentes"><thead><tr><th>Início</th><th>Resultado</th><th>Atletas</th><th>Duração</th><th>Saldo 15 min</th><th>Saldo diário</th></tr></thead>
                <tbody id="sq-history"></tbody></table>
            <div class="sq-empty" id="sq-no-runs">Carregando histórico…</div>
            <div class="sq-footer">Limites de referência do aplicativo por 15 minutos e por dia. Leitura de 600 e 30.000 requisições. Geral de 3.300 e 165.000.</div>
        </section>
    </div>
    <dialog id="sq-confirm" aria-labelledby="sq-action-title">
        <form method="dialog">
            <h2 id="sq-action-title">Reprocessar este atleta?</h2>
            <p id="sq-target"></p>
            <p>O Road Runners vai consultar o Strava apenas para as pendências desta conta. A operação consome cota e fica registrada na auditoria.</p>
            <input type="hidden" id="sq-csrf" value="<cfoutput>#encodeForHTMLAttribute(csrfGenerateToken(VARIABLES.sqTokenName))#</cfoutput>">
            <div class="sq-tools">
                <button type="submit" class="sq-btn" value="cancel" autofocus>Cancelar</button>
                <button type="submit" class="sq-btn sq-primary" value="retry">Reprocessar</button>
            </div>
        </form>
    </dialog>
    <noscript>Ative o JavaScript para acompanhar a fila.</noscript>
</section>
<script src="/administracao/fila-strava/fila.js?v=20261224-3" defer></script>
