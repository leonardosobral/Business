-- Protótipo para os testes em memória. Não executar no Business.
-- Nenhum grant, vínculo de usuário, acesso à publicação ou preço é criado aqui.
CREATE TABLE estudo.pedidos_licenca (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    referencia text NOT NULL UNIQUE CHECK (btrim(referencia)<>''),
    comprador_id bigint NOT NULL REFERENCES public.tb_usuarios(id),
    id_conta bigint REFERENCES public.tb_contas(id_conta),
    produto_id bigint NOT NULL REFERENCES estudo.produtos(id),
    publicacao_id bigint NOT NULL REFERENCES estudo.web_publicacoes(id),
    quantidade integer NOT NULL CHECK (quantidade>0 AND (id_conta IS NOT NULL OR quantidade=1)),
    centavos_brl bigint NOT NULL CHECK (centavos_brl>0),
    criado_em timestamptz NOT NULL DEFAULT clock_timestamp(),
    UNIQUE (id,quantidade),
    UNIQUE (referencia,centavos_brl)
);
-- Somente eventos autenticados e conciliados poderiam chegar aqui por serviço interno.
-- As referências incluiriam o provedor e a conta recebedora.
CREATE TABLE estudo.eventos_licenca (
    evento text PRIMARY KEY CHECK (btrim(evento)<>''),
    referencia text NOT NULL,
    centavos_brl bigint NOT NULL,
    tipo text NOT NULL CHECK (tipo IN ('PAGO','ESTORNADO')),
    recebido_em timestamptz NOT NULL DEFAULT clock_timestamp(),
    FOREIGN KEY (referencia,centavos_brl) REFERENCES estudo.pedidos_licenca(referencia,centavos_brl),
    UNIQUE (referencia,tipo)
);
CREATE TABLE estudo.assentos_licenca (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pedido_id bigint NOT NULL,
    quantidade integer NOT NULL,
    numero integer NOT NULL CHECK (numero BETWEEN 1 AND quantidade),
    usuario_id bigint NOT NULL REFERENCES public.tb_usuarios(id),
    id_conta_usuario bigint REFERENCES public.tb_conta_usuarios(id_conta_usuario),
    concedido_por bigint NOT NULL REFERENCES public.tb_usuarios(id),
    concedido_em timestamptz NOT NULL DEFAULT clock_timestamp(),
    revogado_em timestamptz,
    revogado_por bigint REFERENCES public.tb_usuarios(id),
    CHECK ((revogado_em IS NULL)=(revogado_por IS NULL)),
    FOREIGN KEY (pedido_id,quantidade) REFERENCES estudo.pedidos_licenca(id,quantidade)
);
CREATE UNIQUE INDEX licenca_lugar_ativo ON estudo.assentos_licenca (pedido_id,numero) WHERE revogado_em IS NULL;
CREATE UNIQUE INDEX licenca_usuario_ativo ON estudo.assentos_licenca (pedido_id,usuario_id) WHERE revogado_em IS NULL;
-- Projeção de elegibilidade. O leitor sempre precisaria validar identidade e autorização.
CREATE VIEW estudo.elegibilidade_licenca AS
SELECT a.usuario_id,o.id AS pedido_id,o.id_conta,o.produto_id,o.publicacao_id
  FROM estudo.assentos_licenca a
  JOIN estudo.pedidos_licenca o ON o.id=a.pedido_id
  JOIN estudo.eventos_licenca e ON e.referencia=o.referencia AND e.tipo='PAGO'
  JOIN estudo.produtos p ON p.id=o.produto_id AND p.tipo='ANUAL'
       AND p.status='ACTIVE' AND p.publicacao_id=o.publicacao_id
  JOIN estudo.web_publicacoes w ON w.id=o.publicacao_id AND w.ano=p.ano
 WHERE a.revogado_em IS NULL
   AND NOT EXISTS (SELECT 1 FROM estudo.eventos_licenca est
                    WHERE est.referencia=o.referencia AND est.tipo='ESTORNADO')
   AND ((o.id_conta IS NULL AND a.id_conta_usuario IS NULL AND a.usuario_id=o.comprador_id)
        OR EXISTS (
          SELECT 1 FROM public.tb_contas c
            JOIN public.tb_conta_usuarios m ON m.id_conta=c.id_conta
           WHERE c.id_conta=o.id_conta AND c.status='ATIVA' AND m.status='ATIVO'
             AND m.id_conta_usuario=a.id_conta_usuario AND m.id_usuario=a.usuario_id
        ));
