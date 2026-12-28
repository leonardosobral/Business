<cfscript>
VARIABLES.helpdeskCanManage=true;VARIABLES.helpdeskTablesReady=true;
helpdeskTriageIds="1";
qPerfil=queryNew('id','integer',[{id=17}]);URL.pagina=1;URL.ticket_id=999;URL.respostas=0;FORM.helpdesk_action='';
include '../helpdesk/includes/workspace-init.cfm';
hdReplyLibrary={revision="fixture",items=[{id="contexto",title="Pedir mais informações",text="Mensagem de teste"}]};
hdData={stats={total=0,pendentes=0,em_atendimento=0,aguardando_cliente=0,encerrados=0,sem_atualizacao=0},total=0,page=1,pages=1};
qHelpdeskChamados=queryNew('id_chamado');
qHelpdeskSetores=queryNew('id_setor,nome_setor,ativo,descricao_setor,nome_responsavel','integer,varchar,bit,varchar,varchar',[{id_setor=1,nome_setor='Atendimento',ativo=true,descricao_setor='',nome_responsavel='Equipe'}]);
qHelpdeskSetorEdit=queryNew('id_setor');qHelpdeskAdmins=queryNew('id,name');
qHelpdeskTicketEdit=queryNew('id_chamado,id_usuario,perfil_tag,perfil_tag_prefix,protocolo,status,assunto,nome_usuario,email_usuario,created_at,nome_setor,nome_responsavel,responsavel_id,revision,last_message_id,id_setor','integer,integer,varchar,varchar,varchar,varchar,varchar,varchar,varchar,timestamp,varchar,varchar,integer,varchar,integer,integer',[{id_chamado=999,id_usuario=999,perfil_tag='',perfil_tag_prefix='',protocolo='TESTE-PRIVADO',status='fechado',assunto='Chamado sintético',nome_usuario='Solicitante sintético',email_usuario='',created_at=now(),nome_setor='Atendimento',nome_responsavel='Equipe',responsavel_id=27,revision='test',last_message_id=1,id_setor=1}]);
qHelpdeskMensagens=queryNew('id_mensagem,id_usuario,interno,is_admin,nome_usuario,created_at,mensagem','integer,integer,bit,bit,varchar,timestamp,varchar',[{id_mensagem=1,id_usuario=17,interno=true,is_admin=true,nome_usuario='Atendente sintético',created_at=now(),mensagem='<script>alert(1)</script>'&chr(10)&'Nota interna sintética'}]);
savecontent variable='page'{include '../helpdesk/includes/workspace.cfm';}
if(!find('Nota interna · Somente equipe',page) OR !find('&lt;script&gt;',page) OR find('data-helpdesk-ai',page) OR !find('data-text=',page))throw(message='Render da conversa/escape/notas/respostas falhou');
if (find('hd-close-menu',page) OR find('value="resolver_ticket"',page)) throw(message='Chamado fechado não deve oferecer encerramento');
if (find('hd-user-seals',page)) throw(message='Pessoas sem selo não devem mostrar ícones');
hdBadges['999']={verified=true,contributor=true};
hdBadges['17']={verified=true,contributor=false};
hdBadges['27']={verified=false,contributor=true};
qHelpdeskTicketEdit.status[1]='aberto';
qHelpdeskTicketEdit.email_usuario[1]='solicitante@example.invalid';
qHelpdeskTicketEdit.perfil_tag[1]='teste';
qHelpdeskTicketEdit.perfil_tag_prefix[1]='perfil';
hdFilters.fila='pendentes';
hdFilters.status='aberto';
hdFilters.setor=1;
hdFilters.busca='Busca que deve sair';
savecontent variable='openPage'{include '../helpdesk/includes/workspace.cfm';}
if (!find('value="resolver_ticket"',openPage) OR !find('> Resolvido</button>',openPage) OR !find('hd-close-menu',openPage))
  throw(message='A conversa aberta deve oferecer ação Resolvido ao lado do encerramento');
qHelpdeskTicketEdit.status[1]='resolvido';
savecontent variable='resolvedPage'{include '../helpdesk/includes/workspace.cfm';}
if (find('value="resolver_ticket"',resolvedPage)) throw(message='Chamado já resolvido não deve oferecer a mesma ação');
qHelpdeskTicketEdit.status[1]='aberto';
if (!find(encodeForHTML(qHelpdeskTicketEdit.nome_usuario[1]) & '</span>' & hdUserSeals(999),openPage)
    OR !find(encodeForHTML(qHelpdeskMensagens.nome_usuario[1]) & '</span>' & hdUserSeals(17),openPage)
    OR !find('Equipe</span>' & hdUserSeals(27),openPage)
    OR !find('Atleta Verificado',hdUserSeals(999)) OR !find('Atleta Colaborador',hdUserSeals(999))
    OR find('Atleta Colaborador',hdUserSeals(17)) OR find('Atleta Verificado',hdUserSeals(27))) throw(message='Selos devem acompanhar o dono, o responsável e o autor corretos');
if (!find(encodeForHTML(qHelpdeskTicketEdit.email_usuario[1]),openPage) OR !find('Perfil público',openPage) OR find('>Detalhes <',openPage))
  throw(message='Dados do solicitante devem estar no cabeçalho');
if (!find('name="ticket_close_reason" value="sem_interacao"',openPage) OR !find('name="ticket_close_reason" value="repetido"',openPage)
    OR !find(encodeForHTML('Abra apenas um chamado por solicitação'),openPage)) throw(message='Os dois motivos e o aviso devem aparecer no menu');
