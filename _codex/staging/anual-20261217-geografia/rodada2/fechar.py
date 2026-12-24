from historico import *
reg=Q/'registro.md'
old=reg.read_text().strip()
intro='## Registro de decisões e fontes\n\n'
body="""### 17/12/2026 · Fila municipal zerada após inativação e recoleta

As 12.510 fichas brasileiras ativas até 17/12 têm cidade, UF e município no BI. As sete regras de geografia zeraram na execução 572. Dois municípios abaixo são inferências autorizadas pelo responsável do estudo. A cobertura mede preenchimento e consistência cadastral. A largada dessas duas provas ainda requer confirmação direta.

- **49634 · Outubro Rosa Movimento que Cuida.** Inativada por decisão editorial. Preservados os 141 registros sem tempo final. Não há confirmação de cancelamento. A inativação retira a ficha do recorte ativo.
- **59220 · SOS Mova-se · Paço do Lumiar/MA.** Localidade confirmada pela [galeria do dia 29/11](https://gabrielucas.fotop.com/eventos/primeira-corrida-mova-se/e/367950) e pela identificação da prova na [cronometragem](https://brlive.info/brlive/g-live.html?f=resultados/slz/slz.sosmovase.29112026.clax). IBGE 2107506, BI 420. Dos 130 registros, há 121 conclusões de 5 km (85 F, 36 M). Separados sete participantes da caminhada sem distância, um abandono e uma desclassificação. Uma divergência de sexo e categoria foi mantida conforme a fonte. Para 119 anos de nascimento válidos, a referência é 31/12. Dois ficaram vazios.
- **59878 · MR RUNNERS · Brasília/DF, inferida.** IBGE 5300108, BI 5486. A [assessoria](https://meuritmo.com.br/), a [edição de 2025](https://roadrunners.run/evento/2025-mr-runners/) e o formato da [cronometragem de 2026](https://brlive.info/brlive/g-live.html?f=resultados/bsb/bsb.mrunners.12122026.clax) sustentam a inferência. Coleta parcial de 25 solos (16 F, 9 M), com três voltas de 3,8 km. Excluídos 53 trios completos, três incompletos, quatro desclassificações e dois registros sem identificação suficiente.
- **46854 · 2ª Corrida do Estudante · Canguaretama/RN, inferida.** IBGE 2402204, BI 935. As 19 escolas constam do [anexo VIII municipal, p. 35](https://getpublic.inf.br/uploads/PMCAN/pdf/20260608051637/20260608051637.pdf?t=1780949834&v=1780949834#page=35). A [primeira edição](https://www.focoradical.com.br/evento/20250811-1a-corrida-do-estudante-canguaretama-16561) foi na mesma cidade. Das 165 marcações da [Ingresso84](https://www.ingresso84.com.br/eventos/resultados/p/3), a coleta parcial reteve 94 durações válidas (5 de 300 m, 9 de 600 m, 40 de 900 m e 40 de 1 km), todas masculinas. Não comparar desempenho por sexo nesta prova. Faltam largadas de seis baterias para 66 horários de chegada (64 F e 2 M) e a distância de cinco registros PCD. Descartados os identificadores indevidos do campo de cidade, escola e data de nascimento.

**Controle.** A célula 548 passou de quatro pendências (571) a zero (576). A célula 549 mantém as quatro fichas na auditoria (580). Conferidas 240 chegadas sem duplicação, 101 femininas e 139 masculinas. A base de manutenção passou de 6.872.945 a 6.873.185 conclusões. A execução anual 560 permanece congelada até a próxima carga. Após as nove verificações, quatro regras bloqueantes seguem abertas (86 tempos líquidos zerados, 254 faixas inválidas, 7.669 possíveis perdas de limite superior e 19 provas de maratona sem percurso correspondente). Os grupos podem se sobrepor.

**Distância.** Usar o percurso decimal de tb_resultados, como na carga anual. O resumo por sexo tb_resultados_resumo_2025 confere usando apenas sexo IS NULL para o total. Em 17/12, tb_resultados_resumo.percurso ainda era inteiro. No lote, 79 conclusões de quatro modalidades foram arredondadas nessa tabela. A revisão da tabela é separada da carga de conclusões.
"""
txt=intro+body.strip()+'\n\n### Histórico anterior à recoleta das quatro fichas\n\n'+old[len(intro):]
if __name__=='__main__':
 assert old.startswith(intro) and nb.md(old)==nb.cells()[478]['md']
 assert get('vista')['atual']==[15,nb.md(old)] and get('vista')['ativos']==240
 assert get('revisao')['complete'] and get('revisao')['blocked']==4
 assert sum(r[-1] for r in get('depois')['origem'] if r[1]!=int(r[1]))==79
 assert get('atual-geografia')['metrics']['g01']==[12510,12510]
 assert get('atual-idades')['metrics']['i01'][1]==6873185
 assert len(txt)<80000
 out=nb.cell('nota-final',478,txt,markdown=True,sec=70)
 assert int(out['v'])==16 and nb.md(txt)==out['md']
 assert reg.read_text().strip()==old
 reg.write_text(txt+'\n')
 doc=root/'_codex/docs/2026-12-17_geografia.md'
 hist=doc.read_text();h='# Geografia do estudo anual · 2026\n\n'
 assert hist.startswith(h) and 'Ficha' in hist
 doc.write_text(h+body.strip()+'\n\n### Histórico anterior à recoleta das quatro fichas\n\n'+hist[len(h):])
