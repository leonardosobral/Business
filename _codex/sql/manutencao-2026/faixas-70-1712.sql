-- 17/12/2026 · Conferir 70 faixas infantis depois do reprocessamento das provas 50222 e 50233
-- A primeira cifra é o código de categoria, não é a idade. A fonte UCRSM explicita a faixa em anos.
-- O limite direito é exclusivo. Excluir rótulos sem idade explícita. Uma diferença exige revisar a fonte.
-- Alegria https://www.ucrsm.com.br/28112028resultadodealegria.htm
-- Sete de Setembro https://www.ucrsm.com.br/26092026resultadodesetedesetembro.pdf (páginas 9 a 11)
WITH regras(id_evento,categoria,anterior,nova,quantidade) AS (VALUES (50222,'3 - 6 a 9 anos','[3,6)','[6,10)',10),
(50222,'4 - 10 a 12 anos','[4,10)','[10,13)',6),
(50222,'5 - 13 a 15 anos','[5,13)','[13,16)',6),
(50222,'6 - 6 a 9 anos','empty','[6,10)',10),
(50222,'7 - 10 a 12 anos','[7,10)','[10,13)',2),
(50222,'8 - 13 a 15 anos','[8,13)','[13,16)',5),
(50233,'1 - 0 a 5 anos',NULL,'[0,6)',4),
(50233,'2 - 0 a 5 anos',NULL,'[0,6)',3),
(50233,'3 - 6 a 9 anos','[3,6)','[6,10)',6),
(50233,'4 - 10 a 12 anos','[4,10)','[10,13)',2),
(50233,'5 - 13 a 15 anos','[5,13)','[13,16)',1),
(50233,'6 - 6 a 9 anos','empty','[6,10)',10),
(50233,'7 - 10 a 12 anos','[7,10)','[10,13)',4),
(50233,'8 - 13 a 15 anos','[8,13)','[13,16)',1)), eventos AS (
SELECT e.id_evento,e.data_final FROM public.tb_evento_corridas e
WHERE e.pais='BR' AND e.ativo IS TRUE AND ((e.id_evento=50222 AND e.data_final=DATE '2026-11-28') OR (e.id_evento=50233 AND e.data_final=DATE '2026-09-26'))
) , contagem AS (
 SELECT g.id_evento,g.categoria,g.anterior,g.nova,g.quantidade AS previsto,count(r.id_resultado) AS presentes,
 count(r.id_resultado) FILTER (WHERE r.idade_range=g.nova::int4range) AS corretas,
 count(r.id_resultado) FILTER (WHERE r.idade_range IS NOT DISTINCT FROM g.anterior::int4range) AS na_faixa_antiga,
 public.extrair_faixa_etaria(g.categoria)::int4range=g.nova::int4range AS funcao_ok
 FROM regras g LEFT JOIN eventos e ON g.id_evento=e.id_evento
 LEFT JOIN public.tb_resultados r ON r.id_evento=e.id_evento AND trim(r.nome_categoria)=g.categoria AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.status_final=0
 GROUP BY 1,2,3,4,5
)
SELECT id_evento,categoria,coalesce(anterior,'sem faixa') AS antes,nova AS esperada,previsto,presentes,corretas,na_faixa_antiga,
 CASE WHEN corretas=previsto AND presentes=previsto AND funcao_ok THEN 'OK' ELSE 'Rever' END AS situacao
FROM contagem ORDER BY id_evento,categoria
