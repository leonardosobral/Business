-- Executar uma vez, em transação explícita, como o proprietário do schema estudo.
-- Nenhuma publicação, licença, oferta ou venda é criada por esta instalação.
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '45s';
SELECT pg_advisory_xact_lock(hashtextextended('estudo-distribuicao-20261228',0));

-- A assinatura pertence ao aceite de uma publicação exata. Outra edição não substitui esse direito.
CREATE VIEW estudo.publicacoes_licenciaveis AS
SELECT a.id, p.id produto_id, a.detalhes->>'reviewed_scope' escopo, a.detalhes->>'signature' assinatura
FROM estudo.auditoria_comercial a
JOIN estudo.produtos p ON p.id=a.entidade_id AND p.codigo='anual-2026' AND p.tipo='ANUAL' AND p.status<>'ARCHIVED'
WHERE a.acao='LAUNCH_STEP_VALIDATION' AND a.entidade='launch_checklist'
  AND a.detalhes->>'step'='aprovacao-anual' AND a.detalhes->>'completed'='true'
  AND a.detalhes->>'reviewed_scope' ~ '^anual-2026/[1-9][0-9]{0,14}/[1-9][0-9]?$'
  AND a.detalhes->>'signature' ~ '^[0-9a-f]{64}$'
  AND a.detalhes->'manifest'->'web'->>'cutoff'='2026-12-31'
  AND NOT EXISTS (SELECT 1 FROM estudo.auditoria_comercial r
      WHERE r.id>a.id AND r.entidade_id=a.entidade_id AND r.entidade='study_control' AND r.acao='STUDY_REVIEW'
        AND r.detalhes->>'scope'=a.detalhes->>'reviewed_scope'
        AND r.detalhes->>'item' IN ('q01','q02','q03','q04','q05','q06','q07','q08','q09','q10','web','editorial','resumo'))
  AND NOT EXISTS (SELECT 1 FROM estudo.auditoria_comercial r
      WHERE r.id>a.id AND r.acao=a.acao AND r.entidade=a.entidade AND r.entidade_id=a.entidade_id
        AND r.detalhes->>'step'='aprovacao-anual'
        AND (r.detalhes->>'reviewed_scope'=a.detalhes->>'reviewed_scope'
          OR (r.detalhes->>'completed'='false' AND r.detalhes->>'previous_version'=a.id::text)));

CREATE VIEW estudo.pessoas_licenca AS
SELECT u.id,u.name,lower(btrim(u.email)) email,u.is_admin
FROM public.tb_usuarios u LEFT JOIN public.tb_usuarios_gestao g ON g.id_usuario=u.id
WHERE coalesce(g.ativo,true) AND NOT coalesce(g.excluido,false);

CREATE VIEW estudo.vinculos_licenca AS
SELECT m.id_conta_usuario,m.id_conta,m.id_usuario,m.papel,c.nome_conta,u.name,u.email
FROM public.tb_conta_usuarios m
JOIN public.tb_contas c ON c.id_conta=m.id_conta AND c.status='ATIVA'
JOIN estudo.pessoas_licenca u ON u.id=m.id_usuario
WHERE m.status='ATIVO';

