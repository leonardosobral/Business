<cfprocessingdirective pageencoding="utf-8" />
<cfscript>
// Conservar os km decimais. A comparação só consome estas cópias locais.
function agregaReviewAuditDistances(required struct metric) {
    var routes = [];
    var known = 0;
    if (!structKeyExists(metric, "distances") OR !isStruct(metric.distances)) { return routes; }
    for (var km in metric.distances) {
        if (!isNumeric(km) OR val(km) LTE 0 OR val(metric.distances[km]) LTE 0) { continue; }
        known += metric.distances[km];
        arrayAppend(routes, {km=val(km), n=metric.distances[km]});
    }
    if (known NEQ metric.total) { return []; }
    arraySort(routes, function(a,b) { return a.km EQ b.km ? 0 : (a.km LT b.km ? -1 : 1); });
    return routes;
}

// Sem composição observada, comparar somente cadastro com cadastro. É um aviso sem pontos.
function agregaReviewAuditCourses(required struct a, required struct b, required struct result) {
    if (!structKeyExists(a,"courses") OR !structKeyExists(b,"courses")) { return; }
    var compared = false;
    for (var x in a.courses) {
        for (var y in b.courses) {
            if (val(x) LTE 0 OR val(y) LTE 0) { continue; }
            compared = true;
            if (min(val(x),val(y)) GTE 0.99*max(val(x),val(y))) { return; }
        }
    }
    if (compared) { arrayAppend(result.reasons, "As distâncias cadastradas não coincidem, mesmo com tolerância de 1%."); }
}

function agregaReviewCompareResults(required struct firstMetric, required struct secondMetric) {
    var a = structKeyExists(firstMetric,"total") ? val(firstMetric.total) : 0;
    var b = structKeyExists(secondMetric,"total") ? val(secondMetric.total) : 0;
    var result = {both=(a GT 0 AND b GT 0), risk=0, reasons=[], distancesComplete=false};
    if (!result.both) {
        arrayAppend(result.reasons, "Faltam chegadas em " & (a LTE 0 AND b LTE 0 ? "ambas as edições." : "uma das edições."));
        agregaReviewAuditCourses(firstMetric,secondMetric,result);
        return result;
    }
    // A diferença absoluta reduz alarmes por poucos registros em amostras pequenas.
    var ratio = max(a,b) / min(a,b);
    if (ratio GTE 2 AND abs(a-b) GTE 50) {
        result.risk += (ratio GTE 4 AND abs(a-b) GTE 100) ? 3 : 1;
        arrayAppend(result.reasons, "O total de concluintes passou de " & a & " para " & b & ".");
    }
    // A single-sex file can be genuine. Flag it for source verification without penalizing identity.
    if (min(a,b) GTE 100 AND structKeyExists(firstMetric,"female") AND structKeyExists(secondMetric,"female")
        AND (firstMetric.female EQ 0 OR firstMetric.female EQ a OR secondMetric.female EQ 0 OR secondMetric.female EQ b)
        AND abs(firstMetric.female/a-secondMetric.female/b) GT 0.30) {
        result.checkSource=true;
        arrayAppend(result.reasons,"Confira a coleta por sexo. Uma edição tem 0% ou 100% de chegadas femininas e a variação supera 30 pontos percentuais.");
    }
    var first = agregaReviewAuditDistances(firstMetric);
    var second = agregaReviewAuditDistances(secondMetric);
    result.distancesComplete = arrayLen(first) GT 0 AND arrayLen(second) GT 0;
    if (!result.distancesComplete) {
        arrayAppend(result.reasons, "Há chegadas sem distância conferida. Composição indisponível.");
        agregaReviewAuditCourses(firstMetric,secondMetric,result);
        return result;
    }

    if (arrayLen(first) EQ 1 AND arrayLen(second) EQ 1 AND max(first[1].km,second[1].km) EQ 10*min(first[1].km,second[1].km)) {
        result.checkSource=true;
        arrayAppend(result.reasons,"Confira a vírgula decimal. Uma distância é dez vezes a outra.");
    }
    // Frações no denominador comum a*b. Consumir cada chegada apenas uma vez,
    // mesmo quando há dois percursos próximos de um único percurso do outro ano.
    for (var x in first) { x.n *= b; }
    for (var y in second) { y.n *= a; }
    var i = 1;
    var j = 1;
    var shared = 0;
    var amount = 0;
    while (i LTE arrayLen(first) AND j LTE arrayLen(second)) {
        if (first[i].km LT 0.99 * second[j].km) { i++; continue; }
        if (second[j].km LT 0.99 * first[i].km) { j++; continue; }
        amount = min(first[i].n, second[j].n);
        shared += amount;
        first[i].n -= amount;
        second[j].n -= amount;
        if (first[i].n EQ 0) { i++; }
        if (second[j].n EQ 0) { j++; }
    }
    var movement = 1 - shared / (a*b);
    if (!shared) {
        result.risk += 3;
        arrayAppend(result.reasons, "Nenhuma distância com chegadas em comum, mesmo com tolerância de 1%.");
    } else if (movement GTE 0.30) {
        result.risk += movement GTE 0.60 ? 3 : 1;
        arrayAppend(result.reasons, "A distribuição de concluintes por distância mudou em " & round(100*movement) & "% do total.");
    }
    return result;
}

