"""Emit a standalone CFML fixture using only the parser and worker response code."""
from pathlib import Path
import re

here = Path(__file__).resolve().parent
root = here.parents[2]
service = (root / "services/CrmCommerceService.cfc").read_text()
worker = (root / "api/crm-interno-commerce.cfm").read_text()
parser = re.search(r"private struct (function parseOrderPage\(.*?\n })", service, re.S).group(1)
response = worker[worker.index("result={success=true,data="):worker.index("}catch(any e)")]
assert not re.search(r"cfhttp|queryExecute|crmClient|new services", parser + response, re.I)

print("<cfscript>\n" + parser + "\n</cfscript>")
print((here / "commerce-page.cfm").read_text().replace("variables.commerce.parseOrderPage(", "parseOrderPage("))
print("""
<cfscript>
function checkWorker(required string state,required numeric failed,required numeric expected){
 var status=200;
 var processed=0;
 var pending=state=='deferred'?1:0;
 var history={status=state};
 var due={data={items=[]}};
 var result={};
 """ + response + """
 if(status!=expected || result.success!=(expected==200) || result.data.historical.status!=state)
  throw(message="Unexpected commerce job status");
}
checkWorker('complete_window',0,200);
checkWorker('running',0,200);
checkWorker('idle',0,200);
checkWorker('deferred',0,200);
checkWorker('deferred',1,503);
checkWorker('retry',0,503);
writeOutput(" WORKER_PASSED");
</cfscript>
""")
