<cfprocessingdirective pageencoding="utf-8" />
<cfscript>
// Cache only constant patterns used in this request, never a catalogue of names.
function agregaReviewPattern(expression) {
    if (!structKeyExists(request, "agregaReviewPatterns")) request.agregaReviewPatterns = {};
    if (!structKeyExists(request.agregaReviewPatterns, arguments.expression)) {
        request.agregaReviewPatterns[arguments.expression] = createObject("java","java.util.regex.Pattern").compile(arguments.expression);
    }
    return request.agregaReviewPatterns[arguments.expression];
}

function agregaReviewReplace(value, pattern, replacement) {
    return agregaReviewPattern(arguments.pattern).matcher(toString(arguments.value)).replaceAll(arguments.replacement).toString();
}

function agregaReviewPlainText(value) {
    if (!structKeyExists(request, "agregaReviewNfd")) {
        request.agregaReviewNfd = createObject("java", "java.text.Normalizer$Form").NFD;
        request.agregaReviewNormalizer = createObject("java", "java.text.Normalizer");
    }
    var text = request.agregaReviewNormalizer.normalize(toString(value), request.agregaReviewNfd);
    return trim(agregaReviewReplace(lCase(agregaReviewReplace(text, "\p{M}+", "")), "[^a-z0-9]+", " "));
}

// Bare numerals need a race word. Keep "10 km", "24 horas", "1a Etapa" and club numbers.
function agregaReviewEdition(value) {
    var text = trim(toString(value));
    var roman = "(?=[ivxl])(?:xl|l?x{0,3})(?:ix|iv|v?i{0,3})\b";
    var explicit = "(?iu)\b(\d{1,3}|" & roman & ")\s*(?:[ªº°ao]\s*)?edi[çc][ãa]o\b";
    var leading = "(?iu)^\s*(?:(\d{1,3})(?:\s*[ªº°]|[ao]\b)|(" & roman & ")(?=\s+)|" &
        "(\d{1,3})(?=\s+(?:corrida|maratona|meia|desafio|volta|caminhada|circuito|night run|prova)\b))" &
        "(?!\s*[-.:]?\s*(?:etapa|fase|bateria|km|quil[oô]metros?|horas?|de\s+\w+)\b)\s*[-.:]?\s*";
    var found = agregaReviewPattern(explicit).matcher(text);
    var token = "";
    if (found.find()) {
        token = found.group(1);
    } else {
        found = agregaReviewPattern(leading).matcher(text);
        if (!found.find()) return {name=text, ordinal=0};
        token = reReplace(lCase(found.group()),"[^0-9ivxl]","","all");
    }
    var ordinal = val(token);
    if (!ordinal) {
        var digits = {i=1,v=5,x=10,l=50};
        var pos = 0;
        var lastValue = 0;
        var current = 0;
        for (pos=len(token); pos GT 0; pos--) {
            current = digits[mid(token,pos,1)];
            ordinal += current LT lastValue ? -current : current;
            lastValue = current;
        }
    }
    return {name=trim(found.replaceFirst(" ")), ordinal=ordinal};
}

function agregaReviewStripEdition(value) {
    return agregaReviewEdition(value).name;
}

function agregaReviewEditionOrdinal(value) {
    return agregaReviewEdition(value).ordinal;
}

function agregaReviewYears(firstYear, secondYear) {
    if (!firstYear OR !secondYear) return "\b(?:19|20)[0-9]{2}\b";
    var years = [];
    var y = 0;
    for (y=int(firstYear); y LTE int(secondYear); y++) arrayAppend(years,y);
    return "\b(?:" & arrayToList(years,"|") & ")\b";
}

function agregaReviewNormalizeText(value, firstYear=0, secondYear=0) {
    return agregaReviewPlainText(agregaReviewStripEdition(agregaReviewReplace(value,agregaReviewYears(firstYear,secondYear)," ")));
}

// One insertion, deletion or substitution in a substantive word.
function agregaReviewTypo(a,b) {
    if (min(len(a),len(b)) LT 5 OR abs(len(a)-len(b)) GT 1) return false;
    var i = 1;
    while (i LTE min(len(a),len(b)) AND mid(a,i,1) EQ mid(b,i,1)) i++;
    return mid(a,i+(len(a) GTE len(b) ? 1 : 0),len(a)) EQ mid(b,i+(len(b) GTE len(a) ? 1 : 0),len(b));
}

function agregaReviewSignature(name,city,uf) {
    var ignored = "a,o,e,da,do,das,dos,de,em,no,na,nos,nas,ao,pela,pelo,para,com,corrida,corridas,caminhada,rua,run,running,race,desafio,circuito,etapa,maratona,meia,trail,km,k,anual,edicao";
    var words = {};
    var t = "";
    for (t in listToArray(name," ")) {
        if (len(t) GT 1 AND !listFind(ignored,t) AND t NEQ uf AND !listFind(city,t," ") AND !isNumeric(t)) words[t]=true;
    }
    return words;
}

