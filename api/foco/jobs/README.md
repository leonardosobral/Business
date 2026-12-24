# Vinculador Foco Radical

Implementacao automatizada hospedada no Business. O endpoint original no
RunnerHub permanece disponível para compatibilidade, mas o cron principal deve
usar este endpoint.

## Preparacao

1. Aplicar `foco_match_schema.sql` no banco usado pelo Business.
2. Configurar `focoApiToken` em `config/business.local.cfm`.
3. Configurar o token Bearer em `cronSecrets.business_foco_eventos`.
4. Aplicar `administracao/cron-jobs/foco_event_match_job.sql`.

O arquivo local e lido em toda requisicao e nao exige reinicio do ColdFusion.
Durante a migracao, se `business_foco_eventos` estiver ausente, o endpoint e o
executor do cron reutilizam automaticamente `runnerhub_foco_eventos`.

## Requisição

O exemplo usa os limites padrão do endpoint. Em 21/12/2026, o job 8 do Business estava configurado para lotes de até 20 eventos a cada 60 minutos, com `minReviewScore=70`, `autoLinkScore=80`, `autoLink=true` e `dryRun=false`. A agenda tem configuração própria.

```http
POST https://business.roadrunners.run/api/foco/jobs/match-events.cfm
Authorization: Bearer {jobToken}
Content-Type: application/json
```

```json
{
  "limit": 20,
  "pageSize": 20,
  "fromDate": "2023-01-01",
  "minReviewScore": 60,
  "autoLinkScore": 85,
  "autoLink": true,
  "dryRun": false
}
```

- `limit` controla quantos eventos entram por chamada, de 1 a 20.
- `pageSize` controla quantos itens a Foco devolve por página, de 1 a 100.
- `eventId` seleciona um evento específico, inclusive fora da fila normal. Use `dryRun=true` para conferir uma decisão sem gravação.
- `fromDate` restringe a data final mínima quando não há `eventId`.
- `minReviewScore` define a nota mínima das sugestões. O valor padrão é 60.
- `autoLinkScore` define a nota mínima para vínculo automático. O valor padrão é 85.
- `autoLink=false` desativa a decisão automática sobre candidatos. Ainda permite salvar a busca quando `dryRun=false`.
- `dryRun=true` consulta as galerias e calcula a decisão sem reservar eventos, gravar candidatos ou alterar vínculos e marcadores.
- `publicAuditOnly=true` executa apenas a conferência pública. Use `{"publicAuditOnly":true,"eventId":10612,"dryRun":true}` para diagnosticar uma prova sem gravações.

## Botão de fotos nas páginas públicas

O job 8 verifica as páginas ao terminar a busca horária de galerias, inclusive quando a busca está ociosa. A consulta parte de todos os vínculos com `status='active'`, sem aplicar o corte de data ou de modalidade da busca. Um `eventId` restringe ambas as etapas à mesma prova.

