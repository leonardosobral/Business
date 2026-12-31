<cfprocessingdirective pageencoding="utf-8"/>
<cfinclude template="_admin.cfm"/>
<!--- Sem fragmento no destino, o navegador mantém o favorito da etapa. --->
<cfheader statuscode="302"/>
<cfheader name="Location" value="/estudo/central/?aba=lancamentos"/>
<!doctype html><html lang="pt-BR"><meta charset="utf-8"><title>Cronograma de lançamento</title>
<p><a href="/estudo/central/?aba=lancamentos">Abrir cronograma na Central de estudos</a></p>
<p><a href="/estudos/?interesse=anual#gestao">Gestão de convites</a> · <a href="/estudos/?interesse=anual#biblioteca">Minha biblioteca</a></p></html>
