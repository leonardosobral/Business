"""Gera a versão inicial das consultas. Depois da instalação, o notebook é a fonte."""
from pathlib import Path
import json
HERE=Path(__file__).resolve().parent
manifest={}
def q(s):
 return "'"+s.replace("'","''")+"'"
def norm(x):
 return f"regexp_replace(translate(upper({x}),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ','AAAAAEEEEIIIIOOOOOUUUUCN'),'[^A-Z0-9]+','','g')"
def emit(slug,title,ctes,rules,fields,scope='provas',sort='b.id_evento',intro='',base='base'):
 """Uma linha por regra e lote, inclusive quando zerada. Total integral por regra."""
 catalog=['('+','.join(map(q,[code,desc,level,action]))+')' for code,desc,level,_,action in rules]
 col=',\n    '.join(catalog)
 cond='\n      '.join('WHEN '+q(c)+' THEN '+('CASE WHEN '+s+' THEN 1 ELSE 0 END' if scope=='provas' else s) for c,_,_,s,_ in rules)
 impact='b.conclusoes' if scope=='provas' else ("CASE WHEN f.codigo IN ('r06','r07','r08') THEN 0 ELSE f.n END" if slug=='resultados' else 'f.n')
 detail=','.join(f"{q(k)},{v}" for k,v in fields.items())
 if scope=='resultados':detail+=",'afetados',f.n"
 item="jsonb_build_object("+detail+")"
 if slug=='idades':
  item+=" || CASE WHEN f.codigo='i10' THEN jsonb_build_object('sem_idade_ou_faixa',coalesce(b.sem_faixa,0)-coalesce(b.sem_faixa_com_nascimento,0),'fora_de_dez',coalesce(b.sem_decada,0),'ganho_por_decada',coalesce(b.sem_cinco,0)-coalesce(b.sem_decada,0)) ELSE '{}'::jsonb END"
 if slug=='geografia':
  item="CASE WHEN f.codigo='g06' THEN jsonb_build_object('id_evento',b.id_evento,'cidade',b.cidade,'uf',b.estado,'ibge_por_id',b.local_cod,'conclusoes',b.conclusoes) ELSE "+item+" END"
 # Medidas do mesmo corte dos diagnósticos, sem contar duas vezes as lacunas sobrepostas.
 metrics={
  'cadastro': ("count(*)",{"a01":"count(*) FILTER (WHERE nullif(trim(pais),'') IS NOT NULL)"}),
  'geografia': ("count(*)",{"g01":"count(*) FILTER (WHERE nullif(trim(cidade),'') IS NOT NULL)",
                             "g02":"count(*) FILTER (WHERE estado IN ('AC','AL','AP','AM','BA','CE','DF','ES','GO','MA','MT','MS','MG','PA','PB','PR','PE','PI','RJ','RN','RS','RO','RR','SC','SP','SE','TO'))"}),
  'organizadores': ("count(*)",{"o01":"count(*) FILTER (WHERE NOT vazio)",
                                 "o03":"count(*) FILTER (WHERE NOT vazio AND NOT generico AND registros=1 AND padroes=1)"}),
  'idades': ("coalesce(sum(concluintes),0)",{"i01":"coalesce(sum(concluintes-coalesce(sem_faixa,0)),0)",
            "i10":"coalesce(sum(concluintes-coalesce(sem_decada,0)),0)",
            "i11":"coalesce(sum(concluintes-coalesce(sem_cinco,0)),0)"})
 }
 coverage,join,cols='','',''
 if slug in metrics:
  denom,nums=metrics[slug]
  fields_sql=',\n        '.join(f'{expr}::bigint AS {key}' for key,expr in nums.items())
  coverage=f''', cobertura AS (
 SELECT {denom}::bigint AS universo,
        {fields_sql}
 FROM {base}
)'''
  cases=' '.join(f"WHEN '{key}' THEN c.{key}" for key in nums)
  cols=f"c.universo, CASE r.codigo {cases} END AS atendidos,\n       "
  join=' CROSS JOIN cobertura c'
 sql=f"""-- {title} | Diagnóstico de 2026, apenas eventos ativos. Somente leitura. Até o corte de Brasília.
-- {intro}
-- Cada regra tem o total integral repetido em todos os lotes. Não somar as regras.
WITH janela AS (
 SELECT DATE '2026-01-01' AS inicio, least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31') AS corte
), {ctes.strip()},
regras(codigo,regra,nivel,acao) AS (
 VALUES {col}
), ocorrencias AS (
 SELECT b.chave AS ref, r.codigo, CASE r.codigo
      {cond}
      ELSE 0 END AS n
 FROM {base} b CROSS JOIN regras r
), fila AS (
 SELECT f.codigo, f.n, {impact} AS peso, {item} AS item,
        row_number() OVER(PARTITION BY f.codigo ORDER BY {impact} DESC NULLS LAST,{sort}) AS pos
 FROM {base} b JOIN ocorrencias f ON b.chave=f.ref WHERE f.n>0
), lotes AS (
 SELECT codigo, 1+(pos-1)/80 AS lote, sum(n) AS qtd,sum(peso) AS peso,
        jsonb_agg(item ORDER BY pos) AS itens
 FROM fila GROUP BY codigo,1+(pos-1)/80
){coverage}
SELECT r.codigo,r.regra,r.nivel,'{scope}' AS unidade,
       coalesce(sum(l.qtd) OVER(PARTITION BY r.codigo),0)::bigint AS total,
       sum(l.peso) OVER(PARTITION BY r.codigo)::bigint AS impacto,
       {cols}r.acao,j.corte,coalesce(l.lote,1) AS lote,coalesce(l.itens,'[]'::jsonb) AS itens
FROM regras r CROSS JOIN janela j{join} LEFT JOIN lotes l USING(codigo)
ORDER BY r.codigo,l.lote"""
 (HERE/(slug+'.sql')).write_text(sql+'\n')
 manifest[slug]=dict(title=title,rules={r[0]:r[2] for r in rules})
