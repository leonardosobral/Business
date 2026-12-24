-- Cuiabá e São Luís · duas inscrições conferidas, inativação reversível e validação das fontes
-- 17/12/2026 · resultado de São Luís referenciado, sem inclusão de conclusões ainda não importadas
WITH pares(manter,reserva,dia,fonte) AS (VALUES
 (59627,45203,date '2027-01-17','Acrono 6040, regulamento da 13ª edição'),
 (50576,59916,date '2026-12-13','Central da Corrida, ACM e BR Live slz.corridaacm.13122026.clax'))
SELECT p.*,a.nome_evento,a.estado,
 (SELECT count(*) FROM public.tb_evento_corridas_checkin cc WHERE cc.id_evento=a.id_evento) AS checkins,
 (SELECT count(*) FROM public.tb_evento_corridas_checkin cc WHERE cc.id_evento=b.id_evento) AS checkins_origem,
 (SELECT count(*) FROM public.tb_resultados r WHERE r.id_evento=b.id_evento) AS linhas_origem,
 (SELECT count(*) FROM estudo.edicoes_2025_2026_20261217 d WHERE d.id_evento=b.id_evento AND d.na_janela) AS retirar_calendario,
 a.ativo AND NOT b.ativo AND a.tag_301 IS NULL AND b.tag_301=a.tag AND a.data_final=p.dia AND b.data_final=p.dia
 AND a.estado=b.estado AND a.id_localidade=b.id_localidade AND
 CASE WHEN p.manter=59627 THEN a.url_inscricao LIKE '%/6040/%' AND b.url_inscricao LIKE '%/6040/%'
 ELSE a.url_inscricao LIKE '%corridadoempreendedoracm2026%' AND a.url_resultado=b.url_resultado AND a.url_wiclax=b.url_wiclax AND a.url_wiclax LIKE '%slz.corridaacm.13122026.clax' END AS confere
FROM pares p JOIN public.tb_evento_corridas a ON a.id_evento=p.manter JOIN public.tb_evento_corridas b ON b.id_evento=p.reserva
ORDER BY p.manter
