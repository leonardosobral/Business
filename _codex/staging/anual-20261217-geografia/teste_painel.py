from entregar import *
def smoke():
 s=(root/files[0]).read_text()
 sql=s.split('queryExecute("',1)[1].split('",{},{datasource')[0]
 out=cf('function resumo(){var result=queryExecute("'+sql+'",{},{datasource="runner_dba",timeout=15}); return deserializeJSON(result.payload[1]);} report=resumo();')
 print('painel',[(i['source_key'],i['valid'],i['obrigatoria'],i['bloqueios']) for i in out['checks']])
 assert out['complete'] and not out['ready'] and out['blocked']==7 and not out['final_cut']
 assert {x[9:] for x in out['required_keys']}==set(json.loads((Q/'manifest.json').read_text()))-{'organizadores'}
 save('painel-sem-org',out)
 sqlsim=sql[sql.index('pauta AS ('):]
 s0=sqlsim.split('), verificacao AS')[0]+"""), lista AS (
 SELECT k AS source_key, true obrigatoria, 0 AS bloqueios, true AS valid,true AS frozen FROM pauta cross join unnest(obrigatorias) k
 UNION ALL SELECT 'mnt-2026-organizadores',false,4,false,false
 ), verificacao AS"""+sqlsim.split('), verificacao AS')[1]
 s0=s0.replace('ORDER BY cell_order','ORDER BY source_key')
 cases={'falha_opcional':(s0,True,True),'sem_opcional':(s0.replace("UNION ALL SELECT 'mnt-2026-organizadores',false,4,false,false",""),True,True),'sem_geo':(s0.replace(') k\n',") k where k<>'mnt-2026-geografia'\n"),False,False),'falta_congelar':(s0.replace('true AS frozen',"k<>'mnt-2026-idades' AS frozen"),False,False),'bloqueio':(s0.replace('0 AS bloqueios',"(k='mnt-2026-idades')::int AS bloqueios"),True,False),'nova':(s0.replace("UNION ALL SELECT 'mnt-2026-organizadores',false","UNION ALL SELECT 'mnt-2026-nova',true"),False,False)}
 x=query("select jsonb_build_object("+','.join("'"+name+"', (with "+q+")::jsonb" for name,(q,a,b) in cases.items())+")::text as payload")
 for k,(_,a,b) in cases.items():assert x[k]['complete']==a and x[k]['ready']==b,k
 print('Passaram',list(cases))
if __name__=='__main__':smoke()