B='BLOQUEIO'; R='REVISÃO'; C='COBERTURA'
br="""eventos AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.cidade,e.estado,e.cod_cidade,e.id_localidade,e.data_final,e.data_inicial,
        e.tipo_corrida,e.ativo,e.status_evento,e.organizador,e.tag,e.url_resultado,e.url_inscricao,e.url_hotsite,
        e.valor_inscricao,e.resultado_completo,e.id_agrega_evento
 FROM public.tb_evento_corridas e CROSS JOIN janela j
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final BETWEEN j.inicio AND j.corte
)"""
valid="r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE"
totals=f""", volumes AS (
 SELECT r.id_evento,count(*) AS brutos,count(*) FILTER(WHERE {valid}) AS conclusoes
 FROM public.tb_resultados r JOIN eventos e USING(id_evento) GROUP BY r.id_evento
)"""
events={'id_evento':'b.id_evento','prova':'b.nome_evento','data':'b.data_final'}
geo={'cidade':'b.cidade','uf':'b.estado'}
volume={'conclusoes':'b.conclusoes'}
def event_fields(**more):return dict(events,**more,**volume)
def result_fields(**more):return dict(events,**more)
emit('cadastro','01 · País, datas e calendário',"""base AS MATERIALIZED (
 SELECT e.id_evento AS chave,e.id_evento,e.nome_evento,e.pais,e.estado,e.cidade,e.data_inicial,e.data_final,e.tag,
   e.tipo_corrida,e.status_evento,e.ativo,e.valor_inscricao,
   CASE WHEN e.pais='BR' THEN true ELSE false END AS brasileira,
   EXISTS(SELECT 1 FROM public.tb_paises_iso3166 p WHERE p.cod_alpha2=e.pais) AS pais_iso,
   count(*) OVER(PARTITION BY lower(trim(e.tag))) AS tags,
   NULL::bigint AS conclusoes
 FROM public.tb_evento_corridas e CROSS JOIN janela j
 WHERE e.ativo IS TRUE AND (coalesce(e.data_final,e.data_inicial) BETWEEN j.inicio AND j.corte
    OR (e.data_final IS NULL AND e.data_inicial IS NULL))
)""",[
 ('a01','País ausente',B,"nullif(trim(b.pais),'') IS NULL",'Confirmar o país pelo regulamento antes de incluir no Brasil.'),
 ('a02','Cód. de país fora do padrão',B,"nullif(trim(b.pais),'') IS NOT NULL AND (NOT b.pais_iso OR b.pais !~ '^[A-Z]{2}$')",'Conferir código ISO e país real. Não presumir Brasil.'),
 ('a03','Data ausente ou invertida',B,"(b.brasileira OR NOT b.pais_iso) AND (b.data_inicial IS NULL OR b.data_final IS NULL OR b.data_inicial>b.data_final)",'Consultar calendário oficial e verificar o ano de encerramento.'),
 ('a04','Nome do evento ausente',B,"b.brasileira AND nullif(trim(b.nome_evento),'') IS NULL",'Conferir o nome oficial e a edição.'),
 ('a05','Tag ausente, repetida ou com espaços',R,"b.brasileira AND (nullif(trim(b.tag),'') IS NULL OR b.tag ~ '[[:space:]]' OR b.tags>1)",'Conferir a página do evento e as possíveis duplicidades antes de mudar uma URL.'),
 ('a06','Tipo de corrida fora do padrão',R,"b.brasileira AND coalesce(b.tipo_corrida,'') NOT IN ('rua','trail','triatlo','treino')",'Checar tipo, modalidade e percurso.'),
 ('a07','Nome sugere treino, trail ou triatlo',R,r"""b.brasileira AND ((b.nome_evento ~* '\m(treino|treinão|treinao)\M' AND b.tipo_corrida IS DISTINCT FROM 'treino')
       OR (b.nome_evento ~* '\m(trail|trilha)\M' AND b.tipo_corrida IS DISTINCT FROM 'trail')
       OR (b.nome_evento ~* '\m(triathlon|triatlo)\M' AND b.tipo_corrida IS DISTINCT FROM 'triatlo'))""",'Validar regulamento e superfície. Pode ser uma marca ou evento misto.'),
 ('a08','Preço nulo, zero ou simbólico em prova ativa',C,"b.brasileira AND b.ativo AND coalesce(lower(b.status_evento),'') NOT IN ('cancelado','adiado') AND coalesce(b.valor_inscricao,0)<=0.01",'Buscar lote geral. Distinguir gratuidade, desconto e cadastro ausente.')
],result_fields(inicio='b.data_inicial',pais='b.pais',**geo,tipo='b.tipo_corrida',tag='b.tag',valor='b.valor_inscricao',status='b.status_evento'),intro='País verificado antes de BR. Sem as duas datas, revisar ativos de qualquer ano. Preços são apenas cobertura do campo.')
def save():
 (HERE/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
emit('geografia','02 · Cidade, UF e chaves da carga',br+totals+f""", locais AS (
 SELECT upper(estado) AS uf,upper(nome_cidade) AS cidade,min(id_localidade) AS id_bi,count(*) AS qtd
 FROM public.tbbi_dim_localidade WHERE nome_pais='Brasil' GROUP BY 1,2
), sugestoes AS (
 SELECT upper(estado) AS uf,{norm('nome_cidade')} AS municipio,
        min(id_localidade) AS ref, min(nome_cidade) AS nome
 FROM public.tbbi_dim_localidade WHERE nome_pais='Brasil' GROUP BY 1,2 HAVING count(*)=1
), base AS MATERIALIZED (
 SELECT e.*,e.id_evento AS chave,coalesce(v.conclusoes,0) AS conclusoes,l.id_bi,l.qtd,
   ci.id_localidade AS cod_ref, ci.uf AS cod_uf, ci.nome_cidade AS cod_nome,
   li.nome_cidade AS local_nome,li.uf AS local_uf,li.cod_cidade AS local_cod,
   su.nome AS sugestao,su.ref AS candidato
 FROM eventos e LEFT JOIN volumes v USING(id_evento)
 LEFT JOIN locais l ON l.uf=upper(e.estado) AND l.cidade=upper(e.cidade)
 LEFT JOIN public.tb_cidades ci ON ci.cod_cidade=e.cod_cidade
 LEFT JOIN public.tb_cidades li ON li.id_localidade=e.id_localidade
 LEFT JOIN sugestoes su ON su.uf=upper(trim(e.estado)) AND su.municipio={norm('e.cidade')}
)""",[
 ('g01','Sem cidade no Brasil',B,"nullif(trim(b.cidade),'') IS NULL",'Consultar o regulamento ou o endereço de largada. Confirmar município e UF.'),
 ('g02','UF ausente ou inválida',B,"coalesce(b.estado,'') NOT IN ('AC','AL','AP','AM','BA','CE','DF','ES','GO','MA','MT','MS','MG','PA','PB','PR','PE','PI','RJ','RN','RS','RO','RR','SC','SP','SE','TO')",'Conferir UF com endereço e município.'),
 ('g03','Localidade sem correspondência única na carga',B,"b.conclusoes>0 AND coalesce(b.qtd,0)<>1",'Usar a sugestão por cidade e UF como pista. Conferir grafia e dimensão BI.'),
 ('g04','Localidade do cadastro ausente',R,'coalesce(b.id_localidade,0)=0','Conferir a chave com a cidade e a UF, inclusive em eventos sem resultados.'),
 ('g05','ID de localidade ou município em conflito',B,"""(coalesce(b.id_localidade,0)<>0 AND (b.local_nome IS NULL OR b.local_uf IS DISTINCT FROM upper(trim(b.estado)) OR (b.id_bi IS NOT NULL AND b.id_localidade<>b.id_bi)))
       OR (coalesce(b.cod_cidade,0)<>0 AND (b.cod_ref IS NULL OR b.cod_uf IS DISTINCT FROM upper(trim(b.estado)) OR b.cod_ref<>coalesce(b.id_bi,b.candidato,nullif(b.id_localidade,0))))""",'Confrontar chaves do evento, UF e dimensão. Não escolher entre cidades homônimas pelo nome.'),
 ('g06','Município sem código IBGE',C,'coalesce(b.cod_cidade,0)=0','Checar o código sugerido pelo vínculo existente. A carga BI usa nome e UF.'),
 ('g07','Cidade preenchida fora do BI, sem conclusões',R,"b.conclusoes=0 AND nullif(trim(b.cidade),'') IS NOT NULL AND coalesce(b.qtd,0)<>1",'Corrigir cadastro antes de nova coleta.')
],event_fields(**geo,localidade='b.id_localidade',cod_cidade='b.cod_cidade',cidade_por_id='b.local_nome',uf_por_id='b.local_uf',cidade_por_codigo='b.cod_nome',uf_por_codigo='b.cod_uf',id_bi='b.id_bi',sugestao='b.sugestao',id_candidato='b.candidato',ibge_por_id='b.local_cod'),intro='A carga usa cidade e UF, sem remover acentos. A sugestão só aparece para uma chave normalizada única dentro da UF.')
emit('organizadores','03 · Organizadores e nomes de referência',br+totals+f""", originais AS (
 SELECT nome_original,min(nome_padrao) AS padrao, count(*) AS registros,
   count(distinct nullif(trim(nome_padrao),'')) AS padroes
 FROM public.tbbi_dim_organizacao_2026 GROUP BY nome_original
), mapa AS (
 SELECT {norm('nome')} AS k,count(DISTINCT nome_padrao) AS n,min(nome_padrao) AS sugestao
 FROM (SELECT nome_original AS nome,nome_padrao FROM public.tbbi_dim_organizacao_2026
       UNION SELECT nome_padrao,nome_padrao FROM public.tbbi_dim_organizacao_2026) m
 WHERE nullif(trim(nome_padrao),'') IS NOT NULL GROUP BY 1
), fornecedores AS (
 SELECT ef.id_evento,count(DISTINCT ef.id_fornecedor) AS parceiros,
   string_agg(DISTINCT f.nome_fornecedor,' / ' ORDER BY f.nome_fornecedor) AS nomes
 FROM public.tb_evento_corridas_fornecedores ef LEFT JOIN public.tb_fornecedores f USING(id_fornecedor)
 WHERE ef.id_fornecedor_tipo=1 GROUP BY ef.id_evento
), origem AS MATERIALIZED (
 SELECT e.*,e.id_evento AS chave,coalesce(v.conclusoes,0) AS conclusoes,
   o.padrao,o.padroes,o.registros,f.nomes,f.parceiros,{norm('e.organizador')} AS k
 FROM eventos e LEFT JOIN volumes v USING(id_evento)
 LEFT JOIN originais o ON o.nome_original=e.organizador
 LEFT JOIN fornecedores f ON f.id_evento=e.id_evento
), base AS MATERIALIZED (
 SELECT o.*,m.n,CASE WHEN m.n=1 AND length(o.k)>=3 THEN m.sugestao END AS sugestao,
   nullif(trim(o.organizador),'') IS NULL AS vazio,
   coalesce(o.k,'') IN ('','NAOINFORMADO','NAOCADASTRADO','DUVIDAS','NA','SEMINFORMACAO','ORGANIZADOR','AINFORMAR') AS generico,
   count(*) OVER(PARTITION BY o.k) AS ocorrencias
 FROM origem o LEFT JOIN mapa m ON m.k=o.k
)""",[
 ('o01','Organizador em branco',C,'b.vazio','Checar o fornecedor formal, regulamento e site oficial. Separar organizador de cronometragem e venda.'),
 ('o02','Texto genérico no organizador',C,'NOT b.vazio AND b.generico','Buscar o responsável real pelo evento e a fonte.'),
 ('o03','Organizador preenchido sem vínculo exato no BI',C,'NOT b.vazio AND b.registros IS NULL','Cadastrar o nome original na dimensão após confirmar a entidade. A sugestão ignora caixa, acentos e pontuação.'),
 ('o04','Mapeamento ambíguo ou sem nome padrão',R,"b.registros IS NOT NULL AND (b.padroes<>1 OR b.registros<>1)",'Revisar a dimensão com o DBA. Uma chave original deve resolver um registro.'),
 ('o05','Mais de um padrão para a grafia normalizada',R,'NOT b.generico AND b.n>1','Distinguir homônimos, empresas diferentes e grafias variantes com o site e o regulamento.'),
 ('o06','Mais de um fornecedor de organização',R,'b.parceiros>1','Verificar se existe coorganização, sem excluir parceiros válidos.')
],event_fields(**geo,organizador='b.organizador',padrao_bi='b.padrao',sugestao='b.sugestao',fornecedor='b.nomes',provas_mesma_grafia='CASE WHEN NOT b.generico THEN b.ocorrencias END'),intro='Inteligência de mercado interna. Sem uso editorial ou bloqueio de publicação. Vínculo por nome_original. Fornecedor tipo 1 é evidência auxiliar.')
# O nome só entra no contador, nunca no agrupamento nem no JSON.
# O pré-filtro evita avaliar o regex em cada nome. O teste final exige um código isolado.
sinal_r09=r'\m(DSQ|DQ|DNF|DNS|OTL|DESCLASSIFICAD[OA])\M'
emit('resultados','04 · Concluintes, status e tempos',br+fr""", blocos AS (
 SELECT r.id_evento,r.modalidade,r.nome_categoria, count(*) AS total,
   count(*) FILTER(WHERE {valid}) AS concl,
   count(*) FILTER(WHERE {valid} AND CASE
     WHEN upper(r.nome) LIKE ANY (ARRAY['%DQ%','%DSQ%','%DNF%','%DNS%','%OTL%','%DESCLASSIFICAD%'])
     THEN r.nome ~* '{sinal_r09}' ELSE false END) AS sinal_nome,
   count(*) FILTER(WHERE {valid} AND r.tempo_total IS NULL) AS sem_tempo,
   count(*) FILTER(WHERE {valid} AND r.tempo_total=TIME '00:00:00') AS zerado,
   count(*) FILTER(WHERE {valid} AND r.tempo_total>TIME '00:00:00' AND r.tempo_bruto>TIME '00:00:00' AND r.tempo_total>r.tempo_bruto) AS invertido,
   count(*) FILTER(WHERE {valid} AND r.sexo='W') AS w,
   count(*) FILTER(WHERE {valid} AND coalesce(r.sexo,'') NOT IN ('F','M','W')) AS outro_sexo,
   count(*) FILTER(WHERE {valid} AND r.pcd IS NOT TRUE) AS sem_marca,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS NOT TRUE) AS sem_homologacao,
   count(*) FILTER(WHERE r.concluinte IS TRUE AND r.status_final IS DISTINCT FROM 0) AS contradicao,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS NOT TRUE) AS nao_concluiu
 FROM public.tb_resultados r JOIN eventos e USING(id_evento) GROUP BY 1,2,3
), grupos AS (
 SELECT id_evento,sum(concl) AS concluintes,sum(sem_tempo) AS sem_tempo,sum(zerado) AS zerado,sum(invertido) AS invertido,
   sum(w) AS w,sum(outro_sexo) AS outro_sexo,sum(sem_homologacao) AS sem_homologacao,sum(contradicao) AS contradicao,sum(nao_concluiu) AS nao_concluiu,
   -- Se o grupo já está sinalizado, contar as conclusões uma única vez.
   sum(CASE WHEN concat_ws(' ',modalidade,nome_categoria) ~* '{sinal_r09}' THEN concl ELSE sinal_nome END) AS dsq,
   sum(sem_marca) FILTER(WHERE concat_ws(' ',modalidade,nome_categoria) ~* '\m(PCD|ACD|PNE|CADEIRANTE|HAND[ -]?BIKE)\M') AS pcd
 FROM blocos GROUP BY 1
), base AS MATERIALIZED (
 SELECT e.id_evento AS chave,e.nome_evento,e.data_final,g.* FROM grupos g JOIN eventos e USING(id_evento)
)""",[
 ('r01','Tempo líquido zerado',B,'b.zerado','Conferir o arquivo da cronometragem e a coluna importada.'),
 ('r02','Tempo líquido ausente',B,'b.sem_tempo','Recuperar o tempo oficial ou documentar provas sem medição.'),
 ('r03','Tempo líquido maior que o bruto',R,'b.invertido','Checar troca de colunas e arredondamento.'),
 ('r04','Sexo registrado como W',B,'b.w','Confirmar convenção de origem antes de normalizar a codificação.'),
 ('r05','Sexo ausente ou outro código',R,'b.outro_sexo','Conferir o código da fonte sem inferir sexo pelo nome.'),
 ('r06','Concluinte com outra situação final',R,'b.contradicao','Conferir conflito de status fora do total oficial.'),
 ('r07','Status 0 sem homologação',R,'b.sem_homologacao','Verificar a homologação. As linhas ainda não integram o panorama.'),
 ('r08','Status 0 homologado sem conclusão',R,'b.nao_concluiu','Checar a marca de conclusão com a cronometragem.'),
 ('r09','Indício de desclassificação, ausência ou não conclusão no nome, modalidade ou categoria',R,'b.dsq','Conferir a classificação oficial, inclusive possíveis siglas no nome. Preservar a origem e registrar a decisão no estudo.'),
 ('r10','Modalidade ou categoria especial sem marcação',R,'b.pcd','Conferir classificação da prova. Não deduzir deficiência de uma pessoa pelo texto.')
],result_fields(conclusoes='b.concluintes'),'resultados',intro='r06 a r08 estão fora do panorama. As outras regras usam status 0, homologado e concluinte. Nenhuma identificação individual.')
idade=f""", medidas AS (
 SELECT r.id_evento,trim(coalesce(r.nome_categoria,'')) AS categoria,r.idade_range AS faixa,
   count(*) AS n,
   count(*) FILTER(WHERE r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120) AS nascimento_ok,
   count(*) FILTER(WHERE r.data_nascimento>e.data_final OR 2026-extract(year FROM r.data_nascimento) NOT BETWEEN 0 AND 120) AS nascimento_ruim,
   count(*) FILTER(WHERE r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
     AND NOT isempty(r.idade_range) AND NOT (r.idade_range @> (2026-extract(year FROM r.data_nascimento))::integer)) AS conflito
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 WHERE {valid}
 GROUP BY 1,2,3
), leitura AS MATERIALIZED (
 SELECT m.*,regexp_match(upper(categoria),'^(?:[MF][ -]?)?([0-9]{{2}})[ /-]?([0-9]{{2}})$') AS limites
 FROM medidas m
), rotulos AS MATERIALIZED (
 SELECT l.*,(limites[1])::int AS minimo,(limites[2])::int AS maximo,
  coalesce((limites[1])::int BETWEEN 0 AND (limites[2])::int AND (limites[2])::int-(limites[1])::int BETWEEN 1 AND 90,false) AS explicita
 FROM leitura l
)"""
emit('idades','05 · Faixa da categoria e idade em 31/12',br+idade+""", amplitude AS (
 SELECT *, lower(faixa) AS li, upper(faixa)-1 AS ls,
   NOT isempty(faixa) AND lower(faixa) BETWEEN 0 AND 120 AND (upper(faixa) IS NULL OR upper(faixa)<=121) AS ok
 FROM rotulos
), grupos AS (
 SELECT id_evento,sum(n) AS concluintes,
  sum(n-nascimento_ok) FILTER(WHERE (ok AND (li>=70 OR ls<20 OR (li>=20 AND ls<70 AND li/10=ls/10))) IS NOT TRUE) AS sem_decada,
  sum(n-nascimento_ok) FILTER(WHERE (ok AND (li>=70 OR ls<14 OR (li>=14 AND ls<20) OR (li>=20 AND ls<70 AND li/5=ls/5))) IS NOT TRUE) AS sem_cinco,
  sum(n) FILTER(WHERE faixa IS NULL) AS sem_faixa,
  sum(nascimento_ok) FILTER(WHERE faixa IS NULL) AS sem_faixa_com_nascimento,
  sum(n-nascimento_ok) FILTER(WHERE faixa IS NULL AND NOT explicita) AS indeterminada,
  sum(n) FILTER(WHERE faixa IS NULL AND explicita) AS recuperavel,
  sum(n) FILTER(WHERE faixa IS NOT NULL AND (isempty(faixa) OR lower(faixa)<0 OR lower(faixa)>120 OR upper(faixa)>121 OR upper(faixa)<=0 OR (lower_inf(faixa) AND upper_inf(faixa)))) AS invalida,
  sum(n) FILTER(WHERE explicita AND lower(faixa)=minimo AND upper(faixa)=maximo) AS teto,
  sum(n) FILTER(WHERE explicita AND faixa IS NOT NULL AND (lower(faixa) IS DISTINCT FROM minimo OR upper(faixa) IS DISTINCT FROM maximo+1)
          AND (lower(faixa) IS DISTINCT FROM minimo OR upper(faixa) IS DISTINCT FROM maximo)) AS faixa_divergente,
  sum(nascimento_ruim) AS data_invalida,sum(conflito) AS conflitos
 FROM amplitude GROUP BY id_evento
), base AS MATERIALIZED (
 SELECT g.*,e.id_evento AS chave,e.data_final,e.nome_evento FROM grupos g JOIN eventos e USING(id_evento)
)""",[
 ('i01','Todos os resultados sem faixa da categoria',C,'b.sem_faixa','Acompanhar a cobertura bruta. Ver recortes abaixo e categorias na lista específica.'),
 ('i02','Sem faixa, com nascimento plausível',C,'b.sem_faixa_com_nascimento','A idade em 31/12 é utilizável para gerações. Não inventar a categoria original.'),
 ('i03','Sem faixa nem nascimento utilizável, sem rótulo simples',R,'b.indeterminada','Buscar a classificação por categoria com a cronometragem. Se não houver, documentar a limitação.'),
 ('i04','Rótulo numérico simples sem faixa',B,'b.recuperavel','Conferir no regulamento se os dois números indicam idades inclusivas. Ver fila de rótulos.'),
 ('i05','Faixa vazia ou incompatível com 0–120 anos',B,'b.invalida','Revisar importação e limites. Uma categoria aberta pode ser legítima.'),
 ('i06','Possível perda do último ano da faixa',B,'b.teto','Uma faixa de 40 a 44 inclusive precisa de [40,45). Conferir rótulos e regulamento.'),
 ('i07','Outros conflitos do rótulo com a faixa',R,'b.faixa_divergente','Conferir regra da categoria e mapeamento do DBA.'),
 ('i08','Nascimento futuro ou idade fora de 0–120',R,'b.data_invalida','Conferir dia, mês, ano e datas padrão da importação.'),
 ('i09','Idade em 31/12 fora da categoria',R,'b.conflitos','Verificar se o organizador usou idade no dia da prova ou no ano.'),
 ('i10','Sem classificação nas faixas de dez anos',C,'b.sem_decada','Priorizar estas provas na recoleta. Buscar idade ou categoria específica, mantendo o que não for demonstrável na base.'),
 ('i11','Sem classificação nas faixas de cinco anos',C,'b.sem_cinco','Comparar com a cobertura por década. A mesma prova pode ter categorias válidas de dez anos.')
],result_fields(conclusoes='b.concluintes',percentual='round(100*f.n/b.concluintes,2)'),'resultados',intro='As regras se sobrepõem. Nascimento plausível em 31/12 tem prioridade. Só aceitar faixa integral. Até 19, décadas de 20 a 69 e 70+. Referência anterior separa menores de 14 e 14–19, depois quinquênios até 69 e 70+.')
emit('categorias','06 · Fila de categorias para o DBA',br+idade+""", agrupado AS (
 SELECT coalesce(nullif(categoria,''),'[sem categoria]') AS categoria,faixa,explicita,minimo,maximo,
        count(distinct id_evento) AS provas,sum(n) AS volume,sum(n-nascimento_ok) AS desconhecidos,
        (array_agg(id_evento ORDER BY n DESC,id_evento))[1] AS id_evento,
        string_agg(id_evento::text,', ' ORDER BY id_evento) AS eventos
 FROM rotulos
 WHERE faixa IS NULL OR isempty(faixa) OR lower(faixa)<0 OR lower(faixa)>120 OR upper(faixa)>121 OR upper(faixa)<=0 OR (lower_inf(faixa) AND upper_inf(faixa))
    OR (explicita AND (lower(faixa) IS DISTINCT FROM minimo OR upper(faixa) IS DISTINCT FROM maximo+1))
 GROUP BY 1,2,3,4,5
), base AS MATERIALIZED (
 SELECT row_number() OVER() AS chave,*,CASE WHEN explicita THEN int4range(minimo,maximo+1,'[)')::text END AS proposta FROM agrupado
)""",[
 ('c01','Categorias sem faixa, agrupadas pelo texto',C,"CASE WHEN b.faixa IS NULL THEN b.volume END",'Conferir os rótulos de maior impacto. A linha aponta à prova com mais ocorrências e lista os demais IDs.'),
 ('c02','Categorias com faixa a revisar, agrupadas pelo texto',R,"CASE WHEN b.faixa IS NOT NULL THEN b.volume END",'Revisar faixa atual e proposta inclusiva por categoria. Conferir os regulamentos antes de qualquer ajuste.')
],dict(categoria='b.categoria',faixa_atual='b.faixa::text',proposta='b.proposta',provas='b.provas',sem_nascimento='b.desconhecidos',id_evento='b.id_evento',todos_ids='b.eventos'),'resultados','b.categoria,b.faixa',intro='Reagrupa alertas de idade, não somar aos demais. Propostas apenas para rótulos simples, sujeitos à conferência. Não infere idade.')
emit('percursos','07 · Percursos, distâncias e maratonas',br+f""", percursos AS (
 SELECT p.id_evento,bool_or(p.tipo_corrida='rua' AND lower(trim(p.unidade_de_medida))='km' AND p.percurso_evento BETWEEN 42 AND 42.2) AS maratona,
   bool_or(coalesce(p.percurso_evento,0)<=0 OR (lower(trim(p.unidade_de_medida))='km' AND p.percurso_evento>1000)) AS revisar,
   string_agg(DISTINCT concat(p.percurso_evento,' ',p.unidade_de_medida),', ') AS distancias
 FROM public.tb_evento_corridas_percursos p JOIN eventos e USING(id_evento) GROUP BY p.id_evento
), dist AS (
 SELECT r.id_evento,r.percurso,count(*) AS total,
   count(*) FILTER(WHERE r.tempo_total>TIME '00:00:00' AND
     (extract(epoch FROM r.tempo_total)<r.percurso*120 OR extract(epoch FROM r.tempo_total)>r.percurso*1800)) AS ritmo
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 WHERE {valid} GROUP BY 1,2
), contagem AS (
 SELECT id_evento,sum(total) AS conclusoes,
   sum(total) FILTER(WHERE coalesce(percurso,0)<=0) AS sem_km,
   sum(total) FILTER(WHERE percurso BETWEEN 42 AND 42.2) AS maratonistas,
   sum(total) FILTER(WHERE percurso>=43) AS longa,
   sum(ritmo) FILTER(WHERE percurso BETWEEN 1 AND 42.2) AS ritmo,
   string_agg(coalesce(percurso::text,'?'),', ' ORDER BY percurso) AS resultados
 FROM dist GROUP BY id_evento
), base AS MATERIALIZED (
 SELECT e.*,e.id_evento AS chave,p.maratona,p.revisar,p.distancias,c.resultados,c.sem_km,c.ritmo,
        coalesce(c.conclusoes,0) AS conclusoes,coalesce(c.maratonistas,0) AS maratonistas,c.longa
 FROM eventos e LEFT JOIN percursos p USING(id_evento) LEFT JOIN contagem c USING(id_evento)
)""",[
 ('d01','Conclusões sem distância positiva',B,'b.sem_km>0','Revisar unidade e coluna da distância. O total do panorama permanece íntegro.'),
 ('d02','42–42,2 km de rua sem percurso correspondente',B,"b.tipo_corrida='rua' AND b.maratonistas>0 AND b.maratona IS NOT TRUE",'Confirmar rua individual, modalidade e homologação. Pode ser revezamento, trail ou erro de distância.'),
 ('d03','Percurso de maratona sem conclusões de 42 km',R,"b.tipo_corrida='rua' AND b.maratona AND b.maratonistas=0 AND b.ativo AND coalesce(lower(b.status_evento),'') NOT IN ('cancelado','adiado')",'Checar se houve 42 km, se o resultado foi carregado e se a distância foi lida corretamente.'),
 ('d04','Resultados de rua com 43 km ou mais',R,"b.tipo_corrida='rua' AND b.longa>0",'Validar unidade, ultramaratona e distância no regulamento.'),
 ('d05','Distância de cadastro nula, zerada ou acima de 1.000 km',R,'b.revisar','Conferir unidade e possíveis dígitos concatenados.'),
 ('d06','Ritmo extremo em 1 a 42,2 km de rua',R,"b.tipo_corrida='rua' AND b.ritmo>0",'Abaixo de 2 ou acima de 30 min/km. Investigar a prova, sem excluir automaticamente.'),
 ('d07','Resultados em prova sem percurso cadastrado',R,'b.conclusoes>0 AND b.distancias IS NULL','Comparar o cadastro com o regulamento e a classificação.')
],event_fields(cadastro='b.distancias',km_resultados='b.resultados',sem_km='b.sem_km',conclusoes_42='b.maratonistas',longas='b.longa',ritmo_extremo='b.ritmo'),intro='Em provas, impacto indica todas as conclusões do evento. O detalhe informa a quantidade afetada por distância. Conferir a seção de maratonas.')
emit('coleta','08 · Coleta, vínculos e duplicidades',br+totals+""", servicos AS (
 SELECT f.id_evento,count(DISTINCT f.id_fornecedor) AS cronos FROM public.tb_evento_corridas_fornecedores f
 WHERE f.id_fornecedor_tipo=2 GROUP BY f.id_evento
), processamento AS (
 SELECT DISTINCT ON (p.id_evento) p.id_evento,p.erro_execucao
 FROM public.tb_resultados_processa p JOIN eventos e USING(id_evento)
 ORDER BY p.id_evento,p.data_processamento_inicial DESC NULLS LAST,p.data_processamento_final DESC NULLS LAST,p.erro_execucao DESC NULLS LAST
), base AS MATERIALIZED (
 SELECT e.*,e.id_evento AS chave,coalesce(v.conclusoes,0) AS conclusoes,coalesce(v.brutos,0) AS coletados,
    p.erro_execucao,s.cronos,a.tipo_agregacao,
    e.ativo IS TRUE AND coalesce(lower(trim(e.status_evento)),'') NOT IN ('cancelado','adiado') AS previsto,
    count(*) OVER(PARTITION BY nullif(trim(e.url_resultado),'')) AS links,
    count(*) OVER(PARTITION BY e.id_agrega_evento) AS agregados,
    count(*) OVER(PARTITION BY e.data_final,upper(trim(e.estado)),upper(trim(e.cidade)),upper(trim(e.nome_evento))) AS repetidos
 FROM eventos e LEFT JOIN volumes v USING(id_evento)
 LEFT JOIN processamento p USING(id_evento) LEFT JOIN servicos s USING(id_evento)
 LEFT JOIN public.tb_agrega_eventos a ON a.id_agrega_evento=e.id_agrega_evento
)""",[
 ('v01','Mesmo nome, data, cidade e UF',R,'b.repetidos>1','Conferir IDs e se as edições são distintas. Não somar calendários duplicados.'),
 ('v02','Link de resultado compartilhado',R,"nullif(trim(b.url_resultado),'') IS NOT NULL AND trim(b.url_resultado)<>'https://www.tfsports.com.br/resultados/' AND b.links>1",'Comparar o destino e as distâncias. Um cronometrista pode usar o mesmo link para mais de uma prova.'),
 ('v03','Mais de uma edição no mesmo agrupador',R,"b.id_agrega_evento>0 AND coalesce(lower(b.tipo_agregacao),'')<>'circuito' AND b.agregados>1",'Conferir vínculos no Business. Não selecionar pares ambíguos.'),
 ('v04','Cancelada ou adiada com conclusões',R,"b.conclusoes>0 AND lower(trim(b.status_evento)) IN ('cancelado','adiado')",'Revisar data, status e origem da classificação.'),
 ('v05','Último processamento com erro',R,'b.erro_execucao','Revisar o último processamento e a completude antes de importar novamente.'),
 ('v06','Há coleta, mas nenhuma conclusão válida',R,'b.coletados>0 AND b.conclusoes=0','Checar homologação, status e se a coleta contém apenas inscritos.'),
 ('v07','Link disponível sem coleta',C,"b.previsto AND b.coletados=0 AND nullif(trim(b.url_resultado),'') IS NOT NULL",'Conferir a classificação e priorizar a coleta.'),
 ('v08','Sem coleta e sem link de resultado',C,"b.previsto AND b.coletados=0 AND nullif(trim(b.url_resultado),'') IS NULL",'Pesquisar a realização e a cronometragem. Não presumir que a prova aconteceu.'),
 ('v09','Vários fornecedores de cronometragem',R,'b.cronos>1','Confirmar o fornecedor correto antes de usar a classificação.'),
 ('v10','Resultado marcado como incompleto',R,'b.conclusoes>0 AND b.resultado_completo IS FALSE','Conferir no site oficial se há baterias ou distâncias pendentes.')
],event_fields(**geo,coletados='b.coletados',agrupador='b.id_agrega_evento',status='b.status_evento',cronos='b.cronos'),intro='Links comparados sem expor parâmetros. Fila sem coleta restrita aos ativos não cancelados nem adiados. Coleta bruta e conclusões são conjuntos distintos.')

save()
emit('integridade','09 · Integridade e repetição de resultados',br+f""", chegadas AS (
 SELECT r.id_evento,r.num_peito,r.percurso,r.tempo_total,r.sexo,count(*) AS n
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 WHERE {valid} GROUP BY 1,2,3,4,5
), revisao AS (
 SELECT id_evento,sum(n) AS conclusoes,
    sum(n-1) FILTER(WHERE num_peito>0 AND tempo_total>TIME '00:00:00' AND percurso>0 AND n>1) AS repeticoes
 FROM chegadas GROUP BY 1
), resumo AS (
 SELECT count(*) AS eventos,count(*) FILTER(WHERE r.conclusoes>0) AS com_conclusoes,coalesce(sum(r.conclusoes),0) AS total
 FROM eventos e LEFT JOIN revisao r USING(id_evento)
), base AS MATERIALIZED (
 SELECT e.id_evento AS chave,e.id_evento,e.nome_evento,e.data_final,r.conclusoes,r.repeticoes,
   false AS sem_base FROM eventos e JOIN revisao r USING(id_evento)
 UNION ALL
 SELECT -1,NULL,'Sem calendário ou resultados para o corte',NULL,total,0,true
 FROM resumo WHERE eventos=0 OR com_conclusoes=0 OR total=0
)""",[
 ('z01','Base vazia no período',B,'b.sem_base','Interromper e verificar a fonte de eventos e de resultados antes de interpretar qualquer zero.'),
 ('z02','Mesmo peito, percurso, tempo e sexo',R,'b.repeticoes>0','Conferir por prova se os resultados são repetidos ou de equipes. Não excluir pelo número de peito isolado.')
],event_fields(linhas_excedentes='b.repeticoes'),intro='Peito positivo, mesma distância e tempo válido. Somente quantidades por prova. Uma linha extra por repetição, sem identificar o corredor.')
save()
