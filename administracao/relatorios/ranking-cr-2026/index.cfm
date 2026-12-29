<cfprocessingdirective pageencoding="utf-8"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="X-Robots-Tag" value="noindex, nofollow"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.template = "/administracao/relatorios/ranking-cr-2026/"/>
<cfinclude template="../../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../../includes/backend/require_real_platform_context.cfm"/>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Ranking CR 2026 · Relatórios do Road Runners Business</title>
<meta name="description" content="Vínculos das 54 maratonas da Contra-Relógio com os cadastros do Road Runners e as 9 pendências de revisão.">
<link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1">
<link rel="stylesheet" href="/administracao/relatorios/relatorios.css">
<link rel="stylesheet" href="/administracao/relatorios/menu.css?v=3">
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body>
<cfinclude template="../menu.cfm"/>
<main class="wrap">
  <div class="heading">
    <div><h1>Maratonas do Ranking CR 2026</h1>
    <p>As 54 provas da Contra-Relógio têm ID no Road Runners. Nove precisam de revisão.</p></div>
    <button type="button" id="export">Baixar CSV da seleção</button>
  </div>
  <div class="metrics">
    <div><span>Provas com ID</span><strong>54 de 54</strong><small>Uma ficha principal por prova</small></div>
    <div><span>Resultados no ranking</span><strong>33.898</strong><small>9.483 femininos · 24.415 masculinos</small></div>
    <div><span>Sem pendências</span><strong>45</strong><small>32.618 resultados no ranking</small></div>
    <div><span>Provas a revisar</span><strong>9</strong><small>1.280 resultados no ranking</small></div>
  </div>
  <div class="tools">
    <nav class="tabs" aria-label="Exibir provas">
      <a href="#pendencias" id="issues" aria-current="page">Pendências <b>9</b></a>
      <a href="#todas" id="all">Todas as provas <b>54</b></a>
    </nav>
    <div class="filters">
      <select id="kind" aria-label="Filtrar por situação">
        <option value="">Todas as situações</option>
        <option value="cadastro">Revisar cadastro (2)</option>
        <option value="duplo">Dois cadastros (2)</option>
        <option value="contagem">Conferir os 42 km (5)</option>
        <option value="ok">Sem pendência (45)</option>
      </select>
      <input id="search" type="search" placeholder="Buscar prova, cidade, UF ou ID" aria-label="Buscar prova, cidade, UF ou ID">
    </div>
  </div>
  <output id="summary" aria-live="polite"></output>
  <section tabindex="0" aria-label="Provas do ranking e cadastros">
    <table class="links-table">
      <thead><tr><th scope="col">Prova no CR</th><th scope="col">Evento no Road Runners</th><th scope="col">Resultados CR</th><th scope="col">Situação</th><th scope="col">Conferência e ação sugerida</th></tr></thead>
      <tbody>
        <tr data-kind="cadastro" data-total="78" data-search="FOZ DO IGUAÇU 5km Maratona Internacional de Foz do Iguaçu 5km FOZ DO IGUAÇU PR 48640 " data-csv="2026;FOZ DO IGUAÇU;48640;5km Maratona Internacional de Foz do Iguaçu 5km;FOZ DO IGUAÇU;PR;2026-09-27;2026-09-27;19;59;78;Revisar cadastro;https://roadrunners.run/evento/2026-5km-maratona-internacional-de-foz-do-iguacu-5km/;;;A ficha menciona 5 km no título e lista 42 km. O Open Results exibe tempos de 00:00:30 na maratona. Revisar antes de comparar tempos.;https://openresults.run/evento/2026-5km-maratona-internacional-de-foz-do-iguacu-5km/;Validar o nome e os tempos dos 42 km com a cronometragem antes de usar os resultados.">
          <td><strong>FOZ DO IGUAÇU</strong><small>27/09/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-5km-maratona-internacional-de-foz-do-iguacu-5km/" target="_blank" rel="noopener noreferrer">5km Maratona Internacional de Foz do Iguaçu 5km</a><small>FOZ DO IGUAÇU · PR</small><div class="ids"><a href="/eventos/?id_evento=48640" target="_blank" rel="noopener noreferrer">ID 48640</a></div></td>
          <td><strong>78</strong><small>F 19 · M 59</small></td>
          <td><span class="badge">Revisar cadastro</span></td>
          <td><p>A ficha menciona 5 km no título e lista 42 km. O Open Results exibe tempos de 00:00:30 na maratona.</p><p><strong>Validar o nome e os tempos dos 42 km com a cronometragem antes de usar os resultados.</strong></p><a href="https://openresults.run/evento/2026-5km-maratona-internacional-de-foz-do-iguacu-5km/" target="_blank" rel="noopener noreferrer">Ver no Open Results ↗</a></td>
        </tr>
        <tr data-kind="cadastro" data-total="69" data-search="S. J. RIO PRETO Seguralta Marathon São José do Rio Pardo SP 40597 " data-csv="2026;S. J. RIO PRETO;40597;Seguralta Marathon;São José do Rio Pardo;SP;2026-04-12;2026-04-12;9;60;69;Revisar cadastro;https://roadrunners.run/evento/2026-seguralta-marathon/;;;A Seguralta Marathon ocorreu em São José do Rio Preto (SP). A ficha do RR informa São José do Rio Pardo. Nome e data coincidem com o regulamento.;https://openresults.run/evento/2026-seguralta-marathon/;Conferir o município e ajustar o cadastro para São José do Rio Preto.">
          <td><strong>S. J. RIO PRETO</strong><small>12/04/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-seguralta-marathon/" target="_blank" rel="noopener noreferrer">Seguralta Marathon</a><small>São José do Rio Pardo · SP</small><div class="ids"><a href="/eventos/?id_evento=40597" target="_blank" rel="noopener noreferrer">ID 40597</a></div></td>
          <td><strong>69</strong><small>F 9 · M 60</small></td>
          <td><span class="badge">Revisar cadastro</span></td>
          <td><p>A Seguralta Marathon ocorreu em São José do Rio Preto (SP). A ficha do RR informa São José do Rio Pardo. Nome e data coincidem com o regulamento.</p><p><strong>Conferir o município e ajustar o cadastro para São José do Rio Preto.</strong></p><a href="https://openresults.run/evento/2026-seguralta-marathon/" target="_blank" rel="noopener noreferrer">Ver no Open Results ↗</a></td>
        </tr>
        <tr data-kind="duplo" data-total="143" data-search="INTER. GOIÂNIA 3ª Maratona Internacional de Goiânia Goiânia GO 37874 43068" data-csv="2026;INTER. GOIÂNIA;37874;3ª Maratona Internacional de Goiânia;Goiânia;GO;2026-05-24;2026-05-24;35;108;143;Dois cadastros;https://roadrunners.run/evento/2026-3-maratona-internacional-de-goiania/;43068;https://roadrunners.run/evento/2026-3-maratona-internacional-de-goiania-wr/;Dois cadastros na mesma data com os mesmos tempos vencedores. O ID principal segue o comparativo de edições 2025–2026 do RR.;https://openresults.run/evento/2026-3-maratona-internacional-de-goiania/;Conferir os resultados das duas fichas e confirmar o ID principal.">
          <td><strong>INTER. GOIÂNIA</strong><small>24/05/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-3-maratona-internacional-de-goiania/" target="_blank" rel="noopener noreferrer">3ª Maratona Internacional de Goiânia</a><small>Goiânia · GO</small><div class="ids"><a href="/eventos/?id_evento=37874" target="_blank" rel="noopener noreferrer">ID 37874</a><a href="/eventos/?id_evento=43068" target="_blank" rel="noopener noreferrer">Alternativo 43068</a></div></td>
          <td><strong>143</strong><small>F 35 · M 108</small></td>
          <td><span class="badge">Dois cadastros</span></td>
          <td><p>Dois cadastros na mesma data com os mesmos tempos vencedores.</p><p><strong>Conferir os resultados das duas fichas e confirmar o ID principal.</strong></p><a href="https://openresults.run/evento/2026-3-maratona-internacional-de-goiania/" target="_blank" rel="noopener noreferrer">Ver no Open Results ↗</a></td>
        </tr>
        <tr data-kind="duplo" data-total="33" data-search="TORRES 2ª Maratona de Torres Torres RS 43073 34240" data-csv="2026;TORRES;43073;2ª Maratona de Torres;Torres;RS;2026-03-14;2026-03-15;5;28;33;Dois cadastros;https://roadrunners.run/evento/maratona-de-torres/;34240;https://roadrunners.run/evento/2026-2-ulbra-maratona-internacional-de-torres/;Duas fichas com 101 concluintes nos 42 km e os mesmos tempos vencedores. O ID principal segue o comparativo de edições 2025–2026 do RR.;https://openresults.run/evento/maratona-de-torres/;Comparar as duas fichas e confirmar qual ID deve concentrar os resultados.">
          <td><strong>TORRES</strong><small>14/03 a 15/03/2026</small></td>
          <td><a href="https://roadrunners.run/evento/maratona-de-torres/" target="_blank" rel="noopener noreferrer">2ª Maratona de Torres</a><small>Torres · RS</small><div class="ids"><a href="/eventos/?id_evento=43073" target="_blank" rel="noopener noreferrer">ID 43073</a><a href="/eventos/?id_evento=34240" target="_blank" rel="noopener noreferrer">Alternativo 34240</a></div></td>
          <td><strong>33</strong><small>F 5 · M 28</small></td>
          <td><span class="badge">Dois cadastros</span></td>
          <td><p>Duas fichas com 101 concluintes nos 42 km e os mesmos tempos vencedores.</p><p><strong>Comparar as duas fichas e confirmar qual ID deve concentrar os resultados.</strong></p><a href="https://openresults.run/evento/maratona-de-torres/" target="_blank" rel="noopener noreferrer">Ver no Open Results ↗</a></td>
        </tr>
        <tr data-kind="contagem" data-total="309" data-search="JURERÊ Maratona de Jurerê 2026 Florianópolis SC 39401 " data-csv="2026;JURERÊ;39401;Maratona de Jurerê 2026;Florianópolis;SC;2026-10-10;2026-10-11;97;212;309;Sem contagem de 42 km;https://roadrunners.run/evento/2026-maratona-de-jurere-2026/;;;A ficha lista 42 km sem contagem de concluintes nessa distância.;https://openresults.run/evento/2026-maratona-de-jurere-2026/;Conferir a publicação dos resultados e o total de concluintes dos 42 km.">
          <td><strong>JURERÊ</strong><small>10/10 a 11/10/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-jurere-2026/" target="_blank" rel="noopener noreferrer">Maratona de Jurerê 2026</a><small>Florianópolis · SC</small><div class="ids"><a href="/eventos/?id_evento=39401" target="_blank" rel="noopener noreferrer">ID 39401</a></div></td>
          <td><strong>309</strong><small>F 97 · M 212</small></td>
          <td><span class="badge">Conferir os 42 km</span></td>
          <td><p>A ficha lista 42 km sem contagem de concluintes nessa distância.</p><p><strong>Conferir a publicação dos resultados e o total de concluintes dos 42 km.</strong></p><a href="https://openresults.run/evento/2026-maratona-de-jurere-2026/" target="_blank" rel="noopener noreferrer">Ver no Open Results ↗</a></td>
        </tr>
        <tr data-kind="contagem" data-total="307" data-search="VITÓRIA Maratona de Vitória 2026 Vitória ES 39414 " data-csv="2026;VITÓRIA;39414;Maratona de Vitória 2026;Vitória;ES;2026-08-30;2026-08-30;92;215;307;Sem contagem de 42 km;https://roadrunners.run/evento/2026-maratona-de-vitoria-2026/;;;A ficha inclui 42 km nas categorias. O resumo de resultados mostra 5 e 10 km.;https://openresults.run/evento/2026-maratona-de-vitoria-2026/;Conferir a carga de resultados do dia da maratona.">
          <td><strong>VITÓRIA</strong><small>30/08/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-vitoria-2026/" target="_blank" rel="noopener noreferrer">Maratona de Vitória 2026</a><small>Vitória · ES</small><div class="ids"><a href="/eventos/?id_evento=39414" target="_blank" rel="noopener noreferrer">ID 39414</a></div></td>
          <td><strong>307</strong><small>F 92 · M 215</small></td>
          <td><span class="badge">Conferir os 42 km</span></td>
          <td><p>A ficha inclui 42 km nas categorias. O resumo de resultados mostra 5 e 10 km.</p><p><strong>Conferir a carga de resultados do dia da maratona.</strong></p><a href="https://openresults.run/evento/2026-maratona-de-vitoria-2026/" target="_blank" rel="noopener noreferrer">Ver no Open Results ↗</a></td>
        </tr>
        <tr data-kind="contagem" data-total="150" data-search="UBERLÂNDIA 9ª Maratona Nilson Lima de Uberlandia 2026 Uberlândia MG 39188 " data-csv="2026;UBERLÂNDIA;39188;9ª Maratona Nilson Lima de Uberlandia 2026;Uberlândia;MG;2026-05-16;2026-05-16;38;112;150;Sem contagem de 42 km;https://roadrunners.run/evento/2026-9-maratona-nilson-lima-de-uberlandia-2026/;;;A ficha inclui 42 km nas categorias. O resumo de resultados mostra 5, 10 e 21 km.;https://openresults.run/evento/2026-9-maratona-nilson-lima-de-uberlandia-2026/;Localizar os resultados da maratona e conferir a importação dos 42 km.">
          <td><strong>UBERLÂNDIA</strong><small>16/05/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-9-maratona-nilson-lima-de-uberlandia-2026/" target="_blank" rel="noopener noreferrer">9ª Maratona Nilson Lima de Uberlandia 2026</a><small>Uberlândia · MG</small><div class="ids"><a href="/eventos/?id_evento=39188" target="_blank" rel="noopener noreferrer">ID 39188</a></div></td>
          <td><strong>150</strong><small>F 38 · M 112</small></td>
          <td><span class="badge">Conferir os 42 km</span></td>
          <td><p>A ficha inclui 42 km nas categorias. O resumo de resultados mostra 5, 10 e 21 km.</p><p><strong>Localizar os resultados da maratona e conferir a importação dos 42 km.</strong></p><a href="https://openresults.run/evento/2026-9-maratona-nilson-lima-de-uberlandia-2026/" target="_blank" rel="noopener noreferrer">Ver no Open Results ↗</a></td>
        </tr>
        <tr data-kind="contagem" data-total="136" data-search="NITERÓI Maratona de Niterói 2026 Niterói RJ 43078 " data-csv="2026;NITERÓI;43078;Maratona de Niterói 2026;Niterói;RJ;2026-09-27;2026-09-27;35;101;136;Sem contagem de 42 km;https://roadrunners.run/evento/2026-maratona-de-niteroi-2026/;;;A ficha lista 42 km sem contagem de concluintes nessa distância.;https://openresults.run/evento/2026-maratona-de-niteroi-2026/;Conferir a publicação dos resultados e o total de concluintes dos 42 km.">
          <td><strong>NITERÓI</strong><small>27/09/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-niteroi-2026/" target="_blank" rel="noopener noreferrer">Maratona de Niterói 2026</a><small>Niterói · RJ</small><div class="ids"><a href="/eventos/?id_evento=43078" target="_blank" rel="noopener noreferrer">ID 43078</a></div></td>
          <td><strong>136</strong><small>F 35 · M 101</small></td>
          <td><span class="badge">Conferir os 42 km</span></td>
          <td><p>A ficha lista 42 km sem contagem de concluintes nessa distância.</p><p><strong>Conferir a publicação dos resultados e o total de concluintes dos 42 km.</strong></p><a href="https://openresults.run/evento/2026-maratona-de-niteroi-2026/" target="_blank" rel="noopener noreferrer">Ver no Open Results ↗</a></td>
        </tr>
        <tr data-kind="contagem" data-total="55" data-search="PIAUÍ CRONO 2ª Maratona Piauí Crono Teresina PI 29963 " data-csv="2026;PIAUÍ CRONO;29963;2ª Maratona Piauí Crono;Teresina;PI;2026-03-14;2026-03-14;8;47;55;Sem contagem de 42 km;https://roadrunners.run/evento/2026-2-maratona-piaui-crono/;;;A ficha inclui 42 km nas categorias. O resumo de resultados mostra 5 e 21 km.;https://openresults.run/evento/2026-2-maratona-piaui-crono/;Verificar se a etapa dos 42 km foi importada.">
          <td><strong>PIAUÍ CRONO</strong><small>14/03/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-2-maratona-piaui-crono/" target="_blank" rel="noopener noreferrer">2ª Maratona Piauí Crono</a><small>Teresina · PI</small><div class="ids"><a href="/eventos/?id_evento=29963" target="_blank" rel="noopener noreferrer">ID 29963</a></div></td>
          <td><strong>55</strong><small>F 8 · M 47</small></td>
          <td><span class="badge">Conferir os 42 km</span></td>
          <td><p>A ficha inclui 42 km nas categorias. O resumo de resultados mostra 5 e 21 km.</p><p><strong>Verificar se a etapa dos 42 km foi importada.</strong></p><a href="https://openresults.run/evento/2026-2-maratona-piaui-crono/" target="_blank" rel="noopener noreferrer">Ver no Open Results ↗</a></td>
        </tr>
        <tr data-kind="ok" data-total="6419" data-search="RIO Maratona Internacional do Rio de Janeiro 2026 Rio de Janeiro RJ 43066 " data-csv="2026;RIO;43066;Maratona Internacional do Rio de Janeiro 2026;Rio de Janeiro;RJ;2026-06-04;2026-06-07;2121;4298;6419;Vinculada;https://roadrunners.run/evento/2026-24-maratona-internacional-do-rio-de-janeiro-2026/;;;;;">
          <td><strong>RIO</strong><small>04/06 a 07/06/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-24-maratona-internacional-do-rio-de-janeiro-2026/" target="_blank" rel="noopener noreferrer">Maratona Internacional do Rio de Janeiro 2026</a><small>Rio de Janeiro · RJ</small><div class="ids"><a href="/eventos/?id_evento=43066" target="_blank" rel="noopener noreferrer">ID 43066</a></div></td>
          <td><strong>6.419</strong><small>F 2.121 · M 4.298</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="4980" data-search="INTER. P. ALEGRE Maratona Internacional de Porto Alegre 2026 Porto Alegre RS 34236 " data-csv="2026;INTER. P. ALEGRE;34236;Maratona Internacional de Porto Alegre 2026;Porto Alegre;RS;2026-05-31;2026-05-31;1525;3455;4980;Vinculada;https://roadrunners.run/evento/2026-maratona-internacional-de-porto-alegre-206/;;;;;">
          <td><strong>INTER. P. ALEGRE</strong><small>31/05/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-internacional-de-porto-alegre-206/" target="_blank" rel="noopener noreferrer">Maratona Internacional de Porto Alegre 2026</a><small>Porto Alegre · RS</small><div class="ids"><a href="/eventos/?id_evento=34236" target="_blank" rel="noopener noreferrer">ID 34236</a></div></td>
          <td><strong>4.980</strong><small>F 1.525 · M 3.455</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="3637" data-search="NB PORTO ALEGRE New Balance 42K Porto Alegre Porto Alegre RS 34235 " data-csv="2026;NB PORTO ALEGRE;34235;New Balance 42K Porto Alegre;Porto Alegre;RS;2026-07-12;2026-07-12;1058;2579;3637;Vinculada;https://roadrunners.run/evento/2026-new-balance-42k-porto-alegre/;;;;;">
          <td><strong>NB PORTO ALEGRE</strong><small>12/07/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-new-balance-42k-porto-alegre/" target="_blank" rel="noopener noreferrer">New Balance 42K Porto Alegre</a><small>Porto Alegre · RS</small><div class="ids"><a href="/eventos/?id_evento=34235" target="_blank" rel="noopener noreferrer">ID 34235</a></div></td>
          <td><strong>3.637</strong><small>F 1.058 · M 2.579</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="2756" data-search="SP CITY SP City Marathon 2026 São Paulo SP 33486 " data-csv="2026;SP CITY;33486;SP City Marathon 2026;São Paulo;SP;2026-07-26;2026-07-26;674;2082;2756;Vinculada;https://roadrunners.run/evento/2026-sp-city-marathon/;;;;;">
          <td><strong>SP CITY</strong><small>26/07/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-sp-city-marathon/" target="_blank" rel="noopener noreferrer">SP City Marathon 2026</a><small>São Paulo · SP</small><div class="ids"><a href="/eventos/?id_evento=33486" target="_blank" rel="noopener noreferrer">ID 33486</a></div></td>
          <td><strong>2.756</strong><small>F 674 · M 2.082</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="1983" data-search="FLORIPA Maratona Internacional de Floripa 2026 Florianópolis SC 34529 " data-csv="2026;FLORIPA;34529;Maratona Internacional de Floripa 2026;Florianópolis;SC;2026-08-29;2026-08-30;719;1264;1983;Vinculada;https://roadrunners.run/evento/2026-maratona-internacional-de-floripa-2026/;;;;;">
          <td><strong>FLORIPA</strong><small>29/08 a 30/08/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-internacional-de-floripa-2026/" target="_blank" rel="noopener noreferrer">Maratona Internacional de Floripa 2026</a><small>Florianópolis · SC</small><div class="ids"><a href="/eventos/?id_evento=34529" target="_blank" rel="noopener noreferrer">ID 34529</a></div></td>
          <td><strong>1.983</strong><small>F 719 · M 1.264</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="1384" data-search="SÃO PAULO Maratona Internacional de São Paulo 2026 São Paulo SP 29291 " data-csv="2026;SÃO PAULO;29291;Maratona Internacional de São Paulo 2026;São Paulo;SP;2026-04-12;2026-04-12;236;1148;1384;Vinculada;https://roadrunners.run/evento/2026-maratona-internacional-de-sao-paulo/;;;;;">
          <td><strong>SÃO PAULO</strong><small>12/04/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-internacional-de-sao-paulo/" target="_blank" rel="noopener noreferrer">Maratona Internacional de São Paulo 2026</a><small>São Paulo · SP</small><div class="ids"><a href="/eventos/?id_evento=29291" target="_blank" rel="noopener noreferrer">ID 29291</a></div></td>
          <td><strong>1.384</strong><small>F 236 · M 1.148</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="1082" data-search="INTER. BH 1ª Maratona e 17ª Meia Maratona Internacional de Belo Horizonte Belo Horizonte MG 38863 " data-csv="2026;INTER. BH;38863;1ª Maratona e 17ª Meia Maratona Internacional de Belo Horizonte;Belo Horizonte;MG;2026-06-28;2026-06-28;289;793;1082;Vinculada;https://roadrunners.run/evento/2026-1-maratona-e-17-meia-maratona-internacional-de-belo-horizonte/;;;;;">
          <td><strong>INTER. BH</strong><small>28/06/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-1-maratona-e-17-meia-maratona-internacional-de-belo-horizonte/" target="_blank" rel="noopener noreferrer">1ª Maratona e 17ª Meia Maratona Internacional de Belo Horizonte</a><small>Belo Horizonte · MG</small><div class="ids"><a href="/eventos/?id_evento=38863" target="_blank" rel="noopener noreferrer">ID 38863</a></div></td>
          <td><strong>1.082</strong><small>F 289 · M 793</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="1020" data-search="CURITIBA Maratona de Curitiba 2026 Curitiba PR 43657 " data-csv="2026;CURITIBA;43657;Maratona de Curitiba 2026;Curitiba;PR;2026-11-15;2026-11-15;248;772;1020;Vinculada;https://roadrunners.run/evento/2026-maratona-de-curitiba-2026/;;;;;">
          <td><strong>CURITIBA</strong><small>15/11/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-curitiba-2026/" target="_blank" rel="noopener noreferrer">Maratona de Curitiba 2026</a><small>Curitiba · PR</small><div class="ids"><a href="/eventos/?id_evento=43657" target="_blank" rel="noopener noreferrer">ID 43657</a></div></td>
          <td><strong>1.020</strong><small>F 248 · M 772</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="946" data-search="INTER. PARANÁ Maratona Internacional do Paraná 2026 Guaratuba PR 37310 " data-csv="2026;INTER. PARANÁ;37310;Maratona Internacional do Paraná 2026;Guaratuba;PR;2026-05-02;2026-05-02;282;664;946;Vinculada;https://roadrunners.run/evento/2026-maratona-internacional-do-parana-edicao-ponte-de-guaratuba/;;;;;">
          <td><strong>INTER. PARANÁ</strong><small>02/05/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-internacional-do-parana-edicao-ponte-de-guaratuba/" target="_blank" rel="noopener noreferrer">Maratona Internacional do Paraná 2026</a><small>Guaratuba · PR</small><div class="ids"><a href="/eventos/?id_evento=37310" target="_blank" rel="noopener noreferrer">ID 37310</a></div></td>
          <td><strong>946</strong><small>F 282 · M 664</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="859" data-search="MACEIÓ Maratona Internacional de Maceió 2026 Maceió AL 39421 " data-csv="2026;MACEIÓ;39421;Maratona Internacional de Maceió 2026;Maceió;AL;2026-08-02;2026-08-02;231;628;859;Vinculada;https://roadrunners.run/evento/2026-maratona-internacional-de-maceio-2026/;;;;;">
          <td><strong>MACEIÓ</strong><small>02/08/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-internacional-de-maceio-2026/" target="_blank" rel="noopener noreferrer">Maratona Internacional de Maceió 2026</a><small>Maceió · AL</small><div class="ids"><a href="/eventos/?id_evento=39421" target="_blank" rel="noopener noreferrer">ID 39421</a></div></td>
          <td><strong>859</strong><small>F 231 · M 628</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="756" data-search="OFICIAL BH Maratona Oficial de Belo Horizonte 2026 Belo Horizonte MG 35868 " data-csv="2026;OFICIAL BH;35868;Maratona Oficial de Belo Horizonte 2026;Belo Horizonte;MG;2026-05-15;2026-05-17;218;538;756;Vinculada;https://roadrunners.run/evento/2026-maratona-oficial-de-belo-horizonte-2026/;;;;;">
          <td><strong>OFICIAL BH</strong><small>15/05 a 17/05/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-oficial-de-belo-horizonte-2026/" target="_blank" rel="noopener noreferrer">Maratona Oficial de Belo Horizonte 2026</a><small>Belo Horizonte · MG</small><div class="ids"><a href="/eventos/?id_evento=35868" target="_blank" rel="noopener noreferrer">ID 35868</a></div></td>
          <td><strong>756</strong><small>F 218 · M 538</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="727" data-search="MONUMENTAL Maratona Monumental de Brasília 2026 Brasília DF 39395 " data-csv="2026;MONUMENTAL;39395;Maratona Monumental de Brasília 2026;Brasília;DF;2026-11-21;2026-11-22;186;541;727;Vinculada;https://roadrunners.run/evento/2026-maratona-monumental-de-brasilia-2026/;;;;;">
          <td><strong>MONUMENTAL</strong><small>21/11 a 22/11/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-monumental-de-brasilia-2026/" target="_blank" rel="noopener noreferrer">Maratona Monumental de Brasília 2026</a><small>Brasília · DF</small><div class="ids"><a href="/eventos/?id_evento=39395" target="_blank" rel="noopener noreferrer">ID 39395</a></div></td>
          <td><strong>727</strong><small>F 186 · M 541</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="674" data-search="PRAIA GRANDE 2ª Maratona de Praia Grande Praia Grande SP 33490 " data-csv="2026;PRAIA GRANDE;33490;2ª Maratona de Praia Grande;Praia Grande;SP;2026-06-21;2026-06-21;159;515;674;Vinculada;https://roadrunners.run/evento/2026-2-maratona-de-praia-grande/;;;;;">
          <td><strong>PRAIA GRANDE</strong><small>21/06/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-2-maratona-de-praia-grande/" target="_blank" rel="noopener noreferrer">2ª Maratona de Praia Grande</a><small>Praia Grande · SP</small><div class="ids"><a href="/eventos/?id_evento=33490" target="_blank" rel="noopener noreferrer">ID 33490</a></div></td>
          <td><strong>674</strong><small>F 159 · M 515</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="616" data-search="FORTALEZA Maratona Internacional de Fortaleza 2026 Fortaleza CE 34841 " data-csv="2026;FORTALEZA;34841;Maratona Internacional de Fortaleza 2026;Fortaleza;CE;2026-04-12;2026-04-12;120;496;616;Vinculada;https://roadrunners.run/evento/2026-maratona-internacional-de-fortaleza-2026/;;;;;">
          <td><strong>FORTALEZA</strong><small>12/04/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-internacional-de-fortaleza-2026/" target="_blank" rel="noopener noreferrer">Maratona Internacional de Fortaleza 2026</a><small>Fortaleza · CE</small><div class="ids"><a href="/eventos/?id_evento=34841" target="_blank" rel="noopener noreferrer">ID 34841</a></div></td>
          <td><strong>616</strong><small>F 120 · M 496</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="453" data-search="ARACAJU Maratona de Aracaju 2026 Aracaju SE 39399 " data-csv="2026;ARACAJU;39399;Maratona de Aracaju 2026;Aracaju;SE;2026-10-31;2026-11-01;117;336;453;Vinculada;https://roadrunners.run/evento/2026-maratona-de-aracaju-2026/;;;;;">
          <td><strong>ARACAJU</strong><small>31/10 a 01/11/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-aracaju-2026/" target="_blank" rel="noopener noreferrer">Maratona de Aracaju 2026</a><small>Aracaju · SE</small><div class="ids"><a href="/eventos/?id_evento=39399" target="_blank" rel="noopener noreferrer">ID 39399</a></div></td>
          <td><strong>453</strong><small>F 117 · M 336</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="419" data-search="SALVADOR Maratona de Salvador 2026 Salvador BA 36245 " data-csv="2026;SALVADOR;36245;Maratona de Salvador 2026;Salvador;BA;2026-09-26;2026-09-27;72;347;419;Vinculada;https://roadrunners.run/evento/2026-maratona-salvador-2026/;;;;;">
          <td><strong>SALVADOR</strong><small>26/09 a 27/09/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-salvador-2026/" target="_blank" rel="noopener noreferrer">Maratona de Salvador 2026</a><small>Salvador · BA</small><div class="ids"><a href="/eventos/?id_evento=36245" target="_blank" rel="noopener noreferrer">ID 36245</a></div></td>
          <td><strong>419</strong><small>F 72 · M 347</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="381" data-search="SOROCABA 9º Maratona Sorocaba Novembro Azul Sorocaba SP 39394 " data-csv="2026;SOROCABA;39394;9º Maratona Sorocaba Novembro Azul;Sorocaba;SP;2026-11-22;2026-11-22;71;310;381;Vinculada;https://roadrunners.run/evento/2026-9-maratona-sorocaba-novembro-azul/;;;;;">
          <td><strong>SOROCABA</strong><small>22/11/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-9-maratona-sorocaba-novembro-azul/" target="_blank" rel="noopener noreferrer">9º Maratona Sorocaba Novembro Azul</a><small>Sorocaba · SP</small><div class="ids"><a href="/eventos/?id_evento=39394" target="_blank" rel="noopener noreferrer">ID 39394</a></div></td>
          <td><strong>381</strong><small>F 71 · M 310</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="323" data-search="POMERODE Maratona Internacional de Pomerode 2026 POMERODE SC 37144 " data-csv="2026;POMERODE;37144;Maratona Internacional de Pomerode 2026;POMERODE;SC;2026-10-17;2026-10-17;105;218;323;Vinculada;https://roadrunners.run/evento/2026-maratona-internacional-de-pomerode-2026/;;;;;">
          <td><strong>POMERODE</strong><small>17/10/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-internacional-de-pomerode-2026/" target="_blank" rel="noopener noreferrer">Maratona Internacional de Pomerode 2026</a><small>POMERODE · SC</small><div class="ids"><a href="/eventos/?id_evento=37144" target="_blank" rel="noopener noreferrer">ID 37144</a></div></td>
          <td><strong>323</strong><small>F 105 · M 218</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="305" data-search="MARINGÁ Maratona Internacional de Maringá Maringá PR 43381 " data-csv="2026;MARINGÁ;43381;Maratona Internacional de Maringá;Maringá;PR;2026-11-21;2026-11-22;87;218;305;Vinculada;https://roadrunners.run/evento/2026-maratona-internacional-de-maringa/;;;;;">
          <td><strong>MARINGÁ</strong><small>21/11 a 22/11/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-internacional-de-maringa/" target="_blank" rel="noopener noreferrer">Maratona Internacional de Maringá</a><small>Maringá · PR</small><div class="ids"><a href="/eventos/?id_evento=43381" target="_blank" rel="noopener noreferrer">ID 43381</a></div></td>
          <td><strong>305</strong><small>F 87 · M 218</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="240" data-search="LITORAL PR Maratona do Litoral Matinhos PR 36249 " data-csv="2026;LITORAL PR;36249;Maratona do Litoral;Matinhos;PR;2026-07-25;2026-07-25;72;168;240;Vinculada;https://roadrunners.run/evento/2026-maratona-do-litoral/;;;;;">
          <td><strong>LITORAL PR</strong><small>25/07/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-do-litoral/" target="_blank" rel="noopener noreferrer">Maratona do Litoral</a><small>Matinhos · PR</small><div class="ids"><a href="/eventos/?id_evento=36249" target="_blank" rel="noopener noreferrer">ID 36249</a></div></td>
          <td><strong>240</strong><small>F 72 · M 168</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="222" data-search="JOÃO PESSOA Maratona de João Pessoa 2026 João Pessoa PB 34840 " data-csv="2026;JOÃO PESSOA;34840;Maratona de João Pessoa 2026;João Pessoa;PB;2026-04-19;2026-04-19;51;171;222;Vinculada;https://roadrunners.run/evento/2026-maratona-de-joao-pessoa-2026/;;;;;">
          <td><strong>JOÃO PESSOA</strong><small>19/04/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-joao-pessoa-2026/" target="_blank" rel="noopener noreferrer">Maratona de João Pessoa 2026</a><small>João Pessoa · PB</small><div class="ids"><a href="/eventos/?id_evento=34840" target="_blank" rel="noopener noreferrer">ID 34840</a></div></td>
          <td><strong>222</strong><small>F 51 · M 171</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="193" data-search="FILA SP Maratona Fila 2026 São Paulo SP 36974 " data-csv="2026;FILA SP;36974;Maratona Fila 2026;São Paulo;SP;2026-08-23;2026-08-23;43;150;193;Vinculada;https://roadrunners.run/evento/2026-maratona-fila-2026/;;;;;">
          <td><strong>FILA SP</strong><small>23/08/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-fila-2026/" target="_blank" rel="noopener noreferrer">Maratona Fila 2026</a><small>São Paulo · SP</small><div class="ids"><a href="/eventos/?id_evento=36974" target="_blank" rel="noopener noreferrer">ID 36974</a></div></td>
          <td><strong>193</strong><small>F 43 · M 150</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="179" data-search="CAMPO GRANDE Maratona de Campo Grande 2026 Campo Grande MS 39393 " data-csv="2026;CAMPO GRANDE;39393;Maratona de Campo Grande 2026;Campo Grande;MS;2026-07-04;2026-07-05;47;132;179;Vinculada;https://roadrunners.run/evento/2026-maratona-de-campo-grande-2026/;;;;;">
          <td><strong>CAMPO GRANDE</strong><small>04/07 a 05/07/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-campo-grande-2026/" target="_blank" rel="noopener noreferrer">Maratona de Campo Grande 2026</a><small>Campo Grande · MS</small><div class="ids"><a href="/eventos/?id_evento=39393" target="_blank" rel="noopener noreferrer">ID 39393</a></div></td>
          <td><strong>179</strong><small>F 47 · M 132</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="175" data-search="LONDRINA Maratona de Londrina 2026 Londrina PR 36250 " data-csv="2026;LONDRINA;36250;Maratona de Londrina 2026;Londrina;PR;2026-07-05;2026-07-05;31;144;175;Vinculada;https://roadrunners.run/evento/2026-maratona-de-londrina-2026/;;;;;">
          <td><strong>LONDRINA</strong><small>05/07/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-londrina-2026/" target="_blank" rel="noopener noreferrer">Maratona de Londrina 2026</a><small>Londrina · PR</small><div class="ids"><a href="/eventos/?id_evento=36250" target="_blank" rel="noopener noreferrer">ID 36250</a></div></td>
          <td><strong>175</strong><small>F 31 · M 144</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="169" data-search="S. JOSÉ DOS CAMPOS 2ª Maratona de São José São José dos Campos SP 36973 " data-csv="2026;S. JOSÉ DOS CAMPOS;36973;2ª Maratona de São José;São José dos Campos;SP;2026-09-20;2026-09-20;34;135;169;Vinculada;https://roadrunners.run/evento/2026-2-maratona-de-sao-jose/;;;;;">
          <td><strong>S. JOSÉ DOS CAMPOS</strong><small>20/09/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-2-maratona-de-sao-jose/" target="_blank" rel="noopener noreferrer">2ª Maratona de São José</a><small>São José dos Campos · SP</small><div class="ids"><a href="/eventos/?id_evento=36973" target="_blank" rel="noopener noreferrer">ID 36973</a></div></td>
          <td><strong>169</strong><small>F 34 · M 135</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="156" data-search="LIVE! DF LIVE! Run XP Brasília 2026 Brasília DF 36451 " data-csv="2026;LIVE! DF;36451;LIVE! Run XP Brasília 2026;Brasília;DF;2026-08-02;2026-08-02;32;124;156;Vinculada;https://roadrunners.run/evento/2026-live-run-xp-brasilia-2026/;;;;;">
          <td><strong>LIVE! DF</strong><small>02/08/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-live-run-xp-brasilia-2026/" target="_blank" rel="noopener noreferrer">LIVE! Run XP Brasília 2026</a><small>Brasília · DF</small><div class="ids"><a href="/eventos/?id_evento=36451" target="_blank" rel="noopener noreferrer">ID 36451</a></div></td>
          <td><strong>156</strong><small>F 32 · M 124</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="143" data-search="INTER. J. PESSOA Maratona Internacional de João Pessoa 2026 João Pessoa PB 32450 " data-csv="2026;INTER. J. PESSOA;32450;Maratona Internacional de João Pessoa 2026;João Pessoa;PB;2026-08-02;2026-08-02;38;105;143;Vinculada;https://roadrunners.run/evento/2026-6-maratona-internacional-de-joao-pessoa-2026/;;;;;">
          <td><strong>INTER. J. PESSOA</strong><small>02/08/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-6-maratona-internacional-de-joao-pessoa-2026/" target="_blank" rel="noopener noreferrer">Maratona Internacional de João Pessoa 2026</a><small>João Pessoa · PB</small><div class="ids"><a href="/eventos/?id_evento=32450" target="_blank" rel="noopener noreferrer">ID 32450</a></div></td>
          <td><strong>143</strong><small>F 38 · M 105</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="142" data-search="PIRACICABA Maratona de Piracicaba Piracicaba SP 33491 " data-csv="2026;PIRACICABA;33491;Maratona de Piracicaba;Piracicaba;SP;2026-05-02;2026-05-03;29;113;142;Vinculada;https://roadrunners.run/evento/2026-maratona-de-piracicaba/;;;Os tempos de 02:52:04 e 03:35:44 coincidem com os 42 km de maio. A Internacional de agosto é outra prova.;https://openresults.run/evento/2026-maratona-de-piracicaba/;">
          <td><strong>PIRACICABA</strong><small>02/05 a 03/05/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-piracicaba/" target="_blank" rel="noopener noreferrer">Maratona de Piracicaba</a><small>Piracicaba · SP</small><div class="ids"><a href="/eventos/?id_evento=33491" target="_blank" rel="noopener noreferrer">ID 33491</a></div></td>
          <td><strong>142</strong><small>F 29 · M 113</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td><p>Os tempos de 02:52:04 e 03:35:44 coincidem com os 42 km de maio. A Internacional de agosto é outra prova.</p><a href="https://openresults.run/evento/2026-maratona-de-piracicaba/" target="_blank" rel="noopener noreferrer">Ver no Open Results ↗</a></td>
        </tr>
        <tr data-kind="ok" data-total="132" data-search="BLUMENAU 28ª Maratona Internacional de Blumenau - 2026 Blumenau SC 37868 " data-csv="2026;BLUMENAU;37868;28ª Maratona Internacional de Blumenau - 2026;Blumenau;SC;2026-07-05;2026-07-05;31;101;132;Vinculada;https://roadrunners.run/evento/2026-28-maratona-internacional-de-blumenau-2026/;;;;;">
          <td><strong>BLUMENAU</strong><small>05/07/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-28-maratona-internacional-de-blumenau-2026/" target="_blank" rel="noopener noreferrer">28ª Maratona Internacional de Blumenau - 2026</a><small>Blumenau · SC</small><div class="ids"><a href="/eventos/?id_evento=37868" target="_blank" rel="noopener noreferrer">ID 37868</a></div></td>
          <td><strong>132</strong><small>F 31 · M 101</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="130" data-search="MANAUS Maratona de Manaus Moto Honda Manaus AM 40448 " data-csv="2026;MANAUS;40448;Maratona de Manaus Moto Honda;Manaus;AM;2026-04-05;2026-04-05;24;106;130;Vinculada;https://roadrunners.run/evento/2026-maratona-de-manaus-moto-honda/;;;;;">
          <td><strong>MANAUS</strong><small>05/04/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-manaus-moto-honda/" target="_blank" rel="noopener noreferrer">Maratona de Manaus Moto Honda</a><small>Manaus · AM</small><div class="ids"><a href="/eventos/?id_evento=40448" target="_blank" rel="noopener noreferrer">ID 40448</a></div></td>
          <td><strong>130</strong><small>F 24 · M 106</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="130" data-search="PELOTAS 4ª Maratona SESC de Pelotas Pelotas RS 43071 " data-csv="2026;PELOTAS;43071;4ª Maratona SESC de Pelotas;Pelotas;RS;2026-10-11;2026-10-11;30;100;130;Vinculada;https://roadrunners.run/evento/maratona-sesc-de-pelotas/;;;;;">
          <td><strong>PELOTAS</strong><small>11/10/2026</small></td>
          <td><a href="https://roadrunners.run/evento/maratona-sesc-de-pelotas/" target="_blank" rel="noopener noreferrer">4ª Maratona SESC de Pelotas</a><small>Pelotas · RS</small><div class="ids"><a href="/eventos/?id_evento=43071" target="_blank" rel="noopener noreferrer">ID 43071</a></div></td>
          <td><strong>130</strong><small>F 30 · M 100</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="120" data-search="TAUBATÉ Taubaté Marathon TAUBATÉ SP 46817 " data-csv="2026;TAUBATÉ;46817;Taubaté Marathon;TAUBATÉ;SP;2026-08-23;2026-08-23;21;99;120;Vinculada;https://roadrunners.run/evento/2026-taubate-marathon/;;;;;">
          <td><strong>TAUBATÉ</strong><small>23/08/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-taubate-marathon/" target="_blank" rel="noopener noreferrer">Taubaté Marathon</a><small>TAUBATÉ · SP</small><div class="ids"><a href="/eventos/?id_evento=46817" target="_blank" rel="noopener noreferrer">ID 46817</a></div></td>
          <td><strong>120</strong><small>F 21 · M 99</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="101" data-search="SANTA MARIA 4ª Maratona de Santa Maria Santa Maria RS 43072 " data-csv="2026;SANTA MARIA;43072;4ª Maratona de Santa Maria;Santa Maria;RS;2026-09-27;2026-09-27;23;78;101;Vinculada;https://roadrunners.run/evento/maratona-de-santa-maria/;;;;;">
          <td><strong>SANTA MARIA</strong><small>27/09/2026</small></td>
          <td><a href="https://roadrunners.run/evento/maratona-de-santa-maria/" target="_blank" rel="noopener noreferrer">4ª Maratona de Santa Maria</a><small>Santa Maria · RS</small><div class="ids"><a href="/eventos/?id_evento=43072" target="_blank" rel="noopener noreferrer">ID 43072</a></div></td>
          <td><strong>101</strong><small>F 23 · M 78</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="96" data-search="RIBEIRÃO PRETO Maratona Oficial de Ribeirão Preto Piracanjuba Proforce 2026 Ribeirão Preto SP 28250 " data-csv="2026;RIBEIRÃO PRETO;28250;Maratona Oficial de Ribeirão Preto Piracanjuba Proforce 2026;Ribeirão Preto;SP;2026-01-25;2026-01-25;15;81;96;Vinculada;https://roadrunners.run/evento/2026-maratona-oficial-de-ribeirao-preto-piracanjuba-proforce-2026/;;;;;">
          <td><strong>RIBEIRÃO PRETO</strong><small>25/01/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-oficial-de-ribeirao-preto-piracanjuba-proforce-2026/" target="_blank" rel="noopener noreferrer">Maratona Oficial de Ribeirão Preto Piracanjuba Proforce 2026</a><small>Ribeirão Preto · SP</small><div class="ids"><a href="/eventos/?id_evento=28250" target="_blank" rel="noopener noreferrer">ID 28250</a></div></td>
          <td><strong>96</strong><small>F 15 · M 81</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="92" data-search="BRASÍLIA Maratona Brasília 2026 Brasília DF 39461 " data-csv="2026;BRASÍLIA;39461;Maratona Brasília 2026;Brasília;DF;2026-04-21;2026-04-21;15;77;92;Vinculada;https://roadrunners.run/evento/2026-maratona-brasilia-2026/;;;;;">
          <td><strong>BRASÍLIA</strong><small>21/04/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-brasilia-2026/" target="_blank" rel="noopener noreferrer">Maratona Brasília 2026</a><small>Brasília · DF</small><div class="ids"><a href="/eventos/?id_evento=39461" target="_blank" rel="noopener noreferrer">ID 39461</a></div></td>
          <td><strong>92</strong><small>F 15 · M 77</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="73" data-search="INTER. CAMPINAS Maratona Internacional de Campinas Campinas SP 38234 " data-csv="2026;INTER. CAMPINAS;38234;Maratona Internacional de Campinas;Campinas;SP;2026-05-03;2026-05-03;11;62;73;Vinculada;https://roadrunners.run/evento/2026-maratona-internacional-de-campinas/;;;;;">
          <td><strong>INTER. CAMPINAS</strong><small>03/05/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-internacional-de-campinas/" target="_blank" rel="noopener noreferrer">Maratona Internacional de Campinas</a><small>Campinas · SP</small><div class="ids"><a href="/eventos/?id_evento=38234" target="_blank" rel="noopener noreferrer">ID 38234</a></div></td>
          <td><strong>73</strong><small>F 11 · M 62</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="59" data-search="TUBARÃO Maratona de Tubarão 2026 Tubarão SC 37307 " data-csv="2026;TUBARÃO;37307;Maratona de Tubarão 2026;Tubarão;SC;2026-05-24;2026-05-24;15;44;59;Vinculada;https://roadrunners.run/evento/2026-maratona-de-tubarao-2026/;;;;;">
          <td><strong>TUBARÃO</strong><small>24/05/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-tubarao-2026/" target="_blank" rel="noopener noreferrer">Maratona de Tubarão 2026</a><small>Tubarão · SC</small><div class="ids"><a href="/eventos/?id_evento=37307" target="_blank" rel="noopener noreferrer">ID 37307</a></div></td>
          <td><strong>59</strong><small>F 15 · M 44</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="55" data-search="FEIRA DE SANTANA 2ª Maratona de Feira de Santana Feira de Santana BA 43077 " data-csv="2026;FEIRA DE SANTANA;43077;2ª Maratona de Feira de Santana;Feira de Santana;BA;2026-05-17;2026-05-17;9;46;55;Vinculada;https://roadrunners.run/evento/maratona-de-feira-de-santana/;;;;;">
          <td><strong>FEIRA DE SANTANA</strong><small>17/05/2026</small></td>
          <td><a href="https://roadrunners.run/evento/maratona-de-feira-de-santana/" target="_blank" rel="noopener noreferrer">2ª Maratona de Feira de Santana</a><small>Feira de Santana · BA</small><div class="ids"><a href="/eventos/?id_evento=43077" target="_blank" rel="noopener noreferrer">ID 43077</a></div></td>
          <td><strong>55</strong><small>F 9 · M 46</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="52" data-search="CRICIÚMA Maratona de Criciúma 2026 Criciúma SC 37006 " data-csv="2026;CRICIÚMA;37006;Maratona de Criciúma 2026;Criciúma;SC;2026-09-26;2026-09-27;11;41;52;Vinculada;https://roadrunners.run/evento/2026-maratona-de-criciuma-2026/;;;;;">
          <td><strong>CRICIÚMA</strong><small>26/09 a 27/09/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-criciuma-2026/" target="_blank" rel="noopener noreferrer">Maratona de Criciúma 2026</a><small>Criciúma · SC</small><div class="ids"><a href="/eventos/?id_evento=37006" target="_blank" rel="noopener noreferrer">ID 37006</a></div></td>
          <td><strong>52</strong><small>F 11 · M 41</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="52" data-search="SANTA CRUZ DO SUL 8ª Maratona de Santa Cruz do Sul Santa Cruz do Sul RS 43070 " data-csv="2026;SANTA CRUZ DO SUL;43070;8ª Maratona de Santa Cruz do Sul;Santa Cruz do Sul;RS;2026-11-08;2026-11-08;11;41;52;Vinculada;https://roadrunners.run/evento/maratona-de-santa-cruz-do-sul/;;;;;">
          <td><strong>SANTA CRUZ DO SUL</strong><small>08/11/2026</small></td>
          <td><a href="https://roadrunners.run/evento/maratona-de-santa-cruz-do-sul/" target="_blank" rel="noopener noreferrer">8ª Maratona de Santa Cruz do Sul</a><small>Santa Cruz do Sul · RS</small><div class="ids"><a href="/eventos/?id_evento=43070" target="_blank" rel="noopener noreferrer">ID 43070</a></div></td>
          <td><strong>52</strong><small>F 11 · M 41</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="51" data-search="FAROL A FAROL Maratona Farol a Farol - 2026 Salvador BA 34131 " data-csv="2026;FAROL A FAROL;34131;Maratona Farol a Farol - 2026;Salvador;BA;2026-05-24;2026-05-24;11;40;51;Vinculada;https://roadrunners.run/evento/2026-maratona-farol-a-farol-2026/;;;;;">
          <td><strong>FAROL A FAROL</strong><small>24/05/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-farol-a-farol-2026/" target="_blank" rel="noopener noreferrer">Maratona Farol a Farol - 2026</a><small>Salvador · BA</small><div class="ids"><a href="/eventos/?id_evento=34131" target="_blank" rel="noopener noreferrer">ID 34131</a></div></td>
          <td><strong>51</strong><small>F 11 · M 40</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="49" data-search="PONTA GROSSA Maratona Internacional de Pg Ponta Grossa PR 31179 " data-csv="2026;PONTA GROSSA;31179;Maratona Internacional de Pg;Ponta Grossa;PR;2026-05-24;2026-05-24;8;41;49;Vinculada;https://roadrunners.run/evento/2026-maratona-internacional-de-pg/;;;;;">
          <td><strong>PONTA GROSSA</strong><small>24/05/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-internacional-de-pg/" target="_blank" rel="noopener noreferrer">Maratona Internacional de Pg</a><small>Ponta Grossa · PR</small><div class="ids"><a href="/eventos/?id_evento=31179" target="_blank" rel="noopener noreferrer">ID 31179</a></div></td>
          <td><strong>49</strong><small>F 8 · M 41</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="37" data-search="GOIÂNIA MOVI 13° Maratona em Movimento em Goiania Goiânia GO 36246 " data-csv="2026;GOIÂNIA MOVI;36246;13° Maratona em Movimento em Goiania;Goiânia;GO;2026-08-30;2026-08-30;5;32;37;Vinculada;https://roadrunners.run/evento/2026-13-maratona-em-movimento-em-goiania/;;;;;">
          <td><strong>GOIÂNIA MOVI</strong><small>30/08/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-13-maratona-em-movimento-em-goiania/" target="_blank" rel="noopener noreferrer">13° Maratona em Movimento em Goiania</a><small>Goiânia · GO</small><div class="ids"><a href="/eventos/?id_evento=36246" target="_blank" rel="noopener noreferrer">ID 36246</a></div></td>
          <td><strong>37</strong><small>F 5 · M 32</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="25" data-search="DUQUE DE CAXIAS Maratona Duque de Caxias Duque de Caxias RJ 35623 " data-csv="2026;DUQUE DE CAXIAS;35623;Maratona Duque de Caxias;Duque de Caxias;RJ;2026-01-25;2026-01-25;2;23;25;Vinculada;https://roadrunners.run/evento/2026-maratona-duque-de-caxias/;;;;;">
          <td><strong>DUQUE DE CAXIAS</strong><small>25/01/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-duque-de-caxias/" target="_blank" rel="noopener noreferrer">Maratona Duque de Caxias</a><small>Duque de Caxias · RJ</small><div class="ids"><a href="/eventos/?id_evento=35623" target="_blank" rel="noopener noreferrer">ID 35623</a></div></td>
          <td><strong>25</strong><small>F 2 · M 23</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
        <tr data-kind="ok" data-total="25" data-search="BONITO Maratona de Bonito Bonito MS 36665 " data-csv="2026;BONITO;36665;Maratona de Bonito;Bonito;MS;2026-09-06;2026-09-06;8;17;25;Vinculada;https://roadrunners.run/evento/2026-maratona-de-bonito/;;;;;">
          <td><strong>BONITO</strong><small>06/09/2026</small></td>
          <td><a href="https://roadrunners.run/evento/2026-maratona-de-bonito/" target="_blank" rel="noopener noreferrer">Maratona de Bonito</a><small>Bonito · MS</small><div class="ids"><a href="/eventos/?id_evento=36665" target="_blank" rel="noopener noreferrer">ID 36665</a></div></td>
          <td><strong>25</strong><small>F 8 · M 17</small></td>
          <td><span class="badge">Sem pendência</span></td>
          <td></td>
        </tr>
      </tbody>
    </table>
    <p id="empty" class="empty" hidden>Nenhuma prova encontrada. <button type="button" id="clear">Limpar filtros</button></p>
  </section>
  <footer>
    <p><strong>Como conferir.</strong> Os IDs abrem o cadastro no Business e os nomes dos eventos abrem as fichas públicas. Para Torres e Goiânia, o ID principal segue o comparativo de edições 2025–2026 do Road Runners. Use apenas o principal para contar os resultados uma vez.</p>
    <p><strong>Fontes.</strong> <a href="https://contrarelogio.com.br/ranking-cr/ranking-brasileiro-de-maratonistas-2026/" target="_blank" rel="noopener noreferrer">Ranking da Contra-Relógio</a> extraído em 12/12/2026 e fichas do Road Runners conferidas em 16/12/2026. Os totais representam os registros do ranking por prova e gênero (F e M). A extração masculina termina na faixa de 60 a 64 anos. As datas são as do evento no Road Runners.</p>
  </footer>
