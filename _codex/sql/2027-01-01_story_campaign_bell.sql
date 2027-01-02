-- Executar em uma transação. Ativar campanhas anteriores somente com o coletor publicado.
ALTER TABLE public.story_campaigns ADD COLUMN IF NOT EXISTS bell_started_at timestamptz;
ALTER TABLE public.story_campaigns ALTER COLUMN bell_started_at SET DEFAULT now();
ALTER TABLE public.story_campaign_recipients
    ADD COLUMN IF NOT EXISTS bell_opened_at timestamptz,
    ADD COLUMN IF NOT EXISTS bell_visible_at timestamptz;
