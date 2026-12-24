"""Célula 590 · edição de 23/12, corte em 22/12. Somente leitura.

eventos = ler_eventos(query, prefixo)
sql, resumo = gerar(prefixo, eventos)
conferir(query, sql, resumo)  # antes de congelar, compara com o algoritmo do leitor
"""
from datetime import date
from decimal import Decimal
from hashlib import sha256
from pathlib import Path
import importlib.util
import json
import re

T=Path(__file__).resolve().parent
B=T.parents[2]
s=importlib.util.spec_from_file_location("pareamento_bqc2312", B/"_codex/staging/anual-20261216-carga/pareamento.py")
p=importlib.util.module_from_spec(s)
s.loader.exec_module(p)
check=p.check
CORTE=date(2026,12,22)
TABELA="estudo.edicoes_2025_2026_20261223"
AUDIT="estudo.fat_perfil_br_2026_20261223_audit"
CAMPOS=p.FIELDS
def _prefixo(x):
    x=x.strip()
    check(x.endswith(")") and len(re.findall(r"\bcalendario_pr\s+AS\b",x,re.I))==1,"Fornecer o prefixo com calendario_pr sem vírgula final.")
    check(not re.search(r"\b(?:mapa\s+AS\s*\(|vinculos_1912\b|antes_vinculos\b|estudo\.edicoes_2025_2026_20261217\b)",x,re.I),"O prefixo inclui um mapa ou um calendário antigo.")
    return x

def sql_eventos(prefixo):
    # Uma foto completa, inclusive os eventos sem resultados e os posteriores ao corte.
    # A ponte CF faz deserializeJSON só no objeto externo. A matriz conserva tipos e nulos do PostgreSQL.
    return _prefixo(prefixo)+f"""
SELECT jsonb_build_object(
 'em',(SELECT loaded_at::text FROM {AUDIT} WHERE status='ready_for_review' AND cutoff=DATE '{CORTE}'),
 'dados',jsonb_agg(jsonb_build_array({','.join('e.'+k for k in CAMPOS)})
                     ORDER BY e.ano,e.id_evento)::text)::text AS payload
FROM calendario_pr e"""

def ler_eventos(query,prefixo):
    obj=query(sql_eventos(prefixo))
    check(obj.get('em'),"Recibo de carga ausente ou com corte divergente.")
    eventos=json.loads(obj['dados'],parse_float=Decimal)
    return [dict(zip(CAMPOS,row,strict=True),_loaded_at=obj['em']) for row in eventos]

def _int(v,nullable=True):
    if nullable and v in (None,'','null'):return None
    n=Decimal(str(v))
    check(n.is_finite() and n==int(n),'Contagem ou ID não inteiro.')
    return int(n)

def _bool(v):
    if v in (None,'','null'):return None
    if v in (True,1,'true','1','t','TRUE','YES'):return True
    if v in (False,0,'false','0','f','FALSE','NO'):return False
    raise ValueError("Valor booleano inesperado")

def _evento(obj):
    r={k.lower():v for k,v in obj.items()}
    check(set(CAMPOS)<=set(r),'Faltam campos: '+str(set(CAMPOS)-set(r)))
    for k in ('ano','id_evento','id_agrega_evento','registros_coletados','concluintes','feminino','origem_oficial','processamentos_com_erro'):
        r[k]=_int(r[k],k not in ('ano','id_evento'))
    for k in ('na_janela','resultado_completo'):r[k]=_bool(r[k])
    if 'ativo' in r:check(_bool(r['ativo']) is True,"Evento inativo no calendário.")
    if not (r['id_agrega_evento'] or 0)>0:r['id_agrega_evento']=None
    legs=r['percursos']
    if isinstance(legs,str):legs=json.loads(legs or 'null',parse_float=Decimal)
    r['percursos']=[]
    for leg in legs or []:
        d={k.lower():v for k,v in leg.items()}
        km=d['percurso']
        if km not in ('',None):
            # 5 e 5.0 são a mesma distância em numeric. Não arredondar percursos.
            km=Decimal(str(km))
            check(km.is_finite(),"Quilometragem inválida.")
            km=format(km.normalize(),'f')
        else:km=None
        n=_int(d['concluintes'],False)
        check(n>0,"Percurso sem conclusões.")
        r['percursos'].append({'percurso':km,'concluintes':n})
    return r