</main>
<script>
const rows = [...document.querySelectorAll('tbody tr')];
const search = document.getElementById('search');
const kind = document.getElementById('kind');
const download = document.getElementById('export');
const all = document.getElementById('all');
const issues = document.getElementById('issues');
const panel = document.querySelector('section');
const format = new Intl.NumberFormat('pt-BR');
const normalize = text => text.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[^a-z0-9]+/g,' ').trim();
const index = rows.map(row => normalize(row.dataset.search));
function filter() {
  const showAll = location.hash === '#todas';
  all.toggleAttribute('aria-current',showAll);
  issues.toggleAttribute('aria-current',!showAll);
  (showAll ? all : issues).setAttribute('aria-current','page');
  kind.querySelector('[value="ok"]').hidden = !showAll;
  if (!showAll && kind.value === 'ok') kind.value = '';
  const terms = normalize(search.value).split(' ');
  let count = 0, total = 0;
  rows.forEach((row,i) => {
    const status = row.dataset.kind;
    row.hidden = (!showAll && status === 'ok') || (kind.value !== '' && status !== kind.value) || !terms.every(t => index[i].includes(t));
    if (!row.hidden) {
      count++;
      total += Number(row.dataset.total);
    }
  });
  panel.scrollTop = 0;
  document.getElementById('summary').textContent = count + (count === 1 ? ' prova' : ' provas') + ' · ' + format.format(total) + ' resultados no ranking';
  document.getElementById('empty').hidden = count !== 0;
  download.disabled = count === 0;
}
document.getElementById('clear').onclick = () => {
  kind.value = '';
  search.value = '';
  filter();
  search.focus();
};
search.oninput = filter;
kind.onchange = filter;
window.addEventListener('hashchange',() => {kind.value = '';filter()});
download.onclick = () => {
  const lines = ['ano;nome_prova_cr;id_evento;nome_evento_rr;cidade_rr;uf_rr;data_inicial_rr;data_final_rr;feminino_cr;masculino_cr;total_cr;situacao;url_rr;id_evento_alternativo;url_rr_alternativa;observacao;url_resultados_consulta;acao_sugerida', ...rows.filter(row => !row.hidden).map(row => row.dataset.csv)];
  const file = new Blob(['\uFEFF',lines.join('\r\n'),'\r\n'],{type:'text/csv;charset=utf-8'});
  const link = document.createElement('a');
  link.href = URL.createObjectURL(file);
  link.download = 'ranking_cr_2026_' + (location.hash === '#todas' ? 'provas' : 'pendencias') + '.csv';
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href),30000);
};
filter();
</script>
</body>
</html>
