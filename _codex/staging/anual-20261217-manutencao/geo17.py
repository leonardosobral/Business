from complementos import *
# ID do evento, localidade candidata, motivo, documentação pública quando disponível.
dados=[
 (51087,5486,'Taguatinga é região administrativa. Usar Brasília somente para agregação municipal no BI.','https://www.sinj.df.gov.br/sinj/Diario/2c41cdc7-9c94-3f9a-ba67-c857aae7df69/DODF%20221%2001-12-2026%20INTEGRA.pdf#page=3'),
 (48881,912,'Assú consta como Açu no BI. Manter a grafia oficial na origem. Chave IBGE 2400208.','https://www.ibge.gov.br/cidades-e-estados/rn/assu.html'),
 (49778,912,'Assú consta como Açu no BI. Manter a grafia oficial na origem. Chave IBGE 2400208.','https://www.ibge.gov.br/cidades-e-estados/rn/assu.html'),
 (50792,4165,'Piçarras. Regulamento aponta o Parque Linear do Itacolomi.','https://vemcorrer.com/evento/download-regulamento?id=887'),
 (49230,5148,'Remover símbolo inicial ao comparar o nome. UF e grafia normalizada coincidem.',''),
 (46644,1491,'Boca da Mata na classificação e na galeria. Confirmar com a organização.','https://www.adventuremag.com.br/resultados/10591/trail-run-paradise-5-etapa-2026/12-km/masculino'),
 (50950,5201,'GO na ficha. Outra agenda aponta MG. Confirmar o regulamento antes de atribuir.','https://biib.run/race/campestre-fire-run-campestre-de-goias-brasil-a3'),
 (59312,5183,'Nome abreviado. Inscrição confirma Bela Vista de Goiás em 13/12.','https://sporttimer.com.br/site/eventosel.php?ev=2732'),
 (50423,3534,'Pirapó na ficha. Largada na Praça Elza Husek em Pirapozinho.','https://www.corridasbr.com.br/SP/mostracorrida.asp?escolha=56380'),
 (50140,3983,'Possível cópia de 44174. Conferir a execução 499 antes de definir o município.','https://feraesportes.com.br/evento/2-corrida-pace-poeira'),
 (46698,None,'Local pendente na inscrição. Confirmar largada da etapa Tubarão.','https://www.realtiming.com.br/evento-realizado/3aputrail-2026'),
 (49383,4929,'Atlântida em Xangri-lá. Conferir largada.','https://mevou.com.br/events/rustica-mulheres-em-movimento-xangri-la-1790684620772x413822469338562600'),
 (50369,1758,'Conferir preposição de e da no cadastro.',''),
 (47565,None,'Boa Esperança do Norte. IBGE 5101837 ausente no cadastro consultado. Atualizar dimensões.','https://www.ibge.gov.br/explica/codigos-dos-municipios.php'),
 (45853,1556,'Pilar consta na inscrição da etapa 6 de 29/11.','https://www.realtiming.com.br/evento-realizado/paradise_etapa6-2026'),
 (47128,None,'Possível prova na Venezuela. Confirmar a largada em Santa Elena de Uairén antes de rever o país.','https://clicksport.fotto.com.br/en/clicksport1'),
 (49876,4462,'Conferir preposição do e de no cadastro.',''),
 (51241,2092,'Cavacos consta em Alterosa. Validar endereço da largada.','https://safercorridas.com.br/prova/1-corrida-cavacos-run-2026-12-06'),
 (59557,2564,'Monte Alegre abreviado. Conferir sede do Clube Campestre do Buriti.','https://safercorridas.com.br/prova/corrida-da-saude-2026-12-06'),
 (51952,5010,'Remover sufixo MS ao comparar a cidade.',''),
 (51116,None,'Alphaville abrange dois municípios. Confirmar condomínio e portaria da largada.','https://ravelisports.com.br/evento/new-ville-run-2026'),
 (51179,1906,'Praia do Forte. Conferir se a partida ocorreu no município de Mata de São João.',''),
 (51239,2834,'A grafia da dimensão é São Tomé das Letras. Conferir o código IBGE.',''),
 (50861,1129,'Remover o prefixo Prefeitura Municipal de ao comparar a cidade.',''),
 (51177,None,'Alphaville abrange dois municípios. Confirmar portaria da largada do residencial 6.',''),
 (50938,5185,'Bom Jesus de GO. Validar nome completo da cidade.','')]
