-- Quatro pendências do controle 715. Conferência de 17/12/2026. Um par tem duas etapas presenciais.
-- Só no comparativo interno. A classificação é desconhecida nas cinco fichas, sem imputar zero concluintes.
-- SHA-256 da evidência complementar ou, para Barreiras, do anúncio histórico da própria COJAB.
-- A coluna confere valida o cadastro e a ausência de coleta, não a disponibilidade de classificação.
WITH decisoes AS (
 SELECT column1 AS par,column2 AS id_evento,column3 AS prova,column4::date AS dia,column5 AS situacao,column6 AS criterio,
 column7 AS fonte,column8 AS evidencia,column9 AS sha256 FROM (VALUES
 (136,27579,'Janeiro Branco · Barreiras/BA','2025-01-26','Evento não competitivo','A COJAB divulgou um evento sem competição. O link SportBRO 574 é de Uberlândia. Manter o cadastro baiano sem somar resultados mineiros.','https://web.archive.org/web/20250808132245id_/https://www.corre77.com.br/evento/corridajaneirobranco','https://sportbro.com.br/v3/detalhado.php?id=574','c3577eb23725e62f4191ffa89154f61b8dc4bff11a2eecae4b63e3851ff2504f'),
 (122,29104,'Maio Amarelo · Indaial/SC','2025-05-17','Aguardando os 5 km','A KW informa resultado em breve. Os resumos de 3 e 6 km são de São Leopoldo 30526. Solicitar os 5 km à KW e manter fora as 222 conclusões de outra prova.','https://www.kweventosesportivos.com.br/evento/corrida-noturna-maio-amarelo-indaial-2025','https://www.focoradical.com.br/prova/20250517-corrida-noturna-maio-amarelo-indaial-2025-indaial-2764','d63fab1ac627f349cb5adf3fe04e66483982451ad8528bd6623680fc02a4c466'),
 (100,31692,'Park Lagos · Cabo Frio/RJ','2025-08-03','Aguardando os 5 e 16 km','A página da Mais Crono confirma a segunda etapa. O arquivo de classificação está indisponível. Solicitar o arquivo de agosto, sem usar a lista de dezembro.','https://maiscrono.com.br/?resultados=circuito-park-lagos-track-field-experience','https://banlek.com/album/12f85a-circuito-park-lagos-2025-2-etapa','37743c98c8b40b986fab1524ace7b06a41c834ca2390c7c450d0cd665de0b457'),
 (77,33615,'Forças da Natureza · Água · São Paulo/SP','2025-08-24','Presencial em agosto','Reintegrar a ficha de Água em agosto. O resgate da medalha virtual em setembro não conta outra vez. Consultar o organizador sobre eventual cronometragem.','https://www.sympla.com.br/evento/circuito-forcas-da-natureza-etapa-agua/2916630','https://fotop.com.br/eventos/corrida-dos-elementos-etapa-agua/e/163890','eca439684bbf2f5a20148d97aedc4e8741860950cf778fb38be9b05c4aeced50'),
 (77,34622,'Forças da Natureza · Terra · São Paulo/SP','2025-09-28','Presencial em setembro','Manter Terra em setembro. A oferta de corrida ou caminhada de 3 ou 5 km não fornece a contagem de concluintes. Consultar o organizador sobre eventual cronometragem.','https://www.sympla.com.br/evento/circuito-forcas-da-natureza-etapa-terra/3070224','https://fotop.com.br/eventos/circuito-forcas-da-natureza-etapa-terra-3k-e-5k/e/195268','048f6bff9673f24744b2c20053ec250dfe007eadafc91ee33b8829c5d80c0dec')) z
), anterior AS (
 SELECT (x->>'pos')::int AS par,(x->>'a')::int AS a,(x->>'b')::int AS b,(x->>'checkins')::int AS presencas
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=715 AND c.id=585 AND c.version=1 AND r.cell_version=c.version AND c.notebook_id=70 AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=15 AND x->>'confere'='true'
), resumo AS (
 SELECT id_evento,sum(concluintes) FILTER(WHERE sexo IS NULL AND percurso=3) AS tres,
 sum(concluintes) FILTER(WHERE sexo IS NULL AND percurso=6) AS seis
 FROM public.tb_resultados_resumo_2025 WHERE id_evento IN (29104,30526) GROUP BY id_evento
), correcoes AS (
 SELECT d.*,a.a,a.b,a.presencas,(d.id_evento=33615)::int AS novos_cadastros,e.data_final AS data_na_base,
 (SELECT count(*) FROM public.tb_evento_corridas_checkin t WHERE t.id_evento IN(a.a,a.b)) AS checkins,
 (SELECT count(*) FROM public.tb_resultados t WHERE t.id_evento IN(a.a,a.b)) AS linhas
 FROM decisoes d JOIN anterior a USING(par) JOIN estudo.edicoes_2025_2026_20261217 e USING(id_evento)
 WHERE e.ativo AND e.na_janela AND e.ano=2025 AND e.registros_coletados=0
)
SELECT x.par,x.id_evento,x.prova,x.situacao,x.dia,x.data_na_base,x.novos_cadastros,x.criterio,x.fonte,x.evidencia,x.sha256,
 x.a,x.b,x.checkins,x.linhas,(x.id_evento IN(x.a,x.b) AND x.linhas=0 AND x.presencas=x.checkins AND e.ativo AND e.pais='BR'
 AND e.data_final=x.data_na_base AND x.data_na_base=CASE WHEN x.id_evento=33615 THEN DATE '2025-09-28' ELSE x.dia END
 AND (x.id_evento<>29104 OR (SELECT count(*) FROM resumo WHERE tres=125 AND seis=97)=2)
 AND (x.id_evento<>33615 OR NOT EXISTS(SELECT 1 FROM public.tb_evento_corridas w
 WHERE w.ativo AND w.estado='SP' AND w.data_final=x.dia AND w.id_evento<>33615
 AND upper(w.cidade) IN('SÃO PAULO','SAO PAULO') AND w.nome_evento ~* 'FOR.AS DA NATUREZA|CORRIDA DOS ELEMENTOS|ETAPA .GUA'))) AS confere
 FROM correcoes x JOIN public.tb_evento_corridas e USING(id_evento) ORDER BY x.dia,x.id_evento