-- O catálogo de ofertas é privado e nasce vazio. A concessão paga só existe após conciliação.
CREATE TABLE estudo.ofertas_licenca (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  publicacao_id bigint NOT NULL REFERENCES estudo.auditoria_comercial(id),
  id_conta bigint REFERENCES public.tb_contas(id_conta),
  quantidade integer NOT NULL CHECK(quantidade BETWEEN 1 AND 999999 AND (id_conta IS NOT NULL OR quantidade=1)),
  valor_centavos bigint NOT NULL CHECK(valor_centavos>0),
  inicio date NOT NULL, fim date NOT NULL CHECK(fim>=inicio),
  aceita_beneficio boolean NOT NULL DEFAULT false CHECK(NOT aceita_beneficio OR id_conta IS NULL),
  pdf boolean NOT NULL DEFAULT false, exportar boolean NOT NULL DEFAULT false,
  disponivel boolean NOT NULL DEFAULT false
);
CREATE TABLE estudo.pedidos_estudos (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  referencia text UNIQUE NOT NULL CHECK(length(btrim(referencia)) BETWEEN 1 AND 160),
  comprador_id bigint NOT NULL REFERENCES public.tb_usuarios(id),
  oferta_id bigint NOT NULL REFERENCES estudo.ofertas_licenca(id),
  beneficio_id bigint REFERENCES estudo.beneficios(id),
  valor_centavos bigint NOT NULL CHECK(valor_centavos>0),
  situacao text NOT NULL DEFAULT 'PENDENTE' CHECK(situacao IN ('PENDENTE','PAGO','ESTORNADO','CANCELADO')),
  criado_em timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE UNIQUE INDEX pedido_estudos_beneficio_unico ON estudo.pedidos_estudos(beneficio_id)
  WHERE beneficio_id IS NOT NULL AND situacao<>'CANCELADO';
CREATE UNIQUE INDEX pedido_estudos_sem_repeticao ON estudo.pedidos_estudos(comprador_id,oferta_id)
  WHERE situacao IN ('PENDENTE','PAGO');
CREATE TABLE estudo.eventos_estudos (
  evento text PRIMARY KEY CHECK(length(btrim(evento)) BETWEEN 1 AND 200),
  pedido_id bigint NOT NULL REFERENCES estudo.pedidos_estudos(id),
  valor_centavos bigint NOT NULL CHECK(valor_centavos>0),
  tipo text NOT NULL CHECK(tipo IN ('PAGO','ESTORNADO','CANCELADO')),
  recebido_em timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE(pedido_id,tipo)
);

CREATE TABLE estudo.licencas_estudos (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  publicacao_id bigint NOT NULL REFERENCES estudo.auditoria_comercial(id),
  solicitacao_id bigint REFERENCES estudo.solicitacoes(id),
  pedido_id bigint UNIQUE REFERENCES estudo.pedidos_estudos(id),
  titular_id bigint NOT NULL REFERENCES public.tb_usuarios(id),
  id_conta bigint REFERENCES public.tb_contas(id_conta),
  modalidade text NOT NULL CHECK(modalidade IN ('PRESS','PERSONAL','COMPANY')),
  quantidade integer NOT NULL CHECK(quantidade BETWEEN 1 AND 999999),
  inicio date NOT NULL, fim date NOT NULL CHECK(fim>=inicio),
  embargo date CHECK(embargo IS NULL OR (modalidade='PRESS' AND embargo BETWEEN inicio AND fim)),
  pdf boolean NOT NULL, exportar boolean NOT NULL,
  versao integer NOT NULL DEFAULT 1 CHECK(versao>0),
  concedido_por bigint NOT NULL REFERENCES public.tb_usuarios(id),
  concedido_em timestamptz NOT NULL DEFAULT clock_timestamp(),
  revogado_em timestamptz, revogado_por bigint REFERENCES public.tb_usuarios(id),
  CHECK((revogado_por IS NULL)=(revogado_em IS NULL)),
  CHECK((solicitacao_id IS NULL)<>(pedido_id IS NULL)),
  CHECK((modalidade='COMPANY')=(id_conta IS NOT NULL)),
  CHECK(modalidade='COMPANY' OR quantidade=1),
  CHECK(modalidade<>'PRESS' OR (NOT exportar AND pedido_id IS NULL))
);
CREATE INDEX licencas_estudos_titular ON estudo.licencas_estudos(titular_id,publicacao_id);
CREATE INDEX licencas_estudos_solicitacao ON estudo.licencas_estudos(solicitacao_id);
CREATE TABLE estudo.assentos_estudos (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  licenca_id bigint NOT NULL REFERENCES estudo.licencas_estudos(id),
  usuario_id bigint NOT NULL REFERENCES public.tb_usuarios(id),
  -- Não impedir a remoção de um vínculo. O identificador original é exigido em toda leitura futura.
  id_conta_usuario bigint NOT NULL,
  concedido_por bigint NOT NULL REFERENCES public.tb_usuarios(id),
  concedido_em timestamptz NOT NULL DEFAULT clock_timestamp(),
  revogado_em timestamptz, revogado_por bigint REFERENCES public.tb_usuarios(id),
  CHECK((revogado_por IS NULL)=(revogado_em IS NULL))
);
CREATE UNIQUE INDEX assentos_estudos_ativo ON estudo.assentos_estudos(licenca_id,usuario_id) WHERE revogado_em IS NULL;

CREATE VIEW estudo.estado_licencas AS
SELECT l.*,p.escopo,p.assinatura,CASE
 WHEN l.revogado_em IS NOT NULL THEN 'REVOKED'
 WHEN l.fim < (current_timestamp AT TIME ZONE 'America/Sao_Paulo')::date THEN 'EXPIRED'
 WHEN p.id IS NULL OR u.id IS NULL OR (l.pedido_id IS NOT NULL AND o.situacao IS DISTINCT FROM 'PAGO')
   OR (l.id_conta IS NOT NULL AND NOT EXISTS (SELECT 1 FROM estudo.vinculos_licenca v
     WHERE v.id_conta=l.id_conta AND v.id_usuario=l.titular_id AND v.papel='OWNER')) THEN 'SUSPENDED'
 WHEN coalesce(l.embargo,l.inicio) > (current_timestamp AT TIME ZONE 'America/Sao_Paulo')::date THEN 'SCHEDULED'
 ELSE 'ACTIVE' END AS situacao
FROM estudo.licencas_estudos l LEFT JOIN estudo.publicacoes_licenciaveis p ON p.id=l.publicacao_id
LEFT JOIN estudo.pessoas_licenca u ON u.id=l.titular_id LEFT JOIN estudo.pedidos_estudos o ON o.id=l.pedido_id;

CREATE VIEW estudo.leituras_licenca AS
SELECT l.id,l.publicacao_id,l.escopo,l.assinatura,l.modalidade,l.pdf,l.exportar,l.embargo,l.fim,
       coalesce(a.usuario_id,l.titular_id) AS usuario_id
FROM estudo.estado_licencas l
LEFT JOIN estudo.assentos_estudos a ON l.id_conta IS NOT NULL AND a.licenca_id=l.id AND a.revogado_em IS NULL
WHERE l.situacao='ACTIVE' AND (l.id_conta IS NULL OR EXISTS (
  SELECT 1 FROM estudo.vinculos_licenca v WHERE v.id_conta=l.id_conta
    AND v.id_conta_usuario=a.id_conta_usuario AND v.id_usuario=a.usuario_id));

-- A linha da solicitação serializa o atendimento existente e a emissão do convite.
CREATE FUNCTION estudo.conceder_licenca(p_ator bigint,p_solicitacao bigint,p_revisao bigint,p_publicacao bigint,
  p_conta bigint,p_quantidade integer,p_inicio date,p_fim date,p_embargo date,p_pdf boolean,p_exportar boolean,p_nota text)
RETURNS text LANGUAGE plpgsql AS $$
DECLARE
  s estudo.solicitacoes%ROWTYPE;
  perfil text;
  modalidade text;
  chave bigint;
  hoje date:=(current_timestamp AT TIME ZONE 'America/Sao_Paulo')::date;
BEGIN
  IF NOT EXISTS(SELECT 1 FROM estudo.pessoas_licenca WHERE id=p_ator AND is_admin) THEN RETURN 'DENIED'; END IF;
  IF p_inicio IS NULL OR p_fim IS NULL OR p_fim<greatest(hoje,p_inicio) OR p_quantidade NOT BETWEEN 1 AND 999999
    OR p_embargo NOT BETWEEN p_inicio AND p_fim OR length(btrim(p_nota)) NOT BETWEEN 1 AND 1000 THEN RETURN 'INVALID'; END IF;
  SELECT r.* INTO s FROM estudo.solicitacoes r JOIN estudo.produtos pr ON pr.id=r.produto_id
    WHERE r.id=p_solicitacao AND pr.codigo='anual-2026' FOR UPDATE OF r;
  IF NOT FOUND OR s.status NOT IN ('PENDING','INVITED') OR NOT EXISTS (SELECT 1 FROM estudo.pessoas_licenca WHERE id=s.usuario_id) THEN RETURN 'REQUEST'; END IF;
  IF (SELECT max(h.id) FROM estudo.auditoria_comercial h WHERE h.entidade='request' AND h.entidade_id=s.id
        AND h.acao IN ('ANNUAL_INQUIRY','ANNUAL_INQUIRY_REVIEW')) IS DISTINCT FROM p_revisao THEN RETURN 'CONFLICT'; END IF;
  IF EXISTS(SELECT 1 FROM estudo.licencas_estudos l WHERE l.solicitacao_id=s.id AND l.revogado_em IS NULL AND l.fim>=hoje) THEN RETURN 'EXISTS'; END IF;
  IF NOT EXISTS(SELECT 1 FROM estudo.publicacoes_licenciaveis WHERE id=p_publicacao AND produto_id=s.produto_id) THEN RETURN 'PUBLICATION'; END IF;
  SELECT a.detalhes->>'profile' INTO perfil FROM estudo.auditoria_comercial a
   WHERE a.entidade='request' AND a.entidade_id=s.id AND a.acao='ANNUAL_INQUIRY' ORDER BY a.id DESC LIMIT 1;
  IF perfil='IMPRENSA' AND s.kind='EDITORIAL' THEN modalidade:='PRESS';
  ELSIF perfil='INDIVIDUAL' AND s.kind='PROFISSIONAL' THEN modalidade:='PERSONAL';
  ELSIF perfil IN ('EMPRESA','INSTITUICAO') AND s.kind='PROFISSIONAL' THEN modalidade:='COMPANY';
  ELSE RETURN 'REQUEST'; END IF;
  IF modalidade='COMPANY' THEN
    IF NOT EXISTS (SELECT 1 FROM estudo.vinculos_licenca WHERE id_conta=p_conta AND id_usuario=s.usuario_id AND papel='OWNER') THEN RETURN 'OWNER'; END IF;
  ELSIF p_conta IS NOT NULL OR p_quantidade<>1 THEN RETURN 'PERSONAL'; END IF;
  IF (p_embargo IS NOT NULL AND modalidade<>'PRESS') OR (modalidade='PRESS' AND p_exportar) THEN RETURN 'PRESS'; END IF;
  INSERT INTO estudo.licencas_estudos(publicacao_id,solicitacao_id,titular_id,id_conta,modalidade,quantidade,
      inicio,fim,embargo,pdf,exportar,concedido_por)
    VALUES(p_publicacao,s.id,s.usuario_id,p_conta,modalidade,p_quantidade,p_inicio,p_fim,p_embargo,p_pdf,p_exportar,p_ator)
    RETURNING id INTO chave;
  UPDATE estudo.solicitacoes SET status='INVITED',decidido_por=p_ator,decidido_em=clock_timestamp() WHERE id=s.id;
  INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes) VALUES
    (p_ator,'LICENSE_GRANT','study_license',chave,jsonb_build_object('request',s.id,'release',p_publicacao,'kind',modalidade,'note',p_nota)),
    (p_ator,'ANNUAL_INQUIRY_REVIEW','request',s.id,jsonb_build_object('stage','INVITED','reply','Convite registrado. Consulte a vigência na biblioteca.'));
  RETURN 'OK';
