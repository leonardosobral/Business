from ops import *
checks=json.loads((W/'ativos2-baseline.json').read_text())['business']
for f,h in checks.items():
 p=B/f
 assert digest(p.read_bytes())==h
 (W/'antes04'/p.relative_to(B).as_posix().replace('/','_')).write_bytes(p.read_bytes())
p=B/'estudo/anual/carga.cfm'
s=p.read_text().replace('_20261216_audit','_20261216_r2_audit').replace('r.cell_version=1','r.cell_version=2 AND c.version=r.cell_version AND NOT c.archived AND r.sql_text=trim(c.content)')
for a,b in [('360','406'),('362','408'),('363','409'),('364','410')]:
 s=s.replace('r.id='+a,'r.id='+b).replace(' '+a+'.',' '+b+'.').replace(' '+a+' ',' '+b+' ')
s=s.replace('O calendário inclui eventos do Brasil pela data final da prova, inclusive inativos e cancelados.', 'O calendário exige evento ativo no Brasil pela data final da prova. Atividade no portal e realização da prova são informações distintas. As cópias confirmadas em 2026 saem depois do filtro de atividade.')
s=s.replace('if(cargaControleOK && cargaEstado=="matched")','if(cargaControleOK && (cargaEstado=="matched" || cargaEstado=="pending"))').replace('<cfelseif cargaEstado EQ "matched">','<cfelseif cargaEstado EQ "matched" OR cargaEstado EQ "pending">')
s=s.replace('Controle congelado no notebook','Eventos ativos · controle do notebook').replace('Seção 69 · Célula 460 · Execução 406','Seção 69 · Célula 460 · Execução 406')
s=s.replace('Uma mesma pessoa pode concluir várias provas.', 'Em 2026, saíram 34 fichas inativas e 17 cópias ainda ativas. A edição inativa de Limeira já saiu no primeiro filtro. Uma mesma pessoa pode concluir várias provas.')
s=s.replace('O banco ainda não registrou o recibo da carga provisória de 16/12. Após a execução do SQL, recarregue esta página para comparar os totais.', 'O notebook já considera somente provas ativas. As execuções 406 e 407 conferem mês a mês. A primeira carga física permanece no histórico. A revisão r2 aguarda execução no DataGrip para conferir o novo recibo.')
s=s.replace('Carga física · aguardando recibo','Carga física r2 · aguardando recibo').replace('Carga física · recibo indisponível','Carga física r2 · recibo indisponível')
s=s.replace('As execuções 408 e 410 identificaram pendências em','O diagnóstico usa a primeira carga física com o filtro de ativos. As execuções 408 e 410 identificaram pendências em')
s=s.replace('participações em #cargaNumero(cargaQualidade.provas_sem_localidade)# provas ficaram', 'participações em #cargaNumero(cargaQualidade.provas_sem_localidade)# provas ficaram')
s=s.replace('<h2 id="quality-title">O que revisar antes do fechamento</h2>','<h2 id="quality-title">O que revisar antes do fechamento</h2>\n<p class="note">As correções posteriores ao primeiro congelamento estão no <a href="/estudo/?caderno=6&amp;secao=70">painel de manutenção</a>. A lista abaixo é histórica e será renovada após a nova carga.</p>')
s=s.replace('Cada par reúne duas edições da mesma prova com conclusões nos dois anos.', 'Cada par reúne duas edições ativas da mesma prova com conclusões nos dois anos.')
s=s.replace('AND r.frozen AND r.status=\'ok\' AND NOT r.truncated AND r.row_count=24','''AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=24
          AND NOT n.archived AND EXISTS (
            SELECT 1 FROM estudo.notebook_runs m JOIN estudo.notebook_cells f ON f.id=m.cell_id
            WHERE m.id=407 AND m.cell_id=464 AND m.cell_version=2 AND f.version=m.cell_version
              AND f.notebook_id=n.notebook_id AND m.sql_text=trim(f.content) AND NOT f.archived
              AND m.status='ok' AND NOT m.truncated AND m.frozen AND m.row_count=24
              AND m.result->'rows'=r.result->'rows')''')
s=s.replace("FROM estudo.fat_perfil_br_2026_20261216_r2_audit WHERE singleton","""FROM estudo.fat_perfil_br_2026_20261216_r2_audit WHERE singleton
              AND quality->'duplicidades'->>'execucao'='393'
              AND quality->'duplicidades'->>'md5_resultado'='f92be1b5229ec7c357455bdedbf3bd34'""")
p.write_text(s)
p=B/'estudo/assets/notebook.js'
p.write_text(p.read_text().replace('Controle congelado · execução 360 · até 16/12','Eventos ativos · controle mensal até 16/12'))
p=B/'estudo/index.cfm'
p.write_text(p.read_text().replace('notebook.js?v=manutencao-20261216-1','notebook.js?v=ativos-20261216-2'))
p=B/'estudo/anual/index.cfm'
p.write_text(p.read_text().replace('Idades com corte próprio indicado no capítulo. Os demais recortes ainda usam a base histórica até setembro.', 'Idades e conferência anual usam eventos ativos até 16/12. Os demais capítulos ainda mostram o histórico até setembro e aguardam recálculo.'))
