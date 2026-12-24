-- 17/12/2026 · r01 · Reconciliar os 86 tempos líquidos zerados em 15 fichas da execução 586
-- Revisão das fichas originais. O painel geral (472) também procura ocorrências novas fora da lista.
-- Evidências externas em 17/12, atualizar manualmente se a cronometragem mudar. Não deduzir abandono.
-- Os dois cadastros do Circuito RJ compartilham uma marcação. As quantidades são de registros.
WITH fila(id_evento,previsto,situacao,evidencia,proximo_passo,fonte) AS (VALUES
(44291,41,'Sem conclusão na fonte secundária','374 tempos positivos conferem. Os 41 zeros aparecem sem conclusão no Cupons de Corrida.','Confirmar situação com SportTimer. Não distinguir falta de largada de abandono sem evidência.','https://cuponsdecorrida.com/resultados/1-corrida-de-rua-de-varjao-2026?percurso=5k&pagina=5#classificacao'),
(44787,17,'Sem conclusão na fonte secundária','169 tempos positivos conferem. Os 17 zeros aparecem sem conclusão no Cupons de Corrida.','Confirmar situação com SportTimer. Não atribuir tempo bruto.','https://cuponsdecorrida.com/resultados/nova-ponte-run-2026?percurso=5k&pagina=2#classificacao'),
(44367,11,'Sem conclusão na fonte secundária','153 tempos positivos conferem. Os 11 zeros aparecem sem conclusão no Cupons de Corrida. A ficha 44956 do mesmo evento contém todos os 153 pares de peito e tempo e mais 21.','Confirmar a situação com SportTimer e conciliar os dois cadastros. Há uma divergência de nome e sexo.','https://cuponsdecorrida.com/resultados/2-corrida-mobilidade-e-vida-cocalzinho-de-goias-2026?percurso=5k&pagina=2#classificacao'),
(38672,1,'Desclassificação','A classificação da Sincronia Crono traz DSQ no mesmo peito e distância de 5 km.','Revisar status e excluir dos concluintes somente após validação da identidade.','https://sincroniacrono.com.br/acqualinda/'),
(47109,2,'Em análise','O arquivo CLAX indica análise de PCD e de 5 km. Horário da chegada igual ao de largada em ambos.','Solicitar classificação definitiva à cronometragem.','https://www.resultadonline.com.br/cronoesportes/corridamateusteresina.clax'),
(41616,3,'Menos de um segundo','Nos 5 km, líquidos de 0,141 s, 0,485 s e 0,574 s na classificação RaceTag.','Pedir reconstrução das marcações de largada. Recuperar os milissegundos não resolve o desempenho.','https://resultados.racetag.com.br/sportschrono/data/64Q7HZ/results.json'),
(38689,1,'Menos de um segundo','Nos 3 km, bruto e líquido de 0,585 s. A mesma ocorrência também está na ficha 42896.','Conciliar as duas fichas antes de recontar. Preservar vínculos de conta.','https://riocrono.com.br/resultados/data/6RTPED/results.json'),
(42896,1,'Menos de um segundo','Nos 3 km, bruto e líquido de 0,585 s. A mesma ocorrência também está na ficha 38689.','Conciliar as duas fichas antes de recontar. Preservar vínculos de conta.','https://riocrono.com.br/resultados/data/6RTPED/results.json'),
(44554,1,'Chegada anterior à largada','Na fonte RaceTag a chegada antecede a largada em 32,759 s.','Conferir passagem pelo tapete e largada.','https://resultados.racetag.com.br/superachipcrono/data/2EJH47/results.json'),
(48326,1,'Chegada anterior à largada','Na fonte RaceTag a chegada antecede a largada em 6 min e 12,752 s.','Conferir passagem pelo tapete e largada.','https://www.guaracrono.com.br/resultados/racetag/data/1M3FQRV/results.json'),
(48352,1,'Chegada anterior à largada','Na fonte RaceTag a chegada antecede a largada em 7 min e 12,669 s.','Conferir passagem pelo tapete e largada.','https://www.guaracrono.com.br/resultados/racetag/data/1HDQB9Y/results.json'),
(50452,3,'Bruto positivo e líquido zerado','Na fonte, duas caminhadas de 5 km com brutos 18min37s e 18min41s. Na corrida de 10 km, bruto de 18min19s.','Rever a modalidade dos 5 km. Confirmar o percurso e tempo dos 10 km com a cronometragem.','https://www.apuracaodetempos.com.br/Resultados/vincienergis/Resultados.html'),
(45042,1,'Bruto positivo e líquido zerado','Caminhada feminina na fonte. Bruto de 17min27s.','Separar caminhada de corrida após validação da modalidade.','https://esportecorrida.com.br/v3/resultado_.php?evt=2801'),
(41673,1,'Bruto positivo e líquido zerado','5 km, bruto de 22min15s. Líquido zerado e sem ritmo na ChipTiming.','Confirmar a marcação do chip com a cronometragem.','https://resultado.chiptiming.com.br/resultados/2026/frequenciafitness'),
(43799,1,'Bruto positivo e líquido zerado','PCD 5 km, bruto de 16min43s. Líquido e ritmo zerados na O2.','Confirmar o tempo com a cronometragem. Manter o mesmo critério de tempo para todas as categorias.','https://www.o2corre.com.br/resultado/40258/')
), resumo AS (
 SELECT f.id_evento,e.nome_evento AS prova,f.previsto,
 count(r.id_resultado) AS zerados,
 count(r.id_resultado) FILTER(WHERE r.tempo_bruto>TIME '00:00:00') AS bruto_positivo,
 count(r.id_resultado) FILTER(WHERE r.tempo_bruto=TIME '00:00:00') AS bruto_zero,
 count(r.id_resultado) FILTER(WHERE r.tempo_bruto IS NULL) AS bruto_ausente
 FROM fila f LEFT JOIN public.tb_evento_corridas e ON f.id_evento=e.id_evento AND e.ativo AND e.pais='BR'
 AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-17'
 LEFT JOIN public.tb_resultados r ON r.id_evento=e.id_evento AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.status_final=0 AND r.tempo_total=TIME '00:00:00'
 GROUP BY 1,2,3
)
SELECT s.*,s.zerados-s.previsto AS variacao,f.situacao AS pista_em_1712,f.evidencia,f.proximo_passo,f.fonte
FROM resumo s JOIN fila f USING(id_evento)
ORDER BY s.zerados DESC,s.id_evento
