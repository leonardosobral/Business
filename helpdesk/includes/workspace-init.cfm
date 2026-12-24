<cfif NOT structKeyExists(VARIABLES,"helpdeskCanManage") OR NOT VARIABLES.helpdeskCanManage><cfheader statuscode="403"/><cfabort/></cfif>
<cfscript>
hdService=createObject("component","helpdesk.includes.HelpdeskWorkspace");
hdFilters=hdService.filters(URL);
hdBadges={};
hdError="";
hdLibraryError="";
hdReplies=createObject('component','helpdesk.includes.HelpdeskReplies').init();
hdReplyLibrary={items=[],revision=''};
try{hdReplyLibrary=hdReplies.list();}catch(any unavailable){hdLibraryError='Não foi possível carregar as respostas rápidas. Recarregue a página; suas respostas anteriores foram preservadas.';}
helpdeskAdminHandled=false;
if (!structKeyExists(SESSION,"helpdeskCsrf")) SESSION.helpdeskCsrf=lCase(hash(generateSecretKey("AES",256),"SHA-256"));
function hdUrl(struct changes={}) {
  var values=duplicate(VARIABLES.hdFilters);
  if(val(URL.respostas ?: 0) EQ 1 AND !val(arguments.changes.ticket_novo ?: 0) AND reFind('^[0-9]{1,9}$',URL.ticket_id ?: '')) values.ticket_id=val(URL.ticket_id);
  structAppend(values,arguments.changes,true);
  var pairs=[];
  for (var key in ["busca","status","setor","usuario_id","fila","ordem","pagina","ticket_id","ticket_novo","setor_id","setor_novo","gestao","salvo","respostas","resposta_id"]) {
    if (structKeyExists(values,key) AND len(values[key] & "") AND values[key] NEQ "0") arrayAppend(pairs,encodeForURL(key) & "=" & encodeForURL(values[key] & ""));
  }
  return "./?" & arrayToList(pairs,"&");
}
function hdCloseReasons() {
  return [
    {
      value="sem_interacao",
      label="Falta de interação",
      message="Este chamado foi encerrado pela equipe de atendimento por falta de interação. Se ainda precisar de ajuda, responda a este chamado para continuar o atendimento."
    },
    {
      value="repetido",
      label="Chamado repetido",
      message="Encerramos este chamado porque já existe outro sobre a mesma solicitação. Abra apenas um chamado por solicitação e continue o atendimento no chamado original."
    }
  ];
}
function hdStatus(required string value) {
  var labels={aberto="Aberto",cliente_respondeu="Usuário respondeu",em_atendimento="Em atendimento",aguardando_cliente="Aguardando usuário",resolvido="Resolvido",fechado="Fechado"};
  return labels[arguments.value] ?: arguments.value;
}
function hdAge(required any value) {
  var minutes=max(0,dateDiff("n",arguments.value,now()));
  if (minutes LT 1) return "agora";
  if (minutes LT 60) return "há " & minutes & " min";
  if (minutes LT 1440) return "há " & int(minutes/60) & " h";
  return "há " & int(minutes/1440) & " dias";
}
function hdUserSeals(required numeric userId) {
  var badges=VARIABLES.hdBadges[arguments.userId] ?: {};
  var icons="";
  if (badges.verified ?: false) {
    icons &= '<i class="bi bi-patch-check-fill" role="img" aria-label="Atleta Verificado" title="Atleta Verificado"></i>';
  }
  if (badges.contributor ?: false) {
    icons &= '<img src="https://roadrunners.run/assets/icons/atleta-colaborador.svg?v=2" width="14" height="14" alt="Atleta Colaborador" title="Atleta Colaborador"/>';
  }
  return len(icons) ? '<span class="hd-user-seals">' & icons & '</span>' : "";
}
</cfscript>
