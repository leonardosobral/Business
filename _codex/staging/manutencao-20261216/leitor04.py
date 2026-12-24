from install import *
p=B/'_codex/sql/2026-12-16_anual_saida_idades.sql'
s=p.read_text().strip()
assert hashlib.md5(s.encode()).hexdigest()=='f30958646f46a3fc4871a4c4a0342077'
sql=s.replace('r.id=378 AND r.cell_id=479 AND r.cell_version=1','r.id=411 AND r.cell_id=479 AND r.cell_version=2').replace('Fato anual de 16/12/2026','Ativos até 16/12/2026').replace('Conclusões homologadas no Brasil, status 0, no recorte selecionado.', 'Provas ativas no Brasil, sem as cópias confirmadas na execução 393. Conclusões homologadas com status 0.').replace('As datas de nascimento foram consultadas pelo ID do resultado na execução. As categorias da prova vêm da carga anual.', 'Nascimento e categorias conferidos na origem para o calendário ativo da carga de 16/12.').replace('Rascunho interno. Idades até 16/12/2026.', 'Rascunho interno. Idades nos eventos ativos até 16/12/2026.')
(W/'saida04.sql').write_text(sql+'\n')
src=(W/'annual-output.py').read_text()
src=src[src.index('validate='):]
src=src.replace("packed.meta.idades_anual.execucao!=378","packed.meta.idades_anual.execucao!=411").replace("d.meta.idades_anual.execucao!=378","d.meta.idades_anual.execucao!=411")
src=src.replace('c.id=418 AND','c.id=418 AND').replace("version=3 AND md5(c.content)='331f6762ede00282c9672d1423a11a74'","version=4 AND md5(c.content)='f30958646f46a3fc4871a4c4a0342077'").replace('cell_id=418)=353','cell_id=418)=379').replace('id=479 AND version=1 AND NOT archived','id=479 AND version=2 AND NOT archived AND EXISTS(SELECT FROM estudo.notebook_runs r WHERE r.id=411 AND r.frozen AND r.cell_id=479 AND r.cell_version=2 AND r.status=\'ok\' AND NOT r.truncated AND r.row_count=42)').replace('saveCell(418,3,','saveCell(418,4,').replace('saved.version!=4','saved.version!=5').replace('execute(418,4,','execute(418,5,').replace('reader.cell_version!=4','reader.cell_version!=5')
src=src.replace("annual-after.json","leitor04.json").replace("ages-verify.json","anual04-idades.json").replace("Anual 2026 · Idades por década · 16/12","Anual 2026 · Idades em eventos ativos · 16/12")
exec(src)
