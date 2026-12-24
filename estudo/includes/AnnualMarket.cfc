component output=false {
    private void function check(required boolean ok,required string message) {
        if (!arguments.ok) throw(type="Study.Validation",message=arguments.message);
    }

    // A grafia do cadastro só se resolve por igualdade exata no BI do ano.
    // A forma simplificada serve para rejeitar textos genéricos, nunca para unir entidades.
    private string function generic(required string field) {
        return "regexp_replace(translate(upper(" & field & "),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ','AAAAAEEEEIIIIOOOOOUUUUCN'),'[^A-Z0-9]+','','g')
            IN ('','NAOINFORMADO','NAOCADASTRADO','NAOINFORMADA','NAOCADASTRADA','DUVIDAS','NA','SEMINFORMACAO',
              'ORGANIZADOR','AINFORMAR','ADEFINIR','DESCONHECIDO','PREFEITURA','PREFEITURAMUNICIPAL',
              'SECRETARIADEESPORTES','SECRETARIAMUNICIPALDEESPORTES','OUTROS','DIVERSOS','SEMORGANIZADOR')";
    }

    public struct function build(required struct geo,required numeric mapId,required string pairSql) {
        var statement=new estudo.includes.AnnualGrowth().calendarSource(pairSql) & "
        bi_ano AS (
          SELECT 2025 ano,nome_original,nome_padrao FROM public.tbbi_dim_organizacao_2025
          UNION ALL SELECT 2026,nome_original,nome_padrao FROM public.tbbi_dim_organizacao_2026
        ), bi_mapa AS (
          SELECT ano,nome_original,count(*) registros,min(nullif(trim(nome_padrao),'')) padrao
          FROM bi_ano GROUP BY ano,nome_original
        ), origens AS (
          SELECT c.id_evento,b.padrao,CASE
            WHEN nullif(trim(e.organizador),'') IS NULL THEN 0
            WHEN " & generic("e.organizador") & " THEN 1
            WHEN b.registros IS NULL THEN 2
            WHEN b.registros<>1 OR b.padrao IS NULL OR " & generic("b.padrao") & "
              OR b.padrao !~ '[[:alpha:]]' THEN 3
            ELSE 4 END situacao
          FROM calendario_pr c LEFT JOIN public.tb_evento_corridas e USING(id_evento)
          LEFT JOIN bi_mapa b ON b.ano=c.ano AND b.nome_original=e.organizador
          WHERE c.na_janela
        ), empresas AS (
          SELECT id_fornecedor,CASE WHEN tipo_pessoa='J' THEN regexp_replace(cnpj_cpf,'[^0-9]','','g') END doc
          FROM public.tb_fornecedores
        ), entidades AS (
          SELECT id_fornecedor,dense_rank() OVER(ORDER BY
            CASE WHEN length(doc)=14 AND doc !~ '^([0-9])\1+$' THEN 'J' || doc ELSE 'F' || id_fornecedor::text END) entidade
          FROM empresas
        ), papeis AS (
          SELECT p.id_evento,
            jsonb_agg(DISTINCT f.entidade ORDER BY f.entidade) FILTER(WHERE p.id_fornecedor_tipo=1) org,
            jsonb_agg(DISTINCT f.entidade ORDER BY f.entidade) FILTER(WHERE p.id_fornecedor_tipo=2) crono
          FROM public.tb_evento_corridas_fornecedores p JOIN entidades f USING(id_fornecedor)
          WHERE p.id_fornecedor_tipo IN (1,2) GROUP BY p.id_evento
        ), redes AS (
          SELECT DISTINCT a.id_evento,g.agregador_tag tag,coalesce(nullif(trim(g.agregador_nome),''),g.agregador_tag) nome
          FROM public.tb_agregadores_eventos a JOIN public.tb_agregadores g USING(agregador_tag)
          JOIN origens o USING(id_evento) WHERE g.agregador_tipo='circuito'
        ), por_prova AS (
          SELECT id_evento,jsonb_agg(tag ORDER BY tag) tags FROM redes GROUP BY id_evento
        ), cadastro AS (
          SELECT o.id_evento,o.situacao,
            CASE WHEN o.situacao=4 THEN dense_rank() OVER(ORDER BY o.padrao) ELSE 0 END chave,
            coalesce(p.org,'[]'::jsonb) org,coalesce(p.crono,'[]'::jsonb) crono,coalesce(c.tags,'[]'::jsonb) tags
          FROM origens o LEFT JOIN papeis p USING(id_evento) LEFT JOIN por_prova c USING(id_evento)
        )
        SELECT jsonb_build_object(
           'circuitos',coalesce((SELECT jsonb_agg(jsonb_build_array(tag,nome) ORDER BY tag)
             FROM (SELECT DISTINCT tag,nome FROM redes) nomes),'[]'::jsonb),
           'linhas',jsonb_agg(jsonb_build_array(id_evento,situacao,chave,org,crono,tags) ORDER BY id_evento)
        )::text dados FROM cadastro";
        var safe=new estudo.includes.SqlReadGuard().validate(statement);
        cfquery(name="local.q",datasource="runner_dba",timeout=120){writeOutput(preserveSingleQuotes(safe));}
        var result=deserializeJSON(q.dados[1]);
        result["edicao"]=geo.edicao;
        result["corte"]=geo.corte;
        result["pareamento"]=mapId;
        validate(result,geo,mapId);
        return result;
    }

    // Uma linha por prova da janela, inclusive sem resultado. Os papéis são
    // independentes e as listas não multiplicam os totais do território.
    public void function validate(required struct market,required struct geo,required numeric mapId) {
        check(market.edicao==geo.edicao && market.corte==geo.corte && market.pareamento==mapId &&
            arrayLen(market.linhas)==arrayLen(geo.eventos),"Edição ou calendário divergente em organizadores.");
        var tags={};
        for (var circuit in market.circuitos) {
            check(arrayLen(circuit)==2 && len(trim(circuit[1])) && len(trim(circuit[2])) && !structKeyExists(tags,circuit[1]),
                "Circuito inválido ou duplicado.");
            tags[circuit[1]]=true;
        }
        var missing={};
        for (var e in geo.eventos) missing[e[1]]=true;
        for (var row in market.linhas) {
            check(arrayLen(row)==6 && structKeyExists(missing,row[1]) && listFind("0,1,2,3,4",row[2]) &&
                row[3]==fix(row[3]) && (row[2]==4 ? row[3]>0 : row[3]==0),"Atribuição inválida em organizadores.");
            structDelete(missing,row[1]);
            for (var i=4;i<=6;i++) {
                var used={};
                for (var key in row[i]) {
                    check(!structKeyExists(used,key) && (i==6 ? structKeyExists(tags,key) : (key>0 && key==fix(key))),
                        "Vínculo inválido ou repetido em organizadores.");
                    used[key]=true;
                }
            }
        }
        check(structIsEmpty(missing),"Prova ausente no cadastro de organizadores.");
    }
}
