<cfprocessingdirective pageencoding="utf-8"/>
<cfinclude template="acesso.cfm"/>
<cfif CGI.request_method NEQ "GET"><cfheader statuscode="405"/><cfabort/></cfif>
<cfparam name="URL.aba" default="inicio"/>
<cfif NOT isSimpleValue(URL.aba) OR NOT listFind("inicio,edicoes,dados,qualidade,editorial,publicacoes,lancamentos,comercial,clientes,imprensa,indicadores,documentacao",URL.aba)><cfheader statuscode="400"/><cfabort/></cfif>
<cfset VARIABLES.studyActiveTab=URL.aba/>
<cfif NOT structKeyExists(SESSION,"studyCentralToken")><cfset SESSION.studyCentralToken=lCase(hash(generateSecretKey("AES") & createUUID(),"SHA-256"))/></cfif>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body class="business-body">
<cfinclude template="../../includes/estrutura/header.cfm"/>
<main style="margin-top:-55px"><div class="runpro-main-content">
<link rel="stylesheet" href="/assets/css/runpro-stripes.css">
<link rel="stylesheet" href="/estudo/central/central.css?v=20261228-27">
<div id="study-hub" class="business-page" data-token="<cfoutput>#encodeForHTMLAttribute(SESSION.studyCentralToken)#</cfoutput>">
  <header class="sh-head runpro-stripes">
    <div><span class="sh-eyebrow">Administração · Road Runners</span><h1>Central de estudos</h1></div>
    <div class="sh-context">
      <label>Estudo<select id="sh-product" disabled><option>Carregando…</option></select></label>
      <label>Edição e pacote<select id="sh-version" disabled><option>Atual</option></select></label>
      <a id="sh-read" class="sh-button sh-main" hidden target="_blank" rel="noopener">Abrir estudo ↗</a>
    </div>
  </header>
  <nav aria-label="Seções da central" id="sh-menu"></nav>
  <div id="sh-notice" role="status" aria-live="polite">Conferindo a edição e a manutenção da base…</div>
  <div id="sh-page"></div>
  <dialog id="sh-dialog" aria-labelledby="sh-form-title">
    <form id="sh-form">
      <div class="sh-between"><span class="sh-eyebrow" id="sh-form-source"></span><button type="button" data-close aria-label="Fechar">×</button></div>
      <h2 id="sh-form-title"></h2>
      <p class="sh-sub">A decisão fica no histórico desta referência. A conferência automática e as aprovações de lançamento continuam independentes.</p>
      <div class="sh-fields"><label>Situação da revisão<select name="state" required>
        <option value="planejado">Planejado</option><option value="revisao">Em revisão</option><option value="aguardando">Aguardando dados</option><option value="ressalva">Aceito com ressalva</option><option value="conferido">Conferido</option>
      </select></label><label>Prazo<input type="date" name="due" min="2000-01-01" max="2099-12-31"></label></div>
      <label>Responsável<input name="owner" maxlength="100" autocomplete="off"></label>
      <label>Evidência ou decisão<textarea name="evidence" required rows="4" maxlength="2000" placeholder="O que foi conferido, fonte e próximos passos"></textarea></label>
      <div role="alert" id="sh-feedback"></div>
      <div class="sh-actions"><button type="submit" class="sh-main">Registrar revisão</button><button type="button" data-close>Cancelar</button></div>
    </form>
    <section id="sh-log"></section>
  </dialog>
  <noscript>Ative o JavaScript para consultar a central.</noscript>
</div>
</div></main>
<cfinclude template="../../includes/estrutura/footer.cfm"/>
<cfinclude template="catalogo.cfm"/>
<script defer src="/estudo/central/lancamentos.js?v=20261228-27"></script>
<script defer src="/estudo/central/producao.js?v=20261228-27"></script>
<script defer src="/estudo/central/atendimento.js?v=20261228-27"></script>
<script defer src="/estudo/central/central.js?v=20261228-27"></script>
</body></html>
