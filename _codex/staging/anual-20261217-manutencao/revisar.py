from notebook17 import *
sys.path.insert(0,str(C))
import revisao as rev
from revisao import once
t=read('triagem')
assert t['n']==51 and int(t['cell'])==480
assert cells()[481]['s']==rev._sources() and cells()[480]['s']==rev.TRIAGE.read_text().strip()
assert cells()[458]['md']==rev.build.SOURCE_MD5 and cells()[484]['s']==rev.OUT.read_text()
assert cells()[510]['s']==(Q/'revisao-categorias-0015.sql').read_text().strip()
def decisao(run,n):
 s=rev.prepare_review(int(run),n)
 s=once(s,"-- Complemento · Contagem única","-- Manutenção de 17/12 · Contagem única")
 s=once(s," (38904,40339,893,", """ (45955,47353,3637,'Santos. Mesma classificação. Preservar o cadastro com percurso e conta'),
 (49526,59171,3128,'Araraquara. Preservar cadastro e conta. Usar categoria da chegada equivalente em 59171'),
 (38904,40339,893,""")
 s=once(s,'   count(*) FILTER(WHERE a.tempo_bruto',"""   count(*) FILTER(WHERE a.id_evento=49526 AND b.id_evento=59171 AND a.percurso=5
      AND a.oficial AND b.oficial AND a.pcd IS NOT DISTINCT FROM b.pcd
      AND a.idade_range IS NULL AND a.nome_categoria=a.sexo||'099'
      AND a.data_nascimento IS NULL AND b.data_nascimento IS NULL
      AND b.nome_categoria ~ '^[MF][0-9]{4}$' AND left(b.nome_categoria,1)=b.sexo
      AND b.idade_range IS NOT NULL AND NOT isempty(b.idade_range)
      AND (b.idade_range=public.extrair_faixa_etaria(b.nome_categoria)::int4range
        OR (b.nome_categoria='M0015' AND b.idade_range=int4range(0,15,'[)')))) AS detalhe,
   count(*) FILTER(WHERE a.tempo_bruto""")
 s=once(s,"         WHEN c.categoria>0 THEN", """         WHEN p.evento_a=45955 AND (p.evento_b<>47353 OR p.dia<>DATE '2026-09-06' OR c.iguais<>534
           OR a.url_resultado IS DISTINCT FROM 'https://www.apuracaodetempos.com.br/Resultados/1corridadapadroeira/Resultados.html'
           OR replace(b.url_resultado,'http://','https://') IS DISTINCT FROM a.url_resultado) THEN 'Rever a fonte de Santos'
         WHEN p.evento_a=49526 AND (p.evento_b<>59171 OR p.dia<>DATE '2026-11-28'
           OR c.categoria<>221 OR c.detalhe<>221 OR c.iguais<>221
           OR b.url_resultado IS DISTINCT FROM 'https://resultado.chiptiming.com.br/resultados/2026/desafiofit2026')
           THEN 'Rever a origem das faixas em Araraquara'
         WHEN c.categoria>0 AND NOT (p.evento_a=49526 AND p.evento_b=59171 AND c.detalhe=221) THEN""")
 return s
def gerafaixa():
 s=cells()[510]['s']
 s=once(s,'-- Complemento · i06 · Uso de M0015 e F0015 sem idade na classificação.',"""-- Manutenção de 17/12 · Classificações sem informação de idade utilizável.
-- Quatro provas publicaram idade zero. Na WSNET o regulamento define mínimo de 18 anos.
-- Fonte da WSNET https://www.sympla.com.br/evento/wsnet-run-solidario-1-edicao/3358362
-- Revisar a diferença de cobertura da PX Run (129 no site) e da WSNET (359 no site).
-- Não remover conclusões. Uma nova carga com outros totais requer nova revisão.""")
 s=once(s,"evt=2391',69,379)","""evt=2391',69,379),
        (43491,DATE '2026-06-04','https://esportecorrida.com.br/v3/resultado_.php?evt=2549',74,50),
        (47602,DATE '2026-09-13','https://www.cronotag.com.br/v2/resultados_.php?a=1779',80,37),
        (41495,DATE '2026-05-24','https://globalcronometragem.com.br/evento.php?slug=1%C2%B0+Corrida+Wsnet++Run+2026',164,193)""")
 s=once(s,'count(*) AS conclusoes,','count(*) AS conclusoes,count(r.data_nascimento) AS nascimentos,')
 s=once(s,"THEN 'Fonte com idade zero em 16/12. Não inferir idade'", """AND p.nascimentos=0
      THEN CASE WHEN p.id_evento=41495 THEN 'Idade desconhecida · categoria incompatível com o regulamento'
                ELSE 'Idade desconhecida · idade zero na classificação' END""")
 return s
def preview(s,n):
 return query("SELECT jsonb_build_object('rows',jsonb_agg(to_jsonb(d)))::text AS payload FROM ("+s+")d")
def publicar_dec():
 sql=decisao(t['id'],51)
 write('decisoes.sql',sql)
 if not (P/'teste-decisoes.json').exists():store('teste-decisoes',preview(sql,51))
 rows=read('teste-decisoes')['rows']
 print([(r['evento_a'],r['evento_b'],r['motivo'],r['retirar'])for r in rows if r['evento_a'] in (45955,49526)])
 assert len(rows)==51 and sum(r['retirar'] for r in rows)==14899 and len([r for r in rows if r['retirar']>0])==20
 a=cell('dec-cel',481,sql,novo=True)
 rodar('dec-run',a,sql,'17/12 · Vinte pares com contagem única','51 pares na triagem, 20 com correspondência integral e decisão de contagem. Manter os vínculos e a classificação detalhada de Araraquara.',"""
 soma=0;pares=0;novos=0;
 for(row in rows){
  soma+=row.retirar;
  if(row.decisao=='contar_uma_vez')pares++;
  if(row.retirar==534 && row.principal==45955 && row.reserva==47353)novos++;
  if(row.retirar==221 && row.principal==49526 && row.reserva==59171)novos++;
 }
 if(arrayLen(rows)!=51 || soma!=14899 || pares!=20 || novos!=2)throw(message='Conferir as decisões.');
 metrics['pares']=pares;metrics['total']=soma;
 """)
def publicar_idade():
 s=gerafaixa()
 write('fontes-idade.sql',s)
 a=cell('idade-cel',510,s,novo=True)
 rodar('idade-run',a,s,'17/12 · Cinco provas sem idade confiável','Excluir a inferência de idade só para as cinco fichas conferidas. Preservar os demais registros, inclusive categorias juvenis.',"""
 n=0;ev={};m=0;old=0;
 for(row in rows){
   for(x in row.itens){
    m+=x.marcados;old+=x.limite_antigo;
    if(left(row.situacao,18)=='Idade desconhecida'){
     n+=x.marcados;ev[toString(x.id_evento)]=x.marcados;
    }
   }
 }
 if(n!=2108 ||structCount(ev)!=5 ||ev['41495']!=357||ev['47602']!=117||ev['43491']!=124||ev['46804']!=1062||ev['40541']!=448)throw(message='Conferir volumes. '&n);
 metrics['provas']=ev;metrics['n']=n;metrics['todos']=m;metrics['antigos']=old;
 """)
if __name__=='__main__':
 if 'dec' in sys.argv:publicar_dec()
 if 'age' in sys.argv:publicar_idade()
