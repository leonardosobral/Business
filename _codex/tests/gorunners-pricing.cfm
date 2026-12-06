<cfscript>
function checkPrice(required boolean passed,required string label) {if(!passed)throw(message=label);arrayAppend(results,label);}
function rejectReview(required struct formData,required string label){
    var rejected=false;
    try{prices.review(latest,formData);}catch(Pricing.Input e){rejected=true;}
    checkPrice(rejected,label);
}
results=[];
fake=new GoRunnersPriceFake();
prices=new ads.gorunners.ZonePricing(fake);
fake.canRead=false;fake.canWrite=false;
latest=prices.current();
checkPrice(latest.zone.base_price_brl==5 && latest.source=="catalog" && latest.needsRead && !latest.canWrite && fake.priceReads==0,"catálogo sem escopos de preço");
fake.canRead=true;fake.readDenied=true;
checkPrice(prices.current().source=="catalog" && fake.catalogReads==2,"403 real usa o catálogo");
fake.readDenied=false;
latest=prices.current();checkPrice(!latest.canWrite && latest.source=="pricing","configuração completa só leitura");
fake.canWrite=true;latest=prices.current();
fields={version:3,base_brl:"5.00",discount_rate:"0.2",discount_cap:"10",min_1:"0",max_1:"8",mult_1:"1",min_2:"9",max_2:"",mult_2:"2"};
rejectReview(fields,"publicação sem alteração bloqueada");
one=duplicate(fields);one.base_brl="6.25";onlyBase=prices.review(latest,one);
checkPrice(arrayLen(onlyBase.changes)==1 && onlyBase.changes[1].before==5 && onlyBase.changes[1].after==6.25
    && deserializeJSON(onlyBase.configJSON).products.sponsor_zone.base_price_brl==6.25,"revisão da diária de 5,00 a 6,25 inclui uma alteração");
fields.base_brl="6.20";fields.min_2="10";fields.max_1="9";fields.discount_cap="12.5";fields.mult_2="2.3";
draft=prices.review(latest,fields);
checkPrice(arrayLen(draft.changes)==5 && draft.coversNaming && fake.posts==0,"revisão sem publicar");
bad=duplicate(fields);bad.max_1="18";rejectReview(bad,"faixas sobrepostas rejeitadas");
bad=duplicate(fields);bad.min_1=1;rejectReview(bad,"faixas devem começar em zero");
bad=duplicate(fields);bad.max_2=1500;rejectReview(bad,"última faixa deve ser aberta");
bad=duplicate(fields);bad.max_1=7;rejectReview(bad,"lacuna entre faixas rejeitada");
bad=duplicate(fields);bad.max_1=8.5;rejectReview(bad,"limite de contagem fracionário rejeitado");
bad=duplicate(fields);bad.base_brl="0.0001";rejectReview(bad,"diária de zero centavos rejeitada");
bad=duplicate(fields);bad.discount_cap="101";rejectReview(bad,"teto percentual validado");
bad=duplicate(fields);bad.min_1="-1";rejectReview(bad,"limite negativo rejeitado");
bad=duplicate(fields);bad.mult_2="";rejectReview(bad,"multiplicador obrigatório");
bad=duplicate(fields);bad.version=1;rejectReview(bad,"versão desatualizada na edição");
fake.version=4;rejected=false;
try{prices.publish(draft,7);}catch(Pricing.Input e){rejected=true;}
checkPrice(rejected && fake.posts==0,"versão desatualizada no momento de publicar");
fake.version=3;
checkPrice(prices.publish(draft,7)==4 && fake.posts==1,"publicação completa cria uma versão");
parser=createObject("java","com.google.gson.JsonParser").init();
original=parser.parse(javaCast("string",latest.configJSON)).getAsJsonObject();wrapped=parser.parse(javaCast("string",fake.body)).getAsJsonObject();
changed=wrapped.getAsJsonObject("config");zone=changed.getAsJsonObject("products").getAsJsonObject("sponsor_zone");
checkPrice(changed.getAsJsonObject("products").getAsJsonObject("sponsored_challenge").equals(original.getAsJsonObject("products").getAsJsonObject("sponsored_challenge")) && zone.getAsJsonArray("tiers").get(1).getAsJsonObject().get("max").isJsonNull(),"tipos, chave mista, booleanos e nulls de outros produtos preservados");
checkPrice(zone.getAsJsonObject("city_multipliers").equals(original.getAsJsonObject("products").getAsJsonObject("sponsor_zone").getAsJsonObject("city_multipliers"))
    && zone.get("base_price_brl").getAsDouble()==6.2 && wrapped.get("note").getAsString().contains("7"),"multiplicadores por cidade preservados e ator registrado");
fake.version=3;fake.versionIncrement=2;rejected=false;
try{prices.publish(draft,7);}catch(Pricing.Input e){rejected=true;}
checkPrice(rejected && fake.posts==2,"mais de uma versão concorrente não confirma a publicação");
writeOutput(serializeJSON(results));
</cfscript>
