<!--- The retired projection must never be used as the annual study. --->
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="no-store"/>
<cfheader name="X-Content-Type-Options" value="nosniff"/>
<cfheader statuscode="410"/>
<cfcontent type="application/json; charset=utf-8" reset="true"/>
<cfoutput>{"ok":false,"message":"Esta edição foi retirada de circulação. O estudo anual de 2026 está em preparação."}</cfoutput>
<cfabort/>
