from notebook import *
def write_extra():
 sql=src(380);start=sql.index('r AS(SELECT f.periodo')
 sql="""-- Alfa e Z. Idade em 31/12 de cada ano. Comparação com a mesma janela de 2025.
-- Diferença entre as parcelas no total de conclusões do gênero. Inclui idades desconhecidas no denominador.
WITH fontes AS (SELECT column1 AS id,column2 AS periodo FROM (VALUES"""+','.join(f"({execution(i)},'ate_16_12')" for i in (354,357))+""")t),
"""+sql[start:sql.index("WHERE (b.ano=2025")]+"WHERE b.ano=2026 AND c.ano=2025 ORDER BY b.sexo"
 write(380,sql)
 write(334,"""-- Referência da NYRR, registrada para comparação de escala com o Top 10 brasileiro.
-- A contagem é da organizadora dos EUA e não recebe os filtros das provas brasileiras.
-- O comunicado de 02/11 informa números de 01/11 ainda sujeitos a revisão. A consulta não lê a internet.
SELECT jsonb_build_object('verificado_em','2026-12-16','registrado_em',current_timestamp,
 'fonte','New York Road Runners (NYRR)','url','https://prod.nyrr.org/media-center/news/2026/11/02/2026-tcs-new-york-city-marathon-becomes-the-first-marathon-ever-to-exceed-60000-finisher-mark',
 'ano',2026,'data_prova','2026-11-01','valor',61146,'situacao','preliminar',
 'nota','A NYRR anunciou o total em 02/11, com resultados de 01/11 sujeitos à revisão final. Os critérios diferem dos utilizados no Brasil.') AS payload""")
if __name__=='__main__':write_extra()
