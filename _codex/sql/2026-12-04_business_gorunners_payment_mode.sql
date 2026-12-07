-- A modalidade de pagamento é gravada na cotação para preservar pedidos anteriores.
BEGIN;
ALTER TABLE public.business_gorunners_zone_sales
    ADD COLUMN IF NOT EXISTS payment_mode text NOT NULL DEFAULT 'sandbox'
    CHECK (payment_mode IN ('sandbox', 'live'));
COMMIT;
