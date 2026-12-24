from pathlib import Path
p=Path('faixa33.py')
s=p.read_text()
a=s.index(" s=s.replace('    --   ATÉ")
b=s.index(' # Sob forma',a)
s=s[:a]+''' s=s.replace('    --   ATÉ 99     -> [0,99]','    --   ATÉ 99     -> [0,99]\\n    --   de 30 até 39 anos -> [30,40)')
 a=s.index('    v_max := NULL;')
 b=s.index('    IF v_max IS NOT NULL THEN',a)
 s=s[:a]+r"""    -- Evitar que marcadores genéricos de importação virem idades 0 ou 1.
    IF upper(btrim(texto)) ~ '^(?:[0-9]{0,2}[MFX]{1,2}[- ]?)?(?:0000|0?1[-/]0?1|0?0[-/]0?0)$' THEN
        RETURN NULL;
    END IF;

    -- Priorizar a idade explícita em "3 - 6 a 9 anos" e "de 30 até 39 anos".
    -- O limite inicial deve começar uma palavra. O 5 de F5 ATE 29 não é idade.
    IF upper(texto) ~ 'AT[EÉé]|ANOS?' THEN
        SELECT m[1], m[2] INTO v_min, v_max
        FROM regexp_matches(
            upper(texto),
            '\\m(\\d{1,2})\\s+(?:AT[EÉé]|A)\\s+(\\d{1,2})\\s+ANOS?\\M'
        ) AS m LIMIT 1;
        IF v_min IS NULL THEN
            SELECT m[1], m[2] INTO v_min, v_max
            FROM regexp_matches(
                upper(texto),
                '\\mDE\\s+(\\d{1,2})\\s+AT[EÉé]\\s+(\\d{1,2})(?!\\d)(?!\\s*KM?\\M)'
            ) AS m LIMIT 1;
        END IF;
        IF v_min IS NOT NULL THEN
            IF v_min::integer > v_max::integer THEN
                RETURN NULL;
            END IF;
            IF v_max::integer = 99 THEN
                RETURN '[' || v_min || ',99]';
            END IF;
            RETURN int4range(v_min::integer, v_max::integer, '[]')::text;
        END IF;
        SELECT m[1] INTO v_max
        FROM regexp_matches(
            upper(texto),
            'AT[EÉé]\\s*[-–—]?\\s*(\\d{1,2})(?!\\d)(?!\\s*KM?\\M)'
        ) AS m LIMIT 1;
    END IF;

"""+s[b:]
 a=s.index('    v_min := NULL;',s.index('    -- 5)'))
 s=s[:a]+r"""    -- F5 60+ / M10 60+: a distância antecede uma faixa aberta.
    -- Sem o sinal + a interpretação exige o regulamento ou o percurso.
    IF upper(btrim(texto)) ~ '^[MF]V?\\d{1,2}\\s+(?:50|60|70)\\s*\\+?$' THEN
        IF right(btrim(texto), 1) <> '+' THEN
            RETURN NULL;
        END IF;
        v_min := substring(btrim(texto) FROM '(\\d{2})\\s*\\+$');
        RETURN '[' || v_min || ',99]';
    END IF;

"""+s[a:]
''' + s[b:]
s=s.replace("('M-36-41','[36,42)')","('F5 60+','[60,99]'),('M10 60+', '[60,99]'),('M21 70',None),('M42 70',None),('M10 60',None),('F10 60',None),('M5 60',None),('M14 70',None),('M0000',None),('5F0000',None),('F-1-1',None),('3 - 6 a 9 anos','[6,10)'),('F5 30-39','[30,40)'),('M-36-41','[36,42)')")
s=s.replace("s=db(\"\"\"WITH teste AS MATERIALIZED (SELECT *,public.extrair_faixa_etaria(c)::int4range AS depois FROM amostra)","""s=db(\"\"\"WITH teste AS MATERIALIZED (SELECT *,public.extrair_faixa_etaria(c)::int4range AS depois FROM amostra)""")
s=s.replace("count(*) FILTER(WHERE depois IS DISTINCT FROM int4range(l,h,'[]')) FROM teste;", """count(*) FILTER(WHERE depois IS DISTINCT FROM CASE WHEN c IN ('M21 70','M42 70','M10 60','F10 60','M14 70') THEN NULL ELSE int4range(l,h,'[]') END),count(depois),sum(n) filter(where depois is null) FROM teste;""")
s=s.replace("=='1025|187280|0|0'","=='1025|187280|0|0|1020|13'")
s=s.replace(" # tabela de comparação",''' ate=read33('expressoes')['ate']
 it=[]
 for c,n,antes in ate:
  lo,hi=map(int,re.search(r'\\b(\\d+)\\s+AT[EÉ]\\s+(\\d+)\\s+ANOS?\\b',c,re.I).groups())
  it.append('('+','.join([lit(c),str(n),str(lo),str(hi),lit(antes)])+')')
 t=db("WITH casos(c,n,lo,hi,antes) AS (VALUES "+','.join(it)+") SELECT count(*),sum(n),sum(n) FILTER(WHERE lo>0 AND lower(antes::int4range)=0),count(*) FILTER(WHERE public.extrair_faixa_etaria(c)::int4range IS DISTINCT FROM int4range(lo,hi,'[]')) FROM casos;") if False else None
 # tabela de comparação''')
a=s.index(' t=db("WITH casos')
b=s.index(' # tabela de comparação',a)
code=s[a:b].replace(' if False else None','')+""" assert t.strip()=='94|19072|18908|0',t
 print('ATÉ',t)
"""
s=s[:a]+s[b:]
s=s.replace(' db(patch())\n',' db(patch())\n'+code)
s=s.replace("'--locale=C'","'--locale=pt_BR.UTF-8'")
p.write_text(s)