function agregaReviewAuditStage(required string name) {
    var token = "(?:[0-9]{1,3}[ao]?|[ivxl]+)";
    var match = agregaReviewPattern("\b(?:" & token & " etapa|etapa " & token & ")\b").matcher(name);
    if (!match.find()) { return {name=name, number=0}; }
    // Traduzir "II etapa" e "etapa 2" com o mesmo leitor de ordinais da geração.
    var number = agregaReviewEditionOrdinal(trim(replace(match.group(),"etapa","")) & " edição");
    return {name=(number ? match.replaceFirst("etapa").toString() : name), number=number};
}

function agregaReviewAuditPair(required struct a, required struct b) {
    var gap = b.yr - a.yr;
    var pair = {leftId=a.id, rightId=b.id, aggregateId=a.aggregateId, risk=0,
        level="regular", reasons=[], focus=(a.yr EQ 2025 AND b.yr EQ 2026)};
    var incomplete = false;
    if (gap EQ 0) {
        pair.risk += 6;
        arrayAppend(pair.reasons, "Duas provas no mesmo ano (" & a.yr & ").");
    } else {
        var shift = abs(dateDiff("d", a.day, dateAdd("yyyy",-gap,b.day)));
        if (shift GT 45) {
            pair.risk += shift GT 90 ? 3 : 1;
            arrayAppend(pair.reasons, "Diferença de " & shift & " dias na época da prova.");
        }
        if (a.ordinal GT 0 AND b.ordinal GT 0 AND b.ordinal-a.ordinal NEQ gap) {
            pair.risk += b.ordinal LTE a.ordinal ? 3 : 1;
            arrayAppend(pair.reasons, "Edições " & a.ordinal & " e " & b.ordinal & " com intervalo de " & gap & (gap EQ 1 ? " ano." : " anos."));
        }
    }
    if (!len(a.city) OR !len(b.city) OR !len(a.uf) OR !len(b.uf) OR !len(a.country) OR !len(b.country)
        OR !len(a.kind) OR !len(b.kind) OR !len(a.name) OR !len(b.name)) {
        incomplete = true;
        arrayAppend(pair.reasons, "Faltam dados de identificação, local ou tipo.");
    }
    if (len(a.country) AND len(b.country) AND a.country NEQ b.country) {
        pair.risk += 6;
        arrayAppend(pair.reasons, "Países diferentes.");
    } else if (len(a.uf) AND len(b.uf) AND a.uf NEQ b.uf) {
        pair.risk += 5;
        arrayAppend(pair.reasons, "UFs diferentes.");
    } else if (len(a.city) AND len(b.city) AND a.city NEQ b.city) {
        pair.risk += 3;
        arrayAppend(pair.reasons, "Municípios diferentes.");
    }
    if (len(a.kind) AND len(b.kind) AND a.kind NEQ b.kind) {
        pair.risk += 4;
        arrayAppend(pair.reasons, "Tipos de corrida diferentes.");
    }
    if (a.stage AND b.stage AND a.stage NEQ b.stage) {
        pair.risk += 5;
        arrayAppend(pair.reasons, "Etapas " & a.stage & " e " & b.stage & " no mesmo agregador.");
    }
    if (len(a.name) AND len(b.name) AND a.name NEQ b.name) {
        var overlap = 0;
        for (var word in a.words) {
            if (structKeyExists(b.words,word)) { overlap++; }
        }
        var sizeA = structCount(a.words);
        var sizeB = structCount(b.words);
        if (!overlap AND sizeA EQ 1 AND sizeB EQ 1 AND agregaReviewTypo(structKeyList(a.words),structKeyList(b.words))) {
            overlap = 1;
        }
        if (!overlap AND sizeA GT 0 AND sizeB GT 0) {
            pair.risk += 4;
            arrayAppend(pair.reasons, "Nomes sem palavras distintivas em comum.");
        } else if (!overlap OR (overlap LT min(sizeA,sizeB) AND 2*overlap LT 0.6*(sizeA+sizeB))) {
            pair.risk += 2;
            arrayAppend(pair.reasons, "Pouca coincidência entre os nomes.");
        }
        if ((reFind("\b(kids|infantil|infanto juvenil|mirim)\b",a.name) GT 0)
            NEQ (reFind("\b(kids|infantil|infanto juvenil|mirim)\b",b.name) GT 0)) {
            pair.risk += 3;
            arrayAppend(pair.reasons, "Apenas uma prova menciona categoria infantil.");
        }
    }
    var results = agregaReviewCompareResults(a.metric,b.metric);
    pair.checkSource=structKeyExists(results,"checkSource");
    pair.risk += results.risk;
    for (var reason in results.reasons) { arrayAppend(pair.reasons,reason); }
    if (pair.risk GTE 5) { pair.level="alta"; }
    else if (pair.risk GT 0) { pair.level="atencao"; }
    else if (incomplete OR !results.distancesComplete OR pair.checkSource) { pair.level="dados"; }
    return pair;
}