END $$;

CREATE FUNCTION estudo.revogar_licenca(p_ator bigint,p_licenca bigint,p_versao integer,p_nota text)
RETURNS text LANGUAGE plpgsql AS $$
DECLARE l estudo.licencas_estudos%ROWTYPE;
BEGIN
  IF NOT EXISTS(SELECT 1 FROM estudo.pessoas_licenca WHERE id=p_ator AND is_admin) THEN RETURN 'DENIED'; END IF;
  IF length(btrim(p_nota)) NOT BETWEEN 1 AND 1000 THEN RETURN 'INVALID'; END IF;
  SELECT * INTO l FROM estudo.licencas_estudos WHERE id=p_licenca FOR UPDATE;
  IF NOT FOUND OR l.versao IS DISTINCT FROM p_versao OR l.revogado_em IS NOT NULL THEN RETURN 'CONFLICT'; END IF;
  UPDATE estudo.licencas_estudos SET revogado_em=clock_timestamp(),revogado_por=p_ator,versao=versao+1 WHERE id=l.id;
  UPDATE estudo.assentos_estudos SET revogado_em=clock_timestamp(),revogado_por=p_ator WHERE licenca_id=l.id AND revogado_em IS NULL;
  INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
   VALUES(p_ator,'LICENSE_REVOKE','study_license',l.id,jsonb_build_object('note',p_nota,'version',l.versao));
  IF l.solicitacao_id IS NOT NULL THEN
    UPDATE estudo.solicitacoes SET status='PENDING',decidido_por=NULL,decidido_em=NULL
      WHERE id=l.solicitacao_id AND status='INVITED' AND NOT EXISTS (
        SELECT 1 FROM estudo.licencas_estudos r WHERE r.solicitacao_id=l.solicitacao_id AND r.id>l.id);
    IF FOUND THEN
      INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
        VALUES(p_ator,'ANNUAL_INQUIRY_REVIEW','request',l.solicitacao_id,
               jsonb_build_object('stage','IN_REVIEW','reply','O convite foi revogado. A solicitação voltou para análise.'));
    END IF;
  END IF;
  RETURN 'OK';
