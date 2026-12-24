-- Revisão dos 15 pares prioritários • fila 626 • 17/12/2026
-- Ligar número de peito único apenas dentro do mesmo par. Não divulgar identificadores de atletas.
WITH p(a,b) AS (VALUES (37822,41926),(48761,59022),(42669,45257),(42016,42743),(59929,59930),(37693,43077),(38242,41240),(45048,48026),(41711,48358),(50279,59039),(42152,43754),(39469,41756),(37816,42036),(43303,59639),(39334,59638)), mapa AS MATERIALIZED (
 SELECT a,b,a AS id FROM p UNION ALL SELECT a,b,b FROM p
), op AS MATERIALIZED (
 SELECT r.id_resultado,r.id_evento AS id,r.num_peito AS peito,upper(trim(r.nome)) AS nome, r.percurso km,r.sexo,r.tempo_total AS t,r.tempo_bruto AS bruto,
 r.status_final AS situacao,r.concluinte IS TRUE AND r.homologado IS TRUE AND r.status_final=0 AS final,
 r.pcd,r.idade_range AS faixa,r.nome_categoria AS cat,r.data_nascimento AS nascido,r.modalidade,r.id_usuario AS conta,
 r.hora_largada AS inicio
 FROM public.tb_resultados r WHERE r.id_evento IN (37822,41926,48761,59022,42669,45257,42016,42743,59929,59930,37693,43077,38242,41240,45048,48026,41711,48358,50279,59039,42152,43754,39469,41756,37816,42036,43303,59639,39334,59638)
), fat AS MATERIALIZED (
 SELECT id_resultado,id_evento AS id,tempo_total,percurso,sexo,idade_range,pcd,id_usuario FROM estudo.fat_perfil_br_2026_20261217 WHERE id_evento IN (37822,41926,48761,59022,42669,45257,42016,42743,59929,59930,37693,43077,38242,41240,45048,48026,41711,48358,50279,59039,42152,43754,39469,41756,37816,42036,43303,59639,39334,59638)
), av AS MATERIALIZED (
 SELECT o.*,m.a,m.b,f.id_resultado IS NOT NULL AS inclui,
 o.final=(f.id_resultado IS NOT NULL) AND (NOT o.final OR
 (o.t=f.tempo_total AND o.km=f.percurso AND o.sexo=f.sexo AND nullif(o.conta,0) IS NOT DISTINCT FROM nullif(f.id_usuario,0))) AS confere
 FROM op o JOIN mapa m USING(id) LEFT JOIN fat f USING(id_resultado,id)
), ini AS (
 SELECT a,b,peito,count(*) filter(where id=a) AS na,count(*) filter(where id=b) AS nb,
 min(id_resultado) filter(where id=a) AS xa,min(id_resultado) filter(where id=b) AS xb
 FROM av WHERE nullif(trim(peito::text),'') IS NOT NULL GROUP BY a,b,peito
), casados AS MATERIALIZED (
 SELECT i.a,i.b,x.final fa,y.final fb,x.nome=y.nome nome,x.km=y.km km,x.sexo=y.sexo sexo,x.t=y.t tempo,
 abs(extract(epoch FROM x.t-y.t)) dif,x.bruto=y.bruto bruto,x.t=y.bruto OR y.t=x.bruto troca,
 x.nascido IS DISTINCT FROM y.nascido nasc,x.faixa IS DISTINCT FROM y.faixa faixa,x.pcd IS DISTINCT FROM y.pcd pcd,
 x.conta>0 AND y.conta>0 AND x.conta<>y.conta conflito,x.conta>0 AND y.conta>0 AND x.conta=y.conta mesmos,
 x.t tx, y.t ty, x.km xa,y.km xb,x.situacao sa,y.situacao sb,x.sexo sx,y.sexo sy
 FROM ini i JOIN av x ON i.xa=x.id_resultado JOIN av y ON i.xb=y.id_resultado WHERE na=1 AND nb=1
), escolha(a,b,principal,reserva,dia,n1,n2,expurgos,esperado,fem,pareados,proximos,fonte,criterio) AS (
 VALUES (37822,41926,41926,37822,'2026-05-09',11460,5677,0,11460,6190,5676,5676,'https://www.o2corre.com.br/resultado/40062/','Coleta parcial de 5.677. A O2 tem 11.460 classificados na versão completa.'),
 (48761,59022,59022,48761,'2026-11-29',5588,5583,1,5587,3097,5580,5578,'https://resultados.racetag.com.br/trcrono/data/SLY1A6/results.json','Uma linha repetida nos 21,097 km pertence aos 10 km. Conferidos distância, peito e tempo na RaceTag.'),
 (42669,45257,42669,45257,'2026-07-19',4774,4774,0,4774,2491,4774,4772,'https://www.o2corre.com.br/resultado/40189/','Mesmo total confirmado na O2. 2.996 nos 5 km e 1.778 nos 10 km.'),
 (42016,42743,42743,42016,'2026-05-31',4223,4223,0,4223,2328,4223,4220,'https://www.o2corre.com.br/resultado/40196/','O2 confirma três tempos líquidos e uma correção de sexo.'),
 (59929,59930,59930,59929,'2026-12-13',1432,1437,0,1432,761,1432,1432,'https://resultados.racetag.com.br/mycrono/data/H8Q4B6/results.json','Classificação extraoficial. Cinco tempos adicionais sem classificação válida na outra ficha.'),
 (37693,43077,37693,43077,'2026-05-17',1288,1295,0,1288,551,1288,1287,'https://risetimes.com.br/eventos/maratona-de-feira','Rise Times confirma os 1.288 ao segundo e invalida sete extras. Recoletar um maratonista ausente nas duas fichas.'),
 (38242,41240,41240,38242,'2026-04-26',1032,1024,0,1032,545,1024,1023,'https://resultados.runking.com.br/pepper-sports/sorocaba-speed-run-starter-edition-2026','Preserva o agregador e melhora as faixas de idade. Recoletar uma chegada feminina de 5 km ausente nas duas fichas.'),
 (45048,48026,48026,45048,'2026-09-20',726,657,0,726,380,657,657,'https://resultadorun.com.br/prova/contabilistas-2026','Inclui 69 crianças nos percursos curtos. Recoletar um resultado de 5 km sem sexo na fonte. Caminhada separada.'),
 (41711,48358,41711,48358,'2026-08-30',246,408,14,232,130,84,84,'https://www.polesportivo.com.br/resultado.php?ev=1437','162 tempos dos 6 km repetidos nos 3 km na reserva. Descontar 14 desclassificações no conjunto mantido.'),
 (50279,59039,50279,59039,'2026-11-29',83,83,0,83,47,79,79,'https://www.startcronometragem.com.br/results/data/8HPCMX/results.json','Aferição cadastrada de 7,6 km na fonte para o percurso anunciado de 8 km. Há também 15 caminhadas de 3 km.'),
 (42152,43754,42152,43754,'2026-06-21',1053,1075,0,1053,574,1053,1053,'https://resultados.racetag.com.br/mycrono/data/IY6ICI/results.json','Ribeira é bairro de Natal. A reserva está em SP e inclui 22 desclassificações. Diferenças de milissegundos.'),
 (39469,41756,39469,41756,'2026-04-18',767,770,0,767,408,767,767,'https://resultados.racetag.com.br/mycrono/data/185HIUZ/results.json','Três desclassificações com tempo na reserva. A classificação tem 767 chegadas.'),
 (37816,42036,42036,37816,'2026-07-19',2633,2605,48,2585,1369,2605,2605,'https://resultados.racetag.com.br/mycrono/data/162PTH3/results.json','RaceTag confirma sexo, percurso e tempo. Retirar 47 desclassificações e uma ausência. Usar agregador 1751 da reserva.'),
 (43303,59639,43303,59639,'2026-07-11',181,181,0,181,82,181,181,'https://resultados.racetag.com.br/temporunn/data/C7TJ10/results.json','Os 181 tempos coincidem ao segundo. Manter a ficha com nascimento.'),
 (39334,59638,39334,59638,'2026-07-05',733,732,1,732,394,732,732,'https://resultados.racetag.com.br/temporunn/data/13NQFAM/results.json','A ficha com agregador e nascimento tem uma desclassificação com tempo. Descontar essa linha.')
), desconsiderar(id,id_resultado) AS (VALUES (59022,34360467),
 (41711,30011134),
 (41711,30011143),
 (41711,30011145),
 (41711,30011174),
 (41711,30011178),
 (41711,30011186),
 (41711,30011219),
 (41711,30011221),
 (41711,30011225),
 (41711,30011245),
 (41711,30011253),
 (41711,30011270),
 (41711,30011278),
 (41711,30011287),
 (42036,31185818),
 (42036,31185881),
 (42036,31185888),
 (42036,31186095),
 (42036,31186121),
 (42036,31186145),
 (42036,31186199),
 (42036,31186277),
 (42036,31186353),
 (42036,31186354),
 (42036,31186436),
 (42036,31186479),
 (42036,31186493),
 (42036,31186559),
 (42036,31186596),
 (42036,31186602),
 (42036,31186662),
 (42036,31186709),
 (42036,31186711),
 (42036,31186723),
 (42036,31186726),
 (42036,31186727),
 (42036,31186813),
 (42036,31186836),
 (42036,31186842),
 (42036,31186863),
 (42036,31186950),
 (42036,31186969),
 (42036,31186999),
 (42036,31187003),
 (42036,31187017),
 (42036,31187145),
 (42036,31187157),
 (42036,31187226),
 (42036,31187288),
 (42036,31187323),
 (42036,31187324),
 (42036,31187339),
 (42036,31187386),
 (42036,31187393),
 (42036,31187406),
 (42036,31187417),
 (42036,31187502),
 (42036,31187526),
 (42036,31187539),
 (42036,31187602),
 (42036,31187788),
 (42036,31187870),
 (39334,28147746)
), comuns AS (
 SELECT a,b,count(*) AS n,count(*) FILTER(WHERE dif<1) AS proximos,count(*) FILTER(WHERE conflito) AS conflito
 FROM casados WHERE fa AND fb GROUP BY a,b
), resumo AS (
 SELECT v.a,v.b,count(*) FILTER(WHERE v.id=u.principal) AS n1,count(*) FILTER(WHERE v.id=u.reserva) AS n2,
 count(*) FILTER(WHERE v.id=u.principal AND d.id IS NULL) AS validos,
 count(*) FILTER(WHERE v.id=u.principal AND d.id IS NULL AND v.sexo='F') AS mulheres,
 count(*) FILTER(WHERE v.id=u.reserva OR d.id IS NOT NULL) AS retirar,
 count(*) FILTER(WHERE (v.id=u.reserva OR d.id IS NOT NULL) AND v.sexo='F') AS femininas,
 count(*) FILTER(WHERE v.conta>0) AS vinculados,
 count(*) FILTER(WHERE v.conta>0 AND (v.id=u.reserva OR d.id IS NOT NULL)) AS vinculados_fora_contagem,
 count(*) FILTER(WHERE d.id IS NOT NULL) AS expurgos,bool_and(v.confere IS TRUE) AS ok
 FROM av v JOIN escolha u ON u.a=v.a AND u.b=v.b
 LEFT JOIN desconsiderar d ON v.id=d.id AND v.id_resultado=d.id_resultado WHERE v.final OR v.inclui GROUP BY v.a,v.b
)
SELECT u.principal,u.reserva,e.nome_evento AS prova,e.data_final AS dia,r.n1,r.n2,m.n AS peitos_comuns,m.proximos AS tempos_menos_1s,
 r.validos,r.mulheres,r.expurgos,r.retirar,r.femininas,r.vinculados,r.vinculados_fora_contagem,m.conflito,
 u.fonte,u.criterio,
 (r.ok AND r.n1=u.n1 AND r.n2=u.n2 AND r.validos=u.esperado AND r.mulheres=u.fem AND r.expurgos=u.expurgos
 AND m.n=u.pareados AND m.proximos=u.proximos AND m.conflito=0 AND e.data_final=u.dia::date AND e.data_final=z.data_final
 AND e.na_janela AND z.na_janela AND e.ativo AND z.ativo AND e.ano=2026 AND e.concluintes=u.n1 AND z.concluintes=u.n2
 AND r.femininas+r.mulheres=e.feminino+z.feminino) AS confere
FROM escolha u JOIN resumo r USING(a,b) JOIN comuns m USING(a,b)
JOIN estudo.edicoes_2025_2026_20261217 e ON e.id_evento=u.principal
JOIN estudo.edicoes_2025_2026_20261217 z ON z.id_evento=u.reserva ORDER BY r.retirar DESC,u.principal
