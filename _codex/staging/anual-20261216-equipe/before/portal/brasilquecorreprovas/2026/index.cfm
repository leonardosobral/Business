<!--- Public Q3 release shell. The approved public projection is served by dados.cfm. --->
<cfsetting showdebugoutput="false" />
<cfheader name="Cache-Control" value="private, no-store" />
<cfheader name="X-Robots-Tag" value="noindex, nofollow" />
<cfcontent type="text/html; charset=utf-8" />
<cfscript>
    estudoPublicoHtml = fileRead(expandPath('./pagina.html'), 'utf-8');
    // The static HTML has a small, public-only fixture for local review.
    // The live route always reads the approved public endpoint, without a fixture fallback.
    estudoPublicoHtml = replace(estudoPublicoHtml, 'data-endpoint="public-preview.json"', 'data-endpoint="dados.cfm"', 'one');
    pressLandingService=new services.StudyPressAccess().init();
    estudoPublicoHtml=replace(estudoPublicoHtml,'__PRESS_CSRF__',encodeForHTMLAttribute(pressLandingService.csrf()),'one');
    writeOutput(estudoPublicoHtml);
</cfscript>