def sqlgeo():
 orig={x['id_evento']:x for x in read('pendentes')['geo']}
 assert len(orig)==len(dados)==26 and set(orig)=={r[0] for r in dados}
 def lit(v):
  if v is None:return 'NULL'
  if isinstance(v,int):return str(v)
  return "'"+v.replace("'","''")+"'"
 values=',\n '.join('('+','.join(map(lit,row))+')' for row in dados)
 return """-- 17/12 · Revisão G03 · localidade das 26 provas com conclusões da execução 486
-- Ação sugerida e possíveis chaves municipais para o estudo. Não alterar o cadastro automaticamente.
-- Exigir a mesma UF, o mesmo ID e o código IBGE na dimensão e no cadastro. Confirmar a largada.
-- 47128 · checar o país. 50140 · verificar duplicidade antes de corrigir cidade. 47565 · falta o município na dimensão.
WITH fila AS MATERIALIZED (
 SELECT (it->>'id_evento')::int AS evento,it->>'prova' AS prova,it->>'cidade' AS cidade,it->>'uf' AS uf,
        (it->>'conclusoes')::int AS n,(it->>'data')::date AS dia
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x CROSS JOIN jsonb_array_elements(x->'itens') it
 WHERE r.id=486 AND r.cell_id=470 AND r.frozen AND r.status='ok' AND NOT r.truncated
 AND c.version=r.cell_version AND r.sql_text=trim(c.content) AND NOT c.archived AND x->>'codigo'='g03'
), pistas AS (
 SELECT column1 AS evento,column2 AS candidato,column3 AS acao,column4 AS fonte FROM (VALUES
 """+values+"""
 ) AS v
), cruzamento AS (
 SELECT f.*,p.candidato,p.acao,p.fonte,e.url_resultado,
 CASE WHEN e.ativo IS NOT TRUE OR (e.nome_evento,e.cidade,e.estado,e.data_final,e.pais) IS DISTINCT FROM
 (f.prova,f.cidade,f.uf,f.dia,'BR'::text) OR e.id_localidade IS NOT NULL OR e.cod_cidade IS NOT NULL
 THEN 'Revisar ficha alterada'
 WHEN p.candidato IS NULL THEN 'Investigar sem vínculo'
 WHEN b.id_localidade IS NULL OR m.id_localidade IS NULL OR m.cod_cidade IS NULL THEN 'Conferir dimensão'
 WHEN f.evento=50140 THEN 'Revisar duplicidade'
 ELSE 'Candidato para revisão' END AS situacao,
 b.nome_cidade AS municipio_bi,m.cod_cidade AS ibge
 FROM fila f LEFT JOIN pistas p USING(evento)
 LEFT JOIN public.tb_evento_corridas e ON e.id_evento=f.evento
 LEFT JOIN public.tbbi_dim_localidade b ON b.id_localidade=p.candidato AND b.estado=f.uf AND b.nome_pais='Brasil'
 LEFT JOIN public.tb_cidades m ON m.id_localidade=b.id_localidade AND m.uf=f.uf AND m.nome_cidade=b.nome_cidade
)
SELECT evento,prova,dia,cidade,uf,n AS conclusoes,situacao,municipio_bi,candidato,ibge,acao,nullif(fonte,'') AS fonte,url_resultado
FROM cruzamento ORDER BY n DESC,evento"""
if __name__=='__main__':
 s=sqlgeo();write('detalhar-g03.sql',s)
 adicionar('detalhar-g03',470,'Municípios sem correspondência','26 provas. A sugestão só orienta a conferência. Há uma possível cópia, uma prova que exige verificar o país e uma cidade ausente no BI.',"""
 n=0;lista=0;nc=0;
 for(x in rows){
   n+=x.conclusoes;
   if(x.situacao=='Candidato para revisão'){lista++;nc+=x.conclusoes;}
   if(x.situacao=='Revisar ficha alterada'||x.situacao=='Conferir dimensão')throw(message='Rever a origem da sugestão.');
 }
 if(arrayLen(rows)!=26||n!=7629||lista!=20)throw(message='Rever o levantamento.');
 metrics['impacto']=n;metrics['candidatos']=lista;metrics['impacto_candidatos']=nc;
 """)