END $$;

-- Um titular ativo aloca ou retira um leitor por vez. A versão da licença protege o limite total.
CREATE FUNCTION estudo.assento_licenca(p_ator bigint,p_licenca bigint,p_versao integer,p_email text,p_assento bigint)
RETURNS text LANGUAGE plpgsql AS $$
DECLARE l estudo.licencas_estudos%ROWTYPE; m estudo.vinculos_licenca%ROWTYPE; chave bigint;
BEGIN
  SELECT * INTO l FROM estudo.licencas_estudos WHERE id=p_licenca AND titular_id=p_ator AND id_conta IS NOT NULL FOR UPDATE;
  IF NOT FOUND OR NOT EXISTS(SELECT 1 FROM estudo.estado_licencas WHERE id=l.id AND situacao IN ('ACTIVE','SCHEDULED')) THEN RETURN 'DENIED'; END IF;
  IF l.versao IS DISTINCT FROM p_versao THEN RETURN 'CONFLICT'; END IF;
  IF (p_assento IS NULL)=(p_email IS NULL) THEN RETURN 'INVALID'; END IF;
  IF p_assento IS NULL THEN
    IF (SELECT count(*) FROM estudo.assentos_estudos WHERE licenca_id=l.id AND revogado_em IS NULL)>=l.quantidade THEN RETURN 'LIMIT'; END IF;
    BEGIN
      SELECT * INTO STRICT m FROM estudo.vinculos_licenca WHERE id_conta=l.id_conta AND email=lower(btrim(p_email)) AND email<>'';
    EXCEPTION WHEN no_data_found OR too_many_rows THEN RETURN 'MEMBER';
    END;
    INSERT INTO estudo.assentos_estudos(licenca_id,usuario_id,id_conta_usuario,concedido_por)
      VALUES(l.id,m.id_usuario,m.id_conta_usuario,p_ator) ON CONFLICT DO NOTHING RETURNING id INTO chave;
    IF NOT FOUND THEN RETURN 'DUPLICATE'; END IF;
  ELSE
    UPDATE estudo.assentos_estudos SET revogado_por=p_ator,revogado_em=clock_timestamp()
      WHERE id=p_assento AND licenca_id=l.id AND revogado_em IS NULL RETURNING id INTO chave;
    IF NOT FOUND THEN RETURN 'CONFLICT'; END IF;
  END IF;
  UPDATE estudo.licencas_estudos SET versao=versao+1 WHERE id=l.id;
  INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes) VALUES
    (p_ator,CASE WHEN p_assento IS NULL THEN 'SEAT_ASSIGN' ELSE 'SEAT_REVOKE' END,'study_license',l.id,
     jsonb_build_object('seat',chave,'version',l.versao));
  RETURN 'OK';
