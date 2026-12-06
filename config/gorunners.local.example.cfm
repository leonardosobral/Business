<cfscript>
// Copy to gorunners.local.cfm on the Business server. Keep credentials private. A live game key needs explicit opt-in and pilot account IDs.
gorunnersConfig = {
    enabled = false,
    origin = "https://gorunners.roadrunners.run",
    allowLiveGameKey = false,
    apiKey = "",
    // For global pricing administration, add pricing:read and pricing:write after they are granted to this key.
    scopes = ["catalog:read","orders:write"],
    webhookSecret = "",
    pagarmeTestKey = "",
    pagarmeTestKeyFile = "/etc/runnerhub-business-gorunners/pagarme-test.key",
    livePaymentReference = "",
    livePaymentAccountId = 0,
    // Mantenha novas cotações reais bloqueadas até a migração e homologação da conta selecionada.
    liveCheckoutAcceptNewQuotes = false,
    liveCheckoutAccountIds = [],
    liveCheckoutAllAccounts = false,
    adminPilotAccountId = 0,
    pilotAccountIds = []
};
</cfscript>
