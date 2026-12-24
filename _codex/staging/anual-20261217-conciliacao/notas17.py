from saldo17 import *
from validar17 import conferir_live
from fila import folder
name='### 17/12/2026 · Conciliação do leitor anual · execução 536'
assert load('live')==load('conferido') and int(load('live')['id'])==536
assert load('saldo-run')['id']=='537' and load('filas')['tratado']==2108
links='[Leitor interno](https://business.roadrunners.run/estudo/anual/?ano=2026) · [Conferência da base](https://business.roadrunners.run/estudo/anual/carga.cfm) · [Fontes](https://business.roadrunners.run/estudo/?caderno=6&secao=69) · [Manutenção](https://business.roadrunners.run/estudo/?caderno=6&secao=70)'
resumo="""**Versão em uso pela equipe.** O rascunho da célula 418, revisão 7, execução 536, usa os resultados agregados e congelados no notebook em 17/12. O corte vai de 01/01 a 16/12 de cada ano. A última prova com conclusões em 2026 é de 13/12. A edição continua em preparação até o fechamento de dezembro e a aprovação editorial.

**Tabela física.** O recibo da carga 515 ainda estava pendente na ativação. Cada agregado tem sua própria execução. Para conferir o estado atual, abra o painel da carga. Se o recibo da versão 20261217 aparecer, compare os volumes brutos com a 497, aplique a dedução da 502 uma única vez e confira os 24 meses com a 503 e as 42 linhas de idade com a 504. A versão anterior continua disponível no histórico, execução 442."""
nota="""**Conferência por prova.** Os calendários 505 e 506 incluem os eventos ativos do Brasil e já excluem as reservas das execuções 495 e 502. Os 24 meses da execução 507 coincidem com a 503. A execução 508 não encontrou divergências no total de conclusões nem nas femininas em nenhuma das 7.952 provas. Uma coleta exige pelo menos uma linha. Para contar uma conclusão exigimos homologação, status final zero e marca de concluinte. Cada participação conta uma vez. A mesma pessoa pode terminar várias provas.

| Ano | Cadastradas | Com coleta | Com conclusões | Conclusões | Femininas |
|---|---:|---:|---:|---:|---:|
| 2025 | 9.180 | 5.045 | 5.043 | 5.212.923 | 2.757.857 |
| 2026 | 12.487 | 8.000 | 7.952 | 6.858.431 | 3.729.310 |

**Mudanças desde a execução 442.** O lote de Caém aparece uma vez em São Paulo em 2025, com 1.559 conclusões no evento 33084. Em 2026 foram descontadas essas 1.559, outras 218 de provas fora do Brasil e 1.728 cópias confirmadas em Santos, Araraquara e no Paraná. A redução líquida foi de 3.505. Não aplicar esses descontos outra vez.

**Comparação das edições · 510.** São 985 pares, 907 pelo vínculo no portal e 78 pelo nome normalizado. O total registrado passou de 1.765.621 para 1.788.335 (+1,29%). Desses pares, 523 cresceram, 460 caíram e dois mantiveram o volume. Nos 713 com as mesmas distâncias, as conclusões passaram de 1.420.829 para 1.420.604 (−0,02%). Usamos a variação das somas. O calendário cadastrado cresceu 36,02% e o volume total observado cresceu 31,57%. A diferença de cobertura impede atribuir todo esse aumento a crescimento de público.

**Idades · 509 e 537.** O resultado por década confere integralmente com a 504. A idade em 31/12 tem prioridade quando há nascimento plausível. Classificamos 5.770.473 conclusões (84,14%). Outras 521.130 têm faixa ampla, 566.645 não têm idade informada e 183 têm faixa inválida sem nascimento utilizável. Uma faixa de 31 a 40 inclui quem tem 40 e cruza duas décadas. Evitar atribuir a década por aproximação. A regra de proximidade vale para gerações.

| Alerta i06 | Na origem | No anual | No anual sem nascimento válido |
|---|---:|---:|---:|
| Código ambíguo | 13 | 13 | 10 |
| Sobreposição no limite | 468 | 468 | 370 |
| Sem faixa seguinte confirmada | 7.188 | 7.186 | 5.706 |
| Total | 7.669 | 7.667 | 6.086 |

**Prioridades.** A execução 537 reconcilia os congelamentos 477, 483 e 506. Os 179.611 ajustes em 2.042 provas permanecem válidos. Não repetir o reprocessamento. Restam 557 provas na origem e 555 no recorte anual. Os 2.108 códigos M0015 ou F0015 sem comprovação, em cinco eventos da 496, já contam como idade desconhecida. Priorizar a revisão das outras 3.978 conclusões sem nascimento válido nesse grupo de alertas. Os alertas se sobrepõem às lacunas acima.

**Localidades, tempos e maratonas.** As 27 UFs fecham o volume nacional. A fila 511 tem 25 provas com cidade e UF, mas sem vínculo com a dimensão do BI (7.329 conclusões), e outras 15 com 86 tempos zerados. Conferir a largada antes de atualizar cada município. A execução 535 aponta 20 provas com resultado de 42 km sem percurso correspondente e seis sem triagem anterior. Para o desempenho de Floripa a fonte oficial 210 mantém 3.592 concluintes, 16 a menos que a base operacional."""
inventory='\n'.join(f"- {lib.titles[i]} · célula {ref(i)[0]} · execução {ref(i)[1]}" for i in [2025,2026,464,465,466,467,479,343,347,354,357,380,351,353,355,359,378,361,362,363,364,405,366,367,368,384,334])
intro='## Registro de decisões e fontes\n\n'
assert src(478).startswith(intro)
docs={
 417:src(417).split('**R2 de 16/12')[0]+resumo+'\n\nA consulta lê os resultados congelados.'+src(417).split('A consulta lê os resultados congelados.')[1],
 459:src(459).split('## Conferência mensal')[0].replace('**16/12/2026','**17/12/2026')+'## Base anual de 17/12\n\n'+resumo+'\n\n'+inventory+"""

As referências de atividades e da NYRR permanecem nas versões anteriores. O leitor reúne 137 séries e 835 indicadores. O CSV tem 834 linhas de dados porque o destaque de mapeamento tem série própria. Recalcular os dois anos até 31/12 após as coletas finais. Ler as últimas versões antes de revisar cada consulta e refazer o pareamento com o calendário completo.

## Distribuição
"""+src(459).split('## Distribuição\n')[1],
 463:'## Conferência de 17/12 · rascunho anual\n\n'+links+'\n\n'+nota,
 478:intro+name+'\n\n'+links+'\n\n'+resumo+'\n\n'+nota+'\n\n### Histórico anterior à execução 536\n\n'+src(478)[len(intro):]}
