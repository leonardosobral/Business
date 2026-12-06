BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL ROLE runner_dba;

CREATE TABLE public.tb_event_conversion_connections (
    account_id bigint PRIMARY KEY,
    webhook_token varchar(64) NOT NULL UNIQUE CHECK (webhook_token ~ '^[0-9a-f]{64}$'),
    validation_key varchar(200),
    test_until timestamptz,
    verified_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.tb_event_conversion_events (
    account_id bigint NOT NULL REFERENCES public.tb_event_conversion_connections(account_id),
    event_id integer NOT NULL,
    external_event_id varchar(20) NOT NULL CHECK (external_event_id ~ '^[1-9][0-9]{0,19}$'),
    enabled boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now(),
    last_delivery_at timestamptz,
    PRIMARY KEY (account_id, event_id),
    UNIQUE (account_id, external_event_id)
);

CREATE TABLE public.tb_event_conversion_orders (
    account_id bigint NOT NULL,
    event_id integer NOT NULL,
    order_id varchar(20) NOT NULL CHECK (order_id ~ '^[1-9][0-9]{0,19}$'),
    status varchar(10) NOT NULL CHECK (status IN ('paid','courtesy','cancelled')),
    amount_minor bigint NOT NULL CHECK (amount_minor >= 0),
    participants integer NOT NULL CHECK (participants >= 0),
    recorded_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (account_id, event_id, order_id),
    FOREIGN KEY (account_id, event_id) REFERENCES public.tb_event_conversion_events(account_id, event_id)
);

CREATE INDEX event_conversion_orders_period ON public.tb_event_conversion_orders (account_id, event_id, recorded_at);

COMMIT;
