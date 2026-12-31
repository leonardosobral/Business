component output=false {
    // Os chamadores já validaram POST e o token de sua própria área.
    // O solicitante, o papel e a publicação vêm do servidor em toda operação.
    variables.ds={datasource="runner_dba",timeout=15};

    private struct function param(required any value,string sqlType="cf_sql_varchar") {
        return {value=arguments.value,cfsqltype=arguments.sqlType};
    }
    private struct function numberParam(required any value) {
        if(!isSimpleValue(value) || !reFind("^[1-9][0-9]{0,17}$",toString(value)))
            throw(type="StudyAccess.Validation",message="Confira o identificador e a versão.");
        return param(toString(value),"cf_sql_bigint");
    }
    private string function field(required struct fields,required string key,boolean optional=false) {
        if(!structKeyExists(fields,key) && optional) return "";
        if(!structKeyExists(fields,key) || !isSimpleValue(fields[key]) || (!optional && !len(trim(fields[key]))))
            throw(type="StudyAccess.Validation",message="Preencha os campos para continuar.");
        return trim(toString(fields[key]));
    }
    private struct function flag(required struct fields,required string key) {
        var raw=field(fields,key,true);
        if(!listFind("true,false",raw) && len(raw)) throw(type="StudyAccess.Validation",message="Permissão inválida.");
        return param(raw=="true","cf_sql_bit");
    }
    private struct function revision(required struct fields) {
        var value=field(fields,"expectedVersion");
        if(!reFind("^[1-9][0-9]{0,8}$",value))
            throw(type="StudyAccess.Validation",message="Confira a versão da licença.");
        return param(value,"cf_sql_integer");
    }
    private struct function dayParam(required struct fields,required string key,boolean optional=false) {
        var value=field(fields,key,optional);
        if(!len(value) && optional) return param("");
        if(!reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$",value) || !isDate(value)
           || compare(dateFormat(value,"yyyy-mm-dd"),value)!=0)
            throw(type="StudyAccess.Validation",message="Informe uma data válida.");
        return param(value);
    }
    private struct function noteParam(required struct fields) {
        var value=field(fields,"note");
        if(len(value)>1000) throw(type="StudyAccess.Validation",message="Use até 1.000 caracteres na justificativa.");
        return param(value);
    }
    private void function checkActor(required any actorId,boolean management=false,boolean editing=false) {
        var identity=new estudos.includes.StudyAccess().init().dashboard(actorId).user;
        if(management && (!identity.is_admin || val(session.businessActiveAccountId ?: "")>0))
            throw(type="StudyAccess.Access",message="Abra a área administrativa global do Business.");
        // Um vínculo delegado ou uma simulação não autoriza distribuir os acessos de uma empresa.
        if((management || editing) && (structKeyExists(session,"businessSupportSession")
            || val(session.businessSimulatedAccountId ?: "")>0
            || (session.businessAccessSelectionInvalid ?: false)
            || (structKeyExists(request,"businessAccessContext") && request.businessAccessContext.accessMode!="DIRECT")
            || (structKeyExists(session,"businessAccessSelection") && session.businessAccessSelection.accessMode!="DIRECT")))
            throw(type="StudyAccess.Access",message="Use sua conta pessoal fora de simulações ou delegações.");
    }
    private boolean function installed() {
        var q=queryExecute("SELECT to_regclass('estudo.leituras_licenca') IS NOT NULL AS pronto",{},variables.ds);
        return q.pronto[1];
    }
    private array function items(required string sql,struct params={}) {
        var q=queryExecute(sql,params,variables.ds);
        var result=[];
        for(var row in q) arrayAppend(result,deserializeJSON(row.doc));
        return result;
    }
    private void function applyChange(required string sql,required struct params) {
        var q=queryExecute(sql,params,variables.ds);
        var code=q.state[1];
        if(code=="OK") return;
        if(code=="DENIED") throw(type="StudyAccess.Access",message="A conta não está autorizada a realizar esta operação.");
        if(listFind("CONFLICT,EXISTS,REQUEST,PUBLICATION",code)) {
            var reasons={
                "CONFLICT":"Outro registro alterou a versão. Atualize a tela antes de tentar novamente.",
                "EXISTS":"Já há uma licença para esta solicitação. Confira sua vigência.",
                "REQUEST":"A solicitação ou a conta não está disponível para convite.",
                "PUBLICATION":"Confira a versão aprovada na Central antes de conceder acesso."
            };
            throw(type="StudyAccess.Conflict",message=reasons[code]);
        }
        var issues={
            "OWNER":"Confira a conta ativa e o vínculo direto de titular da pessoa solicitante.",
            "PERSONAL":"O convite pessoal admite um leitor e nenhuma conta empresarial.",
            "PRESS":"Embargo vale para a imprensa. O convite de imprensa não permite exportação.",
            "MEMBER":"Confira o e-mail de um integrante ativo da empresa.",
            "DUPLICATE":"A pessoa já ocupa um lugar nesta licença.",
            "LIMIT":"Todos os lugares estão ocupados. Libere um lugar antes de continuar."
        };
        throw(type="StudyAccess.Validation",message=issues[code] ?: "Confira o período, as permissões e a quantidade.");
    }
    private void function grantInquiry(required any actorId,required struct f) {
        var company=field(f,"companyId",true);
        var seats=field(f,"seats");
        if((len(company) && !reFind("^[1-9][0-9]{0,17}$",company)) || !reFind("^[1-9][0-9]{0,5}$",seats))
            throw(type="StudyAccess.Validation",message="Confira a conta e a quantidade de leitores.");
        var args={actor:numberParam(actorId),inquiry:numberParam(field(f,"requestId")),revision:numberParam(field(f,"expectedVersion")),
            pub:numberParam(field(f,"releaseId")),company:param(company),seats:param(seats,"cf_sql_integer"),
            starts:dayParam(f,"startsOn"),expires:dayParam(f,"expiresOn"),embargo:dayParam(f,"embargoOn",true),
            pdf:flag(f,"allowPdf"),csv:flag(f,"allowExport"),note:noteParam(f)};
        transaction {
            // O convite é uma decisão distinta. Conferir novamente as peças e o fechamento atual.
            new estudo.includes.StudyMaintenance().requireClear();
            var current=new estudo.includes.StudyControl().requireApproval();
            var approved=queryExecute("SELECT id FROM estudo.publicacoes_licenciaveis
                WHERE id=:pub AND escopo=:scope AND assinatura=:signature",
                {pub:args.pub,scope:param(current.scope),signature:param(current.signature)},variables.ds);
            if(approved.recordCount!=1) throw(type="StudyAccess.Conflict",message="Selecione a publicação aprovada da referência atual.");
            applyChange("SELECT estudo.conceder_licenca(:actor,:inquiry,:revision,:pub,cast(nullif(:company,'') AS bigint),
                :seats,cast(:starts AS date),cast(:expires AS date),cast(nullif(:embargo,'') AS date),:pdf,:csv,:note) AS state",args);
        }
    }
    public struct function admin(required any actorId,required struct formData) {
        checkActor(actorId,true);
        var f=formData;
        var op=field(f,"operation");
        var ready=installed();
        if(!ready && op!="licenses") throw(type="StudyAccess.Conflict",message="Licenciamento indisponível.");
        var result={"ready":ready,"salesOpen":false,"releases":[],"licenses":[],"history":[]};
        if(!ready) return result;
        if(op=="grantLicense") grantInquiry(actorId,f);
        else if(op=="revokeLicense") applyChange("SELECT estudo.revogar_licenca(:actor,:license,:version,:note) AS state",
            {actor:numberParam(actorId),license:numberParam(field(f,"accessId")),version:revision(f),note:noteParam(f)});
        else if(op!="licenses") throw(type="StudyAccess.Validation",message="Operação inválida.");
        result["releases"]=items("SELECT jsonb_build_object('id',id::text,'scope',escopo)::text AS doc
            FROM estudo.publicacoes_licenciaveis ORDER BY id DESC");
        result["licenses"]=items("SELECT jsonb_build_object('id',l.id::text,'kind',l.modalidade,
            'requestId',coalesce(l.solicitacao_id::text,''),'releaseId',l.publicacao_id::text,
            'scope',r.detalhes->>'reviewed_scope','name',u.name,'companyId',coalesce(l.id_conta::text,''),
            'company',coalesce(c.nome_conta,''),'seats',l.quantidade,
            'used',CASE WHEN l.id_conta IS NULL THEN CASE WHEN l.situacao='ACTIVE' THEN 1 ELSE 0 END
              ELSE (SELECT count(*) FROM estudo.assentos_estudos a WHERE a.licenca_id=l.id AND a.revogado_em IS NULL) END,
            'startsOn',l.inicio,'expiresOn',l.fim,'embargoOn',coalesce(l.embargo::text,''),'status',l.situacao,
            'version',l.versao,'canPdf',l.pdf,'canExport',l.exportar)::text AS doc
            FROM estudo.estado_licencas l JOIN public.tb_usuarios u ON u.id=l.titular_id
            JOIN estudo.auditoria_comercial r ON r.id=l.publicacao_id LEFT JOIN public.tb_contas c ON c.id_conta=l.id_conta
            ORDER BY l.revogado_em NULLS FIRST,l.id DESC");
        result["history"]=items("SELECT jsonb_build_object('changed',to_char(h.criado_em AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI'),
            'author',u.name,'action',h.acao,'accessId',h.entidade_id::text,'note',coalesce(h.detalhes->>'note',''),
            'seatId',coalesce(h.detalhes->>'seat',''))::text AS doc
            FROM estudo.auditoria_comercial h JOIN public.tb_usuarios u ON u.id=h.ator_id
            WHERE h.entidade='study_license' ORDER BY h.id DESC LIMIT 200");
        return result;
    }
    public struct function personal(required any actorId,required struct formData) {
        var f=formData;
        var op=field(f,"action");
        checkActor(actorId,false,op!="myLicenses");
        var ready=installed();
        if(!ready && op!="myLicenses") throw(type="StudyAccess.Conflict",message="Licenciamento indisponível.");
        var result={"ready":ready,"salesOpen":false,"readings":[],"managed":[]};
        if(!ready) return result;
        if(op=="assignSeat" || op=="revokeSeat") {
            var email=op=="assignSeat"?field(f,"email"):"";
            var seat=op=="revokeSeat"?field(f,"code"):"";
            if((op=="assignSeat" && (len(email)>256 || !isValid("email",email))) ||
                (op=="revokeSeat" && !reFind("^[1-9][0-9]{0,17}$",seat)))
                throw(type="StudyAccess.Validation",message="Confira o e-mail e o lugar selecionado.");
            applyChange("SELECT estudo.assento_licenca(:actor,:license,:version,nullif(:email,''),cast(nullif(:seat,'') AS bigint)) AS state",
                {actor:numberParam(actorId),license:numberParam(field(f,"accessId")),version:revision(f),email:param(email),seat:param(seat)});
        } else if(op!="myLicenses") throw(type="StudyAccess.Validation",message="Operação inválida.");
        result["readings"]=items("SELECT DISTINCT ON (publicacao_id)
            jsonb_build_object('releaseId',publicacao_id::text,'scope',escopo,'kind',modalidade,
            'expiresOn',fim,'embargoOn',coalesce(embargo::text,''),'canPdf',pdf,'canExport',exportar)::text AS doc
            FROM estudo.leituras_licenca WHERE usuario_id=:actor
            ORDER BY publicacao_id DESC,(modalidade='PRESS'),pdf DESC,exportar DESC,id DESC",{actor:numberParam(actorId)});
        var licenses=items("SELECT jsonb_build_object('id',l.id::text,'scope',l.escopo,'company',c.nome_conta,
            'seats',l.quantidade,'version',l.versao,'expiresOn',l.fim)::text AS doc
            FROM estudo.estado_licencas l JOIN public.tb_contas c ON c.id_conta=l.id_conta
            WHERE l.titular_id=:actor AND l.situacao IN ('ACTIVE','SCHEDULED') ORDER BY l.id DESC",
            {actor:numberParam(actorId)});
        var lookup={};
        for(var holder in licenses) {
            holder["members"]=[];
            lookup[holder.id]=holder;
        }
        if(arrayLen(licenses)) {
            var people=items("SELECT jsonb_build_object('id',a.id::text,'license',l.id::text,
                'name',coalesce(v.name,'Integrante sem vínculo ativo'),'email',coalesce(v.email,''))::text AS doc
                FROM estudo.assentos_estudos a JOIN estudo.estado_licencas l ON l.id=a.licenca_id
                LEFT JOIN estudo.vinculos_licenca v ON v.id_conta_usuario=a.id_conta_usuario
                 AND v.id_conta=l.id_conta AND v.id_usuario=a.usuario_id
                WHERE l.titular_id=:actor AND l.situacao IN ('ACTIVE','SCHEDULED') AND a.revogado_em IS NULL
                ORDER BY a.id",{actor:numberParam(actorId)});
            for(var member in people) if(structKeyExists(lookup,member.license)) arrayAppend(lookup[member.license].members,member);
        }
        for(var holder in licenses) holder["used"]=arrayLen(holder.members);
        result["managed"]=licenses;
        return result;
    }
    public struct function authorize(required any actorId,required any releaseId,required string permission) {
        checkActor(actorId);
        if(!listFind("web,pdf,export",permission) || !installed())
            throw(type="StudyAccess.Access",message="Leitura indisponível.");
        var rows=items("SELECT jsonb_build_object('scope',escopo,'signature',assinatura,'accessId',id::text,
            'kind',CASE WHEN modalidade='PRESS' THEN 'PRESS' ELSE 'FULL' END,
            'embargo',coalesce(embargo::text,''),'expires',fim,'canPdf',pdf,'canExport',exportar)::text AS doc
            FROM estudo.leituras_licenca WHERE usuario_id=:actor AND publicacao_id=:pub
              AND (:permission='web' OR (:permission='pdf' AND pdf) OR (:permission='export' AND exportar AND modalidade<>'PRESS'))
            ORDER BY (modalidade='PRESS'),pdf DESC,exportar DESC,id DESC LIMIT 1",
            {actor:numberParam(actorId),pub:numberParam(releaseId),permission:param(permission)});
        if(!arrayLen(rows)) throw(type="StudyAccess.Access",message="Leitura indisponível.");
        return rows[1];
    }
}
