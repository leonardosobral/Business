"""Atualização local das referências da conferência administrativa, sem publicação."""
from pathlib import Path
from consolidar27 import (ler,exigir,uma,numero,fonte,ordem_controles,calendarios,
                          T,DIA,CORTE,hashlib,json,re)
ANT=Path('_codex/staging/anual-20261223')
def prev(k):
    return json.loads((ANT/(k+'.json')).read_text())
def gerar_painel(antes,fs,validos,recibo,meses,controle,pares,edicao):
    exigir(hashlib.sha256(antes.encode()).hexdigest()=='73b22eb344ca9ac7ca902ae52f644c59142bb4b8fd36c1bdbd8ef748a2760511','Rever a versão original de carga.cfm')
    exigir(recibo['status']=='ready_for_review' and recibo['cutoff']==CORTE and recibo['loaded_at'][:10]==DIA and
           re.fullmatch('[0-9:,]+',recibo['snapshot_id']),'Recibo')
    validos=ordem_controles(validos,recibo)
    ed,fis=calendarios(meses,recibo,pares)
    for i in (589,574,590,575):
        exigir(int(fs[str(i)]['cell'])==i and fs[str(i)]['date'][:10]==DIA,'Referência da célula '+str(i))
    exigir(fonte(edicao)[1:]==(418,20,1),'A nova revisão precisa ser a 20 da 418')
    novos={802:validos[1],804:validos[3],812:controle,835:edicao,
           806:fs['589'],807:fs['574'],808:fs['575'],809:fs['590']}
    velhos={802:prev('validos')[1],804:prev('validos')[3],812:prev('runControle'),835:prev('run418'),
           806:prev('fontes23')['589'],807:prev('fontes23')['574'],808:prev('fontes23')['575'],809:prev('fontes23')['590']}
    refs={k:fonte(d,k in [802,804])for k,d in novos.items()}
    exigir(len(set(x[0] for x in refs.values()))==8,'Execuções repetidas no painel')
    exigir(recibo['quality']['duplicidades']['md5_resultado']==novos[802]['md'],'Divergência da decisão da carga')
    for k,n in [(804,24),(806,24),(812,24),(807,1),(809,1)]:exigir(refs[k][3]==n,('Conferir volume',k))
    # O gerador não substitui sequências de dígitos em hashes nem nos estilos CSS.
    s=antes
    for a,b,n in [('-12-22','-12-26',6),('22/12','26/12',4),('23/12','27/12',9),
                  ('22 de dezembro','26 de dezembro',4),('até o dia 22','até o dia 26',1),
                  ('até 22</cfif>','até 26</cfif>',1),('20261223_audit','20261227_audit',2),
                  ('363004074:363004074:',recibo['snapshot_id'],2)]:
        s=uma(s,a,b,n)
    for k,(r,c,v,n) in refs.items():
        if k in (802,835):continue
        base=next(x for x in s.splitlines() if f'(r.id={k} AND r.cell_id=' in x)
        alvo,nc=re.subn(r'r\.cell_version=\d+',f'r.cell_version={v}',base)
        exigir(nc==1,('versão',k))
        if k==808:alvo=uma(alvo,'r.row_count>0',f'r.row_count={n}')
        s=uma(s,base,alvo)
    s=uma(s,'AND x.cell_version=19','AND x.cell_version=20')
    for k,d in novos.items():
        s=uma(s,velhos[k]['md'],d['md'])
    ids={str(k):str(d[0]) for k,d in refs.items()}
    ids.update({'604':str(refs[804][1]),'607':str(refs[812][1])})
    for k,n in [(804,6),(806,5),(812,5),(809,5),(807,4),(808,4),(604,2),(607,2),(802,2),(835,2)]:
        exigir(len(re.findall(r'\b'+str(k)+r'\b',s))==n,('Ocorrências da referência',k))
    s=re.sub(r'\b(?:'+ '|'.join(ids)+r')\b',lambda m:ids[m[0]],s)
    # Totais por indicador, ano e escopo. Valores podem coincidir com os da versão anterior.
    def totais(rows,a,k):
        return sum(x[k] for x in rows if x['ano']==a)
    valores=[]
    for kind,serie,campos in [('Antes',fis,['participacoes']),('',ed,['participacoes','femininas','cadastradas','coletadas','com_conclusoes'])]:
        for a in [2025,2026]:
            for campo in campos:
                pre='fis_' if kind else ''
                anterior=totais(prev('controleMeses'),a,pre+campo)
                atual=totais(serie,a,campo)
                exigir(type(atual) is int and atual>0,'Total inválido')
                nome=f'cargaTotais{kind}[{a}].{campo}!='
                s=uma(s,nome+str(anterior),nome+str(atual))
                valores.append(nome+str(atual))
    exigir(all(s.count(x)==1 for x in valores) and len(valores)==12,'Lista de volumes')
    d=totais(ed,2026,'participacoes')-totais(prev('controleMeses'),2026,'participacoes')
    cad=totais(ed,2026,'cadastradas')-totais(prev('controleMeses'),2026,'cadastradas')
    def sinal(v):return 'a mais' if v>0 else 'a menos'
    if d==0:
        novo='O total de conclusões de 2026 ficou igual ao da edição anterior.'
    else:
        novo=f'A nova edição registra {numero(abs(d))} conclusões {sinal(d)} em 2026.'
    if cad:novo+=f' O calendário de 2026 tem {numero(abs(cad))} provas {sinal(cad)}.'
    anterior=next(x for x in s.splitlines()if 'edicao=800' in x)
    s=uma(s,anterior,'<p>A <a href="/estudo/anual/?ano=2026&amp;edicao=835&amp;pacote=11##resumo">edição 835</a> tinha corte em 22/12. O novo corte inclui mais quatro dias nos dois anos. '+novo+' Coletas posteriores e revisões de cadastro também podem alterar os meses anteriores.</p>')
    s=uma(s,'A próxima carga deve incorporar as correções posteriores. ','')
    s=uma(s,'inclusive nas fichas que receberam resultados desde a última carga.','inclusive nas fichas com duplicidades confirmadas.')
    s=uma(s,'A nova carga já incorpora parte das correções de origem.','A carga considera as correções já aplicadas na origem.')
    exigir('20261223_audit' not in s and s.count('22/12')==1 and '16/12' not in s and 'edicao=800' not in s,'Corte antigo')
    exigir(s[s.index('<style>'):s.index('</style>')]==antes[antes.index('<style>'):antes.index('</style>')],'Estilos alterados')
    exigir(s.count('<cfinclude template="_guard.cfm"/>')==1 and s.count('md5(CAST(')==7,'Acesso e integridade')
    exigir('edicao=835&amp;pacote=11##resumo">edição 835' in s,'Referência da edição anterior')
    exigir(not re.search(r'\b(?:'+'|'.join(map(str,refs))+r')\b',s.split('<cfscript>',1)[1].split('</cfscript>',1)[0]),'Referência antiga no controle')
    return s

def main():
    s=Path('estudo/anual/carga.cfm').read_text()
    pares=ler('pares' if (T/'pares.json').exists() else 'pareamento')
    pronto=gerar_painel(s,ler('fontes27'),ler('validos'),ler('recibo'),ler('controleMeses'),ler('runControle'),pares,ler('run418'))
    f=T/'carga.cfm'
    if f.exists():exigir(f.read_text()==pronto,'Divergência em carga.cfm já gerado')
    else:
        with f.open('x') as out:out.write(pronto)
    print('Conferência local',len(pronto),hashlib.sha256(pronto.encode()).hexdigest())
if __name__=='__main__':main()
