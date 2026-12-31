"""Consolidação interna anual. Lê a revisão 19 da célula 418 e as referências congeladas da rodada de 27/12. Não se conecta ao banco."""
from pathlib import Path
import datetime, hashlib, json, re

T=Path(__file__).resolve().parent
DIA='2026-12-27'
CORTE='2026-12-26'
CAMPOS=('cadastradas','coletadas','com_conclusoes','participacoes','femininas')
ANTIGAS=[(502,519,1,3),(589,554,1,2),(608,559,1,2),(621,564,1,7),
         (642,566,1,15),(665,572,1,49),(689,578,1,139),(703,582,1,6),
         (715,585,1,15),(727,588,1,5),(783,600,1,38)]
FIXAS={501:431,502:432,505:435,402:210,600:783}
def exigir(cond,msg):
    if not cond:raise ValueError(msg)
def ler(n):
    return json.loads((T/(n+'.json')).read_text())
def literal(s):
    return "'"+s.replace("'","''")+"'"
def jsql(d):
    return literal(json.dumps(d,ensure_ascii=False,separators=(',',':'),allow_nan=False))+'::jsonb'
def numero(n):
    return f'{int(n):,}'.replace(',','.')
def uma(s,k,v,vezes=1):
    exigir(s.count(k)==vezes,(k,s.count(k),vezes))
    return s.replace(k,v)
def fonte(d,controle=False):
    cols=('id','cell_id','version','row_count') if controle else ('id','cell','v','n')
    ids=tuple(int(d[k]) for k in cols)
    exigir(min(ids)>0 and ids[0]>844 and re.fullmatch(r'[0-9a-f]{32}',d['md']),('fonte inválida',ids))
    if controle:
        exigir(d['status']=='ok' and d['igual'] and d['frozen'] and not d['truncated'] and d['sha']==d['assinatura'],ids)
    return ids

def calendarios(meses,recibo,pares):
    periodo={(x['ano'],x['fim']):x for x in recibo['periodos']}
    exigir(pares['corte']==CORTE and pares['referencia']=='2025-12-26' and pares['fonte']=='estudo.edicoes_2025_2026_20261227','Parâmetros do pareamento')
    ed,bruto=[],[]
    exigir(len(meses)==24,'Esperados 24 meses')
    for i,x in enumerate(meses):
        a,m=2025+i//12,1+i%12
        exigir((x['ano'],x['mes'],x['corte'])==(a,m,f'{a}-12-26') and x['confere'] is True and x['divergencias']==0,('conferir mês',a,m))
        for pre,saida in [('',ed),('fis_',bruto)]:
            y={k:x[k] for k in ['ano','mes','corte']}
            y.update({k:x[pre+k] for k in (*CAMPOS,'ultima_prova')})
            exigir(0<y['com_conclusoes']<=y['coletadas']<=y['cadastradas'] and 0<y['femininas']<=y['participacoes'],y)
            exigir(y['ultima_prova'].startswith(f'{a}-{m:02}-') and y['ultima_prova']<=x['corte'],y)
            saida.append(y)
        for k in CAMPOS:exigir(bruto[-1][k]-ed[-1][k]==x['ajuste_'+k],('ajuste divergente',a,m,k))
    for a in (2025,2026):
        for series,esperado in [(ed,pares['calendario'][str(a)]),(bruto,periodo[a,f'{a}-12-26'])]:
            rows=[x for x in series if x['ano']==a]
            for k,key in [('cadastradas','cadastradas'),('com_conclusoes','com_concluintes'),('coletadas','com_coleta'),('participacoes','participacoes')]:
                exigir(sum(x[k] for x in rows)==esperado[key],('divergência',a,k))
            exigir(rows[-1]['ultima_prova']==esperado['ultima_prova'],('data final',a))
        exigir(pares['totais'][str(a)]==pares['calendario'][str(a)]['participacoes'],('participações',a))
    exigir([x['participacoes']for x in bruto[12:]]==[x['rows']for x in recibo['monthly_rows']], 'Fato mensal')
    exigir(sum(x['participacoes'] for x in bruto[12:])==recibo['quality']['eligible']==recibo['quality']['fact'],'Fato anual')
    return ed,bruto

