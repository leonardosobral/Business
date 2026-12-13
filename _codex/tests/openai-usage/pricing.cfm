<cfscript>
function usageAssert(required boolean ok,required string message){if(!ok)throw(type="UsageTest.Failed",message=message);}
p=new __GEO_TEST_PACKAGE__.services.openaiUsage.Pricing();
sample={input_tokens=12000,output_tokens=1000,input_tokens_details={cached_tokens=4000,cache_write_tokens=7000,cache_write_tokens_details={ttl_30m_tokens=3000,ttl_12h_tokens=4000}},output_tokens_details={reasoning_tokens=500}};
r=p.estimate("gpt-6-astra",sample,"default");
usageAssert(r.known AND abs(r.usd-0.2015) LT 0.00000001,"Astra: input comum/read/write30m/write12h + output, sem duplicar reasoning/cache.");
r=p.estimate("gpt-4.1-mini-2025-04-14",{input_tokens=1000,output_tokens=200,input_tokens_details={cached_tokens=500}},"default");
usageAssert(r.known AND abs(r.usd-0.00057) LT 0.00000001,"Snapshot mini deve usar tarifa correta e desconto de cache.");
usageAssert(!p.estimate("not-a-priced-model",sample,"default").known,"Modelo desconhecido não pode parecer grátis.");
usageAssert(!p.estimate("gpt-6-astra",{},"default").known,"Uso ausente não pode parecer zero.");
usageAssert(!p.estimate("gpt-6-astra",{input_tokens=10,output_tokens=2,input_tokens_details={cached_tokens=20}},"default").known,"Rejeitar decomposição impossível.");
usageAssert(!p.estimate("gpt-6-astra",sample,"unknown-tier").known,"Tier não reconhecido precisa continuar desconhecido.");
r=p.estimate("gpt-6.1-terra-2026-10-26",sample);
usageAssert(r.known AND !r.partial AND abs(r.usd-0.01995) LT 1E-10,"Terra: não somar cache e raciocínio novamente.");
r=p.estimate("gpt-6.1-terra",{input_tokens=300000,output_tokens=1000});
usageAssert(r.known AND r.partial AND abs(r.usd-0.6075) LT 1E-10,"Contexto longo e dados parciais.");
photo={input_tokens=120,output_tokens=1100,input_tokens_details={text_tokens=100,image_tokens=20},total_tokens=1220};
r=p.estimate("gpt-image-2.6-sunburst",photo);
usageAssert(r.known AND !r.partial AND abs(r.usd-0.03366) LT 1E-10,"Capa: discriminar texto, imagem e saída.");
usageAssert(!p.estimate("gpt-image-2.6-sunburst",{input_tokens=100,output_tokens=1000}).known,"Sem detalhamento não estimar custo da capa.");
photo.input_tokens_details.image_tokens=10;
usageAssert(!p.estimate("gpt-image-2.6-sunburst",photo).known,"Entrada inconsistente.");
writeOutput("GEO_PRICING_PASSED");
</cfscript>
