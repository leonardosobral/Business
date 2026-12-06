component {
    this.canRead=true;this.canWrite=true;this.readDenied=false;this.posts=0;this.priceReads=0;this.catalogReads=0;
    this.version=3;this.versionIncrement=1;this.body="";
    this.base='{"currency":"BRL","version":3,"products":{"sponsor_zone":{"mode":"traffic_tiers","traffic_metric":"captured_count","base_price_brl":5,"tiers":[{"id":"t1","label":"Baixo","min":0,"max":8,"multiplier":1},{"id":"t2","label":"Alto","min":9,"max":null,"multiplier":2}],"duration_discount":{"rate_per_day_pct":0.2,"cap_pct":10},"city_multipliers":{"São Paulo":1.04}},"naming_right":{"mode":"traffic_tiers"},"sponsored_challenge":{"fee_brl":null,"keep_Code":"0020","signed":false}},"seller":{"allow_price_override":true}}';
    public boolean function pricingScope(required string capability){return capability=="read" ? this.canRead : this.canWrite;}
    public string function pricingJSON(required string method,string body="") {
        if (method=="GET") {
            this.priceReads++;
            if(this.readDenied)throw(type="Pricing.Scope",message="sem escopo");
        }
        else if(method=="POST") {
            this.body=body;this.posts++;
            this.base=createObject("java","com.google.gson.JsonParser").init().parse(javaCast("string",body)).getAsJsonObject().getAsJsonObject("config").toString();
            this.version+=this.versionIncrement;
        } else throw(message="Método não esperado");
        var configJson=reReplace(this.base,'"version":[0-9]+','"version":' & this.version);
        return '{"config":' & configJson & ',"version":' & this.version & '}';
    }
    public struct function call(required string method,required string path) {
        if(method!="GET" || path!="/catalog")throw(message="Rota não esperada");
        this.catalogReads++;
        return {currency:"BRL",pricing_version:this.version,pricing_summary:{pricing_version:this.version,sponsor_zone:deserializeJSON(this.base).products.sponsor_zone}};
    }
}
