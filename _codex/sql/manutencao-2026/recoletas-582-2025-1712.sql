-- Recoletas 2025. Atributos das seis fichas que afetam os quatro pares. Base anterior 691, controle 689.
-- As diferenças são assinadas. A lista em 32727 foi comparada com o CLAX da OnSports por peito, nome, sexo, distância e tempo.
-- Os campos de identificação de atletas não são retornados. SHA-256 do arquivo oficial, dos PDFs M/F de Guarantã e do regulamento de Castanhal.
WITH regra AS (
 SELECT column1 id_evento,column2 origem,column3 n,column4 f,column5 brutos,column6 delta,column7 df,column8 criterio,column9 fonte,column10 sha256
 FROM (VALUES
 (31772,31772,2621,976,2621,2621,976,'Vitória/ES. FL Eventos. Inclui 29 PCD. Sem os 294 adultos e 100 kids sem marca.','https://www.fleventosvix.com.br/resultados/#/corrida-do-soldado-confiauto','6423e7a9b4c41b0ded6c24fbd9343b046d751f78815c0d6af2a75d82f7cd0035'),
 (36387,36387,625,369,625,625,369,'Guarantã do Norte/MT. Listas por sexo incluem os dez do pódio ausentes das faixas. Idades em 31/12.','https://emmatogrosso.com.br/1a-corrida-portal-da-amazonia-reune-centenas-de-atletas-em-guaranta-do-norte/','bdb8dc7804aa59d85a886c295c8152dfd3aa83be305f775401f374ab5cb763ce / 4b5cd30595628defa9ff5de7c4d5e95da0efd259a7265637867778253534a95d'),
 (33980,33980,510,299,521,-11,-9,'Vilhena/RO. Transferência dos 521 IDs com tempo. Excluir 7 DSQ e 4 DNS.','https://resultados.racetag.com.br/agitoesportes/data/1BU2IL9/results.json','9b0b497df970b086e781cf1bf44cfd159083bcd3496fd33be58ebb84fe92e545'),
 (26435,26435,1733,902,2060,0,0,'Campinas II/SP. A lista válida da Sportcrono confirma as chegadas da ficha 26435.','https://resultados.sportcrono.com.br/resultados/2025/out/LIVE%20XP%20RUN%20-%20CAMPINAS%20-%20OUTUBRO%202025.clax','f18835bf5319e45320a28cae18289b32e3ed0db424d040255c6392a7aa959829'),
 (32478,32727,404,156,482,2,1,'Tubarão/SC. Usar a lista de 404 da OnSports por correspondência integral. As 402 originais estão incluídas. Um peito mudou. Correção só no estudo.','https://www.onsportsoficial.com.br/resultados/evento/2025/CORRIDA-DO-SOLDADO-2025/CORRIDA-DO-SOLDADO-2025.clax','abd6cd6d99460329d386e85021733152fcee1223c72b98b47fe6e068567700b9'),
 (32727,32727,0,0,0,0,0,'Castanhal/PA. Aguardar lista oficial de 10 km. O arquivo da ficha é de Tubarão. Não contar duas vezes.','https://esportecorrida.com.br/v3/resultado_.php?evt=1816','7813dcbf5f38606eb059395d5c0b5d1f544eb0a63c43e50f1fa2b867f1913c28')
 ) t
), lista AS MATERIALIZED (
 SELECT r.id_evento,r.percurso,r.sexo,r.status_final,r.homologado AND r.concluinte AND r.status_final=0 AS ok
 FROM public.tb_resultados r WHERE r.id_evento IN (31772,36387,33980,26435,32478,32727)
), volumes AS (
 SELECT id_evento,count(*) AS b,count(*) FILTER(WHERE ok) AS n,count(*) FILTER(WHERE ok AND sexo='F') AS f,
 count(*) FILTER(WHERE status_final=2) AS dsq,count(*) FILTER(WHERE status_final=3) AS dns FROM lista GROUP BY 1
), dist AS (
 SELECT id_evento,jsonb_agg(jsonb_build_object('percurso',percurso,'concluintes',concluintes) ORDER BY percurso) AS percursos
 FROM (SELECT id_evento,percurso,count(*) AS concluintes FROM lista WHERE ok GROUP BY 1,2) y GROUP BY 1
)
SELECT e.data_final AS dia,t.id_evento,e.nome_evento,e.cidade,e.estado,t.origem,t.n AS concluintes,t.f AS mulheres,t.brutos,
 CASE WHEN t.n=0 THEN NULL ELSE d.percursos END AS percursos,
 t.delta AS acrescimo,t.df AS acrescimo_feminino,CASE WHEN t.id_evento IN(31772,36387) THEN 1 ELSE 0 END AS nova_coleta,
 t.criterio,t.fonte,t.sha256,
 (e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2025-08-24' AND DATE '2025-11-22'
 AND CASE WHEN t.id_evento=32727 THEN z.n=404 AND z.b=482 AND z.f=156 ELSE z.n=t.n AND z.b=t.brutos AND z.f=t.f END
 AND (t.id_evento<>33980 OR(z.dsq=7 AND z.dns=4)) AND (t.id_evento<>32478 OR (a.n=402 AND a.f=155))) AS confere
FROM regra t JOIN public.tb_evento_corridas e USING(id_evento) JOIN volumes z ON z.id_evento=t.origem
 JOIN volumes a ON a.id_evento=t.id_evento JOIN dist d ON d.id_evento=t.origem ORDER BY t.id_evento
