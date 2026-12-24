-- Apply to the Business PostgreSQL database. The GoRunners database is independent.
BEGIN;

CREATE TABLE IF NOT EXISTS public.business_gorunners_map_animation_sales (
    reference varchar(37) PRIMARY KEY CHECK (reference ~ '^RHMA-[0-9a-f]{32}$'),
    account_id bigint NOT NULL REFERENCES public.tb_contas(id_conta),
    format varchar(10) NOT NULL CHECK (format IN ('rocket','airliner','tow','fireworks')),
    name varchar(48) NOT NULL CHECK (char_length(btrim(name)) BETWEEN 1 AND 48),
    starts_on date NOT NULL,
    ends_on date NOT NULL CHECK (ends_on > starts_on),
    environment varchar(4) NOT NULL CHECK (environment IN ('test','live')),
    amount_cents integer NOT NULL CHECK (amount_cents >= 0 AND (environment = 'test' OR amount_cents > 0)),
    order_reference varchar(120),
    paid_at timestamptz,
    paid_actor_id bigint CHECK (paid_actor_id > 0),
    payment_reference varchar(120),
    remote_version integer NOT NULL DEFAULT 0 CHECK (remote_version >= 0),
    remote_version_at timestamptz,
    remote_version_actor_id bigint CHECK (remote_version_actor_id > 0),
    created_at timestamptz NOT NULL DEFAULT now(),
    created_by bigint NOT NULL CHECK (created_by > 0),
    CHECK ((paid_at IS NULL AND paid_actor_id IS NULL AND payment_reference IS NULL)
        OR (amount_cents > 0 AND paid_at IS NOT NULL AND paid_actor_id IS NOT NULL AND nullif(btrim(payment_reference), '') IS NOT NULL)),
    CHECK ((remote_version = 0 AND remote_version_at IS NULL AND remote_version_actor_id IS NULL)
        OR (remote_version > 0 AND remote_version_at IS NOT NULL AND remote_version_actor_id IS NOT NULL))
);

CREATE INDEX IF NOT EXISTS business_gr_map_animation_sales_created
    ON public.business_gorunners_map_animation_sales (created_at DESC, reference DESC);

GRANT SELECT, INSERT ON public.business_gorunners_map_animation_sales TO runner;
GRANT UPDATE (paid_at, paid_actor_id, payment_reference, remote_version, remote_version_at, remote_version_actor_id)
    ON public.business_gorunners_map_animation_sales TO runner;

COMMIT;
