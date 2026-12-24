<cfinclude template="_guard.cfm"/>
<cfif NOT structKeyExists(URL,'ano')><cflocation url="/estudo/anual/?ano=2026" addtoken="false"/></cfif>
<cfscript>
html=fileRead(expandPath('../../estudos/leitor/pagina.html'),'utf-8');
html=replace(html,'<body data-endpoint="dados.cfm">','<body data-endpoint="/estudo/anual/dados.cfm" data-annual-draft="true"><aside class="annual-draft-banner"><strong>ANUAL 2026 · RASCUNHO INTERNO</strong><span>Idades e conferência anual usam eventos ativos até 16/12. Os demais capítulos ainda mostram o histórico até setembro e aguardam recálculo.</span><a href="/estudo/anual/carga.cfm">Conferir carga anual →</a></aside>');
html=replace(html,'<option value="2025">Edição 2025 · prévia</option>','');
html=replace(html,'<a href="##edicao-anual">Edição anual</a>','<a href="##plano-anual">Pendências</a><a href="##inscricoes-geral">Inscrições</a><a href="##faixas">CNA</a>');
html=replace(html,'<script defer src="estudo.js"></script>','<script defer src="/estudo/anual/idades.js?v=20261216-2"></script><script defer src="estudo.js"></script>');
for(asset in ['estudo.css','parcial.js','estudo.js']) html=replace(html,'"' & asset & '"','"' & asset & '?v=anual-idades-20261216-1"','all');
for(asset in ['estudo.css','dados.js','graficos.js','parcial.js','estudo.js','navegacao.js']) html=replace(html,'"' & asset,'"/estudos/leitor/' & asset,'all');
html=replace(html,'"assets/','"/estudos/leitor/assets/','all');
writeOutput(html);
</cfscript>
