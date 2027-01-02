-- Retirar primeiro os consumidores da revisão. Preservar o histórico para auditoria.
DROP VIEW public.tsd_distancias_lua_2026;
DROP VIEW public.tsd_distancia_ajustes;
DROP FUNCTION public.tsd_distancia_origem(text, double precision);
-- A tabela tsd_distancia_revisoes e seus índices permanecem, sem perda de decisões.
-- Fora de transação, apenas se este deploy criou o índice:
DROP INDEX CONCURRENTLY public.tb_strava_activities_tsd_flagged_idx;
