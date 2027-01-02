-- Executar em uma transação. A base do funil independe da expiração dos avisos.
CREATE TABLE IF NOT EXISTS public.story_campaigns (
    slug varchar(64) PRIMARY KEY CHECK (slug ~ '^[a-z0-9][a-z0-9-]{0,63}$'),
    title varchar(120) NOT NULL,
    asset_label varchar(80) NOT NULL,
    has_shuffle boolean NOT NULL DEFAULT false,
    notification_link text NOT NULL UNIQUE,
    starts_at timestamptz NOT NULL,
    tracking_started_at timestamptz
);

CREATE TABLE IF NOT EXISTS public.story_campaign_recipients (
    id_notifica integer PRIMARY KEY,
    campaign_slug varchar(64) NOT NULL REFERENCES public.story_campaigns(slug),
    id_usuario integer NOT NULL,
    UNIQUE (campaign_slug, id_usuario)
);

-- Uma ocorrência por ação e destinatário. Não armazenar URLs pessoais, fotos ou IPs.
CREATE TABLE IF NOT EXISTS public.story_campaign_events (
    id_notifica integer NOT NULL REFERENCES public.story_campaign_recipients(id_notifica),
    event_type varchar(16) NOT NULL CHECK (event_type IN
        ('open', 'view', 'shuffle', 'download', 'share', 'share_done', 'copy')),
    occurred_at timestamptz NOT NULL DEFAULT now(),
    source varchar(16) NOT NULL CHECK (
        (event_type = 'open' AND source IN ('notice', 'access_log')) OR
        (event_type <> 'open' AND source = 'story')
    ),
    PRIMARY KEY (id_notifica, event_type)
);
