<cfif URL.sessao EQ "conversoes" OR structKeyExists(FORM,"conversion_action")>
    <cfheader name="Cache-Control" value="no-store"/>
    <cfheader name="Referrer-Policy" value="no-referrer"/>
    <cfscript>
        eventConversions=new services.EventConversions();
        conversionAccountId=val(VARIABLES.businessActiveAccountId ?: 0);
        conversionError="";
        conversionUnavailable="Selecione a conta responsável por este evento.";
        conversionConfig=queryNew("event_id");
        conversionResults=queryNew("event_id");
        conversionCanManage=false;
        conversionPeriod=URL.conversion_period ?: "30";
        if (!isSimpleValue(conversionPeriod) || !listFind("7,30,90,0",conversionPeriod)) conversionPeriod="30";
        conversionDays=val(conversionPeriod);
        conversionEventId=qEvento.recordCount ? val(qEvento.id_evento[1]) : 0;
        conversionPost=structKeyExists(FORM,"conversion_action");
        conversionPlatforms=new services.EventRegistrationLinks().detect(
            conversionEventId ? (qEvento.url_inscricao[1] ?: "") : "",
            conversionEventId && listFindNoCase(qEvento.columnList,"urls_inscricao_adicionais")
                ? (qEvento.urls_inscricao_adicionais[1] ?: "[]") : "[]"
        );
        conversionSuggestedId=conversionPlatforms.ticketSportsEventId;

        if (conversionPlatforms.ticketSports && (conversionAccountId || VARIABLES.adminIsAdmin)) {
            conversionAccounts=eventConversions.accountsForEvent(conversionEventId,conversionAccountId);
            if (conversionAccounts.recordCount==1) {
                conversionAccountId=conversionAccounts.id_conta[1];
                conversionAccountName=conversionAccounts.nome_conta[1];
                conversionUnavailable="";
                conversionCanManage=VARIABLES.adminIsAdmin || (!VARIABLES.eventDelegated
                    && !VARIABLES.businessAccountSimulationActive
                    && listFindNoCase("OWNER,ADMIN",VARIABLES.businessCurrentAccountRole));
            }
        }

        conversionUrl="/eventos/?id_evento=" & conversionEventId & "&sessao=conversoes";
        for (conversionFilter in ["preset","periodo","busca","regiao","cidade","estado","id_agrega_evento","agregador_tag","mostrar"]) {
            if (conversionFilter == "periodo" || len(URL[conversionFilter] ?: "")) {
                conversionUrl &= "&" & conversionFilter & "=" & encodeForURL(URL[conversionFilter]);
            }
        }
        conversionCsrfKey="ticket_sports_" & conversionAccountId & "_" & conversionEventId & "_" & REQUEST.businessIdentity.id;

        if (conversionPost) {
            if (!conversionPlatforms.ticketSports) {
                cfheader(statuscode=409);
                conversionError="Salve um link de inscrição da Ticket Sports para configurar esta conexão.";
            } else if (!conversionCanManage || CGI.request_method!="POST" || !isSimpleValue(FORM.conversion_csrf ?: "")
                || !csrfVerifyToken(FORM.conversion_csrf ?: "",conversionCsrfKey)) {
                cfheader(statuscode=403);
                conversionError="A sessão mudou ou você não tem permissão para configurar a medição deste evento.";
            } else {
                conversionAction=FORM.conversion_action;
                conversionExternal=FORM.ts_event_id ?: "";
                conversionKey=FORM.ts_validation_key ?: "";
                if (!isSimpleValue(conversionAction) || !isSimpleValue(conversionExternal) || !isSimpleValue(conversionKey)) {
                    conversionError="Confira os dados da integração.";
                } else {
                    try {
                        eventConversions.configure(conversionAccountId,conversionEventId,conversionAction,trim(conversionExternal),trim(conversionKey));
                        location(url=conversionUrl & "&conversion_period=" & conversionDays,addToken=false,statusCode=303);
                    } catch (EventConversions.Validation invalid) {
                        conversionError=invalid.message;
                    } catch (database unavailable) {
                        conversionError="Não foi possível gravar a configuração. Tente novamente em instantes.";
                    }
                }
            }
        }

        if (!len(conversionUnavailable)) {
            try {
                conversionConfig=eventConversions.configuration(conversionAccountId,conversionEventId,conversionCanManage);
                if (conversionConfig.recordCount) conversionResults=eventConversions.results(conversionAccountId,conversionEventId,conversionDays);
            } catch (database unavailable) {
                conversionUnavailable="A medição de conversões está temporariamente indisponível.";
            }
        }
        if (conversionCanManage) conversionCsrf=csrfGenerateToken(conversionCsrfKey);
    </cfscript>
</cfif>