ownerLinks=reMatch('<a [^>]*href="[^"]*"[^>]*>[^<]*<i[^>]*></i> Chamados deste usuário</a>',openPage);
if (arrayLen(ownerLinks) NEQ 1 OR !reFindNoCase('usuario_id(?:=|&##x3d;)999',ownerLinks[1])
    OR reFind('(ticket_id|status|fila|busca|setor)(=|&)',ownerLinks[1])) throw(message='Filtro por usuário deve abrir a fila sem outros filtros');
ownerFilters=hdService.filters({usuario_id="999"});
ownerPlan=hdService.plan(ownerFilters,17);
noOwnerPlan=hdService.plan(hdService.filters({usuario_id="2147483648"}),17);
if (ownerFilters.usuario_id NEQ 999 OR ownerPlan.params.usuario_id.value NEQ 999
    OR ownerPlan.sql NEQ (noOwnerPlan.sql & ' AND cham.id_usuario=:usuario_id')
    OR structKeyExists(noOwnerPlan.params,'usuario_id')) throw(message='Escopo do operador e filtro por ID devem compor a mesma consulta');
hdFilters=hdService.filters({});
FORM.helpdesk_action='responder_ticket';FORM.message_kind='nota';FORM.ticket_mensagem='Rascunho privado preservado';hdError='Use Salvar nota interna';
savecontent variable='failedNote'{include '../helpdesk/includes/workspace.cfm';}
if(!reFind('value="nota"\s+checked',failedNote) OR !find('Rascunho privado preservado',failedNote))throw(message='Rascunho privado deve continuar marcado como nota após erro de envio público');
FORM.helpdesk_action='';FORM.message_kind='publica';hdError='';
hdAppleAvailable=true;hdAppleRevokeAvailable=true;
hdAppleFeedback="Estado de teste";hdAppleRevokeFeedback="";
FORM.helpdesk_action="conferir_revogacao_apple";
savecontent variable='applePage'{include '../helpdesk/includes/workspace.cfm';}
if(!reFind('class="[^"]*hd-account-tools" open',applePage) OR !find('Estado de teste',applePage) OR !find('value="revogar_acesso_apple"',applePage))throw(message='Ferramentas Apple devem manter retorno e confirmação');
FORM.helpdesk_action='';
URL.respostas=1;savecontent variable='library'{include '../helpdesk/includes/workspace.cfm';}
if(!find('Gerenciar respostas rápidas',library) OR !find('Confirmar remoção',library) OR !find('respostas_revision',library))throw(message='Biblioteca não renderizou');
if(!reFind('href="[^"\n]*ticket_id&##x3d;999[^"\n]*resposta_id&##x3d;contexto',library))throw(message='Editar modelo deve preservar o chamado selecionado');
newTicketLinks=reMatch('<a [^>]*href="[^"]*"[^>]*>Novo chamado</a>',library);
if(arrayLen(newTicketLinks) NEQ 1 OR find('ticket_id',newTicketLinks[1]))throw(message='Novo chamado não deve herdar o chamado anterior da biblioteca');
URL.respostas=0;
hdFilters.fila='pendentes';
hdData.total=2;
hdData.stats.pendentes=2;
qHelpdeskChamados=queryNew("id_chamado,id_usuario,nome_usuario,nome_setor,sem_atualizacao,updated_at,assunto,status,protocolo,mensagens",
  "integer,integer,varchar,varchar,bit,timestamp,varchar,varchar,varchar,integer",[
    {id_chamado=999,id_usuario=999,nome_usuario="Pessoa A",nome_setor="Atendimento",sem_atualizacao=false,updated_at=now(),assunto="Primeiro",status="cliente_respondeu",protocolo="A",mensagens=2},
    {id_chamado=123,id_usuario=123,nome_usuario="Pessoa B",nome_setor="Atendimento",sem_atualizacao=true,updated_at=now(),assunto="Outro",status="aberto",protocolo="B",mensagens=1}
  ]);
savecontent variable='selectedPage'{include '../helpdesk/includes/workspace.cfm';}
if(hdNextId NEQ 123 OR NOT find('hd-ticket is-active',selectedPage) OR NOT find('Próximo',selectedPage))throw(message='Navegação na fila');
if (!find('Pessoa A</span>' & hdUserSeals(999),selectedPage) OR !find('Pessoa B</span></span>',selectedPage)
    OR reFind('<a[^>]*>[^<]*(?:<[^>]+>[^<]*){0,3}<span class="hd-user-seals">[^<]*<(?:i|img)[^>]+>[^<]*</a>',selectedPage))
  throw(message='A fila deve exibir apenas os selos daquele usuário, sem links nos ícones');
URL.ticket_id=0;
qHelpdeskTicketEdit=queryNew("id_chamado");
savecontent variable='queuePage'{include '../helpdesk/includes/workspace.cfm';}
if(hdFirstOther NEQ 999 OR NOT find('Abrir chamado',queuePage))throw(message='Entrada da fila');
hdFilters=hdService.filters({usuario_id=999});
savecontent variable='ownerPage'{include '../helpdesk/includes/workspace.cfm';}
if(!find('name="usuario_id" value="999"',ownerPage) OR !find('Remover filtro de usuário',ownerPage))
  throw(message='Filtro por usuário deve acompanhar a busca na fila');
URL.gestao=1;
savecontent variable='sectorsPage'{include '../helpdesk/includes/workspace.cfm';}
if(find('class="hd-desk',sectorsPage) OR NOT find('id="hd-setores"',sectorsPage))throw(message='Gestão de setores em área própria');
writeOutput('HELPDESK_TOOLS_RENDER_PASSED');
</cfscript>
