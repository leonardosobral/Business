-- Exemplo PostgreSQL, validar em homologação. Tabela privada do servidor.
CREATE TABLE rr_pass_member (
  rr_id bigint PRIMARY KEY CHECK(rr_id>0),
  serial uuid UNIQUE NOT NULL,
  token_hash bytea UNIQUE NOT NULL,
  key_version text NOT NULL,
  sealed bytea NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  revoked_at timestamptz
);
REVOKE ALL ON rr_pass_member FROM PUBLIC;
