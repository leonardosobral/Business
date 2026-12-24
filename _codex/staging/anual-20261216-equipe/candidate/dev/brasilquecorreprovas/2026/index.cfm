<cfsetting showdebugoutput="false" />
<cfheader name="Cache-Control" value="private, no-store" />
<cfheader name="X-Robots-Tag" value="noindex, nofollow" />
<cfcontent type="text/html; charset=utf-8" reset="true" />
<cfscript>
    writeOutput(fileRead(expandPath('./anual.html'), 'utf-8'));
</cfscript>
