-- Cadastra o lote já enviado, sem executar o disparador ou atualizar o sino.
INSERT INTO public.story_campaigns (slug, title, asset_label, has_shuffle, notification_link, starts_at)
SELECT 'missao-lua-2026', 'Missão Lua 2026', 'Mosaico', true, link,
       min(data_publicacao) AT TIME ZONE 'America/Sao_Paulo'
FROM public.tb_notifica
WHERE link = '/desafios/todosantodia/?tsd_missao=lua-2026'
GROUP BY link
ON CONFLICT (slug) DO NOTHING;

INSERT INTO public.story_campaign_recipients (id_notifica, campaign_slug, id_usuario)
SELECT min(n.id_notifica), c.slug, n.id_usuario
FROM public.story_campaigns c
JOIN public.tb_notifica n ON n.link = c.notification_link
WHERE c.slug = 'missao-lua-2026'
GROUP BY c.slug, n.id_usuario
ON CONFLICT (campaign_slug, id_usuario) DO NOTHING;
