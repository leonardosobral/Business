from pathlib import Path
p=Path('faixa33.py')
s=p.read_text()
a=s.index('    -- F5 60+')
b=s.index('"""+s[a:]',a)
s=s[:a]+r"""    -- F5 60+ / M10 60+: a distância antecede uma faixa aberta.
    -- Sem "+" nos códigos ambíguos de distância observados, exigir revisão.
    IF upper(btrim(texto)) ~ '^[MF]V?\d{1,2}\s+\d{2}\s*\+$' THEN
        v_min := substring(btrim(texto) FROM '(\d{2})\s*\+$');
        RETURN '[' || v_min || ',99]';
    END IF;
    IF upper(btrim(texto)) ~ '^[MF]V?(?:[4-8]|10|14|21|42)\s+(?:50|60|70)$' THEN
        RETURN NULL;
    END IF;

"""+s[b:]
s=s.replace(r"""'\mDE\s+(\d{1,2})\s+AT[EÉé]\s+(\d{1,2})(?!\d)(?!\s*KM?\M)'""",r"""'\m(\d{1,2})\s+AT[EÉé]\s+(\d{1,2})(?!\d)(?!\s*KM?\M)'""")
s=s.replace("('F5 60+','[60,99]')","('30 até 39','[30,40)'),('M51 60','[51,61)'),('F5 65+','[65,99]'),('F5 60+','[60,99]')")
s=s.replace("s=s.replace('    --   ATÉ 99", '''s=s.replace('    --   ATÉ 99''')
s=s.replace("s=s[:a]+r\"\"\"    -- Evitar",'''s=s[:a]+r"""    -- Evitar''')
s=s.replace('        SELECT m[1], m[2] INTO v_min, v_max\n        FROM regexp_matches(\n            upper(texto),\n            \'\\m(\\d{1,2})\\s+(?:AT[EÉé]|A)\\s+(\\d{1,2})\\s+ANOS?\\M\'','''        SELECT m[1], m[2] INTO v_min, v_max
        FROM regexp_matches(
            upper(texto),
            '\\m(\\d{1,2})\\s+(?:AT[EÉé]|A)\\s+(\\d{1,2})\\s+ANOS?\\M\'''')
p.write_text(s)