def main():
 doc=folder/'2026-12-17_manutencao_anual.md'
 origin=Q/'registro.md'
 ver=current()
 assert ver['leitor']==536 and ver['produtos']==load('antes')['produtos']
 assert all(ver['fontes'][str(i)]['md'] in (source(i)['md'],md(txt)) for i,txt in docs.items())
 assert origin.read_text().strip() in (src(478),docs[478])
 for i,txt in docs.items():
  entry=nb.cell('nota'+str(i),i,txt,markdown=True,sec=source(i)['n'])
  assert entry['v']==source(i)['v']+1 and entry['md']==md(txt)
 live=current()
 assert all(live['fontes'][str(i)]['s']==txt for i,txt in docs.items())
 assert live['leitor']==536 and ver['produtos']==live['produtos']
 if origin.read_text().strip()==src(478):origin.write_text(docs[478]+'\n')
 previous=doc.read_text()
 if name not in previous:
  assert previous.startswith('# Manutenção do estudo anual · 17/12/2026\n\n')
  head,body=previous.split('\n\n',1)
  doc.write_text(head+'\n\n'+name+'\n\n'+links+'\n\n'+resumo+'\n\n'+nota+'\n\n[Revisar idades](2026-12-17_idades_anual.csv) · [Localidades e tempos](2026-12-17_localidades_tempos_anual.csv)\n\n### Histórico anterior à execução 536\n\n'+body)
 assert origin.read_text().strip()==live['fontes']['478']['s']
 print('Atualizadas e relidas',list(docs),'recibo',live['recibo'],'rodando',live['executando'])
if __name__=='__main__':main()
