component output=false {
    variables.db={datasource="runner_dba",timeout=5};

    private void function invalid(required string message) {
        throw(type="EventStartNotice.Validation", message=arguments.message);
    }

    private string function field(required struct formData,required string key,numeric maxLength=220) {
        if (!structKeyExists(formData,key)) return "";
        if (!isSimpleValue(formData[key]) || reFind("[<>\x00-\x1f\x7f]",formData[key])
            || len(trim(formData[key]))>maxLength) invalid("Confira os textos e o tamanho dos campos do comunicado.");
        return trim(formData[key]);
    }

    // No outbound requests. Require the exact HTTPS host in the stored event record.
    public string function hostOf(required string link) {
        try {
            if (len(link)>2048 || compare(left(link,8),"https://") || reFind("[\x00-\x20\x7f\\]",link)) return "";
            var uri=createObject("java","java.net.URI").init(link);
            if (isNull(uri.getHost()) || !isNull(uri.getRawUserInfo()) || uri.getPort()!=-1
                || compareNoCase(uri.getRawAuthority(),uri.getHost()) || len(uri.getHost())>253) return "";
            var host=lcase(uri.getHost());
            var path=uri.getPath() & "";
            if (!reFind("^([a-z0-9-]+\.)+[a-z]{2,}$",host) || listFind("local,internal,localhost",listLast(host,"."))
                || reFind("[\x00-\x1f\x7f\\%]",path) || reFind("(^|/)\.{1,2}(/|$)",path)
                || reFindNoCase("/(login|api/ads)(/|$)",path)
                || (!len(path) && (!isNull(uri.getRawQuery()) || !isNull(uri.getRawFragment())))) return "";
            return host;
        } catch(any invalidUri) {return "";}
    }

    private boolean function validNoticeHour(required string text) {
        return compare(text,"00:00")!=0 && reFind("^([01][0-9]|2[0-3]):[0-5][0-9]$",text)>0;
    }

    private string function kitExpiry(required string input,required date clock,required string raceDay) {
        if (!reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}$",input))
            invalid("Informe a data e a hora de encerramento da retirada.");
        var value=replace(input,"T"," ");
        var checkDate="";
        try {
            checkDate=createDateTime(left(value,4),mid(value,6,2),mid(value,9,2),mid(value,12,2),right(value,2),0);
        } catch (any badDate) {invalid("Confira o encerramento da retirada.");}
        if (compare(dateTimeFormat(checkDate,"yyyy-mm-dd HH:nn"),value)
            || checkDate<=clock || compare(left(value,10),raceDay)>0)
            invalid("O encerramento do kit deve estar no futuro, até o dia da prova.");
        return value;
    }

    public struct function buildDocument(required struct posted,required struct row,required date clock) {
        var official=hostOf(trim(row.url_hotsite));
        var link=field(posted,"notice_url",2048);
        if (!len(official) || compare(hostOf(link),official))
            invalid("Use um link HTTPS do mesmo domínio do site oficial da prova.");
        if (compare(field(posted,"notice_checked"),"1")!=0) invalid("Confirme que verificou o comunicado na fonte oficial.");
        var state=field(posted,"notice_status");
        if (!listFind("confirmed,pending",state)) invalid("Escolha a situação da largada.");
        var listed=validNoticeHour(row.listed_time) ? row.listed_time : "";
        if (!len(row.race_day) || compare(row.race_day,dateFormat(clock,"yyyy-mm-dd"))<0)
            invalid("Confira a data do percurso antes de publicar.");
        var result={
            "eventId"=toString(row.id_evento),"courseId"=toString(row.id_evento_percurso),
            "first"=row.first_day,"last"=row.last_day,"day"=row.race_day,
            "status"=state,"officialHost"=official,"url"=link,
            "reviewed"=dateTimeFormat(clock,"yyyy-mm-dd HH:nn"),
            "validUntil"=dateTimeFormat(dateAdd("d",7,clock),"yyyy-mm-dd HH:nn"),
            "listedTime"=listed,"startTime"="","place"="","previousTime"="","previousPlace"="",
            "route"="","kitPlace"="","kitWindow"="","kitUntil"=""
        };
        if (state=="pending") return result;
        result.startTime=field(posted,"notice_time");
        result.place=field(posted,"notice_place");
        if (!len(result.place) || !validNoticeHour(result.startTime))
            invalid("Informe o local e o horário local da largada confirmada.");
        result.previousPlace=field(posted,"notice_previous_place");
        if (compare(result.previousPlace,result.place)==0) result.previousPlace="";
        if (compare(listed,result.startTime)!=0) result.previousTime=listed;
        result.route=field(posted,"notice_route",2048);
        if (len(result.route) && (hostOf(result.route)!="www.google.com"
            || !reFind("^https://www\.google\.com/maps/(dir|place)/",result.route)))
            invalid("Use um link de local ou trajeto do Google Maps (www.google.com/maps/place/ ou /dir/).");
        result.kitPlace=field(posted,"notice_kit_place");
        result.kitWindow=field(posted,"notice_kit_window");
        var until=field(posted,"notice_kit_until");
        if (len(result.kitPlace & result.kitWindow & until)) {
            if (!len(result.kitPlace) || !len(result.kitWindow) || !len(until))
                invalid("Informe local, período e encerramento do kit ou deixe os três campos vazios.");
            result.kitUntil=kitExpiry(until,clock,row.race_day);
        }
        return result;
    }

    private struct function param(required any value,string type="varchar") {
        return {value=arguments.value,cfsqltype="cf_sql_" & type};
    }

    public boolean function ready() {
        var checkTable=queryExecute("SELECT to_regclass('public.tb_evento_comunicados_largada') IS NOT NULL
            AND to_regclass('public.tb_evento_comunicados_largada_log') IS NOT NULL AS installed",{},variables.db);
        return checkTable.installed[1];
    }

    // Read the date, time and domain from the database even if the client supplies replacements.
    // Lock both parents and the approved account link before checking a submitted revision.
    private query function courses(required struct access, numeric courseId=0) {
        var args={account=param(access.accountId,"bigint"),event=param(access.eventId,"integer")};
        var memberJoin="";
        var lockNames="ce,a,e,p";
        if (!access.delegated) {
            memberJoin=" JOIN public.tb_conta_usuarios m ON m.id_conta=a.id_conta AND m.id_usuario=:actor
                AND m.status='ATIVO' AND m.papel IN ('OWNER','ADMIN','OPERADOR') ";
            args.actor=param(access.actorId,"bigint");
            lockNames &= ",m";
        }
        var lock="";
        if (courseId) {
            args.course=param(courseId,"integer");
            lock=" AND p.id_evento_percurso=:course FOR UPDATE OF " & lockNames;
        }
        return queryExecute("
            SELECT p.id_evento,p.id_evento_percurso,coalesce(e.url_hotsite,'') AS url_hotsite,
                   to_char(e.data_inicial,'YYYY-MM-DD') AS first_day,to_char(e.data_final,'YYYY-MM-DD') AS last_day,
                   CASE WHEN p.data_percurso BETWEEN e.data_inicial AND e.data_final
                         AND (e.data_inicial=e.data_final OR (p.hora_largada>=time '00:01' AND p.hora_largada<time '24:00'))
                        THEN to_char(p.data_percurso,'YYYY-MM-DD')
                        WHEN p.data_percurso IS NULL AND e.data_inicial=e.data_final THEN to_char(e.data_inicial,'YYYY-MM-DD')
                        ELSE '' END AS race_day,
                   coalesce(to_char(p.hora_largada,'HH24:MI'),'') AS listed_time,
                   coalesce(lower(trim(e.status_evento)),'') NOT IN ('adiado','cancelado','suspenso')
                       AND nullif(trim(e.tag),'') IS NOT NULL AND nullif(trim(e.tag_301),'') IS NULL AS publishable,
                   coalesce(n.versao,0) AS revision,coalesce(n.ativo,false) AS published,
                   coalesce(n.id_conta,ce.id_conta)=ce.id_conta AS owned,
                   CASE WHEN n.id_conta=ce.id_conta AND n.ativo THEN CAST(n.comunicado AS text) ELSE '{}' END AS details
            FROM public.tb_conta_eventos ce
            JOIN public.tb_contas a ON ce.id_conta=a.id_conta AND a.status='ATIVA'
            JOIN public.tb_evento_corridas e ON e.id_evento=ce.id_evento
            JOIN public.tb_evento_corridas_percursos p ON p.id_evento=e.id_evento
            LEFT JOIN public.tb_evento_comunicados_largada n
              ON n.id_evento=p.id_evento AND n.id_evento_percurso=p.id_evento_percurso
            " & memberJoin & "
            WHERE ce.id_conta=:account AND ce.id_evento=:event AND ce.status='ATIVO'
              AND e.ativo AND e.tipo_corrida IS DISTINCT FROM 'treino'" & lock,args,variables.db);
    }

    private string function snapshot(required struct row) {
        return hash(serializeJSON([toString(row.id_evento),toString(row.id_evento_percurso),
            row.first_day,row.last_day,row.race_day,row.listed_time,row.url_hotsite,toString(row.revision)]),"SHA-256");
    }

    public string function csrfKey(required struct access,required string courseId,required string revision) {
        return "event_notice_" & access.actorId & "_" & access.accountId & "_" & access.eventId & "_" & courseId & "_" & revision;
    }

    public struct function editor(required struct access) {
        var rows=courses(access);
        var result={};
        for (var i=1;i<=rows.recordCount;i++) {
            var item=queryGetRow(rows,i);
            if (!item.owned && item.published) continue;
            item.host=hostOf(trim(item.url_hotsite));
            item.saved=deserializeJSON(item.details);
            item.stamp=snapshot(item);
            item.currentTime=dateTimeFormat(now(),"yyyy-mm-dd HH:nn","America/Sao_Paulo");
            item.canPublish=item.publishable && len(item.host) && compare(item.race_day,left(item.currentTime,10))>=0;
            result[toString(item.id_evento_percurso)]=item;
        }
        return result;
    }

    // Called exclusively within eventDelegationMutation's transaction (runner_dba).
    public numeric function save(required struct fresh,required struct access,required struct posted) {
        if (fresh.datasource!="runner_dba" || access.delegated!=(structKeyExists(fresh,"accessMode") && fresh.accessMode=="DELEGATED")
            || (access.delegated && (fresh.accountId!=access.accountId || fresh.actorId!=access.actorId
                || !arrayFind(fresh.capabilities,"events.manage"))))
            throw(type="BusinessDelegation.Forbidden",message="Acesso alterado.");
        var courseId=val(posted.id_evento_percurso);
        var rows=courses(access,courseId);
        if (rows.recordCount!=1 || !rows.owned[1] && rows.published[1])
            throw(type="BusinessDelegation.NotFound",message="Percurso indisponível.");
        var item=queryGetRow(rows,1);
        if (compare(snapshot(item),posted.notice_stamp))
            throw(type="EventStartNotice.Conflict",message="O percurso ou o comunicado mudou. Reabra a seção antes de salvar.");
        var publish=compare(posted.notice_operation,"publish")==0;
        if ((!publish && (compare(posted.notice_operation,"withdraw") || !item.published))
            || (publish && !item.publishable)) invalid("Confira a situação do evento antes de continuar.");
        var stamp=dateTimeFormat(now(),"yyyy-mm-dd HH:nn","America/Sao_Paulo");
        var clock=createDateTime(left(stamp,4),mid(stamp,6,2),mid(stamp,9,2),mid(stamp,12,2),right(stamp,2),0);
        var document=publish ? buildDocument(posted,item,clock) : {};
        var saved=queryExecute("
            WITH change AS (
                INSERT INTO public.tb_evento_comunicados_largada AS base
                    (id_evento,id_evento_percurso,id_conta,id_usuario,versao,ativo,comunicado)
                SELECT p.id_evento,p.id_evento_percurso,:account,:actor,1,:enabled,CAST(:doc AS jsonb)
                FROM public.tb_evento_corridas_percursos p
                WHERE p.id_evento=:event AND p.id_evento_percurso=:course
                ON CONFLICT (id_evento,id_evento_percurso) DO UPDATE
                SET id_conta=excluded.id_conta,id_usuario=excluded.id_usuario,versao=base.versao+1,
                    ativo=excluded.ativo,comunicado=excluded.comunicado,atualizado_em=now()
                WHERE base.versao=:revision AND (base.id_conta=excluded.id_conta OR NOT base.ativo)
                RETURNING id_evento,id_evento_percurso,id_conta,id_usuario,versao,ativo,comunicado
            )
            INSERT INTO public.tb_evento_comunicados_largada_log
                (id_evento,id_evento_percurso,id_conta,id_usuario,versao,ativo,comunicado)
            SELECT id_evento,id_evento_percurso,id_conta,id_usuario,versao,ativo,comunicado FROM change
            RETURNING versao",{
                event=param(access.eventId,"integer"),course=param(courseId,"integer"),
                account=param(access.accountId,"bigint"),actor=param(access.actorId,"bigint"),
                enabled=param(publish,"bit"),doc=param(serializeJSON(document)),revision=param(item.revision,"integer")
            },variables.db);
        if (saved.recordCount!=1) throw(type="EventStartNotice.Conflict",message="O comunicado mudou. Reabra o percurso antes de salvar.");
        return saved.versao[1];
    }
}
