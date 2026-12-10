BEGIN;

SET LOCAL lock_timeout = '5s';

ALTER TABLE public.tb_vicky_channel_config
    ADD COLUMN IF NOT EXISTS badge_only boolean NOT NULL DEFAULT false;

ALTER TABLE public.tb_vicky_manychat_config
    ADD COLUMN IF NOT EXISTS badge_only boolean NOT NULL DEFAULT false;

COMMIT;
