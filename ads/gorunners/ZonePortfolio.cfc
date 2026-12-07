component output=false {
    public query function orders(required numeric accountId, required string search, required string status, required numeric page) {
        if (arguments.accountId LTE 0) return queryNew("order_id");
        return selectOrders(arguments.search, arguments.status, arguments.page, arguments.accountId);
    }

    public query function allOrders(required string search, required string status, required numeric page) {
        return selectOrders(arguments.search, arguments.status, arguments.page);
    }

    private query function selectOrders(required string search, required string status, required numeric page, numeric accountId=0) {
        var params={
            skipRows:{value:(arguments.page-1)*25,cfsqltype:"cf_sql_integer"}
        };
        var scopeFilter="";
        var statusFilter="";
        if (arguments.accountId GT 0) {
            scopeFilter=" AND s.account_id=:account AND a.status='ATIVA'";
            params.account={value:arguments.accountId,cfsqltype:"cf_sql_bigint"};
        }
        if (len(arguments.search)) {
            params.search={value:arguments.search,cfsqltype:"cf_sql_varchar"};
            if (reFind("^[1-9][0-9]{0,18}$",arguments.search)) {
                scopeFilter &= " AND s.order_id::text=:search";
            } else if (reFindNoCase("^RHGR-[0-9a-f]{32}$",arguments.search)) {
                scopeFilter &= " AND s.reference=:search";
                params.search.value="RHGR-" & lCase(mid(arguments.search,6,32));
            } else {
                scopeFilter &= " AND strpos(lower(concat_ws(' ', s.sponsor_name, a.nome_conta)), lower(:search)) > 0";
            }
        }
        if (len(arguments.status)) {
            statusFilter=" WHERE state_code=:state";
            params.state={value:arguments.status,cfsqltype:"cf_sql_varchar"};
        }
        return queryExecute("
            WITH scoped AS (
                SELECT s.reference, s.order_id, s.account_id, a.nome_conta AS account_name,
                       coalesce(s.sponsor_name,'') AS sponsor_name, coalesce(u.name,'') AS actor_name,
                       s.hex_count, s.amount_cents, coalesce(to_jsonb(s)->>'payment_mode','sandbox') AS payment_mode,
                       s.starts_on, s.ends_on - 1 AS last_day, s.ends_on - s.starts_on AS duration_days,
                       CASE
                         WHEN s.game_status='cancelled' THEN 'cancelled'
                         WHEN s.game_status='refunded' THEN 'refunded'
                         WHEN s.game_status='expired' THEN 'ended'
                         WHEN s.game_status='active' THEN
                           CASE WHEN campaign_clock.today < s.starts_on THEN 'scheduled'
                                WHEN campaign_clock.today >= s.ends_on THEN 'ended' ELSE 'running' END
                         WHEN s.game_status IN ('cancelling','ending','expiring_checkout') OR s.checkout_state='review'
                              OR s.received_at IS NOT NULL THEN 'review'
                         WHEN s.game_status IN ('pending_payment','draft') THEN 'pending'
                         ELSE 'review'
                       END AS state_code
                  FROM public.business_gorunners_zone_sales s
                  JOIN public.tb_contas a ON a.id_conta=s.account_id
                  LEFT JOIN public.tb_usuarios u ON u.id=s.actor_id
                  CROSS JOIN (SELECT CAST(now() AT TIME ZONE 'America/Sao_Paulo' AS date) AS today) campaign_clock
                 WHERE s.order_id IS NOT NULL" & scopeFilter & "
            )
            SELECT scoped.*, count(*) OVER() AS matches
              FROM scoped" & statusFilter & "
             ORDER BY CASE state_code WHEN 'running' THEN 1 WHEN 'scheduled' THEN 2
                                      WHEN 'review' THEN 3 WHEN 'pending' THEN 4 ELSE 5 END,
                      starts_on DESC, order_id DESC
             LIMIT 25 OFFSET :skipRows",params,{datasource:"runnerhub",timeout:8});
    }
}
