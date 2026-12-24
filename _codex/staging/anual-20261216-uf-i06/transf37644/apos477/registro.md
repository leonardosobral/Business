### 16/12/2026 · Faixas corrigidas na origem e pendências do anual

**Lote 477 aplicado e conferido.** Alteramos somente a faixa de idade em 179.611 resultados de 2.042 provas ativas. O diagnóstico anterior indicava 187.280 possíveis perdas da última idade. A faixa seguinte precisava começar um ano depois do limite escrito, na mesma prova, distância e sexo. Na Chevrolet Run, os 282 registros M-36-41 agora incluem quem tem 41 anos. A função e a correção dos registros antigos estão concluídas. Não repetir os scripts do DataGrip desta rodada.

| Conferência da base ativa antes de descontar provas duplicadas | Antes | Depois |
|---|---:|---:|
| Possível perda da idade final da faixa | 187.280 | 7.669 |
| Idade em 31/12 fora da categoria | 17.438 | 9.097 |
| Sem faixa cadastrada | 972.719 | 972.719 |
| Sem grupo de dez anos definido | 1.042.562 | 1.086.957 |
| Sem grupo de cinco anos definido | 1.863.531 | 1.880.058 |

**O que mudou na leitura.** Em 6.873.165 conclusões, a parcela sem grupo de dez anos passou de 15,17% para 15,81%. Ao incluir 40 anos, uma faixa de 31 a 40 cruza os grupos de 30 a 39 e de 40 a 49. Sem nascimento válido, não atribuir uma década individual. Essa correção aumentou em 44.395 as conclusões sem década definida. Preservar a idade em 31/12 quando houver nascimento válido. As regras de revisão se sobrepõem.

**Congelamentos do notebook.** Idades na célula 473, execução 480. Categorias em 474, execução 482. Detalhamento em 508, execução 481. A nova célula 509, execução 483, separa 1.016 grupos em 557 provas por percurso, sexo e categoria. Dos 7.669 alertas restantes, 6.088 não têm nascimento utilizável. Há 4.471 sem faixa seguinte na prova, 2.717 com a sequência apenas em outra distância ou sexo, 468 com sobreposição e 13 com código ambíguo. Nenhum destes casos foi alterado. A célula 509 acompanha a lista da execução 481. Recalcular a 508 para descobrir novos casos.

**Idade zerada na fonte.** Conferimos as classificações completas da [Corrida do Dia do Soldado](https://esportecorrida.com.br/v3/resultado_.php?evt=2715) e da [Corrida e Caminhada Contra o Feminicídio de Niterói](https://esportecorrida.com.br/v3/resultado_.php?evt=2391). Nos 1.062 e 448 resultados, respectivamente, a idade é zero e os únicos códigos são M0015 e F0015. Tratar essas 1.510 idades como desconhecidas na próxima carga caso a cronometragem não forneça dados melhores. Manter as conclusões no total. O intervalo anterior ainda está na origem. Não usar esses dois códigos sozinhos para excluir outras categorias juvenis.

A nova célula 510, execução 484, verifica os dois códigos em toda a base ativa. Das 21.364 ocorrências em 796 provas, 3.455 estão entre os 7.669 alertas. Além das duas provas conferidas, revisar [WSNET Run](/eventos/?id_evento=41495&sessao=dados), [IBBANA Run](/eventos/?id_evento=43491&sessao=dados) e [PX Run](/eventos/?id_evento=47602&sessao=dados). Juntas, têm 598 conclusões com o mesmo padrão. Conferir as fontes antes de decidir.

**Antes de renovar o anual.** Preservamos os congelamentos anteriores. O comparativo auxiliar 20261216_r2 tem 3.118 linhas para os 1.559 IDs transferidos de Caém. Na origem, todos aparecem uma só vez em São Paulo em 2025. Regerar a carga e conferir os IDs antes de usar o comparativo. As 18 decisões anteriores continuam compatíveis, com desconto líquido de 13.006 conclusões de fichas ativas. A nova triagem identificou 51 pares, dois a mais que na execução 386. Revisar Santos (45955 e 47353, 534 coincidências) e Araraquara (49526 e 59171, 221 coincidências, categorias diferentes em todas). Nenhuma dedução nova aplicada.

**Recuperação.** O lote foi aplicado pelo Business em uma transação, após ensaio de reversão em 8.613 linhas. Conferimos cada ID em uma segunda transação. A cópia restrita do servidor contém as faixas anteriores e o roteiro de reversão do lote i06-477. A tabela de backup prevista no roteiro opcional do DataGrip não foi criada.
