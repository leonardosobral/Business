import notebook17
from gerar import *
p=Q/'registro.md'
doc=P.parents[1]/'docs'/'2026-12-17_manutencao_anual.md'
v=query("""SELECT jsonb_build_object('c',(SELECT jsonb_build_object('id',id,'v',version,'md',md5(content),'s',content,'n',notebook_id) FROM estudo.notebook_cells WHERE id=478 AND notebook_id=70 AND NOT archived),'a',to_regclass('estudo.fat_perfil_br_2026_20261217_audit')::text)::text AS payload""")
old=v['c']
print('Recibo no momento da revisão',v['a'])
assert old['s']==p.read_text().strip() and old['v']==10 and old['md']==read('nota-cel')['md']
intro='## Registro de decisões e fontes\n\n'
assert old['s'].startswith(intro)
nota="""### 17/12/2026 · Pendências adicionais encontradas depois de preparar a carga 515

**O cenário da próxima revisão tem 6.858.431 conclusões.** A carga interna da célula 515 foi preparada com 6.859.404 até 16/12 e ainda inclui três cópias no Paraná. A simulação da célula 519, execução 502, desconta 973 conclusões, das quais 547 femininas. O cenário passa a 12.487 provas cadastradas, 8.000 com coleta, 7.952 com conclusões e 3.729.310 conclusões femininas. Reconciliar os meses, o calendário, o perfil e os pares de edições antes de atualizar o leitor. Não somar os totais repetidos nas linhas da simulação.

**Como localizar cópias que têm tempos diferentes.** A célula 516, execução 499, procura o mesmo arquivo de cronometragem na mesma data e UF. A 519 reconfere as chegadas individualmente. O tempo líquido da ficha a manter aparece no campo de tempo bruto da outra em todas as 973 linhas. Em 891 cópias o bruto é menor que o líquido. As três fichas a manter preservam os vínculos de conta. Nenhum cadastro foi removido.

| Prova | Manter | Descontar na próxima versão | Cópias | Bruto menor que líquido na cópia |
|---|---:|---:|---:|---:|
| KR Run | 43452 | 48389 | 438 | 397 |
| Pace e Poeira | 44174 | 50140 | 300 | 287 |
| AMAPAI Run | 38726 | 50138 | 235 | 207 |

**Intervalos vazios.** A célula 517, execução 500, detalha os 254 registros em 28 grupos de prova e categoria. Há 71 com nascimento utilizável. Dos demais, 56 têm indicação recuperável em provas infantis (36 idades individuais na Princesinha da Colina e 20 na categoria de 6 a 9 anos de outras duas provas), 82 usam marcadores sem idade e 45 exigem conferir os rótulos. Destes, 41 estão como `30 A 30 ANOS MAS` na Prosa & Segredo Sunset. A [divulgação da prova](https://corrida.wtennis.com.br/prosa-segredo-sunset-2026-campo-grande/) indica 30 a 39. Solicitar o regulamento ou a classificação corrigida antes de atribuir essa faixa. Não reprocessar esses rótulos em massa.

**Municípios.** A célula 518, execução 501, reúne sugestões de chave municipal para 20 provas com 6.381 conclusões. Checar as fontes caso a caso. Outras seis exigem tratamento separado. A 50140 é a cópia de Pace e Poeira. A 47565 requer atualizar a dimensão para Boa Esperança do Norte, [IBGE 5101837](https://www.ibge.gov.br/explica/codigos-dos-municipios.php). Conferir a largada da Aputrail 46698 e das duas provas de Alphaville 51116 e 51177. A 47128, com 220 conclusões, está cadastrada em Santa Elena de Uairén, AC. A [cobertura do Desafio Elite](https://clicksport.fotto.com.br/en/clicksport1) e o [Itamaraty](https://concordia.itamaraty.gov.br/ApiConcordia/Acordo/integra-acordo-html/6908) apontam para a Venezuela. Validar o local de largada antes de mudar o país. Essas 220 conclusões permanecem no cenário acima."""
notebook17.cells=lambda:{478:old}
txt=intro+nota+'\n\n'+old['s'][len(intro):]
assert doc.read_text().strip()==(P/'resumo.md').read_text().strip()
assert 71+56+82+45==254 and 6859404-973==6858431
r=cell('nota-adicional',478,txt,markdown=True)
assert r['md']==md(txt) and int(r['v'])==11 and p.read_text().strip()==old['s']
p.write_text(txt+'\n')
doc.write_text('# Manutenção do estudo anual · 17/12/2026\n\n'+nota+'\n\n'+doc.read_text())
