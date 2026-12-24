# Históricos do servidor de aplicações

A implantação de 24/12/2026 mantém os arquivos ativos, a geração de logs do ColdFusion e a configuração nativa de logrotate do Apache. A verificação da montagem usa o UUID informado em `/etc/runnerhub-log-archive.conf` e exige que `/mnt/linode-dados` seja outro sistema de arquivos. O arquivo de configuração contém uma linha `RR_ARCHIVE_UUID=<UUID do volume>`.

## Acervo da transferência inicial

A pasta privada `/mnt/linode-dados/runnerhub-historicos/inicial-20261224/` está fora da expiração do serviço. O acesso é exclusivo do root. O acervo inclui estes diretórios e índices.

- `arquivos/backups/` e `arquivos/tmp/` preservam os nomes dos backups e dos pacotes TAR de outubro. `arquivos.json` registra os caminhos originais, metadados e somas SHA-256. Os históricos de implantação foram selecionados pela idade mínima de 14 dias de toda a árvore, sem arquivos abertos, links, imagens avulsas ou credenciais identificadas. Essa seleção foi pontual.
- `journal/` contém os 14 diários fechados preservados antes do limite. Confira com `journalctl --directory=<diretório> --verify`. O índice é `journal.json`.
- `logs-*/receipt.json` relaciona os 96 arquivos compactados do Apache e 16 históricos do ColdFusion aos nomes originais. Cada registro contém o SHA-256 do original e do arquivo no anexo.
- Em `arquivos.json`, a sequência é dispositivo, inode, modo, UID, GID, número de vínculos, bytes, mtime e ctime em nanossegundos. No recibo dos logs é dispositivo, inode, bytes, mtime, ctime, modo, UID e GID.

## Rotina

O timer `runnerhub-log-archive.timer` dispara diariamente às 03h15 UTC. O serviço executa `/usr/local/sbin/runnerhub-log-archive --daily` pelo Python do sistema. O arquivo de origem é `archive_logs.py`. O timer mantém a rotação independente da disponibilidade do disco. Se faltar a montagem, o arquivamento é pulado. Em caso de UUID incorreto, falha de validação ou risco de reduzir a reserva de 1.536 MiB, o serviço falha antes de retirar a origem afetada.

A rotina seleciona os logs fechados do Apache a partir de `.2.gz` e os `coldfusion-out.N.log` com N a partir de 2 e mais de 24 horas. Os históricos do ColdFusion são compactados antes do envio. Os novos lotes ficam em `/mnt/linode-dados/runnerhub-historicos/rotacao/` por 30 dias. Só lotes próprios com recibo válido, nomes e hashes conferidos são elegíveis à expiração. Para consultar logs antigos de SEO, procure nos recibos pelo nome original e pelo horário de modificação. O monitor de telemetria continua usando o arquivo ativo e o anterior no caminho original.

O limite do journald está em `/etc/systemd/journald.conf.d/80-runnerhub-limits.conf`. O máximo é 256 MiB e cada segmento tem até 32 MiB. A rotação nativa do diário ocorre localmente. O acervo contém os segmentos fechados da transferência inicial.

## Validação e reversão

Use `python3 -B _codex/ops/historicos/test_archive_logs.py` no checkout. No servidor, confira `systemctl list-timers runnerhub-log-archive.timer`, `journalctl -u runnerhub-log-archive.service`, `journalctl --disk-usage` e `df -h / /mnt/linode-dados`. Para prévia, com a variável do arquivo de configuração exportada, execute `/usr/bin/python3 -I -B /usr/local/sbin/runnerhub-log-archive --check`. O modo `--initial` é reservado à transferência inicial.

Para suspender o arquivamento, use `systemctl disable --now runnerhub-log-archive.timer`. Confira o término do serviço antes de mexer no arquivo externo. A rotação nativa segue ativa. Para reverter o limite do journald, retire somente o drop-in citado e reinicie apenas o serviço de diário.

Para restaurar um arquivo, confira primeiro o espaço e o SHA-256. Recupere em um diretório privado novo. Para os históricos do ColdFusion, descompacte e valide o hash original. Para os backups, preserve permissões e propriedade com rsync. Nunca sobrescreva arquivos ativos ou um caminho reaproveitado. Um arquivo no disco anexo, assim como um bind mount, ainda requer backup independente.
