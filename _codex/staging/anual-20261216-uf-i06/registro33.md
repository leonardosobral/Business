### 16/12/2026 · Municípios revisados, origem dos resultados de Caém e simulação de faixas

**Conferência geográfica 466.** Corrigimos a grafia e preenchemos o código IBGE em 33 fichas ativas que já tinham o ID de localidade correto. Conferimos as duas referências de município, a UF e a fila de geocodificação. Preservamos os IDs, UFs, coordenadas e resultados. Nenhum conflito entre chaves na regra g05. Execuções atualizadas de cadastro 467, geografia 466, coleta 468 e organizadores 469. O anual 442 ainda representa a carga anterior.

| Regra | Anterior · 462 | Atual · 466 | Conclusões restantes |
|---|---:|---:|---:|
| Município sem correspondência única no BI, com resultados | 60 | 27 | 9.188 |
| Cidade vazia | 11 | 11 | 1.559 |
| UF ausente ou inválida | 6 | 6 | 0 |

A redução de 32.446 para 9.188 conclusões com município pendente representa 23.258 conclusões conciliadas. Os grupos se sobrepõem. As execuções preservam a lista e os dados de cada etapa.

**Vínculo incorreto confirmado.** A [ficha 37644 de Caém/BA](/eventos/?id_evento=37644&sessao=dados) e a [33084 de São Paulo/SP](/eventos/?id_evento=33084&sessao=dados) apontam para a mesma [classificação da NgTechno](https://cloudngui.z15.web.core.windows.net/#/ranking?idCorrida=CONSCIENCIA). Houve correspondência de 1.559 em 1.559 por número de peito, sexo, percurso e tempos líquido e bruto. São 953 nos 5 km e 606 nos 10 km. A [organização](https://viradadaconsciencia.com.br/8a-corrida-e-caminhada-da-consciencia-move-sao-paulo-no-dia-da-consciencia-negra/) confirma a 8ª Corrida e Caminhada da Consciência em 20/11/2025 no Ipiranga. Os quatro vencedores coincidem com a [publicação da universidade](https://zumbidospalmares.edu.br/corrida-da-zumbi-dos-palmares-marca-o-dia-da-consciencia-negra/).

A ficha 33084 está marcada como completa, sem linhas de resultado. Não encontramos cópia exata do lote em 2025 nem na edição paulistana de 2026. O [regulamento de Caém](https://cronoschip.com.br/files/uploads/regras/ORoOBPAA1767107952215.pdf#page=2) previa 5 km e 150 vagas. A realização e os resultados próprios de Caém seguem sem confirmação. Antes da próxima carga, revisar a transferência do lote e suas dependências para 33084, corrigir os links e os indicadores de coleta, conferir as duas edições e buscar a classificação baiana. Nenhuma transferência ou exclusão foi feita.

**Simulação local de extrair_faixa_etaria.** A função atual soma um ao limite superior apenas quando o último algarismo é 4 ou 9 nas faixas simples. A proposta usa os dois extremos inclusivos, como em `int4range(36,41,'[]')`, que contém os 41 anos. Mantém a prioridade do nascimento plausível no estudo. Sem evidência, a categoria permanece sem faixa. A função e os registros em produção permanecem como estavam.

- **Execução 461**. Dos 1.025 rótulos em alerta, 1.020 passam a incluir a última idade escrita, somando 187.267 conclusões candidatas. Outros cinco abrangem 13 conclusões em sete provas. Em M10 60, F10 60, M14 70, M21 70 e M42 70 o primeiro número coincide com o percurso. Sem o sinal de mais, revisar antes de classificar. F5 60+ informa 60 ou mais.
- **Fora da regra i06**. Em 18.908 conclusões de 82 rótulos com o formato de X até Y anos e mínimo positivo, a função atual começa em zero. A proposta recupera o mínimo. Os volumes medem a interpretação do texto e não equivalem a alterações de idade individual ou de dados gravados.
- **Revisão técnica**. A proposta passou em 60 testes locais e valida a definição anterior antes de substituir a função. As rotinas gera_resultados e nova_gera_resultados podem sobrescrever idade_range ao reimportar. Antes de qualquer reprocessamento, conferir as faixas vizinhas por prova e percurso, preservar correções manuais, separar casos ambíguos e guardar os valores anteriores. Recalcular os controles 473 e 508 antes da próxima carga. O histórico abaixo mantém os valores e hipóteses de cada rodada.