END $$;

-- Funções da conciliação sem rota HTTP. Nenhuma opção de sessão ou argumento liga a venda.
-- O ensaio substitui esta função apenas no PostgreSQL descartável do teste.
CREATE FUNCTION estudo.vendas_estudos_abertas() RETURNS boolean LANGUAGE sql IMMUTABLE AS $$ SELECT false $$;

CREATE VIEW estudo.beneficios_compra_anual AS
SELECT b.id,b.usuario_id,b.produto_id
FROM estudo.beneficios b
JOIN estudo.acessos a ON a.id=b.acesso_id AND a.usuario_id=b.usuario_id AND a.status='ACTIVE'
JOIN estudo.vouchers v ON v.id=a.voucher_id AND v.status='REDEEMED' AND v.resgatado_por=b.usuario_id
JOIN estudo.campanhas c ON c.id=v.campanha_id AND c.codigo='abraceo-anual-2026' AND c.produto_id=a.produto_id
  AND c.beneficio_produto_id=b.produto_id AND c.beneficio_percentual=50
  AND c.status='ACTIVE' AND c.inicio_em<=current_timestamp AND c.fim_em>current_timestamp
JOIN estudo.produtos p ON p.id=b.produto_id AND p.codigo='anual-2026'
WHERE b.status='ELIGIBLE' AND b.percentual=50;

