# Job 5 da CBAt em 21/12/2026

O [histórico filtrado](https://business.roadrunners.run/administracao/cron-jobs/?aba=historico&historico_job_id=5#historico-recente) registrou 17 falhas seguidas entre 20/12 às 21h19 e 21/12 às 13h45, no horário de Brasília. Em cada uma, a página da [notícia 107233](https://cbat.org.br/noticia/107233/nova-norma-7-aprimora-regras-para-corridas-de-rua) devolveu HTTP 403 ao importador. A API de Conteúdo encerrou o lote com HTTP 500. A listagem trouxe apenas o resumo da matéria, já publicada como conteúdo 1849.

## Comportamento esperado

- A sincronização de notícias recentes pela API tenta ler cada página em toda execução. Diante de HTTP 403, mantém uma matéria publicada com texto e vínculo válidos se a chave, o identificador da origem, a URL, o canal, o título, a data original, a categoria, o resumo e a URL da imagem coincidirem. O histórico exibe o aviso. A matéria preservada conta entre as ignoradas e fica fora do total de duplicatas verificadas.
- Notícias novas, dados divergentes, ausência de corpo, bloqueio de todo o lote, reimportações explícitas e demais falhas continuam gerando erro. O texto integral de uma página bloqueada só pode ser conferido quando a CBAt voltar a entregá-lo.
- Na notícia 107350, duas leituras seguidas produziram HTML diferente apenas nos atributos da proteção de e-mail. O importador desconsidera esses valores na comparação quando a assinatura anterior é reproduzida com o HTML salvo e os demais campos da nova leitura. O HTML original permanece intacto.
- O Business exibe até duas causas distintas no resumo e mantém o identificador do job ao alternar entre Histórico e Erros ou usar Só erros. Limpar volta à listagem geral.

## Validação e recuperação

`python3 -B _codex/scripts/test_cron5_cbat.py` usa o checkout vizinho News e executa no ColdFusion um teste temporário restrito ao próprio servidor. A consulta usa valores simulados em transação somente leitura. O teste não dispara o job. Foram aprovadas 27 verificações do importador e 15 do histórico. Em execução separada, as 14 verificações de extração de novembro também passaram com o código atual.

O agendador executou o lote 579618 em 21/12/2026 às 14h47 de Brasília. A resposta HTTP 200 chegou em 2.793 ms, com 20 itens processados, 19 duplicatas, uma versão preservada com aviso, nenhuma gravação de notícia e zero erros. A leitura do banco confirmou a integridade do conteúdo 1849 e do seu vínculo, além da manutenção do corpo, da capa e do registro de importação de 107350. O job permaneceu ativo a cada 60 minutos.

O backup privado em `backup-20261221-01` contém as versões anteriores em `before/`, os caminhos e hashes em `manifest.json` e o resultado da publicação em `receipt.json`. Para reverter, confira primeiro se o hash atual de cada arquivo corresponde a `after` e se a cópia corresponde a `before`. Restaure somente os arquivos correspondentes, preservando os metadados do manifesto. Não sobrescreva alterações posteriores.
