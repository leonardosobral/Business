from install import *
import re
proc=(W/'protecao.cfs').read_text().replace('private string function','function')
data={"rows":[{"categoria":"abc 000.000.000-00","organizador":"Equipe \"x\" <teste@example.invalid>","sugestao":"(00) 90000-0000","fornecedor":"00 90000-0000","prova":"5 KM 2026","cidade":"São Luís","padrao_bi":"Organização 10 km","tag":"2026-corrida","todos_ids":"123456789012345678","ibge_por_id":1234567,"comp":None,"itens":[{"categoria":"F_30_39"},{"categoria":"40 a 49 anos"},{"categoria":"99999999999"},{"categoria":None}]},{"organizador":"ab\\\\c","prova_a":"Escapada \"corrida\" 15k","prova_b":"\\u0022"}]}
raw=json.dumps(data,ensure_ascii=False).replace('@','\\u0040')
expected=raw
for x in ["abc 000.000.000-00",'Equipe "x" <teste@example.invalid>',"(00) 90000-0000","00 90000-0000","99999999999"]:
 expected=expected.replace(json.dumps(x).replace('@','\\u0040'),'"[dado protegido]"')
test=proc+cfg(dict(raw=raw,expected=expected))+'''
safe=protectMaintenance(cfg.raw);
if(!isJSON(safe) || compare(safe,cfg.expected)!=0 || compare(safe,protectMaintenance(safe))!=0)throw(message="Falha no controle de campos.");
stats=[];
for(n in [387,384,383,382,386,379]){
 query=queryExecute("SELECT CAST(result AS text) AS doc FROM estudo.notebook_runs WHERE id=CAST(:n AS bigint)",{n=n},{datasource="runner_dba"});
 original=query.doc[1];t=getTickCount();filtered=protectMaintenance(original);
 if(!isJSON(filtered) || !isJSON(original))throw(message="JSON inválido.");
 clean=deserializeJSON(filtered);prev=deserializeJSON(original);
 if(arraylen(clean.rows)!=arraylen(prev.rows))throw(message="Contagens divergentes.");
 count=0; hits=createObject('java','java.util.regex.Pattern').compile('dado protegido').matcher(filtered);while(hits.find())count++;
 if((listfind('387,384',n) && count<1) || (listfind('382,386,379',n) && compare(original,filtered)!=0))throw(message='Rever campos de '&n&" qtd "&count);
 arrayAppend(stats,[n,count,getTickCount()-t]);
}
report={"checks":stats};'''
if __name__=='__main__':print(cf(test))
