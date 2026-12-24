SELECT conferir((SELECT status_final=0 AND concluinte AND tempo_total=TIME '00:00:00' FROM tb_resultados WHERE id_evento=22),'a migração deixou o histórico intacto');
SELECT conferir((SELECT (p.proowner,p.proacl,p.oid) IS NOT DISTINCT FROM (a.proowner,a.proacl,a.oid) FROM pg_proc p JOIN ident_antes a USING(oid)),'dono, permissão e OID');
INSERT INTO tb_resultados_temp(id_evento,num_peito,nome,tempo_total,tempo_bruto,pace,hora_largada,modalidade,np) VALUES
('33','1','A','00:00:00','00:31:00','00:05:00','00:00:00','5K',NULL),
('33','2','B','0:00:00',NULL,NULL,NULL,'5K',NULL),
('33','3','C','00:00','00:00:00',NULL,NULL,'5K',NULL),
('33','4','D','00h00''00,000',NULL,NULL,NULL,'5K',NULL),
('33','5','E','00:00:00.000',NULL,'00:00:00',NULL,'5K',NULL),
('33','6','F','00:25:00','00:00:00',NULL,'00:00:00','5K',NULL),
('33','7','G','00:00:00.585',NULL,NULL,NULL,'5K',NULL),
('33','8','H','00:00:00',NULL,NULL,NULL,'DSQ',NULL),
('33','9','I','00:00:00',NULL,NULL,NULL,'5K','1'),
('33','10','J','RETIRADA',NULL,NULL,NULL,'5K',NULL),
('33','11','K','DESCLASSIFICADO',NULL,NULL,NULL,'5K',NULL),
('33','12','L',NULL,NULL,NULL,NULL,'5K',NULL),
('33','13','M','NÃO TERMINOU',NULL,NULL,NULL,'5K',NULL),
('33','14','N','  00:00:00,000 ',NULL,NULL,NULL,'5K',NULL),
('33','15','O','xx',NULL,NULL,NULL,'5K',NULL);
CALL gera_resultados('33');
SELECT conferir((SELECT count(*)=6 FROM tb_resultados WHERE id_evento=33 AND num_peito IN (1,2,3,4,5,14) AND status_final=4 AND NOT concluinte AND tempo_total IS NULL AND pace IS NULL AND homologado IS TRUE),'seis líquidos zerados e ritmo nulo');
SELECT conferir((SELECT tempo_bruto=TIME '00:31:00' AND hora_largada=TIME '00:00:00' FROM tb_resultados WHERE id_evento=33 AND num_peito=1),'bruto positivo e largada à meia-noite');
SELECT conferir((SELECT tempo_bruto=TIME '00:00:00' AND tempo_total=TIME '00:25:00' AND pace=TIME '00:05:00' AND status_final=0 AND concluinte FROM tb_resultados WHERE id_evento=33 AND num_peito=6),'líquido positivo com bruto zero');
SELECT conferir((SELECT tempo_total=TIME '00:00:00.585' AND status_final=0 AND concluinte FROM tb_resultados WHERE id_evento=33 AND num_peito=7),'frações positivas');
SELECT conferir((SELECT array_agg(status_final ORDER BY num_peito)=ARRAY[2,3,1,2,4,0] AND bool_and(concluinte IS FALSE) FROM tb_resultados WHERE id_evento=33 AND num_peito BETWEEN 8 AND 13),'DSQ, NP, retirada, desclassificação, ausente e DNF preservados');
SELECT conferir((SELECT count(*)=14 FROM tb_resultados WHERE id_evento=33),'rejeição de formato inválido');
SELECT conferir((SELECT count(*)=1 FROM tb_resultados_processa_logs WHERE id_evento=33 AND log_execucao LIKE 'Tempo Total incorreto%'),'logs originais de erro');
SELECT conferir((SELECT sum(concluintes)=2 AND sum(inscritos)=14 FROM tb_resultados_resumo WHERE id_evento=33),'resumo original');
SELECT conferir((SELECT sum(concluintes)=2 AND sum(inscritos)=14 FROM tb_resultados_resumo_2025 WHERE id_evento=33 AND sexo IS NULL),'resumo 2025');
SELECT conferir((SELECT count(*)=14 FROM tb_resultados_temp WHERE id_evento='33' AND chave_processamento IS NOT NULL),'controle da temporária');
INSERT INTO tb_resultados_temp(id_evento,num_peito,nome,tempo_total,tempo_bruto,modalidade) VALUES
 ('44','1','POSITIVO','00:28:00','00:29:00','5K'), ('44','2','SEM TEMPO','00:00:00','00:27:00','5K'), ('44','3','DESCL','00:00:00',NULL,'DSQ');
