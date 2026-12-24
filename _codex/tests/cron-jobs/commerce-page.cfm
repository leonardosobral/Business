<!--- Executar isoladamente com uma cópia do componente que exponha parseOrderPage nos testes. --->
<cfscript>
function verifyPage(required struct input, required numeric page, required numeric expectedTotal, required numeric expectedCount){
 var result={};
 try{
  result=variables.commerce.parseOrderPage(input,'2024-09-01','2024-09-30',page,2);
 }catch(CRM.Commerce rejected){
  if(expectedTotal==-1 && rejected.message=='source_unavailable')return;
  rethrow;
 }
 if(expectedTotal==-1 || result.total!=expectedTotal || result.page!=page || result.limit!=2 || arrayLen(result.ids)!=expectedCount)
  throw(message="Falha no contrato de paginação");
}
itemA={id="or_abcdefgh",created_at="2024-09-01T08:00:00Z"};
itemB={id="or_12345678",created_at="2024-09-30T23:59:59Z"};
verifyPage(deserializeJSON('{"data":[],"paging":{}}'),1,0,0);
verifyPage({data=[],paging={total=0}},1,0,0);
verifyPage({data=[itemA,itemB],paging={total=3}},1,3,2);
verifyPage({data=[itemB],paging={total=3}},2,3,1);
verifyPage({data=[],paging={}},2,-1,0);
verifyPage({data=[],paging={},error=true},1,-1,0);
verifyPage({data=[],paging={next="x"}},1,-1,0);
verifyPage({data=[]},1,-1,0);
verifyPage({paging={}},1,-1,0);
verifyPage({data=[itemA],paging={}},1,-1,0);
verifyPage({data=[itemA],paging={total=2}},1,-1,0);
verifyPage({data=[itemA,itemA],paging={total=2}},1,-1,0);
verifyPage({data=[],paging={total=-1}},1,-1,0);
verifyPage({data=[{id="bad",created_at=itemA.created_at}],paging={total=1}},1,-1,0);
verifyPage({data=[{id=itemA.id,created_at="2024-08-31"}],paging={total=1}},1,-1,0);
writeOutput("COMMERCE_PASSED");
</cfscript>
