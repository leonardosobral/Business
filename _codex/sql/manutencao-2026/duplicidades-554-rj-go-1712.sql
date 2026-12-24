-- Contagem única • Circuito RJ e Cocalzinho • conferência em 17/12/2026
-- Guardar as classificações mais recentes, com todos os tempos positivos das versões anteriores.
-- Só comparar eventos identificados manualmente. Nunca fundir contas, recusas ou resultados no portal.
-- As contas exclusivas são conferidas por correspondência exata. Não exibir dados de identificação.
WITH pares(principal,reserva,cidade,dia,np,nr,n_pos,n_strito,contas) AS (
 VALUES (38689,42896,'Rio de Janeiro',DATE '2026-05-17',6696,6694,6693,6692,10),
        (44956,44367,'Cocalzinho de Goiás',DATE '2026-07-12',174,164,153,152,0)
), t AS MATERIALIZED (
 SELECT f.id_evento,f.id_resultado,f.percurso,f.sexo,f.tempo_total,nullif(f.id_usuario,0) conta,
        r.num_peito,upper(trim(r.nome)) nome,r.data_nascimento,r.idade_range,r.nome_categoria,
        r.id_evento=f.id_evento AND f.percurso=r.percurso AND f.tempo_total=r.tempo_total AND f.sexo=r.sexo
        AND nullif(r.id_usuario,0) IS NOT DISTINCT FROM nullif(f.id_usuario,0)
        AND r.concluinte AND r.homologado AND r.status_final=0 AND e.ativo AND e.pais='BR'
        AND e.data_final=f.data_evento AND f.data_evento=p.dia AS confere
 FROM pares p JOIN estudo.fat_perfil_br_2026_20261217 f ON f.id_evento IN(p.principal,p.reserva)
 LEFT JOIN public.tb_resultados r USING(id_resultado)
 JOIN public.tb_evento_corridas e ON e.id_evento=f.id_evento
), verifica AS (
 SELECT p.principal,p.reserva,
 count(*) FILTER(WHERE t.id_evento=p.principal) principal_n,count(*) FILTER(WHERE t.id_evento=p.reserva) retirar,
 count(*) FILTER(WHERE t.id_evento=p.reserva AND t.sexo='F') femininas,
 count(*) FILTER(WHERE t.id_evento=p.reserva AND t.tempo_total=TIME '00:00:00') zeros_reserva,
 count(*) FILTER(WHERE t.id_evento=p.principal AND t.tempo_total>TIME '00:00:00') novos_positivos,
 count(distinct t.conta) usuarios,count(distinct t.conta) FILTER(WHERE t.id_evento=p.principal) usuarios_principal,
 count(*)=count(distinct (t.id_evento,t.num_peito)) AND bool_and(t.confere IS TRUE) ok
 FROM pares p JOIN t ON t.id_evento IN(p.principal,p.reserva) GROUP BY 1,2
), conjunto AS (
 SELECT p.principal,p.reserva, a.conta dono_a,b.conta dono_b,
  a.sexo=b.sexo AND a.nome=b.nome AND a.data_nascimento IS NOT DISTINCT FROM b.data_nascimento
    AND a.idade_range IS NOT DISTINCT FROM b.idade_range AND a.nome_categoria IS NOT DISTINCT FROM b.nome_categoria AS identidade,
  a.sexo=b.sexo AND a.nome=b.nome AS mesmo_nome
 FROM pares p JOIN t a ON a.id_evento=p.principal JOIN t b ON b.id_evento=p.reserva
  AND a.num_peito=b.num_peito AND a.percurso=b.percurso AND a.tempo_total=b.tempo_total
 WHERE b.tempo_total>TIME '00:00:00'
), conciliacao AS (
 SELECT principal,reserva,count(*) positivos_em_comum,count(*) FILTER(WHERE mesmo_nome) estritos,
  count(*) FILTER(WHERE dono_b IS NOT NULL AND dono_a IS NULL AND identidade) vinculos_complementares,
  count(*) FILTER(WHERE dono_b IS NOT NULL AND (identidade IS NOT TRUE OR (dono_a IS NOT NULL AND dono_a<>dono_b))) conflitos
 FROM conjunto GROUP BY 1,2
)
SELECT principal,reserva,p.dia,p.cidade,v.principal_n,v.retirar,v.femininas,v.zeros_reserva,
 c.positivos_em_comum,c.estritos,v.novos_positivos-c.positivos_em_comum AS positivos_adicionais,
 v.usuarios,v.usuarios_principal,c.vinculos_complementares,c.conflitos,
 v.ok AND v.principal_n=p.np AND v.retirar=p.nr AND v.usuarios=p.contas
 AND c.positivos_em_comum=p.n_pos AND c.estritos=p.n_strito AND c.positivos_em_comum+v.zeros_reserva=v.retirar
 AND v.usuarios=v.usuarios_principal+c.vinculos_complementares AND c.conflitos=0 AS confere
FROM pares p JOIN verifica v USING(principal,reserva) JOIN conciliacao c USING(principal,reserva) ORDER BY principal