def gerar(prefixo,eventos):
    prefixo=_prefixo(prefixo)
    eventos=[_evento(r) for r in eventos]
    resumo,mapa=p.calculate(eventos,CORTE,TABELA)
    pares=p.engine.match_calendar(eventos)[0]
    ambos_sem=sum(a['na_janela'] and b['na_janela'] and not a['concluintes'] and not b['concluintes'] for a,b,_ in pares)
    check(len(pares)==len(mapa)+ambos_sem+sum(resumo[k] for k in ('pares_fora_da_janela','pares_so_2025_com_resultados','pares_so_2026_com_resultados')),"Calendário não reconcilia.")
    porid={r['id_evento']:r for r in eventos}
    for a,b,_,_ in mapa:
        for i in (a,b):
            check(all(d['percurso'] and Decimal(d['percurso'])>0 for d in porid[i]['percursos']),f"Percurso incompatível com o leitor na prova {i}.")
    instantes={r.get('_loaded_at') for r in eventos}
    check(len(instantes)==1,'Datas de carga incompatíveis.')
    # Os vínculos são os da carga. Nenhum patch externo sobre o calendário de entrada.
    vinc=dict(em=instantes.pop() or '2026-12-23',alterados=0,pares_calendario=len(pares),sem_resultados=ambos_sem)
    resumo['metodologia']='Vínculos do calendário conciliado da carga de 23/12/2026 com corte em 22/12 nos dois anos. '+resumo['metodologia']
    sql=p.build_sql(resumo,mapa,'calendario_pr').replace('WITH mapa AS (','mapa AS (',1)
    # Conferir o contrato com 590 v3, sem transportar identificadores ou contagens da 799.
    old=(T/'590.sql').read_text()
    check(sha256(old.strip().encode()).hexdigest()=='ecac226881a7baa3df45840ca72ebb6f651dd6cb115d37c4b0b28981868fc2e9','A consulta original da célula 590 mudou.')
    def estrutura(src):
        return src.split('mapa AS (',1)[1].split('FROM jsonb_array_elements(',1)[0],src.split('), janela AS MATERIALIZED (',1)[1].split('\nSELECT ',1)[0]
    check(estrutura(old)==estrutura(sql),'A montagem do SQL mudou em relação à 590 v3.')
    chave="\nSELECT '{\"fonte\":"
    check(sql.count(chave)==1,'Resumo inesperado.')
    sql=sql.replace(chave,"\nSELECT jsonb_build_object('vinculos',"+p.literal(vinc)+"::jsonb) || '{\"fonte\":",1)
    sql=prefixo+', '+sql+'\n AND calendario='+p.literal(resumo['calendario'])+'::jsonb'
    check(len(sql)<200000,'Consulta maior que o limite do notebook.')
    resumo['vinculos']=vinc
    return sql,resumo

def sql_conferir(sql):
    """Conferência SQL com o texto das CTEs correntes de AnnualGrowth.cfc."""
    where=re.search(r'\bmapa\s+AS\s*\(',sql,re.I)
    check(where,'Falta o mapa.')
    fim=re.search(r'\bjanela\s+AS\s+',sql[where.start():],re.I)
    check(fim,'Falta a janela.')
    prefixo=sql[:where.start()+fim.start()]
    cf=(B/'estudo/includes/AnnualGrowth.cfc').read_text()
    corpo=cf[cf.index("nomes_web AS MATERIALIZED ("):cf.index(", lados_web AS (")]
    normal=re.search(r'private string function normal\(.*?return "(.*?)";',cf,re.S)[1]
    for coluna in ('cidade','estado','simplificado'):
        corpo=corpo.replace('" & normal("'+coluna+'") & "',normal.replace('" & field & "',coluna))
    check('"' not in corpo and '&' not in corpo and prefixo.rstrip().endswith(','),'Contrato de AnnualGrowth alterado.')
    return prefixo+corpo+"""
SELECT jsonb_build_object('divergencias',count(*),
 'primeiro',min(coalesce(v.a,m.a)), 'ultimo',max(coalesce(v.a,m.a)))::text AS payload
FROM volumes_web v FULL JOIN mapa m ON v.a=m.a AND v.b=m.b AND v.metodo=m.vinculo AND v.mesmos=m.mesmos
WHERE m.a IS NULL OR v.a IS NULL"""

def conferir(query,sql,resumo):
    obj=query("SELECT jsonb_build_object('resumo',p.payload::text)::text AS payload FROM ("+sql+") p")
    p.equivalent(resumo,json.loads(obj['resumo']))
    obj=query(sql_conferir(sql))
    check(obj['divergencias']==0,'Comparação com AnnualGrowth.cfc: '+str(obj))
    return obj
