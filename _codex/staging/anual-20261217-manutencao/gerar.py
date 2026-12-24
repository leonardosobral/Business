"""Carga versionada de 17/12. Executar com python3 -B. Lê somente cópias verificadas do notebook."""
from recortes import *
from datetime import date
OUT=P.parents[1]/'sql'/'2026-12-17_preparar_estudo_anual.sql'
dia=date(2026,12,17)
fim=date(2026,12,16)
fact='estudo.fat_perfil_br_2026_20261217'
cal='estudo.edicoes_2025_2026_20261217'
comp='estudo.vw_resultados_comparativo_2025_2026_20261217'
def checar_mes():
 return cells()[464]['s'].replace('_20261216_r2','_20261217')
def checar_idade():
 return cells()[479]['s'].replace('_20261216_r2','_20261217')
def check_result(q,run,msg):
 return f"""DO $conf$
BEGIN
 IF EXISTS (
   WITH v AS ({q}
   ), atual AS (SELECT to_jsonb(x) AS linha FROM v x), controle AS (
      SELECT jsonb_array_elements(result->'rows') AS linha FROM estudo.notebook_runs WHERE id={run}
   )
   (SELECT linha FROM atual EXCEPT ALL SELECT linha FROM controle)
   UNION ALL
   (SELECT linha FROM controle EXCEPT ALL SELECT linha FROM atual)
 ) THEN RAISE EXCEPTION '{msg}'; END IF;
END;
$conf$;
"""
def emitir():
 d=read('dec-run'); age=read('idade-run'); m=read('mes-run'); f=read('prev-run')
 assert [int(x['id']) for x in (t,d,age,m,f)]==[492,495,496,497,498]
 assert [x['cell'] for x in (t,d,age,m,f)]==[480,511,512,513,514]
 assert [x['n'] for x in (t,d,age,m,f)]==[51,51,18,24,42]
 assert d['metrics']=={'total':14899,'pares':20}
 assert all(x['v']==1 for x in (t,d,age,m,f)) and dia>fim
 tr=cells()[480]['s']
 decis=decisao(492,51)
 age_sql=gerafaixa()
 assert tr==rev.TRIAGE.read_text().strip() and cells()[464]['s']==(R/'464.sql').read_text().strip()
 for name,sql in [('dec-cel',decis),('idade-cel',age_sql),('mes-cel',monthly()),('prev-cel',analise())]:
  assert md(sql)==read(name)['md']
 rev._validate(511,495,d['md'],20,14899,1,51)
 s=rev._render(dia,fim,492,51,decis,511,495,d['md'],20,14899,1)
 s=once(s,'-- REVISÃO OPCIONAL r2 | versão interna independente. Não altera a primeira carga.',"""-- 17/12/2026 · Brasil que Corre Provas · carga interna até 16/12 · versão 20261217.
-- Sem alteração do portal, dos resultados originais, dos congelamentos anteriores ou do leitor.
-- Fonte adicional de idade em 49526, sem idade por falta de comprovação em cinco eventos.
-- Triagem 492, decisões 495, fontes de idade 496, controle mensal 497, idades 498.
-- Gerador complementar _codex/staging/anual-20261217-manutencao/gerar.py.""")
 s=once(s,"'revisao','r2'","'revisao','20261217'")
 s=once(s,'Comparação r2:', 'Comparação de ativos:')
 s=once(s,'no recibo r2','no recibo')
 s=once(s,'relidos em 16/12','relidos em 17/12')
 checam=[]
 for k,sec,txt in [(t,70,tr),(d,70,decis),(age,70,age_sql),(m,69,monthly()),(f,69,analise())]:
  assert rev.re.fullmatch('[a-f0-9]{32}',k['md'])
  checam.append(f"({k['cell']},{k['id']},{sec},{k['n']},'{k['md']}','{sha(txt)}')")
 args=',\n    '.join(checam)
 controles=f"""DO $origens$
DECLARE n integer;
BEGIN
 IF current_date<DATE '2026-12-17' OR NOT EXISTS(
   SELECT 1 FROM estudo.notebook_runs t JOIN estudo.notebook_runs d ON d.id=495
   WHERE t.id=492 AND t.started_at::date>DATE '2026-12-16' AND d.started_at>=t.frozen_at
 ) THEN RAISE EXCEPTION 'Conferir datas de execução e encerramento do corte'; END IF;
 IF md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')) IS DISTINCT FROM '398b990eeb0e031cd9bd73abee2a1c0b'
    OR NOT EXISTS(SELECT 1 FROM estudo.notebook_cells WHERE id=484 AND version=1 AND NOT archived AND md5(content)='{cells()[484]["md"]}')
 THEN RAISE EXCEPTION 'Rever a função de idade ou o modelo da carga anterior'; END IF;
 PERFORM 1 FROM (VALUES
    {args}
 ) x(cel,execucao,secao,linhas,resultado,assinatura)
 JOIN estudo.notebook_cells c ON c.id=x.cel AND c.notebook_id=x.secao
 JOIN estudo.notebooks b ON b.notebook_id=c.notebook_id AND b.caderno_id=6
 JOIN estudo.notebook_runs r ON r.id=x.execucao AND r.cell_id=c.id
 WHERE NOT b.archived AND NOT c.archived AND c.version=r.cell_version AND c.version=1
 AND r.status='ok' AND r.frozen AND NOT r.truncated AND r.row_count=x.linhas
 AND jsonb_array_length(r.result->'rows')=x.linhas AND r.sql_text=trim(c.content)
 AND lower(r.sql_sha256)=x.assinatura AND encode(sha256(convert_to(r.sql_text,'UTF8')),'hex')=x.assinatura
 AND md5(r.result::text)=x.resultado
 AND r.started_at::date>DATE '2026-12-16' AND r.frozen_at BETWEEN r.started_at AND transaction_timestamp()
 AND NOT EXISTS(SELECT 1 FROM estudo.notebook_runs s WHERE s.cell_id=c.id AND s.id>r.id)
 FOR SHARE OF c,r;
 GET DIAGNOSTICS n=ROW_COUNT;
 IF n<>5 THEN RAISE EXCEPTION 'Rever as cinco consultas congeladas do notebook. Não reutilizar um lote desatualizado'; END IF;
END;
$origens$;
"""
 triagem_corte=once(tr,"least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31')","DATE '2026-12-16'")
 s=once(s,'DO $origem_r2$',controles+check_result(triagem_corte,492,'A triagem mudou desde a execução 492')+'\nDO $origem_r2$')
 s=once(s,'CREATE TEMP TABLE _bqc_normalized ON COMMIT DROP AS',f"""
-- Exceções do estudo. Revalidar data, URL, ausência de nascimento e contagem por sexo.
CREATE TEMP TABLE _sem_idade ON COMMIT DROP AS WITH {cobrir(age_sql)}
 SELECT * FROM fontes;
DO $confirmar$
BEGIN
 IF EXISTS (
   SELECT 1 FROM _sem_idade s LEFT JOIN public.tb_evento_corridas e
    ON e.id_evento=s.evento AND e.data_final=s.dia AND e.url_resultado=s.site AND e.ativo AND e.pais='BR'
   LEFT JOIN public.tb_resultados r ON r.id_evento=e.id_evento AND r.homologado AND r.concluinte AND r.status_final=0
   GROUP BY s.evento,s.homens,s.mulheres
   HAVING count(r.id_resultado)<>s.homens+s.mulheres OR count(r.data_nascimento)>0
    OR count(*) FILTER(WHERE r.sexo='F' AND r.nome_categoria='F0015')<>s.mulheres
    OR count(*) FILTER(WHERE r.sexo='M' AND r.nome_categoria='M0015')<>s.homens
 ) OR EXISTS (
    WITH revisao AS (SELECT (j->>'id_evento')::int AS id,(j->>'conclusoes')::int AS total
     FROM estudo.notebook_runs n CROSS JOIN jsonb_array_elements(n.result->'rows') rr
     CROSS JOIN jsonb_array_elements(rr->'itens') j
     WHERE n.id=496 AND rr->>'situacao' LIKE 'Idade desconhecida%')
    SELECT 1 FROM revisao v FULL JOIN _sem_idade s ON s.evento=v.id
    WHERE s.evento IS NULL OR v.id IS NULL OR v.total IS DISTINCT FROM s.homens+s.mulheres
 ) THEN RAISE EXCEPTION 'Fontes de idade alteradas. Rever os resultados das cinco provas'; END IF;
END;
$confirmar$;
-- Preservar a edição principal e a conta. Aproveitar apenas o intervalo da chegada equivalente.
CREATE TEMP TABLE _faixas_ara ON COMMIT DROP AS
 SELECT a.id_resultado,b.id_resultado AS auxiliar,b.idade_range
 FROM public.tb_resultados a JOIN public.tb_resultados b ON a.num_peito=b.num_peito
 AND a.percurso=b.percurso AND a.tempo_total=b.tempo_total AND a.sexo=b.sexo AND upper(trim(a.nome))=upper(trim(b.nome))
 WHERE a.id_evento=49526 AND b.id_evento=59171 AND a.percurso=5 AND a.idade_range IS NULL
 AND a.homologado AND b.homologado AND a.concluinte AND b.concluinte AND a.status_final=0 AND b.status_final=0
 AND a.data_nascimento IS NULL AND b.data_nascimento IS NULL AND b.idade_range IS NOT NULL AND NOT isempty(b.idade_range);
CREATE UNIQUE INDEX ON _faixas_ara(id_resultado);
CREATE UNIQUE INDEX ON _faixas_ara(auxiliar);
ANALYZE _faixas_ara;
DO $ara$
BEGIN
 IF (SELECT count(*) FROM _faixas_ara)<>221 OR NOT EXISTS(SELECT 1 FROM _bqc_reservas_r2 WHERE principal=49526 AND reserva=59171 AND retirar=221)
 OR NOT EXISTS(SELECT 1 FROM _bqc_reservas_r2 WHERE principal=45955 AND reserva=47353 AND retirar=534)
 THEN RAISE EXCEPTION 'Rever o pareamento de Santos ou Araraquara'; END IF;
END;
$ara$;

CREATE TEMP TABLE _bqc_normalized ON COMMIT DROP AS""")
 s=once(s,'   r.idade_range,r.data_nascimento,r.id_usuario,r.pcd,r.homologado AS resultado_homologado,',
 """   CASE WHEN si.evento IS NOT NULL THEN NULL::int4range ELSE coalesce(af.idade_range,r.idade_range) END AS idade_range,
   r.data_nascimento,r.id_usuario,r.pcd,r.homologado AS resultado_homologado,""")
 s=once(s," WHERE e.pais='BR' AND e.data_final>=DATE '2026-01-01' AND e.data_final<=DATE '2026-12-16'",""" LEFT JOIN _sem_idade si ON si.evento=e.id_evento
 LEFT JOIN _faixas_ara af ON af.id_resultado=r.id_resultado
 WHERE e.pais='BR' AND e.data_final>=DATE '2026-01-01' AND e.data_final<=DATE '2026-12-16'""")
 s=once(s,'$validate$;',f"""$validate$;
DO $integridade$
BEGIN
 IF (SELECT count(*) FROM {fact} f JOIN _sem_idade s ON s.evento=f.id_evento
     WHERE f.idade_range IS NULL AND f.id_geracao=0 AND f.id_cbat_categoria=0) <> 2108
 OR (SELECT count(*) FROM {fact} f JOIN _faixas_ara a USING(id_resultado)
     WHERE f.id_evento=49526 AND f.idade_range=a.idade_range) <> 221
 THEN RAISE EXCEPTION 'Conferir as idades e as gerações das exceções'; END IF;
 IF (SELECT count(*)<>1559 OR count(DISTINCT id_resultado)<>1559
       OR count(*) FILTER(WHERE id_evento=33084 AND homologado AND concluinte AND status_final=0)<>1559
     FROM {comp} WHERE id_resultado BETWEEN 32568528 AND 32570086)
 OR EXISTS(SELECT 1 FROM {fact} WHERE id_resultado BETWEEN 32568528 AND 32570086)
 OR NOT EXISTS(SELECT 1 FROM {cal} WHERE id_evento=33084 AND ano=2025 AND concluintes=1559)
 THEN RAISE EXCEPTION 'Lote de São Paulo precisa aparecer somente uma vez, em 2025'; END IF;
END;
$integridade$;
"""+check_result(checar_mes(),497,'Divergência nos 24 meses. Atualizar a conferência antes da carga')+check_result(checar_idade(),498,'Divergência de idade em relação ao controle 498'))
 s=once(s,"to_jsonb(q)||jsonb_build_object('duplicidades',","""to_jsonb(q)||jsonb_build_object('manutencao',jsonb_build_object(
    'idades_execucao',496,'sem_idade',2108,'provas_sem_idade',(SELECT jsonb_agg(evento ORDER BY evento) FROM _sem_idade),
    'faixas_complementadas',221,'lote_sp_2025',1559,'controle_mensal',497,'controle_idades',498),
    'duplicidades',""")
 assert s.count('BEGIN ISOLATION LEVEL REPEATABLE READ;')==s.count('\nCOMMIT;')==1 and '20261216_r2' not in s
 assert not rev.re.search(r'^\s*(?:ALTER|UPDATE|TRUNCATE|DELETE|DROP|CREATE OR REPLACE|INSERT INTO public)\b',s,rev.re.I|rev.re.M)
 return s
if __name__=='__main__':
 s=emitir()
 write(OUT,s)
 print(OUT,len(s),sha(s))
