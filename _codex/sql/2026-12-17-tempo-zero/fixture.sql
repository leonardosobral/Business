-- PostgreSQL local descartável. Dados integralmente sintéticos.
CREATE TABLE tb_evento_corridas(id_evento integer PRIMARY KEY);
INSERT INTO tb_evento_corridas VALUES (22),(33),(44),(55);
CREATE TABLE tb_tipos_status_final(id_tipo_status_final integer PRIMARY KEY,descricao_status_final varchar);
INSERT INTO tb_tipos_status_final VALUES (0,'OK'),(1,'Retirada'),(2,'Desclassificado'),(3,'NP'),(4,'Sem registro de tempo total');
CREATE TABLE tb_evento_corridas_percursos(id_evento int,percurso_evento numeric,tipo_corrida text);
INSERT INTO tb_evento_corridas_percursos SELECT id_evento,5,'rua' FROM tb_evento_corridas;
CREATE TABLE tb_resultados_processa(cod_evento varchar,id_evento int,data_processamento_inicial timestamp,data_processamento_final timestamp,chave_processamento uuid,erro_execucao boolean not null,chave_verificacao uuid);
CREATE TABLE tb_resultados_processa_logs(id_evento int,cod_evento varchar,data_processamento timestamp,chave_processamento uuid,erro_execucao bool,log_execucao text);
CREATE TABLE tb_resultados_temp (
 id_resultado serial,num_peito varchar,nome varchar,categoria varchar default 'F2024',id_evento varchar,modalidade varchar default '5K',pace varchar,percurso varchar default '5',sexo varchar default 'F',tempo_bruto varchar,tempo_total varchar,
 classificacao_categoria varchar,classificacao_sexo varchar,classificacao_total varchar,velocidade_media varchar,equipe varchar,chave_processamento uuid,data_nascimento varchar,nacionalidade varchar,hora_largada varchar,np varchar,id_usuario integer,status_final varchar,concluinte bool default false
);
CREATE TABLE tb_resultados(
 id_resultado serial PRIMARY KEY,num_peito int,nome varchar,data_nascimento date,id_evento int references tb_evento_corridas,modalidade varchar,pace time,percurso numeric,sexo varchar,tempo_bruto time,tempo_total time,classificacao_categoria numeric,classificacao_sexo numeric,classificacao_total numeric,velocidade_media numeric,equipe varchar,nome_categoria varchar,id_usuario int,homologado bool not null,concluinte bool,chave_processamento uuid,chave_verificacao uuid,nacionalidade varchar,status_final int references tb_tipos_status_final,hora_largada time,pcd bool not null,idade_range int4range,unique(id_evento,percurso,num_peito)
);
CREATE TABLE tb_resultados_vinculo(id_usuario int,id_resultado int references tb_resultados);
CREATE TABLE tb_resultados_resumo(
 id_evento int,percurso int,modalidade varchar,concluintes integer,tipo_corrida varchar,inscritos int,pace_medio time,pace_medio_top_10 time,pace_medio_top_100 time,concluintes_sub3 int,unique(id_evento,percurso,modalidade)
);
CREATE TABLE tb_resultados_resumo_2025(
 id_evento int,percurso numeric,modalidade varchar,sexo varchar,concluintes int,tipo_corrida varchar,inscritos int,pace_menor time,pace_medio time,pace_maior time,pace_medio_top_10 time,pace_medio_top_100 time,pace_medio_5_porcento time,pace_medio_10_porcento time,pace_medio_50_porcento time,limite_a time,limite_a_concluintes int,limite_b time,limite_b_concluintes int,limite_elite time,limite_elite_concluintes int,percentil time,percentil_sem_desvio time,unique(id_evento,percurso,modalidade,sexo)
);
CREATE TABLE tb_resultados_resumo_limites(id_evento int,percurso numeric,limite_a time,limite_b time,limite_elite time);
CREATE FUNCTION grava_logs_resultados(text,integer,text,text,integer,text,text) RETURNS integer LANGUAGE plpgsql AS $$
BEGIN
 INSERT INTO tb_resultados_processa_logs VALUES($5,$1,now(),$6::uuid,true,$7);
 RETURN 0;
END;
$$;
CREATE FUNCTION extrair_faixa_etaria(text) RETURNS text LANGUAGE SQL AS $$ SELECT '[20,25)'::text $$;
CREATE FUNCTION conferir(ok boolean,msg text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
 IF ok IS NOT TRUE THEN RAISE EXCEPTION 'Falhou: %',msg; END IF;
END;
$$;
