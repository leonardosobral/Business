# Acompanhamento de erros sem arquivo de origem

Algumas exceções do Road Runners chegam com `TEMPLATE` vazio. Nesses casos, a assinatura do emissor não contém a rota. O cabeçalho produzido por `ErrorReporter.logHtml()` ainda identifica o script da requisição.

O normalizador do Business aceita esse caminho somente com assinatura de 64 dígitos hexadecimais, tipo e ambiente válidos e cabeçalho do Road Runners seguido de uma rota CFML simples. A identidade `reporter-route-v1` inclui site, ambiente, tipo, rota e assinatura. Ela permanece distinta da identidade de uma exceção que informa o arquivo de origem. Uma URL no corpo da mensagem, um caminho ambíguo ou uma assinatura ausente não bastam para juntar problemas.

## Conferência de 24/12/2026

O identificador de requisição confirmou 325 rotas nos registros locais. Os cabeçalhos originais em `tb_log` confirmaram todas elas e mais 61 da busca. Uma ocorrência sem rota de script confiável permaneceu separada.

Foi usado o procedimento de prévia e aplicação de `ErrorTriage.regroupFingerprints` restrito aos 386 IDs conferidos. A prévia validou cada assinatura, versão e destino. Os 9 destinos continuaram abertos. Os 377 IDs de origem mantêm o histórico de consolidação com o destino, sem baixa por correção. A segunda prévia não encontrou outras duplicatas nesse conjunto.

As verificações de correções usam `ErrorTriage.save` com controle de versão e duas transições, primeiro para publicado e depois para verificado. Para um incidente operacional encerrado, a evidência registra a hora de restabelecimento usada como referência. A coleta continua reabrindo problemas com ocorrências posteriores.

O arquivo anterior do normalizador, a cópia dos 786 problemas com seus históricos e ocorrências e as prévias de manutenção estão protegidos em `/var/backups/business-triage-20261224-34r1zih7/` no servidor. Não restaurar os dados em bloco sobre trabalho posterior. Para uma correção administrativa, consultar os IDs e as versões no histórico e registrar a nova transição.