def ordem_controles(validos,recibo):
    d=recibo['quality']['duplicidades']
    m=recibo['quality']['manutencao']
    ids=[d['triagem'],d['execucao'],m['idades_execucao'],m['controle_mensal'],m['controle_idades']]
    por_id={int(z['id']):z for z in validos}
    exigir(len(validos)==len(por_id)==5 and set(ids)==set(por_id),'Inconsistência entre recibo e cinco controles')
    return [por_id[id] for id in ids]
def gerar(sql,fs,validos,recibo,meses,verif,pares,info):
    exigir(hashlib.sha256(sql.encode()).hexdigest()=='2c92bf7a891659cddfc737ee3d6cf2c2c8a92273aa2a7c946967718e5d833c63','A 418 mudou desde a leitura da revisão 19. Revisar alterações.')
    exigir(recibo['cutoff']==CORTE and recibo['status']=='ready_for_review' and recibo['loaded_at'][:10]==DIA,'Data, corte ou estado do recibo')
    exigir(re.fullmatch('[0-9a-f]{64}',recibo['source_script_sha256']) and re.fullmatch('[0-9:,]+',recibo['snapshot_id']),'Identificação da carga')
    data={int(c):x for c,x in fs.items()}
    refs={k:fonte(v)for k,v in data.items()}
    for k,v in refs.items():
        exigir(v[1]==k and str(data[k]['date'])[:10]==DIA,(k,'célula ou data da fonte'))
        datetime.datetime.fromisoformat(data[k]['date'])
    validos=ordem_controles(validos,recibo)
    lotes=[fonte(d,True) for d in validos]
    conferencia=fonte(verif)
    exigir(len(lotes)==5 and lotes[0][3]==lotes[1][3] and [x[3] for x in lotes[3:]]==[24,42] and conferencia[3]==24,'Controles iniciais ou mensais')
    controles=lotes+ANTIGAS+[conferencia]
    exigir(len(set(x[0] for x in controles+list(refs.values())))==42,'Esperados 25 fontes novas e 17 controles independentes')
    exigir(len(set(x[1] for x in controles+list(refs.values())))==42,'Reuso inesperado de célula')
    audit=recibo['quality']
    dup,man=audit['duplicidades'],audit['manutencao']
    exigir([dup['triagem'],dup['execucao'],man['idades_execucao'],man['controle_mensal'],man['controle_idades']]==[x[0] for x in lotes],'Controles do recibo')
    exigir(dup['celula']==lotes[1][1] and dup['versao']==lotes[1][2] and dup['md5_resultado']==validos[1]['md'] and dup['sha256_sql']==validos[1]['sha'],'Decisões do recibo')
    exigir(dup['revisao']=='20261227','Revisão do recibo')
    carga,zeros,sem_percurso,novas=[int(info[k])for k in ('carga','tempo_zero','total','sem_historico')]
    exigir(carga>607 and carga not in {r[1] for r in controles} and 0<=novas<=sem_percurso and 0<=zeros<=audit['zero_time'],'Dados da 574, da 507 ou da carga divergentes')
    ed,bruto=calendarios(meses,recibo,pares)
    total=pares['totais']['2026']
    ultima=datetime.date.fromisoformat(ed[-1]['ultima_prova']).strftime('%d/%m')
    provas=pares['calendario']['2026']['com_concluintes']
    s=sql
    # Ler os vínculos de todas as expressões da última revisão, inclusive os que só são usados indiretamente.
    bloco=re.search(r"WHERE \(n.id,n.cell_id,n.cell_version,n.row_count\) IN \(([^\n]+)\) AND c.version=n.cell_version",s)
    anteriores=[tuple(map(int,x.split(','))) for x in re.findall(r'\(([\d,]+)\)',bloco[1])]
    exigir(len(anteriores)==42 and anteriores[5:16]==ANTIGAS,'Lista anterior de controles')
    old={x[1]:x for x in anteriores[17:]}
    exigir(old.keys()==refs.keys(),'Faltam fontes ou há novas células na 418')
    lista=controles+[refs[k] for k in old]
    s=uma(s,bloco[1],','.join('('+','.join(map(str,v))+')' for v in lista))
    def refsql(a):
        r,c,v,n=a
        return f"WHERE id={r} AND cell_id={c} AND cell_version={v} AND frozen AND status='ok' AND NOT truncated AND row_count={n} AND jsonb_array_length(result->'rows')={n}"
    def rotulo(t,d):
        r,c,v,n=t
        return f'Notebook · célula {c} rev{v} · congelamento {r} · coleta {d}'
    for k,x in old.items():
        if k not in (575,487,503):s=uma(s,refsql(x),refsql(refs[k]))
        if k!=575:exigir(refs[k][3]==x[3] or k in (503,506,492),('Quantidade de linhas divergente',k))
        exigir(refs[k][2]>=x[2],('Revisão antiga',k))
        s=s.replace(rotulo(x,'23/12/2026'),rotulo(refs[k],'27/12/2026'))
    s=uma(s,'Carga de 23/12 e corte de 22/12','Carga de 27/12 e corte de 26/12')
    controles_txt=', '.join(str(t[0]) for t in lotes)
    s=uma(s,'Controles 801 a 805','Controles '+controles_txt)
    s=uma(s,"'pares_execucao',809",f"'pares_execucao',{refs[590][0]}")
    s=uma(s,"'fonte_auditoria' FROM revisao)='825'",f"'fonte_auditoria' FROM revisao)='{refs[496][0]}'")
    s=uma(s,"'provas' FROM quality)='8299' AND g.p->>'resultados'='7057468'",f"'provas' FROM quality)='{provas}' AND g.p->>'resultados'='{total}'")
    s=uma(s,"'tempo_zero' FROM quality)='13'",f"""'tempo_zero' FROM quality)='{zeros}'
 AND (SELECT p->>'total' FROM revisao)='{sem_percurso}'
 AND (SELECT p->>'sem_historico' FROM revisao)='{novas}'""")
    s=uma(s,'estudo.fat_perfil_br_2026_20261223_audit','estudo.fat_perfil_br_2026_20261227_audit')
    s=uma(s,"a.snapshot_id='363004074:363004074:'","a.snapshot_id="+literal(recibo['snapshot_id']))
    s=uma(s,"a.source_script_sha256='d9907382d2de1c9d396d4edb0d23c907c89aa0e74bca62cfa6783c99b34c6a08' AND a.quality->>'eligible'='7106816'",f"a.source_script_sha256={literal(recibo['source_script_sha256'])} AND a.quality->>'eligible'='{audit['eligible']}'")
    s=uma(s,"'controle_mensal'='804' AND a.quality->'duplicidades'->>'execucao'='802'",f"'controle_mensal'='{lotes[3][0]}' AND a.quality->'duplicidades'->>'execucao'='{lotes[1][0]}'")
    s=uma(s,'WHERE n.id=812 AND a @> m',f'WHERE n.id={conferencia[0]} AND a @> m')
    s=uma(s,"'denominador'='7057468'",f"'denominador'='{total}'")
    s=uma(s,"'qualidade_idades_geral')=7057468",f"'qualidade_idades_geral')={total}")
    s=uma(s,'ref.id=800 AND ref.cell_id=418 AND ref.cell_version=18','ref.id=835 AND ref.cell_id=418 AND ref.cell_version=19',2)
    # Mudar datas em textos e filtros sem tocar nas datas reais das provas nem nos horários das coletas.
    s=s.replace("22/12","26/12").replace("'-12-23'","'-12-27'").replace("'%-12-23'","'%-12-27'")
    s=s.replace("2025-12-22","2025-12-26").replace("2026-12-22","2026-12-26")
    s=uma(s,'"periodo_fim_exclusivo":"2026-12-23"','"periodo_fim_exclusivo":"2026-12-27"')
    # Controles mensais no SQL, com a ordem de provas por competência confirmada.
    for left,novo,arr in [(" AND (SELECT rows FROM calendar)=",None,ed),(" AND (SELECT n.result->'rows' FROM estudo.notebook_runs n WHERE n.id=804)=",lotes[3][0],bruto)]:
        prev=next(x for x in s.splitlines()if x.startswith(left))
        exigir(prev.endswith("]'::jsonb"),'Bloqueio do controle mensal')
        s=uma(s,prev,(left.replace("804",str(novo)) if novo else left)+jsql(arr))
    def atualizar(d):
        if isinstance(d,list):
            for v in d:atualizar(v)
            return
        if not isinstance(d,dict):return
        k=d.get('celula')
        if k in refs and 'execucao' in d:
            exigir((d['execucao'],d['celula'],d['revisao'])==old[k][:3],('metadados',k))
            d.update(celula=k,execucao=refs[k][0],revisao=refs[k][2],coletado_em=data[k]['date'])
        elif k in FIXAS and 'execucao' in d:
            exigir(d['execucao']==FIXAS[k],('mudança externa',k))
        if 'fonte_execucao' in d:
            exigir(d['fonte_celula']==490 and d['fonte_execucao']==old[490][0],'Referência de Maratonas')
            d.update(fonte_execucao=refs[490][0],fonte_revisao=refs[490][2])
        for v in d.values():atualizar(v)
    def reescrever(m):
        d=json.loads(m[1])
        atualizar(d)
        if 'bi_fonte_versionada' in d:
            exigir(d['versao']==16 and d['parcial'] and d['estado']=='rascunho','Estado da edição anterior')
            d.update(versao=17,metodologia='concluintes_anual_2026_20261227')
            exigir(d['r09']['excluidos']==1007 and d['r09']['execucao']==783 and d['r09']['provas']==38,'R09')
            d['r09'].update(base_antes=total+1007,base_apos=total)
            exigir(len(d['notebook_fontes'])==30 and {x['celula'] for x in d['notebook_fontes']}==refs.keys()|FIXAS.keys(),'Catálogo de fontes')
            tr=d['edicao_trabalho']
            tr['aviso']=uma(tr['aviso'],'conclusões em 20/12','conclusões em '+ultima)
            tema=next(a for a in tr['temas'] if a['id']=='maratonas')
            tema['pendencia']=f'Conferir provas com resultados sem percurso correspondente. Casos em revisão ({sem_percurso}), dos quais {novas} sem análise anterior.'
            bi=d['bi_fonte_versionada']
            bi.update({k:recibo[k] for k in ['snapshot_id','status','loaded_at','source_script_sha256']})
            bi['relacao']='estudo.fat_perfil_br_2026_20261227'
            bi['controles']=[dict(celula=c,revisao=v,execucao=r)for r,c,v,n in controles]
            nota=bi['nota']
            exigir(nota.count('A execução 783 exclui')==1, 'Nota da R09')
            bi['nota']=(f'Carga da célula {carga} em 27/12, até 26/12. '
                +f'Os controles {controles_txt} registram a triagem, as duplicidades da carga, as idades e os totais mensais. '
                +f'A base física tem {numero(audit["eligible"])} conclusões. Após as revisões por prova e a R09, o estudo considera {numero(total)}. '
                +f'A execução {conferencia[0]} confere 24 meses e as diferenças entre carga e calendário. '
                +nota[nota.index('A execução 783 exclui'):])
        return jsql(d)
    s,n=re.subn(r"'(\{[^']+?\})'::jsonb",reescrever,s)
    exigir(n==10,'Número de objetos incompatível')
    exigir(len(s)<200000 and s.strip()==s,'Tamanho e acabamento')
    exigir(s.count("LIKE '%-12-27'")==4 and s.count("ref.id=835")==2,'Referência antiga ou filtro de cobertura incompleto')
    exigir(not any(x in s for x in ('20261223','23/12/2026','rev9 · congelamento 817','363004074:363004074:',"corte de 22/12","fim_exclusivo' LIKE '%-12-23'")),'Referência desatualizada')
    return s

def main():
    pares=ler('pares' if (T/'pares.json').exists() else 'pareamento')
    s=gerar((T/'418.sql').read_text(),ler('fontes27'),ler('validos'),ler('recibo'),ler('controleMeses'),ler('runControle'),pares,ler('consolidacao'))
    f=T/'v418.sql'
    if f.exists():exigir(f.read_text()==s,'v418.sql já existe e difere')
    else:
        with f.open('x') as out:out.write(s)
    print('Consolidado 418. SQL preparado',len(s),'caracteres.',hashlib.sha256(s.encode()).hexdigest())
if __name__=='__main__':main()
