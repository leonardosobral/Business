from b477 import *
def buildfila(run:int):
 assert 477<run<999999
 return """-- Complemento · i06 · Pendências de revisão da faixa por prova, percurso e sexo.
-- Execução congelada """+str(run)+""" da célula 508, apenas Brasil ativo de 2026. Consultar antes da nova carga.
-- A consulta reconfere as faixas na origem e não atribui idades individuais.
-- Uma faixa seguinte em outro percurso ou sexo exige confirmação do organizador.
-- O número de provas é distinto dentro de cada motivo. Não somar quantidades de provas.
WITH lote AS MATERIALIZED (
    SELECT (x->>'id_evento')::integer AS id_evento, x->>'categoria' AS categoria,
           (l->>'minimo')::integer AS minimo,(l->>'maximo')::integer AS maximo
    FROM estudo.notebook_runs n
    JOIN estudo.notebook_cells c ON c.id=n.cell_id AND c.version=n.cell_version
    CROSS JOIN LATERAL jsonb_array_elements(n.result->'rows') l
    CROSS JOIN LATERAL jsonb_array_elements(l->'itens') x
    WHERE n.id="""+str(run)+""" AND n.cell_id=508 AND n.status='ok' AND n.frozen AND NOT n.truncated
      AND NOT c.archived AND c.notebook_id=70 AND n.sql_text=trim(c.content)
), grupos AS MATERIALIZED (
    SELECT e.id_evento,e.nome_evento,e.estado,e.data_final,r.percurso,r.sexo,trim(r.nome_categoria) AS categoria,
           r.idade_range AS anterior,count(*) AS n,
           count(*) FILTER (WHERE (r.data_nascimento<=e.data_final AND
              2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120) IS NOT TRUE) AS sem_nascimento,
           count(*) FILTER (WHERE r.data_nascimento<=e.data_final AND
              2026-extract(year FROM r.data_nascimento)=upper(r.idade_range)) AS no_teto
    FROM public.tb_evento_corridas e JOIN public.tb_resultados r USING(id_evento)
    WHERE e.id_evento IN (SELECT id_evento FROM lote)
      AND e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
      AND r.status_final=0 AND r.homologado AND r.concluinte
    GROUP BY 1,2,3,4,5,6,7,8
), vizinhas AS MATERIALIZED (
    SELECT id_evento,percurso,sexo,lower(anterior) AS inicio,min(categoria) AS exemplo
    FROM grupos WHERE NOT isempty(anterior) AND lower(anterior) IS NOT NULL
    GROUP BY 1,2,3,4
), outra AS MATERIALIZED (
    SELECT id_evento,inicio,min(exemplo) AS exemplo FROM vizinhas GROUP BY 1,2
), revisao AS MATERIALIZED (
    SELECT g.*,l.minimo,l.maximo,v.exemplo AS colide,w.exemplo AS seguinte,o.exemplo AS outra_categoria,
      CASE WHEN public.extrair_faixa_etaria(g.categoria)::int4range IS DISTINCT FROM int4range(l.minimo,l.maximo,'[]')
                THEN 'Código ambíguo'
           WHEN v.inicio IS NOT NULL THEN 'Outra faixa começa no teto'
           WHEN w.inicio IS NOT NULL THEN 'Rever a mudança da origem'
           WHEN o.inicio IS NOT NULL THEN 'Faixa seguinte só em outro percurso ou sexo'
           ELSE 'Sem faixa seguinte na prova' END AS motivo
    FROM grupos g JOIN lote l USING(id_evento,categoria)
    LEFT JOIN vizinhas v ON v.id_evento=g.id_evento AND v.sexo=g.sexo AND v.percurso=g.percurso AND v.inicio=l.maximo
    LEFT JOIN vizinhas w ON w.id_evento=g.id_evento AND w.sexo=g.sexo AND w.percurso=g.percurso AND w.inicio=l.maximo+1
    LEFT JOIN outra o ON o.id_evento=g.id_evento AND o.inicio=l.maximo+1
    WHERE g.anterior=int4range(l.minimo,l.maximo,'[)')
), fila AS (
    SELECT *,row_number() OVER (PARTITION BY motivo ORDER BY sem_nascimento DESC,n DESC,id_evento,percurso,sexo,categoria) AS pos
    FROM revisao
)
SELECT motivo,1+(pos-1)/50 AS lote,sum(n) AS conclusoes,sum(sem_nascimento) AS sem_nascimento,sum(no_teto) AS no_teto,
       jsonb_agg(jsonb_build_object('id_evento',id_evento,'prova',nome_evento,'uf',estado,'data',data_final,'percurso',percurso,'sexo',sexo,
         'categoria',categoria,'anterior',anterior::text,'minimo',minimo,'maximo',maximo,'afetados',n,'sem_nascimento',sem_nascimento,
         'no_teto',no_teto,'colide',colide,'seguinte',seguinte,'vizinha_na_prova',outra_categoria) ORDER BY pos) AS itens
FROM fila GROUP BY motivo,1+(pos-1)/50 ORDER BY motivo,lote"""
if __name__=='__main__':
 print(len(buildfila(482)))
