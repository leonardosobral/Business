from contexto import *
import painel,apoio
panel=Path(painel.__file__).read_text()
manifest=json.loads((Q/'manifest.json').read_text())
painel.manifest=manifest
painel.P=P
def fontes():
 x=query("""SELECT jsonb_build_object('lista',jsonb_agg(jsonb_build_object('id',id,'s',content,'md',md5(content),'v',version,'slug',source_key,'rules',origem->'regras','run',(select max(id) from estudo.notebook_runs r where r.cell_id=c.id))))::text as payload FROM estudo.notebook_cells c WHERE notebook_id=70 AND NOT archived AND source_key like 'mnt-2026-%'""")
 assert len(x['lista'])==9
 for c in x['lista']:
  name=c['slug'][9:]
  assert c['rules']==manifest[name]['rules'] and c['s']==(Q/(name+'.sql')).read_text().strip(),name
 return {c['id']:c for c in x['lista']}
if __name__=='__main__':
 x=fontes();painel.cells=lambda:x
 for name in sys.argv[1:] or manifest.keys():
  painel.recheck(name)
