<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT structKeyExists(VARIABLES,"voucherStateAccount") OR NOT VARIABLES.businessAccountsCanAdminAll>
    <cfheader statuscode="403"/>
    <cfabort/>
</cfif>
<!--- The list and action handler use the same eligibility rules. Never infer
      spend or reservation solely from the legacy status integer. --->
<cfquery name="qBusinessAccountVouchers" datasource="runnerhub">
    SELECT v.*,
           (v.status NOT IN (1,3) OR (v.status = 3 AND v.is_expired)
            OR v.voucher_scope IS DISTINCT FROM 'ACCOUNT'
            OR v.id_usuario_resgate IS NOT NULL OR v.data_resgate IS NOT NULL
            OR v.credito <= 0 OR v.credito_disponivel <> v.credito
            OR v.is_reserved OR v.is_applied OR v.has_credit) AS status_locked
    FROM (
        SELECT vou.id_ad_voucher, vou.xmin::text AS voucher_version, vou.codigo, vou.voucher_scope,
               coalesce(vou.credito,0) AS credito,
               coalesce(vou.credito_disponivel,vou.credito,0) AS credito_disponivel,
               vou.status, vou.data_criacao, vou.data_expiracao, vou.data_resgate,
               vou.papel_resgate::text AS papel_resgate, vou.observacao, vou.id_usuario_resgate,
               usr.name AS usuario_resgate_nome, usr.email AS usuario_resgate_email,
               coalesce(vou.data_expiracao < (clock_timestamp() AT TIME ZONE 'America/Sao_Paulo')::date,false) AS is_expired,
               EXISTS (SELECT 1 FROM ads.voucher_reservations r
                       WHERE r.id_ad_voucher = vou.id_ad_voucher AND r.status = 'RESERVED') AS is_reserved,
               EXISTS (SELECT 1 FROM ads.voucher_reservations r
                       WHERE r.id_ad_voucher = vou.id_ad_voucher AND r.status = 'APPLIED') AS is_applied,
               EXISTS (SELECT 1 FROM ads.credit_ledger l
                       WHERE l.idempotency_key = 'legacy:voucher-redemption:v1:' || vou.id_ad_voucher) AS has_credit
        FROM ads.tb_ad_vouchers vou
        LEFT JOIN public.tb_usuarios usr ON usr.id = vou.id_usuario_resgate
        WHERE vou.id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.voucherStateAccount#"/>
        <cfif len(VARIABLES.voucherStateId)>
          AND vou.id_ad_voucher = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.voucherStateId#"/>
        </cfif>
    ) v
    ORDER BY CASE v.status WHEN 1 THEN 1 WHEN 2 THEN 2 ELSE 3 END,
             v.data_criacao DESC, v.id_ad_voucher DESC
</cfquery>