CALL gera_resultados('44');
UPDATE tb_resultados SET id_usuario=777 WHERE id_evento=44;
INSERT INTO tb_resultados_vinculo SELECT 777,id_resultado FROM tb_resultados WHERE id_evento=44;
CREATE TABLE antes44 AS SELECT * FROM tb_resultados WHERE id_evento=44;
CREATE TABLE temp_antes44 AS SELECT max(id_resultado) AS id FROM tb_resultados_temp;
INSERT INTO tb_resultados_temp(id_evento,num_peito,nome,tempo_total,tempo_bruto) VALUES
 ('44','1','ZERO NOVO','00:00:00',NULL),('44','2','SEM TEMPO','00:25:00','00:27:00'),('44','3','ZERO DEPOIS','00:00:00',NULL);
CALL gera_resultados('44');
SELECT conferir((SELECT count(*)=2 FROM tb_resultados a JOIN antes44 b USING(id_resultado) WHERE a.num_peito IN (1,3) AND to_jsonb(a)=to_jsonb(b)),'zero não substitui positivo ou desclassificação anterior');
SELECT conferir((SELECT count(*)=3 FROM tb_resultados a JOIN tb_resultados_vinculo b USING(id_resultado,id_usuario) WHERE a.id_evento=44),'IDs e vínculos preservados');
SELECT conferir((SELECT status_final=0 AND concluinte AND tempo_total=TIME '00:25:00' AND tempo_bruto=TIME '00:27:00' AND id_usuario=777 FROM tb_resultados WHERE id_evento=44 AND num_peito=2),'zero anterior recebe novo positivo com vínculo');
SELECT conferir((SELECT count(*)=3 FROM tb_resultados_temp WHERE id_evento='44' AND id_resultado>(SELECT id FROM temp_antes44) AND chave_processamento=(SELECT chave_processamento FROM tb_resultados_processa WHERE id_evento=44 ORDER BY data_processamento_inicial DESC LIMIT 1)),'controle após conflito');
INSERT INTO tb_resultados_temp(id_evento,num_peito,nome,tempo_total,tempo_bruto) VALUES
 ('55','1','DUPLO','00:24:00','00:25:00'),('55','1','DUPLO','00:00:00',NULL),('55','2','TESTE','00:00:00',NULL),('55','3','NORMAL','00:27:00',NULL);
CALL gera_resultados('55');
SELECT conferir((SELECT count(*)=3 AND count(*) FILTER(WHERE status_final=0 AND concluinte)=2 AND count(*) FILTER(WHERE tempo_total=TIME '00:24:00')=1 FROM tb_resultados WHERE id_evento=55),'repetição no mesmo lote');
SELECT conferir((SELECT count(*)=0 FROM tb_resultados WHERE id_evento<>22 AND concluinte IS TRUE AND status_final=0 AND tempo_total=TIME '00:00:00'),'nenhum novo concluinte com tempo zero');
SELECT conferir((SELECT count(*)=0 FROM tb_resultados WHERE id_evento<>22 AND status_final=4 AND concluinte IS DISTINCT FROM FALSE),'situação 4 sempre excluída da contagem');
