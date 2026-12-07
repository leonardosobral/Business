component output=false {
    public any function init(required any api) {
        variables.api=arguments.api;
        variables.sales=new ads.gorunners.ZoneSales(arguments.api);
        return this;
    }

    public void function releaseExpired(required numeric deadline) {
        if (!variables.api.usesLiveInventory() || getTickCount()>=arguments.deadline) return;
        var candidates=queryExecute("
            SELECT s.* FROM public.business_gorunners_zone_sales s
             WHERE to_jsonb(s)->>'payment_mode'='live' AND s.order_id IS NOT NULL
               AND ((s.checkout_state='ready' AND s.checkout_url IS NOT NULL
                   AND s.game_status IN ('pending_payment','draft','expiring_checkout'))
                 OR (s.checkout_state='new' AND s.checkout_url IS NULL
                   AND s.game_status IN ('pending_payment','draft','cancelling')))
               AND s.received_at IS NULL AND s.provider_order IS NULL AND s.expires_at<=now()
             ORDER BY (s.game_status='expiring_checkout') DESC,
                      md5(s.reference || date_trunc('minute',now())::text) LIMIT 10", {}, {datasource:"runnerhub",timeout:5});
        for (var candidate in candidates) {
            if (getTickCount()>=arguments.deadline) return;
            try { release(candidate); }
            catch (any failure) {
                cflog(file="gorunners_zones",type="error",text="Falha ao conferir checkout vencido (#failure.type#).");
            }
        }
    }

    private void function release(required struct sale) {
        if (!variables.api.isLivePayment(sale)) return;
        if (sale.checkout_state=="new") {
            variables.sales.closeSale(sale.account_id,sale.reference,"cancel");
            return;
        }
        if (!variables.api.paymentsReady(sale)) return;
        var merchant=variables.api.payments(sale);
        var link=merchant.getPaymentLinkStatus(sale.checkout_url);
        if (!link.success || !listFindNoCase("expired,canceled,cancelled",link.status)
            || link.totalSessions<0 || link.totalSessions>1 || link.totalPaidSessions<0) return;
        if (link.totalPaidSessions>0) {
            variables.sales.reconcile(sale);
            return;
        }
        var payments=merchant.listOrdersByCode(sale.reference);
        if (!payments.success || arrayLen(payments.orders)!=link.totalSessions) return;
        for (var item in payments.orders) {
            if (compare(item.code,sale.reference)!=0) return;
            if (item.status=="paid" || len(item.paidAt) || item.chargePaidCents>0) {
                variables.sales.reconcile(sale);
                return;
            }
            if (!listFindNoCase("failed,canceled,cancelled",item.status)
                || (item.chargeCount>0 && !listFindNoCase("failed,canceled,cancelled,not_authorized",item.chargeStatus))) return;
        }
        var params={ref:{value:sale.reference,cfsqltype:"cf_sql_varchar"},
            orderId:{value:sale.order_id,cfsqltype:"cf_sql_bigint"}};
        var claimed=queryExecute("
            UPDATE public.business_gorunners_zone_sales SET game_status='expiring_checkout'
             WHERE reference=:ref AND order_id=:orderId AND game_status IN ('draft','pending_payment','expiring_checkout')
               AND checkout_state='ready' AND received_at IS NULL AND provider_order IS NULL
             RETURNING order_id",params,{datasource:"runnerhub",timeout:5});
        if (!claimed.recordCount) return;

        var path="/orders/" & int(sale.order_id);
        var game=variables.api.call("GET",path);
        if (!matches(sale,game)) throw(type="Zones.Unavailable",message="Pedido divergente na liberação de checkout.");
        if (game.status=="active") {
            queryExecute("UPDATE public.business_gorunners_zone_sales SET checkout_state='review'
                WHERE reference=:ref AND order_id=:orderId AND game_status='expiring_checkout'",
                params,{datasource:"runnerhub",timeout:5});
            return;
        }
        if (listFind("draft,pending_payment",game.status)) {
            game=variables.api.call("POST",path & "/cancel",{"reason":"Checkout vencido sem pagamento"});
            if (!matches(sale,game)) throw(type="Zones.Unavailable",message="O jogo não confirmou qual pedido liberou.");
        }
        if (!listFind("cancelled,expired",game.status)) throw(type="Zones.Unavailable",message="O jogo não confirmou a liberação da zona.");
        queryExecute("UPDATE public.business_gorunners_zone_sales SET game_status='expired'
            WHERE reference=:ref AND order_id=:orderId AND game_status='expiring_checkout'
               AND checkout_state='ready' AND received_at IS NULL AND provider_order IS NULL",
            params,{datasource:"runnerhub",timeout:5});
    }

    private boolean function matches(required struct sale,required struct game) {
        return (game.product ?: "")=="sponsor_zone" && (game.source ?: "")=="api"
            && compare(game.external_reference ?: "",sale.reference)==0 && (game.id ?: 0)==sale.order_id
            && isNumeric(game.total_brl ?: "") && game.total_brl==sale.amount_cents/100;
    }
}