function agregaReviewAudit(required query events, required struct metrics) {
    var groups = {};
    var pairs = [];
    for (var row=1; row LTE events.recordCount; row++) {
        var aggregateId = val(events.id_agrega_evento[row]);
        if (aggregateId LTE 0 OR !events.ativo[row] OR trim(events.tipo_agregacao[row]) EQ "circuito"
            OR !isDate(events.data_comparacao[row])) { continue; }
        var id = val(events.id_evento[row]);
        var dayValue = events.data_comparacao[row];
        var yr = year(dayValue);
        var original = events.nome_evento[row];
        var edition = agregaReviewEdition(agregaReviewReplace(original,agregaReviewYears(yr,yr)," "));
        var stage = agregaReviewAuditStage(agregaReviewPlainText(edition.name));
        var name = stage.name;
        var uf = agregaReviewPlainText(events.estado[row]);
        var city = agregaReviewPlainText(events.cidade[row]);
        var item = {
            id=id, aggregateId=aggregateId, yr=yr, day=dayValue,
            country=agregaReviewPlainText(events.pais[row]), uf=uf,
            kind=agregaReviewPlainText(events.tipo_corrida[row]), city=city, name=name,
            stage=stage.number, ordinal=edition.ordinal,
            words=agregaReviewSignature(name,city,uf), metric=structKeyExists(metrics,id) ? metrics[id] : {}
        };
        if (!structKeyExists(groups,aggregateId)) { groups[aggregateId]=[]; }
        arrayAppend(groups[aggregateId],item);
    }
    for (var key in groups) {
        var group = groups[key];
        if (arrayLen(group) LT 2) { continue; }
        arraySort(group,function(a,b) {
            var delta = dateCompare(a.day,b.day,"d");
            return delta EQ 0 ? a.id-b.id : delta;
        });
        for (var i=1; i LT arrayLen(group); i++) {
            for (var j=i+1; j LTE arrayLen(group); j++) {
                if (group[i].id NEQ group[j].id) { arrayAppend(pairs,agregaReviewAuditPair(group[i],group[j])); }
            }
        }
    }
    arraySort(pairs,function(a,b) {
        var levelOrder = "alta,atencao,dados,regular";
        if (a.level NEQ b.level) { return listFind(levelOrder,a.level)-listFind(levelOrder,b.level); }
        if (a.focus NEQ b.focus) { return a.focus ? -1 : 1; }
        if (a.risk NEQ b.risk) { return b.risk-a.risk; }
        if (a.aggregateId NEQ b.aggregateId) { return a.aggregateId-b.aggregateId; }
        if (a.leftId NEQ b.leftId) { return a.leftId-b.leftId; }
        return a.rightId-b.rightId;
    });
    return pairs;
}
</cfscript>
