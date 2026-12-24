-- Referência brasileira no mesmo corte até 16/12. Só a categoria F entra no comparativo de participação feminina.
SELECT jsonb_build_object('resultados',sum(concluintes),'ultima_data_evento',max(data_final) FILTER(WHERE concluintes>0),
 'recortes',jsonb_build_array(jsonb_build_object('indicador','sexo','categoria','F','total',sum(feminino),
 'denominador',sum(concluintes),'percentual',sum(feminino)*100.0/nullif(sum(concluintes),0)))) AS payload
FROM estudo.edicoes_2025_2026_20261216_r2 WHERE ano=2025 AND na_janela