function agregaReviewNameMatch(a,b,days,sequence) {
    if (a.normalizedName EQ b.normalizedName) {
        if (a.longName) return 100;
        if (len(a.normalizedName) GTE 7 AND structCount(a.words) AND (days LTE 35 OR sequence)) return 96;
        return 0;
    }
    if (days GT (sequence ? 60 : 42) OR a.numbers NEQ b.numbers OR a.markers NEQ b.markers) return 0;
    var leftOnly = [];
    var rightOnly = [];
    var same = 0;
    var letters = 0;
    var word = "";
    for (word in a.words) {
        if (structKeyExists(b.words,word)) {same++; letters+=len(word);}
        else arrayAppend(leftOnly,word);
    }
    for (word in b.words) if (!structKeyExists(a.words,word)) arrayAppend(rightOnly,word);
    var diff = arrayLen(leftOnly)+arrayLen(rightOnly);
    if (!diff AND (letters GTE 5 OR (letters GTE 3 AND (sequence OR days LTE 14)))) return 94;
    if (arrayLen(leftOnly) EQ 1 AND arrayLen(rightOnly) EQ 1 AND agregaReviewTypo(leftOnly[1],rightOnly[1])
        AND (same OR sequence OR (days LTE 15 AND len(leftOnly[1]) GTE 7))) return 91;
    // Extra sponsor/qualifier. A shared generic prefix or city is insufficient.
    if (diff LTE 3 AND (!arrayLen(leftOnly) OR !arrayLen(rightOnly)) AND days LTE 32
        AND ((same GTE 2 AND letters GTE 8 AND diff LTE same) OR
             (same EQ 1 AND letters GTE 6 AND diff LTE 2 AND (sequence OR days LTE 14)))) return 86;
    if (same GTE 2 AND letters GTE 10 AND diff LTE 2 AND sequence AND days LTE 21) return 82;
    return 0;
}

