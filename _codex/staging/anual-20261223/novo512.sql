-- 23/12/2026 · Corte anual até 22/12 · Revisão das categorias 0015
-- Manutenção de 23/12 · Classificações sem informação de idade utilizável.
-- Quatro provas publicaram idade zero. Na WSNET o regulamento define mínimo de 18 anos.
-- Fonte da WSNET https://www.sympla.com.br/evento/wsnet-run-solidario-1-edicao/3358362
-- Revisar a diferença de cobertura da PX Run (129 no site) e da WSNET (359 no site).
-- Não remover conclusões. Uma nova carga com outros totais requer nova revisão.
-- Pesquisa todos os eventos ativos. Abrange também categorias já reprocessadas.
-- Evidência conferida por evento e data. Não deduz idade de um código isolado.
-- Sem alteração da origem. Somente contagens, por edição, em ordem de prioridade.
WITH janela AS (
 SELECT DATE '2026-01-01' AS inicio, DATE '2026-12-22' AS corte
), fontes(evento,dia,site,homens,mulheres) AS (
 VALUES (46804,DATE '2026-08-23','https://esportecorrida.com.br/v3/resultado_.php?evt=2715',802,260),
        (40541,DATE '2026-03-29','https://esportecorrida.com.br/v3/resultado_.php?evt=2391',69,379),
        (43491,DATE '2026-06-04','https://esportecorrida.com.br/v3/resultado_.php?evt=2549',74,50),
        (47602,DATE '2026-09-13','https://www.cronotag.com.br/v2/resultados_.php?a=1779',80,37),
        (41495,DATE '2026-05-24','https://globalcronometragem.com.br/evento.php?slug=1%C2%B0+Corrida+Wsnet++Run+2026',164,193)
), provas AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.data_final,e.estado,e.url_resultado,
        count(*) AS conclusoes,count(r.data_nascimento) AS nascimentos,count(*) FILTER(WHERE (btrim(r.nome_categoria) IN ('M0015','F0015'))) AS marcados,
        count(*) FILTER(WHERE (btrim(r.nome_categoria) IN ('M0015','F0015')) AND (r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120) IS NOT TRUE) AS sem_nascimento,
        count(*) FILTER(WHERE (btrim(r.nome_categoria) IN ('M0015','F0015')) AND (r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120) AND (2026-extract(year FROM r.data_nascimento))>15) AS acima_de_15,
        count(*) FILTER(WHERE (btrim(r.nome_categoria) IN ('M0015','F0015')) AND r.idade_range=int4range(0,15,'[)')) AS limite_antigo,
        count(*) FILTER(WHERE btrim(r.nome_categoria)='M0015' AND r.sexo='M') AS homens,
        count(*) FILTER(WHERE btrim(r.nome_categoria)='F0015' AND r.sexo='F') AS mulheres
 FROM public.tb_evento_corridas e JOIN public.tb_resultados r USING(id_evento)
 CROSS JOIN janela j
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final BETWEEN j.inicio AND j.corte
   AND r.status_final=0 AND r.concluinte IS TRUE AND r.homologado IS TRUE
 GROUP BY 1,2,3,4,5
 HAVING count(*) FILTER(WHERE (btrim(r.nome_categoria) IN ('M0015','F0015')))>0
), filas AS (
 SELECT p.*, f.site AS referencia,
 CASE WHEN f.evento IS NOT NULL AND f.dia=p.data_final AND p.url_resultado=f.site
         AND p.homens=f.homens AND p.mulheres=f.mulheres
         AND p.conclusoes=p.sem_nascimento AND p.conclusoes=p.homens+p.mulheres
      AND p.nascimentos=0
      THEN CASE WHEN p.id_evento=41495 THEN 'Idade desconhecida · categoria incompatível com o regulamento'
                ELSE 'Idade desconhecida · idade zero na classificação' END
      WHEN f.evento IS NOT NULL THEN 'Revalidar fonte ou carga alterada'
      WHEN p.conclusoes=p.sem_nascimento THEN 'Prova inteira sem outra categoria nem nascimento'
      WHEN p.acima_de_15>0 THEN 'Há idade acima de 15. Conferir cada percurso'
      ELSE 'Uso parcial. Conferir categorias juvenis e regulamento' END AS situacao
 FROM provas p LEFT JOIN fontes f ON f.evento=p.id_evento
), ordenada AS (
 SELECT *,row_number() OVER (PARTITION BY situacao ORDER BY sem_nascimento DESC,marcados DESC,id_evento) AS pos FROM filas
)
SELECT situacao,1+(pos-1)/50 AS lote,count(*) AS provas,sum(marcados) AS marcados,
       sum(sem_nascimento) AS sem_nascimento,sum(limite_antigo) AS limite_antigo,
       jsonb_agg(jsonb_build_object('id_evento',id_evento,'prova',nome_evento,'uf',estado,'data',data_final,
          'conclusoes',conclusoes,'marcados',marcados,'sem_nascimento',sem_nascimento,'acima_de_15',acima_de_15,
          'limite_antigo',limite_antigo,'referencia',referencia) ORDER BY pos) AS itens
FROM ordenada GROUP BY situacao,1+(pos-1)/50 ORDER BY situacao,lote