O [job 33 de fotos públicas](https://business.roadrunners.run/administracao/cron-jobs/?aba=historico&historico_job_id=33#historico-recente) usa a mesma fila e a rota `match-events.cfm?publicAuditOnly=1`. A presença do parâmetro na URL força a execução exclusiva da auditoria, inclusive se o JSON for alterado. O agendador espera dois minutos depois do término e seleciona o job na próxima rodada disponível. O tempo entre inícios inclui a duração do lote e a espera pelo executor. O auxiliar tem timeout de 45 segundos e não repete imediatamente em caso de erro.

Os dois jobs compartilham uma trava, respeitam pelo menos 90 segundos após a última verificação gravada antes de consultar outro lote e verificam até 12 provas por vez. O modo exclusivo permite reduzir esse número com `limit`. A etapa tem orçamento de 25 segundos e procura encerrar até o segundo 105 da requisição principal. Usa uma sessão anônima por lote, uma única requisição em andamento e intervalo mínimo de 1,25 segundo entre inícios, inclusive em redirecionamentos e confirmações de reparo.

Antes de cada lote, o Business consulta a carga média do último minuto no servidor Linux, dividida pelo número de processadores disponíveis. A partir de 0,55, ou sem essa leitura, o teto cai para seis provas. A partir de 0,85 o lote é adiado. Duas respostas de pelo menos 2,5 segundos, duas falhas técnicas ou um HTTP 5xx interrompem o lote e reservam ao menos cinco minutos de pausa. HTTP 429 e 503 reservam pelo menos 15 minutos, considerando também `Retry-After` em segundos até 24 horas. As páginas que não chegaram a ser verificadas ficam na fila.

O rodízio intercala novidades, pendências e páginas mais antigas, dando preferência às ainda não conferidas em cada grupo. Uma página correta volta a ser elegível após 60 horas, ou antes se o cadastro ou vínculo mudar. Isso inclui os registros que tinham prazo de sete dias. A capacidade horária e o tempo disponível determinam o intervalo real. Uma prova futura volta a ser elegível também na virada do dia após o término, no horário de São Paulo. Uma falha volta após uma hora. Três ocorrências consecutivas do mesmo motivo sinalizam revisão e a consulta passa a ser diária.

`public-page.cfm` lê o HTML de `https://roadrunners.run/evento/` sem credenciais. Aceita apenas o redirecionamento 301 para a ficha prevista e verifica a identidade da prova, o botão na área pós-prova, os elementos do modal e o conjunto de IDs, origens e URLs de todas as galerias. Verifica sinais de ocultação no HTML, inclusive nos elementos ancestrais. O cron não executa JavaScript nem faz compras ou consultas às lojas de fotos. A ausência do botão é esperada até o fim da prova e em casos de adiamento ou cancelamento. Uma página com galerias herdadas de uma duplicata segue os critérios de `backend_evento.cfm`.

Com `dryRun=false` e `autoLink=true`, `public-audit.cfm` permite três reparos em fichas diretas, ativas e liberadas para fotos.

- Remover CR/LF no fim de uma tag que retorna 404, se o endereço limpo for único e não colidir com redirecionamentos.
- Normalizar um caminho de galeria `/evento/` para o identificador textual da API em um vínculo automático. Exige o mesmo ID, caminho, período, cidade e UF e uma única opção elegível.
- Desativar um vínculo legado vazio de ID zero quando a página exibe as duas galerias e a válida está confirmada pelo retorno da Foco, pela prova, pelo marcador e pelo estado de vínculo. Preserva a linha como `unlinked`.

O reparo reconfere as versões e travas em transação curta. A consulta HTTP ocorre fora da transação. Apenas um novo acesso à página correta, após a gravação, conta como correção confirmada. Falhas de rede, botão ausente sem defeito comprovado, páginas compartilhadas e destinos incertos não justificam troca de titular ou criação de vínculos.

No servidor do Business, manter o diretório privado `/var/lib/runnerhub-business/foco-public-audit` fora da raiz pública e acessível ao serviço ColdFusion. O arquivo `state.json` guarda prazos, falhas e resultados por prova. Há exclusão mútua no processo ColdFusion e substituição atômica do arquivo. Cada alteração gera um `repair-<id>-<uuid>.json` com os valores para reversão antes do commit. Conferir o estado atual antes de reverter. Em simulação ou com `autoLink=false` a auditoria não grava dados, recibos nem progresso. Não reaplicar o SQL inicial para instalar esta etapa.

O campo `public_audit` contém os totais e o resultado por prova. O [histórico do job 8](https://business.roadrunners.run/administracao/cron-jobs/?aba=historico&historico_job_id=8#historico-recente) e o do auxiliar mantêm na mensagem o resumo, o tempo médio das requisições, o motivo de eventual pausa e os IDs de reparos, novas tentativas e revisões mesmo quando o executor compacta a resposta. A sinalização de revisão da página fica separada dos conflitos de correspondência de provas.

Para instalar o auxiliar em produção, publicar e validar primeiro os módulos de auditoria e o endpoint. Executar uma vez `administracao/cron-jobs/foco_public_audit_job.sql` com o vinculador ativo. O script usa a referência de credencial do vinculador e preserva a configuração de jobs existentes, inclusive uma pausa manual. Para suspender a aceleração, desativar apenas o auxiliar no Business. A conferência do job principal permanece disponível.

## Decisões automáticas

A consulta à Foco usa as datas de início e fim e filtra por cidade. A pontuação considera período, município, UF e semelhança entre o título da galeria e os dois nomes do evento. Desde 22/12/2026, o cron também consulta as páginas oficiais disponíveis para avaliar os candidatos fortes, antes de travar os registros para gravação.

- **Galeria livre.** Data, cidade, UF e pontuação precisam ser compatíveis. Edição, ano, categoria infantil, referência antiga em outro evento ou outro cadastro com o título exato podem impedir o vínculo. Duas galerias compatíveis podem pertencer à mesma prova.
- **Galeria já vinculada.** O job confirma um vínculo próprio compatível sem regravá-lo. Se o titular atual já identifica a prova, o job descarta a sugestão concorrente. Cadastros possivelmente duplicados permanecem separados.
- **Transferência.** Exige no mínimo 80 pontos e respeita um limite configurado maior. A galeria deve constar na resposta atual com ID e caminho, data dentro do período, município e UF exatos e publicação a até um dia da prova. É necessária confirmação adicional, como termos distintivos nas URLs de inscrição ou resultado, outra galeria confirmada, indicação de cadastro principal ou divergência de data corroborada pelos dados da edição. A regra original só transfere um vínculo automático ou legado sem autoria ou anotação manual. A exceção para escolhas manuais está descrita abaixo. Um vínculo já transferido automaticamente não pode voltar por outra transferência automática.
- **Dúvida.** Conflitos sem confirmação, categoria infantil ambígua, galerias anteriores que não reapareceram entre as opções ou concorrência entre destinos plausíveis ficam no painel. Uma dúvida sobre uma transferência impede a gravação parcial de vínculos daquele evento. Uma alternativa livre de baixa confiança só é ignorada automaticamente quando a conciliação identifica que corresponde a outra prova.
- **Nova tentativa.** Uma busca sem resultados ou apenas com galerias ocupadas de baixa confiança volta após 24 horas. Erros técnicos voltam após 30 minutos. Se a transferência liberar um evento que estava em conflito, o job o devolve à fila para nova avaliação.

As reservas duram cinco minutos. Após consultar a Foco, o job confere a tentativa e a revisão do evento e trava os identificadores de galeria em ordem. As alterações de candidatos, vínculos, marcadores e estados são feitas na mesma transação. Uma revisão concorrente que encerrou a reserva prevalece. Candidatos ignorados e vínculos desfeitos ficam protegidos.

## Consulta às fontes oficiais

O módulo `official-review.cfm` usa os campos de site, inscrição e resultado do evento e do titular da galeria. Consulta páginas específicas de domínios autorizados e os calendários compatíveis. Identifica uma única prova por página de evento em JSON-LD ou por formatos reconhecidos da Sympla, ChipRun e Central de Resultados. Nos calendários, exige nome, data e cidade na mesma entrada. O job não faz pesquisa aberta na web, leitura de PDFs ou execução de JavaScript.

O módulo `official-fetch.cfm` aceita HTTPS, valida o domínio e o IP público e mantém a validação do certificado. Não envia credenciais ou cookies e não segue redirecionamentos automaticamente. Limita a resposta a 512 KiB. Nas páginas de evento do Portal das Corridas e de notícias do Atlético Goianiense, admite até 1,5 MiB por página. A mesma página é consultada uma vez por lote. Há até 16 requisições externas de pesquisa, além da paginação restrita de horários descrita abaixo. Após 12 segundos acumulados de consulta ou 65 segundos de processamento do lote, não se iniciam novas consultas. Uma falha de acesso, um bloqueio ou uma página vazia não contam como confirmação. As decisões seguras das regras originais continuam disponíveis.

- **Categorias.** Na análise de duas inscrições, para mover da infantil para a geral, a galeria deve identificar a geral, com resultados nessa ficha, duas páginas confirmadas e horários diferentes. Um título compartilhado só admite a manutenção descrita em “Cobertura fotográfica”.
- **Remarcações.** A inscrição ou o calendário precisa confirmar a nova data ou cidade e o nome da prova deve coincidir. Se os dois registros estiverem marcados como distintos, a exceção exige inscrição compartilhada, mesma cidade e data anterior divergente.
- **Titular existente.** A cronometragem pode confirmar o titular. Para identificar duplicatas, o job também compara os resultados no banco. Exige ao menos 50 coincidências por nome, número e tempo, cobrindo 98% ou mais do maior conjunto, além de indicação de mesma prova. Só as contagens saem do banco. Nenhum resultado é alterado.
- **Escolha manual.** Exige titular, galeria e autor consistentes, sem anotação, com duas provas confirmadas, títulos distintos e identificação exata do destino. Exige locais e horários diferentes ou uma segunda galeria comprovada no titular. Nesse último caso, o marcador já precisa apontar a segunda galeria. A publicação da primeira deve anteceder o início da prova do titular em pelo menos duas horas e a segunda deve ser posterior. A autoria e a data da revisão anterior permanecem no histórico.
- **Galeria antiga.** Um vínculo legado sem intervenção manual só é desativado quando a Foco confirma o cancelamento do próprio ID ou o encerramento das vendas na página identificada e o titular válido fica comprovado. Erros HTTP e ausência na busca não permitem remoção. O vínculo anterior fica como `unlinked`.

As consultas externas terminam antes da transação. O cron compara os cadastros, revisões, titulares, concorrentes e referências com os dados relidos sob bloqueio. Os casos já abertos ficam na fila de revisão, exceto quando há uma reconsulta de publicação agendada. O processamento normal aplica os critérios às próximas buscas elegíveis.

### Pesquisa adicional de conflitos

Desde a versão `2026-12-22.2`, `official-research.cfm` aprofunda a pesquisa quando há uma única galeria candidata, o destino está sem vínculo ativo e as fontes iniciais não revelam contradição. Confere o título atual da galeria na Foco, incluindo data, município e UF. Um endereço antigo pode mencionar a sede ou o ano anterior. A pesquisa usa o texto da página para confirmar a identidade.

- **Referência compartilhada.** Para manter o titular, compara a galeria com o calendário da Catarina Run, a inscrição no Portal das Corridas ou os nomes e a edição das fichas com a mesma galeria e inscrição antiga da Cronoschip. O endereço antigo da Cronoschip é apenas uma referência cadastral.
- **Etapas.** Usa o identificador exato após `#/` nos catálogos da RaceTag e da SuperCrono. Para mudar de município, exige a etapa atual no destino e a anterior no município de origem, além de resultados apenas no destino. Um estado revisado só admite essa transferência se o vínculo for legado, único e sem autoria ou anotação. A data e o autor da revisão permanecem registrados. Para um título abreviado com resultado de outra edição, exige duas inscrições ou páginas da prova confirmadas e ao menos 50 concluintes identificáveis em cada conjunto, sem coincidências de nome e número.
- **Categorias e locais.** Compara as linhas de geral e Kids no calendário da Porto ou os horários e a edição do comunicado do Atlético Goianiense com a inscrição infantil. Para a Track&Field em locais diferentes, pesquisa o nome público da etapa na Fotop, exigindo correspondência da cidade, da data, do local e do número da etapa. Só envia palavras do nome da prova. Um resultado divergente na mesma data e cidade impede a decisão.
- **Nova consulta.** Quando uma pesquisa adicional fica incompleta por indisponibilidade ou limite de consultas, o lote normal pode devolver um novo conflito à fila uma vez, em `pending` com modo `official_retry`. A segunda tentativa sem confirmação mantém o conflito. Uma chamada específica por `eventId` não agenda essa tentativa.

Veja os [oito casos de validação](../../../docs/fixes/2026-12-22-foco-pesquisa-adicional.md) e as fontes usadas em cada um.

### Cobertura fotográfica

A versão `2026-12-22.3` inclui `official-coverage.cfm`. Compara os metadados públicos da Foco com a API, incluindo ID, caminho, nome, município, UF, data e publicação. Os [cinco casos analisados](../../../docs/fixes/2026-12-22-foco-cinco-conflitos.md) documentam os critérios.

- `verified_organizer_logo` confirma o titular de uma galeria já referenciada nos dois cadastros. A sigla CGB só é reconhecida para a edição e o município comprovados e com a assinatura SHA-256 do logotipo conferido. Um logo novo ou alterado requer nova validação.
- `both_categories` mantém o titular e as referências já existentes quando a galeria única nomeia exatamente as duas provas, as inscrições confirmam data, cidade, endereço e horários distintos e o outro cadastro já aponta para o caminho da galeria. Não cria um segundo vínculo.
- `night_coverage` diferencia as edições Kids e noturna de provas com resultados na Cronoserv e programação explícita na Fotop. A prova noturna deve começar entre 18h e 22h e pelo menos 3h30 depois da infantil. Exige uma galeria única sem vídeo, entre 100 e 10.000 imagens de dois ou três fotógrafos. Todas as fotos precisam ter identificador distinto e horário local no dia da prova, de uma hora antes até três horas depois da largada noturna. Pelo menos 90% das fotos de cada fotógrafo devem ter horário igual ou posterior à largada. Apenas um vínculo automático sem intervenção humana pode ser transferido. A separação dos cadastros é preservada.
- A paginação da Foco tem orçamento próprio de até 22 consultas por lote. Não inicia outra página após 15 segundos acumulados de paginação ou 65 segundos do lote. Lê apenas metadados, sem baixar fotos de pessoas ou armazenar URLs de fotos, nomes, horários individuais ou identificadores de imagens. Páginas incompletas, horários incompatíveis, duplicidade e totais divergentes impedem a transferência.
- `unpublished_gallery` mantém um conflito visível quando as inscrições da geral e da Kids indicam a mesma data e hora futuras em locais distintos, com galeria ainda sem fotos, vídeos ou álbuns. O agendamento usa o dia seguinte ao fim da prova, às 12h do banco. A primeira rodada elegível volta a buscar evidência, respeitando revisões posteriores. Só o modo `official_wait_photos` admite essa reconsulta entre os conflitos.

## Como verificar

A resposta inclui a decisão em `results[].match_mode`. As contagens `confirmed` e `transferred` são parte de `linked`. A contagem `dismissed` informa os descartes. O resumo do histórico conserva essas informações mesmo quando o executor compacta a resposta.

| Decisão | Estado | Modo |
|---|---|---|
| Vínculo anterior confirmado | `linked` | `auto_existing_link` |
| Galeria transferida | `linked` | `auto_conflict_verified` |
| Transferência confirmada com fontes oficiais | `linked` | `auto_official_transfer` |
| Titular confirmado por fonte ou coincidência de chegadas | `dismissed` | `auto_official_owner` |
| Titular compatível | `dismissed` | `auto_existing_owner` |
| Opções já rejeitadas | `dismissed` | `previously_rejected` |
| Aguardar publicação das fotos | `conflict` | `official_wait_photos` |
| Conflito em aberto | `conflict` | `competition_conflict` |
| Candidato livre duvidoso | `review` | `candidate_review` |

Os campos `official_additional` e `official_rule` identificam a fonte complementar e o critério confirmado. O contador `official_retries` informa as novas consultas agendadas. Os contadores `official_requests`, `official_verified`, `official_decisions` e `retired` mostram consultas, eventos com evidência web, decisões adicionais e galerias desativadas. A resposta por evento informa os domínios confirmados, sem copiar HTML. Em `dryRun`, os contadores descrevem a simulação.

Em `_codex/tests/cron-jobs/`, execute os geradores `foco-conflict.py`, `foco-official.py`, `foco-research.py`, `foco-coverage.py` e `foco-fetch.py` com Python 3 e rode as saídas em ColdFusion isolado com Jsoup e Apache HttpClient. Para testar as consultas de gravação em memória, execute `node --test _codex/tests/cron-jobs/foco-storage.test.cjs` com `@electric-sql/pglite` disponível no `NODE_PATH`.

Para a auditoria pública, rode também a saída de `foco-public.py` no mesmo ambiente ColdFusion e execute `node --test _codex/tests/cron-jobs/foco-public-*.test.cjs`. Os testes usam HTML sintético e PostgreSQL em memória.

## Modelo de vinculo

A relacao principal fica em `tb_evento_foco_vinculos`, permitindo multiplas
galerias Foco para o mesmo `id_evento`. O `tb_badges` continua recebendo uma
galeria principal para compatibilidade com telas antigas que esperam apenas um
badge `foco`.

## Revisao no Business

Casos ambiguos ficam disponiveis em `/administracao/foco-revisao/`. O administrador
pode vincular uma galeria adicional, ignorar um candidato incorreto, desvincular
uma galeria ativa ou descartar o caso. O Business bloqueia vinculo manual abaixo
de 60 pontos para evitar candidatos fracos. Reaplique `foco_match_schema.sql` ao
instalar essa tela para adicionar a tabela de vinculos multiplos, status de
candidato e campos de auditoria.