function agregaReviewMatchEditions(events, firstYear, secondYear) {
    var result = {groups={},pairs=[],scanned=events.recordCount,ambiguous=0,incompatible=0,alreadyLinked=0,clues=[]};
    var years = agregaReviewYears(firstYear,secondYear);
    var byId = {};
    var counts = {};
    var occupied = {};
    var indexKeys = {};
    var candidates = [];
    var best = {};
    var seenYears = {};
    var row = 0;
    var e = {};
    var key = "";
    var edition = {};
    var normalized = "";
    var word = "";
    var yr = 0;
    var id = "";
    var otherId = "";
    var a = {};
    var b = {};
    var pair = {};
    var gap = 0;
    var days = 0;
    var sequence = false;
    var nameScore = 0;
    var rank = 0;
    var groupId = "";
    var duplicate = false;
    var strong = false;
    var missing = [];
    var keys = {};
    var possible = {};
    for (row=1; row LTE events.recordCount; row++) {
        if (!isDate(events.data_comparacao[row])) continue;
        yr = year(events.data_comparacao[row]);
        if (yr LT firstYear OR yr GT secondYear) continue;
        edition = agregaReviewEdition(agregaReviewReplace(events.nome_evento[row],years," "));
        normalized = agregaReviewPlainText(edition.name);
        if (!len(normalized)) continue;
        e = {
            idEvento=events.id_evento[row], nomeEvento=events.nome_evento[row],
            cidade=events.cidade[row], estado=events.estado[row], tag=events.tag[row],
            dataInicial=events.data_inicial[row], dataComparacao=events.data_comparacao[row],
            idAgregaEvento=val(events.id_agrega_evento[row]), tipoAgregacao=events.tipo_agregacao[row],
            ativo=events.ativo[row], tipoCorrida=agregaReviewPlainText(events.tipo_corrida[row]),
            pais=agregaReviewPlainText(events.pais[row]),normalizedName=normalized,yr=yr,ordinal=edition.ordinal,
            normalizedCity=agregaReviewPlainText(events.cidade[row]), normalizedUf=agregaReviewPlainText(events.estado[row])
        };
        if (!len(e.normalizedCity) OR !len(e.normalizedUf) OR !len(e.tipoCorrida) OR !len(e.pais)) continue;
        e.place=e.normalizedCity & "|" & e.normalizedUf & "|" & e.pais & "|" & e.tipoCorrida;
        e.identity=e.place & "|" & yr & "|" & normalized;
        counts[e.identity]=(structKeyExists(counts,e.identity) ? counts[e.identity] : 0)+1;
        if (!e.ativo OR trim(e.tipoAgregacao) EQ "circuito") continue;
        if (e.idAgregaEvento) occupied[e.idAgregaEvento & "|" & yr]=true;
        e.longName=len(normalized) GTE 15 AND listLen(normalized," ") GTE 3;
        e.words=agregaReviewSignature(normalized,e.normalizedCity,e.normalizedUf);
        e.numbers=arrayToList(reMatch("[0-9]+", normalized));
        e.markers=arrayToList(reMatch("\b(etapa|fase|infantil|kids|feminina|masculina|noturna|night|trail|meia|maratona|revezamento|inverno|verao|outono|primavera|horas?)\b",normalized));
        e.markers &= "|" & arrayToList(reMatch("\b(?:(?:[ivxl]+|[0-9]+[ao]?) etapa|etapa (?:[ivxl]+|[0-9]+[ao]?))\b",normalized));
        byId[e.idEvento]=e;
    }

    // Index by locality, type and distinctive fragments. Do not compare the whole city against itself.
    for (id in byId) {
        e=byId[id];
        if (counts[e.identity] GT 1) {result.ambiguous++; continue;}
        keys={};
        keys["=" & e.normalizedName]=true;
        for (word in e.words) {
            keys["<" & left(word,3)]=true;
            keys[">" & right(word,3)]=true;
        }
        possible={};
        for (word in keys) {
            key=e.place & "|" & word;
            if (!structKeyExists(indexKeys,key)) indexKeys[key]=[];
            for (otherId in indexKeys[key]) possible[otherId]=true;
            arrayAppend(indexKeys[key],id);
        }
        for (otherId in possible) {
            if (e.yr EQ byId[otherId].yr) continue;
            a=e.yr LT byId[otherId].yr ? e : byId[otherId];
            b=e.yr LT byId[otherId].yr ? byId[otherId] : e;
            gap=b.yr-a.yr;
            if (a.idAgregaEvento AND a.idAgregaEvento EQ b.idAgregaEvento) {
                result.alreadyLinked++;
                continue;
            }
            if ((a.idAgregaEvento AND structKeyExists(occupied,a.idAgregaEvento & "|" & b.yr))
                OR (b.idAgregaEvento AND structKeyExists(occupied,b.idAgregaEvento & "|" & a.yr))) continue;
            days=abs(dateDiff("d",a.dataComparacao,dateAdd("yyyy",-gap,b.dataComparacao)));
            sequence=a.ordinal GT 0 AND b.ordinal EQ a.ordinal+gap;
            if (days GT 90 OR (a.ordinal AND b.ordinal AND !sequence
                AND !(gap GT 1 AND b.ordinal GT a.ordinal AND b.ordinal LT a.ordinal+gap AND days LTE 35 AND a.normalizedName EQ b.normalizedName))) {
                if (a.normalizedName EQ b.normalizedName) result.incompatible++;
                continue;
            }
            nameScore=agregaReviewNameMatch(a,b,days,sequence);
            if (!nameScore) continue;
            strong=nameScore EQ 100 AND gap EQ 1 AND b.ordinal NEQ 1;
            groupId=(strong ? "edicoes-v1:" : "edicoes-v2:") & a.idEvento & ":" & b.idEvento;
            rank=nameScore*10+(sequence ? 20 : 0)-min(days,60);
            pair={groupId=groupId,leftId=a.idEvento,rightId=b.idEvento,days=days,gap=gap,
                leftKey=a.idEvento & ":" & b.yr,rightKey=b.idEvento & ":" & a.yr,
                focus=a.yr EQ 2025 AND b.yr EQ 2026,sequence=sequence,
                score=min(100,nameScore+(sequence ? 3 : 0)-int(days/15)),nameScore=nameScore,cityScore=100,rank=rank};
            arrayAppend(candidates,pair);
            for (key in [pair.leftKey,pair.rightKey]) {
                if (!structKeyExists(best,key)) best[key]={top=-1,second=-1};
                if (rank GT best[key].top) {best[key].second=best[key].top; best[key].top=rank;}
                else if (rank GT best[key].second) best[key].second=rank;
            }
        }
    }
    for (pair in candidates) {
        duplicate=false;
        for (key in [pair.leftKey,pair.rightKey]) {
            if (best[key].top NEQ pair.rank OR pair.rank-best[key].second LT 15) duplicate=true;
        }
        if (duplicate) {result.ambiguous++;continue;}
        result.groups[pair.groupId]=[byId[pair.leftId],byId[pair.rightId]];
        arrayAppend(result.pairs,pair);
        seenYears[pair.leftKey]=true;
        seenYears[pair.rightKey]=true;
    }
    for (id in byId) {
        e=byId[id];
        if (e.ordinal LT 2 OR e.yr LTE firstYear) continue;
        missing=[];
        for (yr=e.yr-1; yr GTE max(firstYear,e.yr-e.ordinal+1); yr--) {
            if (!structKeyExists(seenYears,e.idEvento & ":" & yr) AND
                !(e.idAgregaEvento AND structKeyExists(occupied,e.idAgregaEvento & "|" & yr))) arrayAppend(missing,yr);
        }
        if (arrayLen(missing)) arrayAppend(result.clues,{eventId=e.idEvento,ordinal=e.ordinal,years=missing});
    }
    arraySort(result.pairs,function(x,y) {
        if (x.focus NEQ y.focus) return x.focus ? -1 : 1;
        if (x.gap NEQ y.gap) return x.gap-y.gap;
        if (x.rank NEQ y.rank) return y.rank-x.rank;
        if (x.leftId NEQ y.leftId) return x.leftId-y.leftId;
        return x.rightId-y.rightId;
    });
    return result;
}
</cfscript>