-- A oferta com preço e vigência explícitos só poderá vir de revisão comercial futura.
-- Uma alteração de oferta requer uma oferta nova. Não modificar direitos de pedidos anteriores.
CREATE FUNCTION estudo.oferta_licenca_protegida() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP='UPDATE' AND (to_jsonb(NEW)-'disponivel')=(to_jsonb(OLD)-'disponivel') THEN RETURN NEW; END IF;
 RAISE EXCEPTION 'Crie uma nova versão da oferta.';
END $$;
CREATE TRIGGER oferta_licenca_preservar BEFORE UPDATE OR DELETE ON estudo.ofertas_licenca
  FOR EACH ROW EXECUTE FUNCTION estudo.oferta_licenca_protegida();

CREATE FUNCTION estudo.pedir_estudo(p_ator bigint,p_referencia text,p_oferta bigint,p_beneficio bigint)
RETURNS text LANGUAGE plpgsql AS $$
DECLARE oferta estudo.ofertas_licenca%ROWTYPE; anterior estudo.pedidos_estudos%ROWTYPE; valor bigint; chave bigint;
BEGIN
 IF NOT estudo.vendas_estudos_abertas() THEN RETURN 'CLOSED'; END IF;
 IF NOT EXISTS (SELECT 1 FROM estudo.pessoas_licenca WHERE id=p_ator) THEN RETURN 'DENIED'; END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('pedido-estudo/'||p_referencia,0));
 PERFORM pg_advisory_xact_lock(hashtextextended('comprador-estudo/'||p_ator,0));
 SELECT * INTO anterior FROM estudo.pedidos_estudos WHERE referencia=p_referencia;
 IF FOUND THEN
   IF anterior.comprador_id=p_ator AND anterior.oferta_id=p_oferta AND anterior.beneficio_id IS NOT DISTINCT FROM p_beneficio THEN RETURN 'REPLAY'; END IF;
   RETURN 'CONFLICT';
 END IF;
 SELECT f.* INTO oferta FROM estudo.ofertas_licenca f JOIN estudo.publicacoes_licenciaveis r ON r.id=f.publicacao_id
  WHERE f.id=p_oferta AND f.disponivel AND f.fim>=(current_timestamp AT TIME ZONE 'America/Sao_Paulo')::date FOR SHARE OF f;
 IF NOT FOUND THEN RETURN 'PUBLICATION'; END IF;
 IF oferta.id_conta IS NOT NULL AND NOT EXISTS (SELECT 1 FROM estudo.vinculos_licenca
      WHERE id_conta=oferta.id_conta AND id_usuario=p_ator AND papel='OWNER') THEN RETURN 'OWNER'; END IF;
 IF EXISTS (SELECT 1 FROM estudo.pedidos_estudos p JOIN estudo.ofertas_licenca f ON f.id=p.oferta_id
    WHERE p.comprador_id=p_ator AND p.situacao IN ('PENDENTE','PAGO') AND f.publicacao_id=oferta.publicacao_id
      AND f.id_conta IS NOT DISTINCT FROM oferta.id_conta) THEN RETURN 'DUPLICATE'; END IF;
 valor:=oferta.valor_centavos;
 IF p_beneficio IS NOT NULL THEN
   IF NOT oferta.aceita_beneficio OR valor%2<>0 OR NOT EXISTS (
     SELECT 1 FROM estudo.beneficios_compra_anual b WHERE b.id=p_beneficio AND b.usuario_id=p_ator)
     OR EXISTS (SELECT 1 FROM estudo.pedidos_estudos WHERE comprador_id=p_ator AND beneficio_id IS NOT NULL
         AND situacao<>'CANCELADO') THEN RETURN 'BENEFIT'; END IF;
   valor:=valor/2;
 END IF;
 INSERT INTO estudo.pedidos_estudos(referencia,comprador_id,oferta_id,beneficio_id,valor_centavos)
    VALUES(p_referencia,p_ator,p_oferta,p_beneficio,valor) RETURNING id INTO chave;
 INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
    VALUES(p_ator,'STUDY_ORDER','study_order',chave,jsonb_build_object('offer',p_oferta));
 RETURN 'OK';
