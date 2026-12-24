BEGIN;
UPDATE public.tb_evento_corridas e SET ativo=true WHERE id_evento=49634 AND NOT ativo AND e.xmin::text='358582285' AND md5((to_jsonb(e)-'ativo')::text)='dacb004ac02bdce778e53b90159678b0' RETURNING id_evento,ativo;
ROLLBACK;
