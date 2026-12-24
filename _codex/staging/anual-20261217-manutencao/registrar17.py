from gerar import *
from common import remote
resumo="""### 17/12/2026 · Provas repetidas e categorias genéricas · corte em 16/12

**Versão interna 20261217.** SQL de carga na seção 63, célula 515. Executar uma única vez no DataGrip. O recibo em `estudo.fat_perfil_br_2026_20261217_audit` é a confirmação da carga. Os números abaixo são controles independentes do notebook. A revisão editorial e a publicação são etapas separadas.

**Provas ativas no Brasil, de 01/01 a 16/12 nos dois anos.** A célula 513, execução 497, confere os 24 meses. Uma coleta exige pelo menos uma linha de resultado. Para contar uma conclusão, o registro precisa ser homologado, concluinte e ter status final zero. Uma pessoa pode concluir mais de uma prova.

| Ano | Cadastradas | Com coleta | Com conclusões | Conclusões |
|---|---:|---:|---:|---:|
| 2025 | 9.180 | 5.045 | 5.043 | 5.212.923 |
| 2026 | 12.490 | 8.003 | 7.955 | 6.859.404 |

**Conciliação com 20261216_r2.** A redução de 2.532 em 2026 soma 1.559 conclusões da prova 33084 em São Paulo, que devem ficar apenas em 2025, 755 cópias em duas provas e 218 conclusões de eventos fora do Brasil (42139 e 49630). Conferir os 1.559 IDs nos dois anos. O comparativo antigo conserva a duplicação desse lote.

**Fichas repetidas.** A triagem 480, execução 492, encontrou 51 pares. Na célula 511, execução 495, 20 têm evidência para contar uma vez e 31 permanecem em revisão. Das 14.899 conclusões nas cópias, 1.138 já saem pelo filtro de atividade. Desconto líquido de 13.761. Preservar os cadastros, os resultados e os vínculos no portal.

- [Corrida da Padroeira em Santos](https://www.apuracaodetempos.com.br/Resultados/1corridadapadroeira/Resultados.html) · 534 chegadas iguais. Manter 45955 e descontar 47353. Conferir à parte quatro registros da classificação PCD antes de considerar nova coleta. Caminhada fora do recorte de corrida.
- [Desafio Fit em Araraquara](https://resultado.chiptiming.com.br/resultados/2026/desafiofit2026) · manter 49526 e descontar 59171. Usar a categoria etária da segunda ficha apenas para as 221 chegadas com correspondência única por nome normalizado, número de peito, distância, sexo e tempo. Qualquer mudança exige nova conferência.

**Idades.** A célula 512, execução 496, identifica 2.108 conclusões sem nascimento e com códigos M0015 ou F0015 em cinco edições inteiras. Manter essas conclusões no denominador e registrar idade, geração e categoria etária desconhecidas na carga. A decisão vale apenas para as cinco fontes conferidas, enquanto os dados coincidirem. Preservar os códigos nas demais provas, inclusive categorias juvenis.

| Edição | Conclusões no estudo | Conferência da fonte |
|---|---:|---|
| [Dia do Soldado](https://esportecorrida.com.br/v3/resultado_.php?evt=2715) · 46804 | 1.062 | Idade zero |
| [Contra o Feminicídio em Niterói](https://esportecorrida.com.br/v3/resultado_.php?evt=2391) · 40541 | 448 | Idade zero |
| [IBBANA Run](https://esportecorrida.com.br/v3/resultado_.php?evt=2549) · 43491 | 124 | Idade zero |
| [PX Run](https://www.cronotag.com.br/v2/resultados_.php?a=1779) · 47602 | 117 | Idade zero. Revisar a diferença de 12 para as 129 linhas da classificação. |
| [WSNET Run](https://globalcronometragem.com.br/evento.php?slug=1%C2%B0+Corrida+Wsnet++Run+2026) · 41495 | 357 | [Regulamento](https://www.sympla.com.br/evento/wsnet-run-solidario-1-edicao/3358362) exige 18 anos. Revisar a diferença de duas para as 359 linhas da classificação. |

**Controle por década.** A célula 514, execução 498, identifica 5.771.445 de 6.859.404 conclusões (84,14%). Restam 1.087.959 sem grupo definido. Usar idade em 31/12 se houver nascimento válido. Sem ele, só atribuir uma categoria que caiba inteira na mesma faixa do gráfico. A célula 473, execução 489, acompanha os 7.669 alertas de limite na origem. As 2.108 exceções estão incluídas nesse universo e recebem tratamento apenas no estudo. Manter os alertas originais visíveis para futuras coletas.
"""
if __name__=='__main__':
 intro='## Registro de decisões e fontes\n\n'
 old=cells()[478]['s']
 assert old.startswith(intro) and old==(Q/'registro.md').read_text().strip()
 txt=intro+resumo.strip()+'\n\n'+old[len(intro):]
 assert int(read('carga-cel')['id'])==515 and md(OUT.read_text())==read('carga-cel')['md']
 r=cell('nota-cel',478,txt,markdown=True)
 assert int(r['v'])==10 and r['md']==md(txt)
 if (Q/'registro.md').read_text().strip()==old:(Q/'registro.md').write_text(txt+'\n')
 write('resumo.md',resumo)
 write(P.parents[1]/'docs'/'2026-12-17_manutencao_anual.md',resumo)
