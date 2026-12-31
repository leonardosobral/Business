-- 27/12 · Conferência de municípios antes do fechamento anual
-- Sugestões sem escrita. O estado "conferir cadastro" exige uma nova leitura da ficha e da fonte.
-- O impacto é o da edição 889. A origem inclui o dia 27/12. Não somar os dois números.
WITH fila(id_evento,alvo,criterio,fonte) AS (
 VALUES
 (60511,5486,'ID e UF já conferem',NULL::text),
 (60526,4223,'ID e UF já conferem',NULL),
 (37762,5247,'ID e UF já conferem',NULL),
 (60530,3084,'ID e UF já conferem',NULL),
 (60516,3193,'ID e UF já conferem',NULL),
 (51578,2968,'Inscrição. Conferir endereço da largada','https://www.ticketsports.com.br/e/+MARECHAL+FLORIANO+NIGHT+RUN-88968'),
 (51036,2763,'Praça de Santana do Riacho. Revisar também o tipo rua ou trilha','https://www.serradocipo.tur.br/agenda/3-circuito-de-corrida-santana-do-riacho-2026'),
 (60514,5570,'Mosqueiro é distrito de Belém. Conferir a largada no regulamento','https://www.chipamazonia.com.br/evento/2026/corrida-de-rua/corrida-da-pesca-jm'),
 (49707,1660,'Catolés pertence ao município de Abaíra','https://www.races.com.br/catoles-runners2'),
 (60502,3657,'Regulamento. São Miguel Paulista é distrito da capital','https://eventiabr.com.br/api/uploads/regulamentos/243/proprio-1796492328172-1b47c9173e78.pdf'),
 (49704,3551,'Nome da prova misturado à cidade','https://topinscricoes.com.br/produto/1a-corrida-x-treme-run-natal-fantasy-2026-potim-sp/'),
 (48861,4727,'Atlântida Sul. Validar com a organização antes de aplicar','https://calendario.runnersbrasil.com/rc_event/corrida-e-caminhada-da-virada-atlantida-sul/'),
 (51031,785,'A inscrição indica Ereré no Ceará, apesar da UF PB na ficha','https://correparaiba.com.br/1-corrida-erere-runners'),
 (59317,2479,'Remover o prefixo DE ao conferir a cidade. Rever os 5 km','https://extremecorridas.net.br/evento/corrida-rustica-de-joaima-mg-2026/'),
 (50840,3390,'A inscrição aponta Lagoinha/SP. Rever a UF DO e a data','https://topinscricoes.com.br/produto/circuito-lagoinhense-de-eco-corridas-2026-3-etapa-aldeia-outro-mundo/'),
 (60555,NULL,'Alpha Run. Sem evidência suficiente de município ou realização','https://www.metasportoficial.com.br/eventos/alpha-run-2026')
), impacto AS (
 SELECT (x->>'id_evento')::int AS id_evento, (x->>'sem_localidade')::int AS afetadas
 FROM estudo.notebook_runs n CROSS JOIN jsonb_array_elements(n.result->'rows') x
 WHERE n.id=857 AND n.cell_id=575 AND n.status='ok' AND n.frozen AND NOT n.truncated AND n.row_count=19
), fonte_atual AS (
 SELECT f.id_evento,count(*) FILTER(WHERE r.status_final=0 AND r.homologado AND r.concluinte) AS conclusoes
 FROM fila f LEFT JOIN public.tb_resultados r USING(id_evento) GROUP BY 1
)
SELECT f.id_evento,e.nome_evento,e.data_final,e.cidade,e.estado,e.id_localidade,
 coalesce(i.afetadas,0) AS sem_chave_na_889, a.conclusoes AS conclusoes_na_ficha,
 b.nome_cidade AS municipio_bi,b.estado AS uf_bi,f.alvo AS id_proposto,c.cod_cidade AS codigo_ibge,
 CASE WHEN e.ativo IS NOT TRUE THEN 'conferir atividade'
      WHEN f.alvo IS NULL THEN 'sem município comprovado'
      WHEN b.id_localidade IS NULL OR c.id_localidade IS NULL OR c.uf IS DISTINCT FROM b.estado
           OR c.nome_cidade IS DISTINCT FROM b.nome_cidade THEN 'rever dimensões'
      WHEN e.id_localidade=f.alvo AND e.estado=b.estado AND upper(e.cidade)=upper(b.nome_cidade) AND
           coalesce(nullif(e.cod_cidade,0),c.cod_cidade)=c.cod_cidade THEN 'cadastro alinhado'
      WHEN e.id_localidade=f.alvo AND e.estado=b.estado AND upper(e.cidade)<>upper(b.nome_cidade) THEN 'rever grafia'
      ELSE 'conferir cadastro' END AS situacao, f.criterio,f.fonte
FROM fila f LEFT JOIN public.tb_evento_corridas e USING(id_evento)
LEFT JOIN impacto i USING(id_evento) JOIN fonte_atual a USING(id_evento)
LEFT JOIN public.tb_cidades c ON c.id_localidade=f.alvo
LEFT JOIN public.tbbi_dim_localidade b ON b.id_localidade=f.alvo AND b.nome_pais='Brasil'
WHERE (SELECT sum(afetadas) FROM impacto)=7878
ORDER BY sem_chave_na_889 DESC,f.id_evento
