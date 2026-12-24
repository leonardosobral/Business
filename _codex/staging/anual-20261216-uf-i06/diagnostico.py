from lote import *
age=next(x for x in ler('contexto')['cells'] if x['id']==473)
def construir():
 s=age['s']
 medidas=s[s.index('WITH janela'):s.index('), amplitude AS')].replace(' AS conflito\n',' AS conflito,\n   count(*) FILTER(WHERE r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120\n      AND 2026-extract(year FROM r.data_nascimento)=upper(r.idade_range)) AS ultimo\n')
 assert 'AS ultimo' in medidas
 return """-- Complemento · i06 · Última idade da categoria por prova | Brasil 2026
-- Mesmo recorte da célula 473. Ativos antes da conciliação de cópias. Inclui todas as distâncias da edição.
-- Cada linha é um lote de até 60 combinações de prova e rótulo. Somar as colunas de volume, sem duplicar lotes.
-- Exemplo de leitura de [36,41). Inclui 36 a 40. Se o regulamento incluir 41, a faixa seria [36,42).
-- O nascimento plausível prevalece. Conferir limites, faixas vizinhas, distância e regulamento antes de corrigir.
-- A coluna outras_divergencias conta idades em 31/12 abaixo do mínimo ou acima do máximo escrito.
"""+medidas+"""), alertas AS MATERIALIZED (
 SELECT r.*,e.nome_evento,e.data_final,
        row_number() OVER (PARTITION BY minimo,maximo ORDER BY ultimo DESC,n DESC,r.id_evento,categoria) AS ordem
 FROM rotulos r JOIN eventos e USING(id_evento)
 WHERE explicita AND lower(faixa)=minimo AND upper(faixa)=maximo
), lotes AS (
 SELECT minimo,maximo,1+(ordem-1)/60 AS lote,count(*) AS grupos,
   sum(n) AS alertas, sum(nascimento_ok) AS com_nascimento, sum(n-nascimento_ok) AS sem_nascimento,
   sum(ultimo) AS na_ultima_idade,sum(conflito-ultimo) AS outras_divergencias,
   jsonb_agg(jsonb_build_object('id_evento',id_evento,'prova',nome_evento,'data',data_final,
   'categoria',categoria,'total',n,'nascimento_valido',nascimento_ok,'na_ultima_idade',ultimo,
   'outras_divergencias',conflito-ultimo) ORDER BY ordem) AS itens
 FROM alertas GROUP BY minimo,maximo,1+(ordem-1)/60
)
SELECT j.corte,l.minimo,l.maximo,l.lote,l.grupos,l.alertas,l.com_nascimento,l.sem_nascimento,
       l.na_ultima_idade,l.outras_divergencias,int4range(l.minimo,l.maximo,'[)')::text AS gravada,
       int4range(l.minimo,l.maximo+1,'[)')::text AS se_inclusiva,l.itens
FROM lotes l CROSS JOIN janela j
ORDER BY l.na_ultima_idade DESC,l.alertas DESC,l.minimo,l.maximo,l.lote"""
if __name__=='__main__':
 s=construir()
 assert hashlib.md5(age['s'].encode()).hexdigest()==age['md']
 print(len(s),age['md'])
 (W1/'investigacao-i06.sql').write_text(s+'\n')
