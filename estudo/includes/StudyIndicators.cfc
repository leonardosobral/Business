component output=false {
    variables.db={datasource="runner_dba",timeout=10};
    // Somente agregados. Não cruzar o histórico de navegação com a identidade da conta.
    public struct function summary() {
        var out={"portal":[],"portalReady":false,"rightsReady":false,"rights":[]};
        var inquiries=queryExecute("WITH first_reply AS (
            SELECT entidade_id,min(criado_em) AS replied FROM estudo.auditoria_comercial
            WHERE entidade='request' AND acao='ANNUAL_INQUIRY_REVIEW' AND detalhes->>'stage'='ANSWERED'
            GROUP BY entidade_id)
            SELECT count(*) AS submitted,count(*) FILTER(WHERE s.kind='EDITORIAL') AS press,
                   count(first_reply.replied) AS answered,
                   round(avg(extract(epoch FROM (first_reply.replied-s.criado_em))/3600),1) AS hours
            FROM estudo.solicitacoes s JOIN estudo.produtos p ON p.id=s.produto_id
            LEFT JOIN first_reply ON first_reply.entidade_id=s.id
            WHERE p.codigo='anual-2026' AND s.criado_em>=now()-interval '30 days'",{},variables.db);
        out["submitted"]=val(inquiries.submitted[1]);
        out["press"]=val(inquiries.press[1]);
        out["answered"]=val(inquiries.answered[1]);
        if(out.answered) out["hours"]=val(inquiries.hours[1]);
        try {
            var events=queryExecute("SELECT log_item,log_item_id,count(*) AS total
                FROM public.tb_log WHERE site='RR' AND log_timestamp>=localtimestamp-interval '30 days'
                  AND log_item IN ('estudo_visita','estudo_leitura','estudo_amostra','estudo_licenca','estudo_imprensa','estudo_aviso','estudo_biblioteca')
                  AND log_item_id IN ('inicio','brasil-2025','brasil-2026','colecao-2027','imprensa','elas','meias','interior','maratonas','longevidade','calendario','organizadores','precos')
                GROUP BY log_item,log_item_id ORDER BY log_item_id,log_item",{},variables.db);
            for(var event in events) arrayAppend(out.portal,{"action":event.log_item,"page":event.log_item_id,"total":event.total});
            out.portalReady=true;
        } catch(any unavailable) {out.portalReady=false;}
        var installed=queryExecute("SELECT to_regclass('estudo.leituras_licenca') IS NOT NULL AS ready",{},variables.db);
        if(installed.ready[1]) {
            var rights=queryExecute("SELECT modalidade,situacao,count(*) AS total,sum(quantidade) AS seats FROM estudo.estado_licencas GROUP BY modalidade,situacao ORDER BY 1,2",{},variables.db);
            for(var row in rights) arrayAppend(out.rights,{"kind":row.modalidade,"status":row.situacao,"count":row.total,"seats":row.seats});
            var readers=queryExecute("SELECT count(DISTINCT usuario_id) AS readers FROM estudo.leituras_licenca",{},variables.db);
            out["readers"]=readers.readers[1];
            var usage=queryExecute("SELECT count(*) AS deliveries, count(DISTINCT ator_id) AS users
                FROM estudo.auditoria_comercial WHERE acao='STUDY_DELIVERY' AND entidade='study_delivery'
                  AND criado_em>=now()-interval '30 days'",{},variables.db);
            out["deliveries"]=val(usage.deliveries[1]);
            out["users"]=val(usage.users[1]);
            var sales=queryExecute("SELECT count(*) FILTER(WHERE situacao='PAGO') AS paid,
                    count(*) FILTER(WHERE situacao='ESTORNADO') AS refunds
                FROM estudo.pedidos_estudos WHERE criado_em>=now()-interval '30 days'",{},variables.db);
            out["paid"]=val(sales.paid[1]);
            out["refunds"]=val(sales.refunds[1]);
            out.rightsReady=true;
        }
        return out;
    }
}
