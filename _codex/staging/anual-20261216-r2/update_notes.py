from validate import *
def notes_after():
 assert int(read('live.json')['id'])==int(execution(418))
 output=execution(418)
 docs={
 417:f"""# Edição anual de 2026 em preparação

[Leitor interno](https://business.roadrunners.run/estudo/anual/?ano=2026) · [Fontes anuais](https://business.roadrunners.run/estudo/?caderno=6&secao=69) · [Conferência](https://business.roadrunners.run/estudo/anual/carga.cfm) · [Manutenção](https://business.roadrunners.run/estudo/?caderno=6&secao=70)

**R2 de 16/12 · rascunho interno**. A execução {output} da célula 418 reúne os congelamentos anuais com corte de 01/01 a 16/12. A última prova com conclusões em 2026 é de 13/12. Faltam a coleta do restante de dezembro, a reconciliação e a aprovação editorial.

A consulta lê os resultados congelados. A execução 351 fornece a ordem e as unidades das séries. O quadro de desempenho de Floripa usa a fonte oficial da execução 210. As fontes, versões e ressalvas de cada capítulo acompanham a saída. Atualize os vínculos da consulta e os textos de edicao_trabalho depois de conferir as fontes com o DBA. Ao congelar a saída, confira novamente o leitor e a exportação. A publicação comercial e a prévia pública têm operação separada.""",
 459:src(459).split('A tabela da próxima célula')[0]+f"""## Base anual R2
A revisão física r2 da célula 484 está carregada e conferida. O controle independente 406 e a execução 440 coincidem em todos os meses. O rascunho administrativo da célula 418, execução {output}, passou a usar os recortes de dezembro. [Abrir o estudo](https://business.roadrunners.run/estudo/anual/?ano=2026).

- 464 a 467 e 479 · calendário, conferência, pares, pendências e idades.
- 485 a 493 · totais de 2025 e 2026, gerações, ritmo, maratonas, cobertura e geografia.
- 494 a 500 · perfil, mapeamento, cadastro de maratonas, inscrições, porte e 5 km.
- 501 a 507 · atividades em três períodos, comparação de gerações, referência da NYRR, consolidação de atividades e triagem de maratonas.

Para fechar o ano, conferir a última versão de cada SQL e repetir a carga, o mapa de pares, os cálculos e o controle de qualidade após as coletas até 31/12 nos dois períodos. Os complementos operacionais de perfil, cadastro e atividades refletem o instante de cada consulta. A carga inicial e os demais congelamentos continuam no histórico.

## Distribuição
"""+src(459).split('## Distribuição\n')[1],
 463:"""## Conferência da R2 · 16/12

A célula 484 da [seção 63](https://business.roadrunners.run/estudo/?caderno=6&secao=63) registra a carga R2. Usamos a data final de 01/01 até 16/12 em ambos os anos. Em 2026 a última prova com resultados é de 13/12. O filtro de ativos excluiu 34 eventos e o mapa da execução 393 retirou outras 17 cópias em 2026. As fichas seguem preservadas no portal.

1. **Calendário · execução 440.** Em 2025 foram 9.180 provas cadastradas, 5.044 com coleta e 5.211.364 conclusões em 5.042 provas. Em 2026 foram 12.495 cadastradas, 8.008 com coleta e 6.861.936 conclusões em 7.960 provas. Coleta exige uma linha de resultado. Para contar uma conclusão exigimos status final 0, homologação e indicação de conclusão.
2. **Conferência · execuções 437 e 439.** Nenhuma divergência por prova nos totais e nas conclusões femininas. Revisar 148 eventos sem localidade no BI, com 70.974 conclusões, e 15 com 86 tempos zerados. A lista tem 163 provas distintas. O panorama inclui essas conclusões. Os filtros de cada tema estão nas respectivas consultas.
3. **Mesmas provas · execução 438.** Há 982 pares, 907 pelo vínculo no portal e 75 pelo nome normalizado. A comparação prioriza o agregador de edições e exige uma prova por ano. Na ausência de vínculo utilizável, consideramos nome, cidade, UF, tipo, proximidade de datas e ordinais. O SQL traz os IDs para reprodução. Refazer o mapa em cada versão.
4. **Variação.** O total registrado nos pares passa de 1.764.735 para 1.787.292 conclusões (+1,28%). Nos 710 pares de mesmas distâncias, passa de 1.419.943 para 1.419.561 (−0,03%). A comparação usa a variação das somas. A cobertura pode mudar e uma pessoa pode concluir várias provas.
5. **Idades e maratonas.** As décadas classificam 5.818.682 conclusões (84,80%) na execução 424. A execução 441 aponta 20 provas com resultado de 42 km sem percurso correspondente e seis sem triagem anterior. Para Floripa, conferir a diferença de 16 entre a carga e os 3.592 concluintes da RaceTag na execução 210. Esta substituição se limita ao desempenho das maratonas.
"""}
 for i,s in docs.items():
  record=f'note-{i}.json'
  if (W/record).exists():continue
  write(i,s)
  r=cf(cfg(inputs(i))+preamble+register+"""report={"cell":cell.id,"v":cell.version};""")
  save(record,r);print(r,flush=True)
if __name__=='__main__':notes_after()
