"""Abertura, sumário e Panorama. Recorte congelado da edição 800/11."""
from itertools import accumulate
from bisect import bisect_right
def num(n):
    return f'{n:,.0f}'.replace(',','.')
def signed(n):
    return ('+' if n>0 else '−' if n<0 else '')+num(abs(n))
def dados(d):
    rows=[]
    def put(p,title,lead,big,caption,kind,chart,head,values,note,base,web):
        rows.append(dict(p=p,title=title,lead=lead,big=big,caption=caption,kind=kind,chart=chart,head=head,rows=values,note=note,base=base,web=web))
    m=d['comparativo']['mensais']
    a,b=[list(accumulate(v['resultados_'+str(y)] for v in m)) for y in (2025,2026)]
    assert (a[-1],b[-1])==(5146648,6813461)
    put(7,'O Brasil soma 1,67 milhão de chegadas a mais',
        'De janeiro a 16 de dezembro, as chegadas passaram de 5.146.648 em 2025 para 6.813.461 em 2026. A diferença entre os dois anos ultrapassou um milhão em agosto.',
        '+32,39%','de crescimento nas chegadas registradas.','line','Chegadas acumuladas no ano',['Mês','2025','2026'],
        [[v['rotulo']+('*' if v['parcial'] else ''),x,num(x),y,num(y)] for v,x,y in zip(m,a,b)],
        'Em 2025, 4.985 provas tiveram pelo menos uma chegada. Em 2026, foram 7.922. A página 64 mostra os meses separadamente.',
        'Todas as modalidades. A data de encerramento define o mês da prova. * Dezembro termina no dia 16 nos dois anos.',[7])
    assert b[6]-a[6]<1000000 and b[7]-a[7]>1000000
    put(8,'Onde aparece o aumento?', 'A maior parte da diferença vem de provas sem uma correspondência segura entre os anos. Nesse grupo, o número de eventos com chegadas passou de 3.169 para 5.883.',
        '89,7%','do saldo nacional veio das provas sem par seguro.','waterfall','Como se forma o saldo de chegadas',['Grupo','Chegadas'],
        [[s,v,signed(v)] for s,v in [('Chegadas nos dois anos',55487),('Só um ano com chegadas',128884),('Outra edição fora do período',-13152),('Sem par seguro',1495594)]],
        'Uma prova sem par pode ter estreado, mudado de data ou de cadastro. Outra possibilidade é que só uma das edições tenha entrado na coleta.',
        'Saldo de 2026 menos 2025 em todas as modalidades. O pareamento exige município, UF e tipo de prova compatíveis.',[8])
    put(9,'Para cada dez provas, mais de cinco cresceram',
        'Nos 1.611 pares, 888 provas ganharam público, 717 perderam e seis repetiram o total do ano anterior. As altas superaram as perdas em 55.487 chegadas.',
        '+3,97%','foi a variação mediana, dando o mesmo peso a cada prova.','waterfall','Ganhos e perdas nas mesmas provas',['Provas','Chegadas'],
        [['888 em alta',307026,'+307.026'],['717 em queda',-251539,'−251.539']],
        'O conjunto cresceu 2,20%. Nessa conta, as maiores provas pesam mais. Sem as dez maiores de 2025, a alta das demais fica em 2,11%.',
        'Chegadas em ambos os anos. A metade central das variações vai de −13,43% a +26,37%. Na web, consulte os pares por UF e por porte.',[9,10,20])
    labels=['1 a 99','100 a 499','500 a 999','1.000 a 4.999','5.000 ou mais']
    sizes=d['panorama_crescimento']['portes']
    change=[s['anos'][1]['chegadas']-s['anos'][0]['chegadas'] for s in sizes]
    assert sum(change)==1666813
    put(10,'A maior fatia veio das provas de mil a 4.999 chegadas',
        'Essa faixa reuniu 1.490 provas em 2026, ante 1.149 no ano anterior. Juntas, elas somaram 654.686 chegadas a mais.',
        '39,3%','do saldo nacional veio dessa faixa de porte.','bars','Saldo de chegadas por porte em cada ano',['Chegadas por prova','Saldo'],
        [[s,n,signed(n)] for s,n in zip(labels,change)],
        'Já em número de eventos, quem mais avançou foi a faixa de 100 a 499 chegadas. Ela passou de 2.417 para 4.185 provas.',
        'Brasil, todas as modalidades. Cada prova entra na faixa do próprio ano. Uma prova pode mudar de faixa e a cobertura pode variar.',[12])
    pairs=[tuple(sum(int(x[j]) for x in v['km']) for j in (1,2)) for v in d['panorama_crescimento']['pares']]
    assert len(pairs)==1611 and list(map(sum,zip(*pairs)))==[2526043,2581530]
    bins=[100,500,1000,5000]
    split=[[sum(b-a for a,b in pairs if bisect_right(bins,(a,b)[j])==k)for j in (0,1)]for k in range(5)]
    assert sum(a for a,b in split)==sum(b for a,b in split)==55487
    put(11,'O ponto de partida muda quem lidera',
        'Pelo porte de 2025, as 622 provas com 100 a 499 chegadas tiveram o maior ganho. Ao reagrupar os mesmos eventos pelo porte de 2026, a liderança passa para as maiores.',
        '+33.332','chegadas no grupo que começou com 100 a 499.','dots','Saldo por faixa, conforme o ano usado para definir o porte',['Chegadas','Porte de 2025','Porte de 2026'],
        [[s,x,signed(x),y,signed(y)]for s,(x,y) in zip(labels,split)],
        'O grupo de 5 mil ou mais perdeu 26.424 chegadas pelo porte inicial e ganhou 35.690 pelo final. A troca de integrantes explica a mudança de sinal.',
        'Teste com os mesmos 1.611 pares. Cada coluna redistribui o mesmo saldo. A leitura principal fixa o porte inicial.',[13])
    matrix=[[0]*5 for i in bins+[0]]
    for a,b in pairs:matrix[bisect_right(bins,a)][bisect_right(bins,b)]+=1
    assert sum(matrix[i][i] for i in range(5))==1272
    put(12,'339 provas mudaram de faixa',
        'Entre 2025 e 2026, 204 provas subiram de porte e 135 desceram. A passagem mais frequente foi de 100 a 499 para 500 a 999 chegadas, com 101 provas.',
        '1.272','provas permaneceram na mesma faixa de porte.','matrix','De qual faixa cada prova saiu e onde chegou?',['2025 / 2026','1–99','100–499','500–999','1.000–4.999','5.000+'],
        matrix,'Na faixa de 5 mil ou mais, 85 provas ficaram, 21 saíram e 16 entraram. Assim, o grupo passou de 106 para 101 eventos.',
        '1.611 pares. Linhas indicam chegadas por prova em 2025 e colunas, em 2026. Cada célula conta provas.',[14])
    put(13,'As provas comparáveis são maiores que a média',
        'Os 1.611 pares representam 20,34% das provas com chegadas e 37,89% das chegadas de 2026. A prova mediana tem 745 chegadas entre os pares e 408 no Brasil.',
        '1.338','chegadas de rua ficaram fora do ranking em 2026.','table','Como a seleção altera o total de chegadas',['Recorte','2025','2026','Variação'],
        [['Todas as modalidades','5.146.648','6.813.461','+32,39%'],['Corridas de rua','5.104.075','6.747.479','+32,20%'],['Rua elegível ao ranking','4.858.631','6.746.141','+38,85%'],['Pares de todas as modalidades','2.526.043','2.581.530','+2,20%']],
        'O ranking excluiu 236 provas de rua em 2025 e uma em 2026, a Run For Cancer Floripa. O cadastro registra a exclusão, mas não informa a razão.',
        'Os recortes se sobrepõem. A elegibilidade ao ranking afeta a análise de porte nas páginas 71 e 72. A prova continua no total nacional.',[22,23])
    put(14,'O crescimento resiste a critérios mais restritos',
        'Das 1.611 correspondências, 1.605 têm vínculo cadastrado. As outras seis foram identificadas pelo nome e somaram 2.851 chegadas a mais.',
        '+2,06%','na seleção que exige vínculo, listas completas e mesmas distâncias.','table','Variação conforme o critério de comparação',['Critério','Pares','Saldo','Variação'],
        [['Todos os pares','1.611','+55.487','+2,20%'],['Vínculo cadastrado','1.605','+52.636','+2,09%'],['Listas completas','1.610','+55.371','+2,19%'],['Mesmas distâncias','1.141','+41.792','+2,12%'],['Os três critérios juntos','1.138','+40.539','+2,06%']],
        'Para associar edições pelo nome, exigimos uma ocorrência única no mesmo município, UF e modalidade, com até 90 dias de diferença no calendário anual.',
        'A marca de lista completa vem do cadastro. Cada linha usa as chegadas de 2025 do respectivo grupo. Os grupos se sobrepõem.',[24])
    put(15,'Os percursos mantidos explicam quase todo o saldo',
        'Nos pares, as distâncias com chegadas nos dois anos ganharam 52.094 registros. A diferença entre percursos que apareceram e desapareceram somou outros 3.393.',
        '470','provas tiveram conjuntos diferentes de distâncias nos dois anos.','waterfall','O que cada percurso acrescenta ao saldo de chegadas',['Percurso','Saldo'],
        [['Distâncias mantidas',52094,'+52.094'],['Só em 2026',189016,'+189.016'],['Só em 2025',-185623,'−185.623']],
        'Nas 162 provas que só ganharam distâncias, os percursos novos trouxeram 28.424 chegadas. Nos percursos que continuaram, houve perda de 10.301.',
        '1.611 pares. A análise compara a distância registrada em cada prova. Diferenças de coleta também podem criar entradas ou ausências.',[25,11])
    put(16,'Quando 42 km e 42,195 km são equivalentes?',
        'Em Curitiba, a distância registrada mudou de 42 para 42,195 km. Ao tratar os dois valores como equivalentes, vemos uma queda de 241 chegadas no percurso.',
        '5','equivalências em quatro pares. Aracaju aparece em dois percursos.','table','Distâncias equivalentes nas duas edições',['Sede','2025 → 2026 · km','Chegadas','Saldo'],
        [['Aracaju, SE','21 → 21,1','2.563 → 5.255','+2.692'],['Aracaju, SE','42 → 42,2','1.372 → 1.952','+580'],['Curitiba, PR','42 → 42,195','3.040 → 2.799','−241'],['Vitória, ES','42 → 42,19','752 → 821','+69'],['Indaial, SC','21 → 21,097','125 → 96','−29']],
        'Com o ajuste, os pares com as mesmas distâncias passam de 1.141 para 1.144. O saldo de todos os pares permanece em 55.487 chegadas.',
        'Teste de equivalência por modalidade. A aproximação não certifica o traçado. Na web, confira os registros originais por prova e método.',[26,27])
    put(17,'Em quatro anos, a base mais que quadruplicou',
        'O total registrado passou de 1,44 milhão para 6,81 milhões de chegadas. Nesse intervalo, a cobertura da coleta passou de 28,64% para 64,16% das provas cadastradas.',
        '+372,29%','de variação nas chegadas observadas de 2023 a 2026.','line','Chegadas registradas até 16 de dezembro',['Ano','Chegadas'],
        [[str(i+2023),v,num(v)] for i,v in enumerate([1442631,3157867,5146648,6813461])],
        'A participação feminina subiu 5,71 pontos percentuais no total. Entre as chegadas de rua com distância válida, a faixa de 5 km avançou de 44,65% para 56,94%.',
        'Acervo revisto em 19/12/2026, com cópias confirmadas descontadas. A série combina mudanças no cadastro, na coleta e no público.',[35,36])
    put(18,'Quando as provas se repetem, o ritmo muda',
        'Em 137 provas presentes nos quatro anos, as chegadas passaram de 357.580 para 547.849. Esse grupo cresceu 53,21% desde 2023, bem abaixo dos 372,29% da base anual.',
        '+0,44%','nas 137 provas entre 2025 e 2026, de 545.444 a 547.849 chegadas.','line','Evolução das chegadas em relação a 2023 = 100',['Ano','Base anual','Mesmas provas'],
        [[str(2023+i),x,str(x).replace('.',','),y,str(y).replace('.',',')] for i,(x,y) in enumerate([(100,100),(218.9,131.1),(356.8,152.5),(472.3,153.2)])],
        'Em 2026, essas provas reuniram 8,04% das chegadas. Exigir quatro edições seguidas favorece eventos com histórico de coleta contínuo.',
        '31 provas ligadas pelo cadastro e 106 pelo nome. Na web, consulte as provas recorrentes, o método e o histórico de cada uma.',[37,38])
    return rows
