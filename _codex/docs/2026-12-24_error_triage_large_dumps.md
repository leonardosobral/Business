# Agrupamento dos relatórios antigos do ColdFusion

Em um relatório com 141.033 caracteres, o ColdFusion localizou o SQLSTATE
na posição 10.221 usando busca literal. A expressão regular aplicada ao texto
inteiro não retornou a posição. A mesma expressão funcionou com o prefixo de
100.000 caracteres.

Para relatórios acima desse tamanho, `ErrorNormalizer.field` usa o mecanismo
de expressões regulares do Java e conserva o limite de 200.000 caracteres.
O normalizador mantém as regras de identidade existentes, incluindo site,
arquivo, linha, tipo, mensagem, SQLSTATE e detalhe para exceções antigas.
Não usa a URL sozinha para juntar problemas. Um campo incompleto pode manter
um registro separado.

## Conferência

A suíte CFML executou 59 verificações, incluindo dados sintéticos com campos
após o caractere 100.000 e códigos SQL diferentes. A prévia de
`ErrorTriage.regroupFingerprints` foi limitada a 70 casos do OpenResults com
uma ocorrência cada. A aplicação conferiu as versões e o plano da prévia.
Os 70 vínculos foram conferidos antes de confirmar a transação. A segunda
prévia encontrou zero novas consolidações.

Sessenta e sete registros de indisponibilidade do PostgreSQL formaram oito
grupos e três de espera pelo catálogo formaram um. Uma outra falha de banco
já classificada ficou fora da manutenção. Os nove destinos continuaram abertos.
O histórico de cada origem registra o destino. O backup e o plano estão em
`/var/backups/business-hotlist-20261224-a75lj8b9`. O arquivo de runtime anterior
está em `/var/backups/business-triage-large-20261224-lxok7qvx`.
