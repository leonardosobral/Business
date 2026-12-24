from verificar import *
def conferir():
 q="""WITH cadastrado AS (select e.id_evento AS id, e.ativo, e.cidade,e.estado,e.cod_cidade,e.id_localidade,e.resultado_completo AS completo, 
 EXISTS (SELECT FROM tb_cidades c JOIN tbbi_dim_localidade b USING(id_localidade) WHERE c.cod_cidade=e.cod_cidade AND c.nome_cidade=e.cidade and c.uf=e.estado and c.id_localidade=e.id_localidade and b.nome_cidade=c.nome_cidade and b.estado=c.uf and b.nome_pais='Brasil') AS vinculo,
 e.xmin::text AS rev, (select count(*) from tb_resultados_temp t WHERE t.id_evento=e.id_evento::text) AS tmp,
 (select count(*) from tb_resultados_processa p where p.id_evento=e.id_evento and not p.erro_execucao AND data_processamento_final IS NOT NULL) AS ok,
 (select jsonb_agg(jsonb_build_array(percurso_evento,unidade_de_medida) order by percurso_evento) from tb_evento_corridas_percursos p where p.id_evento=e.id_evento) AS percursos
 FROM public.tb_evento_corridas e where id_evento in (46854,59220,59878,49634)),
 rs AS (SELECT id_evento AS id,count(*) AS n,count(distinct num_peito) AS unicos,count(*) FILTER (WHERE r.homologado AND r.concluinte AND r.status_final=0 AND r.tempo_total>TIME '00:00' AND r.tempo_bruto>=r.tempo_total AND r.pace>TIME '00:00') AS chegadas,
 count(*) filter(where r.sexo='F') AS f, count(*) filter (where r.status_final=4) AS semtempo, min(chave_processamento::text) AS chave, count(distinct chave_processamento) AS lotes,
 count(*) filter(where r.id_evento=46854 and (r.equipe is not null or r.data_nascimento is not null)) AS escolar_acessorios
 FROM tb_resultados r where id_evento in (46854,59220,59878,49634) group by id_evento)
 SELECT jsonb_build_object('lista',(select jsonb_agg(to_jsonb(u)) from (select * from cadastrado join rs using(id) order by id) u),
 'origem',(select jsonb_agg(jsonb_build_array(id_evento,percurso,modalidade,n) order by id_evento,percurso,modalidade) from (select id_evento,percurso,modalidade,count(*) AS n from tb_resultados where id_evento in (46854,59220,59878) group by 1,2,3) a),
 'resumo',(select jsonb_agg(jsonb_build_array(id_evento,percurso,modalidade,concluintes) order by id_evento,percurso,modalidade) from tb_resultados_resumo_2025 where id_evento in (46854,59220,59878) and sexo is null),
 'inteiros',(select jsonb_agg(jsonb_build_array(id_evento,percurso,modalidade,concluintes) order by id_evento,percurso,modalidade) from tb_resultados_resumo where id_evento in (46854,59220,59878)),
 'repetidos',(select count(*) from tb_resultados t JOIN tb_resultados z ON z.num_peito=t.num_peito AND z.nome=t.nome AND z.tempo_total=t.tempo_total AND z.percurso=t.percurso AND z.id_evento<>t.id_evento JOIN tb_evento_corridas e on z.id_evento=e.id_evento JOIN tb_evento_corridas o on o.id_evento=t.id_evento where t.id_evento in (46854,59220,59878) and e.data_final=o.data_final and e.ativo))::text AS payload"""
 a=query(q);keep('depois',a)
 print(a['origem'],'repetidos',a['repetidos'],flush=True)
 assert len(a['lista'])==4 and a['origem']==a['resumo']
 regs={int(k['id']):k for k in get('carga-59220-59878-46854')['eventos']}
 for t in a['lista']:
  i=t['id'];print(i,t['cidade'],t['estado'],t['ativo'],t['completo'],t['n'],t['chegadas'],t['f'],t['percursos'],flush=True)
  if i==49634:
   assert not t['ativo'] and t['semtempo']==t['n']==141 and t['chegadas']==0;continue
  assert t['ativo'] and t['vinculo'] and t['ok']==t['lotes']==1 and t['completo']==(i==59220)
  assert t['n']==t['tmp']==t['unicos']==t['chegadas']==regs[i]['vol'] and t['f']==regs[i]['f'] and t['escolar_acessorios']==0
  assert t['chave']==regs[i]['lote'] and t['rev']==regs[i]['rev']
  assert sum(x[-1] for x in a['inteiros'] if x[0]==i)==t['n']
if __name__=='__main__':conferir()
