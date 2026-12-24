from ops import *
p=B/'estudo/includes/StudyNotebook.cfc'
s=p.read_text()
assert digest(p.read_bytes())==json.loads((W/'protect-baseline.json').read_text())['business']['estudo/includes/StudyNotebook.cfc']
s=s.replace('    public struct function getRun(required any runId){\n        return one(db("SELECT id,cell_id,','''PLACEHOLDER    public struct function getRun(required any runId){
        var item=one(db("SELECT id,cell_id,''').replace('PLACEHOLDER',(W/'protecao.cfs').read_text())
s=s.replace('frozen_by,title,note FROM estudo.notebook_runs WHERE id=:id',{0:"frozen_by,title,note,EXISTS(SELECT FROM estudo.notebook_cells c JOIN estudo.notebooks n USING(notebook_id) WHERE c.id=rr.cell_id AND n.source_key LIKE 'bqc-manutencao-%') AS maintenance FROM estudo.notebook_runs rr WHERE id=:id"}[0])
s=s.replace('WHERE id=:id",{id=idp(runId)}));\n    }\n    public struct function execute','''WHERE id=:id",{id=idp(runId)}));
        if(item.maintenance)item.result_json=protectMaintenance(item.result_json);
        structDelete(item,"maintenance");
        return item;
    }
    public struct function execute''')
s=s.replace("SELECT id,content,version,cell_type,lang FROM estudo.notebook_cells WHERE id=:id AND NOT archived","SELECT id,content,version,cell_type,lang,EXISTS(SELECT FROM estudo.notebooks n WHERE n.notebook_id=c.notebook_id AND n.source_key LIKE 'bqc-manutencao-%') AS maintenance FROM estudo.notebook_cells c WHERE id=:id AND NOT archived")
s=s.replace("arrayToList(payload,\",\")&']}';", "arrayToList(payload,\",\")&']}';\n                if(cell.maintenance)resultJSON=protectMaintenance(resultJSON);")
assert s.count('protectMaintenance(')==3 and s.count(' AS maintenance')==2 and 'return item;' in s
p.write_text(s)
