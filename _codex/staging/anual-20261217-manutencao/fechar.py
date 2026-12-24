import notebook17
from filtros import *
p=Q/'registro.md'
doc=P.parents[1]/'docs'/'2026-12-17_manutencao_anual.md'
v=query("""SELECT jsonb_build_object('c',(SELECT jsonb_build_object('id',id,'v',version,'md',md5(content),'s',content,'n',notebook_id) FROM estudo.notebook_cells WHERE id=478 AND notebook_id=70 AND NOT archived),'a',to_regclass('estudo.fat_perfil_br_2026_20261217_audit')::text, 'rodando',exists(SELECT 1 FROM pg_locks WHERE locktype='advisory' AND classid=9282026 AND objid=1216 AND granted))::text AS payload""")
old=v['c']
print('Recibo',v['a'],'carga em andamento',v['rodando'])
assert old['s']==p.read_text().strip() and old['v']==11 and old['md']==read('nota-adicional')['md']
extra="""**Controles revisados.** Na [seção anual](https://business.roadrunners.run/estudo/?caderno=6&secao=69), a célula 520, execução 503, recalculou os 24 meses na origem. Em relação à 497, apenas maio (−235) e agosto (−738) de 2026 mudaram. A 521, execução 504, recalculou o perfil sobre 6.858.431 conclusões. Há 5.770.473 com década conhecida (84,14%), 521.130 com faixa ampla, 566.645 sem idade informada e 183 com faixa inválida sem nascimento utilizável. Essas consultas conferem os três pares da 502 antes de deduzir as cópias. A referência de 2025 continua com 5.212.923 conclusões até 16/12. Após o recibo da 515, aplicar o filtro da 502 nas consultas da edição e conferir com a 503 e a 504 antes de atualizar o leitor. Não descontar novamente quando a versão física já excluir essas cópias."""
point='**Como localizar cópias'
orig=doc.read_text()
assert point in orig
txt=once(old['s'],point,extra+'\n\n'+point)
notebook17.cells=lambda:{478:old}
r=cell('nota-final',478,txt,markdown=True)
assert int(r['v'])==12 and md(txt)==r['md'] and p.read_text().strip()==old['s']
p.write_text(txt+'\n')
assert doc.read_text()==orig
doc.write_text(once(orig,point,extra+'\n\n'+point))
