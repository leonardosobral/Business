### 16/12/2026 · UFs e última idade das categorias

**Manutenção da origem.** O recorte considera provas ativas do Brasil até 16/12 e precede a conciliação de fichas duplicadas. As nove consultas mantiveram as versões do notebook. As execuções finais são 463, 462, 465, 456, 454, 455, 458, 464 e 460, na ordem das células 469 a 477. O congelamento anual 442 permanece anterior às correções.

| Conferência geográfica | Antes · 396 | Depois · 462 | Conclusões ainda afetadas |
|---|---:|---:|---:|
| UF ausente ou inválida | 83 | 6 | 0 |
| Cidade vazia | 72 | 11 | 1.559 |
| Provas com resultados sem localidade única no BI | 148 | 60 | 32.446 |
| Incompatibilidades entre chaves de município e UF | 0 | 0 | 0 |

Os grupos se sobrepõem. Foram ajustados **170 cadastros** após a conferência final. Em 77 das 83 fichas da fila de UF, identificamos 76 locais no Brasil e uma prova nos EUA. Na segunda rodada, corrigimos mais 93 fichas, incluindo uma da Guiana. As seis UFs pendentes são 37134, 38352, 43488, 46854, 59220 e 59878. Local da assessoria ou prefixo da cronometragem não comprovam a largada.

- [Cocoa Beach](https://globalcronometragem.com.br/evento.php?slug=cocobeach2026) e [Lethem](https://running.life/pt/event/coffee-milk-internacional-run) somam 71 e 147 conclusões. Os dois cadastros estão preservados no exterior. A próxima carga nacional deve excluir essas 218 conclusões.
- A [Igara Day Run](https://www.trichip.com.br/resultado-evento/igara-day-run-2026) passou de Igara/AC para Canoas/RS. A [etapa Verão da Paraíba](https://ge.globo.com/pb/circuito-das-estacoes/noticia/2026/12/12/circuito-das-estacoes-etapa-verao-acontece-neste-domingo-em-intermares-em-cabedelo.ghtml) largou em Cabedelo. Os kits foram entregues em João Pessoa. Manter a revisão de duplicidade das fichas 37766 e 59909.
- **Resultados da [37644](/eventos/?id_evento=37644&sessao=dados)**. A [prova de Caém/BA](https://cronoschip.com.br/files/uploads/regras/ORoOBPAA1767107952215.pdf#page=1) prevê 150 inscrições e 5 km. Há 953 conclusões em 5 km e outras 606 em 10 km no cadastro. A atribuição de cidade da execução 452 foi revertida e conferida na 462. Recolher a classificação correta e conferir a origem do arquivo vinculado.
- **Fila do BI**. Em 33 das 60 fichas, o ID da localidade aponta para a sugestão única da mesma UF. São 23.258 conclusões. Revisar a geocodificação antes de substituir as grafias. [Boa Esperança do Norte/MT](https://www.ibge.gov.br/cidades-e-estados/mt/boa-esperanca-do-norte.html) aguarda cadastro nas referências locais e do BI, código IBGE 5101837. Confirmar o país da ficha 47128, Santa Elena de Uairén/AC, com a organização.

**Idades · célula 508, execução 461.** A consulta complementar discrimina a regra i06 da célula 473 por faixa, prova e categoria, reunindo as distâncias da edição. São 187.280 conclusões em 2.161 provas após a saída de oito registros de Cocoa Beach. Todos os 1.025 rótulos testados reproduziram a faixa gravada ao passar pela função extrair_faixa_etaria. Nos formatos simples avaliados, a função soma uma unidade ao limite superior quando termina em 4 ou 9. Nos demais casos investigados, deixa de fora a última idade escrita.

| Prova e categoria | Faixa gravada | Evidência em 31/12/2026 |
|---|---|---|
| [Chevrolet Run](/eventos/?id_evento=41096&sessao=dados) · M-36-41 | 36 a 40 | 54 de 282 tinham 41 anos |
| [Terra da Luz](/eventos/?id_evento=41592&sessao=dados) · M3640 e F3640 | 36 a 39 | 88 de 398 tinham 40 anos |
| [Corrida do Vieira](/eventos/?id_evento=39973&sessao=dados) · M1617 | Apenas 16 | 41 de 70 tinham 17 anos |
| [Boníssima Verão](/eventos/?id_evento=36711&sessao=dados) · F3140 | 31 a 39 | 1.032 sem nascimento utilizável. O [item 6.8 do regulamento](https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/74676/d44ebb839fc94da48119c23ff33457a7638985403034696387.pdf#page=7) confirma 31 a 40 nos 5 km, com 463 dessas conclusões. Conferir os 10 e 21 km separadamente. |

Dos 57.046 registros com nascimento plausível, 8.539 em 397 provas estão exatamente na última idade. Em outros 94 a idade continua fora da categoria mesmo com o limite incluído. O estudo prioriza o nascimento. Os 130.234 sem nascimento utilizável exigem mais cuidado. Se todos os limites forem inclusivos, 44.926 conclusões hoje em uma década passariam a abranger mais de uma. Por exemplo, 31 a 40 cruza 30–39 e 40–49. A simulação mede incerteza e não atribui idades individuais.

**Próxima revisão com o DBA.** Conferir o regulamento de cada distância e as categorias adjacentes. Quando os dois extremos forem inclusivos, gravar o limite final mais um no intervalo semiaberto. Exemplo em PostgreSQL, `int4range(36,42,'[)')` inclui os 41. Ajustar a extração para novas coletas, testar em amostra e só então reprocessar o histórico validado. Manter sem idade as categorias sem evidência suficiente. Reexecutar o painel e a célula 508 antes de renovar o anual. Nenhuma faixa ou data de nascimento foi modificada nesta rodada.
