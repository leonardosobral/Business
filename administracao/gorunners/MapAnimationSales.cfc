component output=false {
    variables.table = "public.business_gorunners_map_animation_sales";
    variables.pageSize = 25;
    variables.rowSql = "
        SELECT s.reference,s.account_id,a.nome_conta AS account_name,s.format,s.name,
               to_char(s.starts_on,'YYYY-MM-DD') AS starts_on,to_char(s.ends_on,'YYYY-MM-DD') AS ends_on,
               s.environment,s.amount_cents,coalesce(s.order_reference,'') AS order_reference,
               coalesce(to_char(s.paid_at AT TIME ZONE 'UTC','YYYY-MM-DD""T""HH24:MI:SS""Z""'),'') AS paid_at,
               coalesce(s.paid_actor_id,0) AS paid_actor_id,coalesce(s.payment_reference,'') AS payment_reference,
               s.remote_version,
               coalesce(to_char(s.remote_version_at AT TIME ZONE 'UTC','YYYY-MM-DD""T""HH24:MI:SS""Z""'),'') AS remote_version_at,
               coalesce(s.remote_version_actor_id,0) AS remote_version_actor_id,
               to_char(s.created_at AT TIME ZONE 'UTC','YYYY-MM-DD""T""HH24:MI:SS""Z""') AS created_at,s.created_by
          FROM public.business_gorunners_map_animation_sales s
          JOIN public.tb_contas a ON a.id_conta=s.account_id";

    public boolean function available() {
        var result = db("SELECT has_table_privilege(t,'SELECT') AND has_table_privilege(t,'INSERT')
            AND has_column_privilege(t,'paid_at','UPDATE') AND has_column_privilege(t,'paid_actor_id','UPDATE')
            AND has_column_privilege(t,'payment_reference','UPDATE') AND has_column_privilege(t,'remote_version','UPDATE')
            AND has_column_privilege(t,'remote_version_at','UPDATE') AND has_column_privilege(t,'remote_version_actor_id','UPDATE') AS allowed
            FROM (SELECT to_regclass('public.business_gorunners_map_animation_sales') AS t) sales WHERE t IS NOT NULL");
        return result.recordCount == 1 && result.allowed[1];
    }

    public string function newReference() {
        return "RHMA-" & lCase(replace(createUUID(),"-","","all"));
    }

    public array function accounts() {
        var result = [];
        var rows = db("SELECT id_conta,nome_conta FROM public.tb_contas WHERE status='ATIVA' ORDER BY lower(nome_conta),id_conta");
        for (var row in rows) arrayAppend(result,{id=row.id_conta,name=row.nome_conta});
        return result;
    }

    public struct function list(any page=1,any environment="") {
        var current = isSimpleValue(arguments.page) && reFind("^[1-9][0-9]{0,3}$",arguments.page) ? val(arguments.page) : 1;
        var params = {skipRows:integerParam((current-1)*variables.pageSize),limitRows:integerParam(variables.pageSize+1)};
        var filter = "";
        if (isSimpleValue(arguments.environment) && listFind("test,live",arguments.environment)) {
            filter = " WHERE s.environment=:environment";
            params.environment = textParam(arguments.environment);
        }
        var records = db(variables.rowSql & filter & " ORDER BY s.created_at DESC,s.reference DESC LIMIT :limitRows OFFSET :skipRows",params);
        var rows = [];
        for (var rowIndex=1; rowIndex<=min(records.recordCount,variables.pageSize); rowIndex++)
            arrayAppend(rows,toSale(queryGetRow(records,rowIndex)));
        return {rows:rows,page:current,hasNext:records.recordCount>variables.pageSize};
    }

    public struct function find(required any reference) {
        if (!validReference(arguments.reference)) return {};
        var records = db(variables.rowSql & " WHERE s.reference=:reference",{reference:textParam(arguments.reference)});
        return records.recordCount ? toSale(queryGetRow(records,1)) : {};
    }

    public struct function create(required struct input,required any actor) {
        var seller = positiveId(arguments.actor,"O responsável pela venda é inválido.");
        var account = positiveId(arguments.input.accountId ?: "","Escolha uma conta anunciante.");
        var reference = arguments.input.reference ?: newReference();
        var format = formText(arguments.input.format ?: "",10,"Formato inválido.");
        var name = formText(arguments.input.name ?: "",48,"Informe o nome da peça com até 48 caracteres.");
        var environment = formText(arguments.input.environment ?: "",4,"Ambiente inválido.");
        var orderReference = formText(arguments.input.orderReference ?: "",120,"A referência do pedido pode ter até 120 caracteres.",true);
        var starts = campaignDate(arguments.input.startsOn ?: "");
        var ends = campaignDate(arguments.input.endsOn ?: "");
        var amount = arguments.input.amountCents ?: 0;
        require(validReference(reference),"A referência da peça é inválida.");
        require(listFind("rocket,airliner,tow,fireworks",format)>0,"Escolha um formato de animação.");
        require(listFind("test,live",environment)>0,"Escolha o ambiente da campanha.");
        require(compare(starts,ends)<0,"A data de término deve ser posterior ao início.");
        require(isSimpleValue(amount) && reFind("^(0|[1-9][0-9]{0,9})$",amount)
            && val(amount)<=2147483647 && (environment=="test" || val(amount)>0),"Informe um valor válido para a venda.");

        db("INSERT INTO " & variables.table & " (reference,account_id,format,name,starts_on,ends_on,environment,amount_cents,order_reference,created_by)
            SELECT :reference,c.id_conta,:format,:name,CAST(:starts AS date),CAST(:ends AS date),:environment,:amount,NULLIF(:orderReference,''),:actor
              FROM public.tb_contas c WHERE c.id_conta=:account AND c.status='ATIVA'
            ON CONFLICT (reference) DO NOTHING", {
            reference:textParam(reference),account:bigintParam(account),format:textParam(format),name:textParam(name),
            starts:textParam(starts),ends:textParam(ends),environment:textParam(environment),amount:integerParam(amount),
            orderReference:textParam(orderReference),actor:bigintParam(seller)
        });
        var result = this.find(reference);
        require(!structIsEmpty(result),"A conta anunciante precisa estar ativa.");
        if (result.createdBy != seller || result.accountId != account || compare(result.format,format) || compare(result.name,name)
            || compare(result.startsOn,starts) || compare(result.endsOn,ends) || compare(result.environment,environment)
            || result.amountCents != amount || compare(result.orderReference,orderReference))
            conflict("Esta referência já pertence a outra venda. Abra um novo formulário.");
        return result;
    }

    public struct function confirmPayment(required any reference,required any actor,required any paymentReference) {
        var operatorId = positiveId(arguments.actor,"O responsável pela conferência é inválido.");
        var receipt = formText(arguments.paymentReference,120,"Informe a referência do pagamento com até 120 caracteres.");
        require(validReference(arguments.reference),"A referência da peça é inválida.");
        db("UPDATE " & variables.table & " SET paid_at=now(), paid_actor_id=:actor, payment_reference=:receipt
            WHERE reference=:reference AND paid_at IS NULL AND amount_cents>0",{
            actor:bigintParam(operatorId),receipt:textParam(receipt),reference:textParam(arguments.reference)
        });
        var result = this.find(arguments.reference);
        require(!structIsEmpty(result),"Peça não encontrada.");
        require(result.amountCents>0,"Uma peça de teste sem valor não tem pagamento para conferir.");
        if (compare(result.paymentReference,receipt)) conflict("O pagamento desta peça já foi conferido com outra referência.");
        return result;
    }

    public struct function recordRemoteVersion(required any reference,required any version,required any actor) {
        var operatorId = positiveId(arguments.actor,"O responsável pelo envio é inválido.");
        require(validReference(arguments.reference),"A referência da peça é inválida.");
        require(isSimpleValue(arguments.version) && reFind("^[1-9][0-9]{0,9}$",arguments.version)
            && val(arguments.version)<=2147483647,"A versão da peça é inválida.");
        db("UPDATE " & variables.table & " SET remote_version=:version, remote_version_at=now(), remote_version_actor_id=:actor
            WHERE reference=:reference AND remote_version<:version",{
            version:integerParam(arguments.version),actor:bigintParam(operatorId),reference:textParam(arguments.reference)
        });
        var result = this.find(arguments.reference);
        require(!structIsEmpty(result),"Peça não encontrada.");
        return result;
    }

    public numeric function amountInCents(required any value) {
        var amount = formText(arguments.value,16,"Informe o valor em reais, com até duas casas decimais.");
        require(reFind("^(0|[1-9][0-9]{0,7})([.,][0-9]{1,2})?$",amount)>0,
            "Informe o valor em reais sem separador de milhares e com até duas casas decimais.");
        var normalized = replace(amount,",",".");
        var cents = val(listFirst(normalized,"."))*100;
        if (listLen(normalized,".") == 2) cents += val(left(listLast(normalized,".") & "0",2));
        require(cents<=2147483647,"O valor da venda excede o limite aceito.");
        return cents;
    }

    private struct function toSale(required struct row) {
        return {
            reference:row.reference,accountId:row.account_id,accountName:row.account_name,format:row.format,name:row.name,
            startsOn:row.starts_on,endsOn:row.ends_on,environment:row.environment,amountCents:row.amount_cents,
            orderReference:row.order_reference,paidAt:row.paid_at,paidActorId:row.paid_actor_id,paymentReference:row.payment_reference,
            remoteVersion:row.remote_version,remoteVersionAt:row.remote_version_at,remoteVersionActorId:row.remote_version_actor_id,
            createdAt:row.created_at,createdBy:row.created_by
        };
    }

    private string function campaignDate(required any value) {
        require(isSimpleValue(arguments.value) && reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$",arguments.value)
            && left(arguments.value,4)!="0000","Informe uma data válida de início e término.");
        try {
            return createObject("java","java.time.LocalDate").parse(arguments.value).toString();
        } catch (any invalidDate) {
            throw(type="MapAnimationSales.Input",message="Informe uma data válida de início e término.");
        }
    }

    private boolean function validReference(required any value) {
        return isSimpleValue(arguments.value) && reFind("^RHMA-[0-9a-f]{32}$",arguments.value)>0;
    }

    private string function positiveId(required any value,required string message) {
        require(isSimpleValue(arguments.value) && reFind("^[1-9][0-9]{0,18}$",arguments.value)
            && (len(arguments.value)<19 || compare(arguments.value,"9223372036854775807")<=0),arguments.message);
        return arguments.value & "";
    }

    private string function formText(required any value,required numeric maxLength,required string message,boolean optional=false) {
        require(isSimpleValue(arguments.value),arguments.message);
        var result = trim(arguments.value & "");
        require((arguments.optional || len(result)>0) && len(result)<=arguments.maxLength && !reFind("[\x00-\x1f\x7f]",result),arguments.message);
        return result;
    }

    private struct function textParam(required string value) {
        return {value:arguments.value,cfsqltype:"cf_sql_varchar"};
    }

    private struct function bigintParam(required any value) {
        return {value:arguments.value,cfsqltype:"cf_sql_bigint"};
    }

    private struct function integerParam(required any value) {
        return {value:arguments.value,cfsqltype:"cf_sql_integer"};
    }

    private any function db(required string sql,struct params={}) {
        return queryExecute(arguments.sql,arguments.params,{datasource:"runnerhub",timeout:8});
    }

    private void function require(required boolean valid,required string message) {
        if (!arguments.valid) throw(type="MapAnimationSales.Input",message=arguments.message);
    }

    private void function conflict(required string message) {
        throw(type="MapAnimationSales.Conflict",message=arguments.message);
    }
}
