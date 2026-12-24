component output=false {
    // As fontes trazem o SQL da classificação e os totais congelados. Nunca
    // trocar os totais originais por outra leitura das ofertas cadastradas.
    private boolean function matches(required struct reference, required struct current) {
        if (reference.calendario!=current.calendario || reference.analisadas!=current.analisadas) return false;
        if (!reference.analisadas) return true;
        return abs(reference.media-current.media)<0.000001 && abs(reference.mediana-current.mediana)<0.000001;
    }

    // O cadastro de preços pode mudar depois da coleta. Verificar também as
    // faixas e os recortes de kits e lotes já publicados na edição.
    private boolean function sameSegments(required array rows, required struct entry, required struct general) {
        var checks={"inscricoes_faixas":entry.faixas,"inscricoes_geral_faixas":general.faixas,
            "inscricoes_geral_kit_mediana":general.kits,"inscricoes_geral_lote_mediana":general.lotes,
            "inscricoes_geral_kit_media":general.kits,"inscricoes_geral_lote_media":general.lotes};
        for (var key in checks) {
            var index={};
            for (var x in checks[key]) index[x.rotulo]=x;
            for (var row in rows) {
                if (row.serie!=key) continue;
                if (!structKeyExists(index,row.categoria)) return false;
                var item=index[row.categoria];
                if (item.contagem!=row.atual.contagem) return false;
                var metric=listLast(key,"_");
                if (metric!="faixas" && abs(item[metric]-row.atual.valor)>0.000001) return false;
                structDelete(index,row.categoria);
            }
            if (structCount(index)) return false;
        }
        return true;
    }

    public struct function build(required struct annual, required struct growth, required struct events,
                                 required string priceSql, required string generalSql) {
        var m=annual.meta;
        var entry=m.inscricoes;
        var offer=m.inscricoes_geral;
        var out={"edicao":growth.edicao,"corte":m.corte,"entrada":entry.execucao,
            "geral":offer.execucao,"disponivel":false};
        var finalQuery="\)\s*SELECT\s+jsonb_build_object\s*\(\s*'ano'";
        var endEntry=reFindNoCase(finalQuery,priceSql);
        var endOffer=reFindNoCase(finalQuery,generalSql);
        if (entry.fim!=m.corte || offer.fim!=m.corte ||
            entry.inicio!=offer.inicio || entry.inicio!="2026-01-01" || !endEntry || !endOffer)
            return out;

        // Reaproveitar as fontes dos dois indicadores sem reimplementar a
        // classificação. As opções individuais nunca saem do banco.
        var before=[];
        for (var pair in growth.pares) {
            if (pair.tipo!="rua") continue;
            if (!reFind("^[1-9][0-9]*$",toString(pair.ids[1]))) return out;
            arrayAppend(before,pair.ids[1]);
        }
        var statement="WITH entrada_web AS (
        " & left(priceSql,endEntry) & "
        SELECT jsonb_build_object(
          'controle',(SELECT to_jsonb(resumo) FROM resumo),
          'faixas',(SELECT jsonb_agg(to_jsonb(faixas)) FROM faixas),
          'agenda',coalesce(jsonb_agg(id_evento ORDER BY id_evento),'[]'::jsonb),
          'valores',coalesce(jsonb_agg(jsonb_build_array(id_evento,round(valor_inscricao*100)::bigint)
            ORDER BY id_evento) FILTER (WHERE valor_inscricao>0.01),'[]'::jsonb)) AS dados
        FROM eventos
        ), geral_web AS (
        " & left(generalSql,endOffer) & ",
        segmentos_web AS (
          SELECT id_evento,preco,kit,lote,
            CASE WHEN lower(btrim(opcao->>'distancia')) ~ '^[0-9]{1,3}([.,][0-9]{1,4})?\s*km$'
              THEN replace(regexp_replace(lower(btrim(opcao->>'distancia')),'\s*km$',''),',','.')::numeric END AS km
          FROM gerais
        ), referencias_web AS (
          SELECT id_evento,coalesce(km,0) AS km,kit,lote,min(preco) AS menor
          FROM segmentos_web GROUP BY 1,2,3,4
        )
        SELECT jsonb_build_object(
          'controle',(SELECT to_jsonb(resumo) FROM resumo),
          'faixas',(SELECT jsonb_agg(to_jsonb(faixas)) FROM faixas),
          'kits',(SELECT coalesce(jsonb_agg(to_jsonb(r)),'[]'::jsonb) FROM resumo_cortes r WHERE eixo='kits'),
          'lotes',(SELECT coalesce(jsonb_agg(to_jsonb(r)),'[]'::jsonb) FROM resumo_cortes r WHERE eixo='lotes'),
          'agenda',(SELECT coalesce(jsonb_agg(id_evento ORDER BY id_evento),'[]'::jsonb) FROM eventos),
          'ofertas',coalesce(jsonb_agg(jsonb_build_array(id_evento,round(menor*100)::bigint,km,kit,lote)
             ORDER BY id_evento,km,kit,lote),'[]'::jsonb),
          'meia',(SELECT count(DISTINCT id_evento) FROM classificadas
             WHERE classe='Desconto ou público restrito' AND texto ~ '\mmeia\s+maratona\M'),
          'opcoes',(SELECT count(*) FROM gerais)) AS dados
        FROM referencias_web
        ), historico_web AS (
        SELECT coalesce(jsonb_agg(id_evento ORDER BY id_evento)
           FILTER (WHERE valor_inscricao>0.01),'[]'::jsonb) AS valores,
           coalesce(jsonb_agg(id_evento ORDER BY id_evento)
           FILTER (WHERE CASE WHEN jsonb_typeof(precos)='array' THEN jsonb_array_length(precos)>0 ELSE false END),'[]'::jsonb) AS opcoes
        FROM public.tb_evento_corridas WHERE id_evento IN (" & (arrayLen(before)?arrayToList(before):"0") & ")
        )
        SELECT jsonb_build_object('entrada',e.dados,'geral',g.dados,'historico',to_jsonb(h),
          'mesma_agenda',e.dados->'agenda'=g.dados->'agenda','data',current_date)::text AS payload
        FROM entrada_web e CROSS JOIN geral_web g CROSS JOIN historico_web h";
        var safe=new estudo.includes.SqlReadGuard().validate(statement);
        cfquery(name="local.q",datasource="runner_dba",timeout=50){writeOutput(preserveSingleQuotes(safe));}
        var part=deserializeJSON(q.payload[1]);
        out["consulta"]=part.data;
        if (!part.mesma_agenda || !matches(entry,part.entrada.controle) || !matches(offer,part.geral.controle) ||
            !sameSegments(annual.comparacoes,part.entrada,part.geral) ||
            part.geral.controle.com_opcoes!=offer.com_opcoes || part.entrada.controle.informadas!=entry.informadas ||
            part.entrada.controle.divergencias_json!=entry.divergencias_json) return out;
        for (var id in part.entrada.agenda) {
            if (!structKeyExists(events,id) || events[id].ano!=2026 || events[id].tipo_corrida!="rua" ||
                !events[id].na_janela) return out;
        }
        out["agenda"]=part.entrada.agenda;
        out["valores"]=part.entrada.valores;
        out["ofertas"]=part.geral.ofertas;
        out["meia"]=part.geral.meia;
        out["opcoes"]=part.geral.opcoes;
        out["historico"]=part.historico;
        out["disponivel"]=true;
        return out;
    }
}