END $$;

-- Somente após autenticar a origem fora deste componente. Evento e referência incluem provedor e conta.
CREATE FUNCTION estudo.conciliar_estudo(p_ator bigint,p_evento text,p_referencia text,p_tipo text,p_valor bigint,p_moeda text)
RETURNS text LANGUAGE plpgsql AS $$
DECLARE pedido estudo.pedidos_estudos%ROWTYPE; oferta estudo.ofertas_licenca%ROWTYPE;
 anterior estudo.eventos_estudos%ROWTYPE; chave bigint;
BEGIN
 IF NOT estudo.vendas_estudos_abertas() THEN RETURN 'CLOSED'; END IF;
 IF NOT EXISTS(SELECT 1 FROM estudo.pessoas_licenca WHERE id=p_ator AND is_admin) THEN RETURN 'DENIED'; END IF;
 IF p_moeda IS DISTINCT FROM 'BRL' OR p_tipo IS NULL OR p_tipo NOT IN ('PAGO','ESTORNADO','CANCELADO') THEN RETURN 'INVALID'; END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('evento-estudo/'||p_evento,0));
 SELECT * INTO pedido FROM estudo.pedidos_estudos WHERE referencia=p_referencia FOR UPDATE;
 IF NOT FOUND OR pedido.valor_centavos IS DISTINCT FROM p_valor THEN RETURN 'MISMATCH'; END IF;
 SELECT * INTO anterior FROM estudo.eventos_estudos WHERE evento=p_evento;
 IF FOUND THEN
   IF anterior.pedido_id=pedido.id AND anterior.tipo=p_tipo AND anterior.valor_centavos=p_valor THEN RETURN 'REPLAY'; END IF;
   RETURN 'CONFLICT';
 END IF;
 IF pedido.situacao<>(CASE WHEN p_tipo='ESTORNADO' THEN 'PAGO' ELSE 'PENDENTE' END) THEN RETURN 'STATE'; END IF;
 IF p_tipo='PAGO' THEN
   SELECT * INTO oferta FROM estudo.ofertas_licenca WHERE id=pedido.oferta_id AND disponivel
     AND fim>=(current_timestamp AT TIME ZONE 'America/Sao_Paulo')::date FOR SHARE;
   IF NOT FOUND OR NOT EXISTS (SELECT 1 FROM estudo.publicacoes_licenciaveis WHERE id=oferta.publicacao_id) THEN RETURN 'PUBLICATION'; END IF;
   IF NOT EXISTS(SELECT 1 FROM estudo.pessoas_licenca WHERE id=pedido.comprador_id) THEN RETURN 'DENIED'; END IF;
   IF oferta.id_conta IS NOT NULL AND NOT EXISTS (SELECT 1 FROM estudo.vinculos_licenca
     WHERE id_conta=oferta.id_conta AND id_usuario=pedido.comprador_id AND papel='OWNER') THEN RETURN 'OWNER'; END IF;
   IF pedido.beneficio_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM estudo.beneficios_compra_anual b
      WHERE b.id=pedido.beneficio_id AND b.usuario_id=pedido.comprador_id) THEN RETURN 'BENEFIT'; END IF;
   INSERT INTO estudo.licencas_estudos(publicacao_id,pedido_id,titular_id,id_conta,modalidade,quantidade,
      inicio,fim,pdf,exportar,concedido_por)
     VALUES(oferta.publicacao_id,pedido.id,pedido.comprador_id,oferta.id_conta,
       CASE WHEN oferta.id_conta IS NULL THEN 'PERSONAL' ELSE 'COMPANY' END,
       oferta.quantidade,oferta.inicio,oferta.fim,oferta.pdf,oferta.exportar,p_ator) RETURNING id INTO chave;
 ELSIF p_tipo='ESTORNADO' THEN
   UPDATE estudo.licencas_estudos SET revogado_em=coalesce(revogado_em,clock_timestamp()),
          revogado_por=coalesce(revogado_por,p_ator),versao=versao+1 WHERE pedido_id=pedido.id RETURNING id INTO chave;
   UPDATE estudo.assentos_estudos SET revogado_em=clock_timestamp(),revogado_por=p_ator WHERE licenca_id=chave AND revogado_em IS NULL;
 END IF;
 INSERT INTO estudo.eventos_estudos(evento,pedido_id,valor_centavos,tipo) VALUES(p_evento,pedido.id,p_valor,p_tipo);
 UPDATE estudo.pedidos_estudos SET situacao=p_tipo WHERE id=pedido.id;
 INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
   VALUES(p_ator,'STUDY_'||p_tipo,'study_order',pedido.id,jsonb_build_object('license',chave));
 RETURN 'OK';
END $$;

REVOKE ALL ON estudo.publicacoes_licenciaveis,estudo.pessoas_licenca,estudo.vinculos_licenca,
  estudo.ofertas_licenca,estudo.pedidos_estudos,estudo.eventos_estudos,estudo.licencas_estudos,
  estudo.assentos_estudos,estudo.estado_licencas,estudo.leituras_licenca,estudo.beneficios_compra_anual FROM PUBLIC;
REVOKE ALL ON FUNCTION estudo.conceder_licenca(bigint,bigint,bigint,bigint,bigint,integer,date,date,date,boolean,boolean,text),
  estudo.revogar_licenca(bigint,bigint,integer,text),estudo.assento_licenca(bigint,bigint,integer,text,bigint),
  estudo.vendas_estudos_abertas(),estudo.oferta_licenca_protegida(),estudo.pedir_estudo(bigint,text,bigint,bigint),
  estudo.conciliar_estudo(bigint,text,text,text,bigint,text) FROM PUBLIC;
