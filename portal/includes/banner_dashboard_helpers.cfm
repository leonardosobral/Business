<cfscript>
function bannerDashboardFilters(required struct params, required query choices) {
    var today=createObject("java","java.time.LocalDate").now(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"));
    var result={days=30,banner='',invalidBanner=false,invalidPeriod=false,until='',today=today.toString()};
    if (structKeyExists(params,'periodo')) {
        if (isSimpleValue(params.periodo) AND listFind('7,30,90,120',trim(params.periodo))) result.days=val(params.periodo);
        else result.invalidPeriod=true;
    }
    var endDay=today;
    if (structKeyExists(params,'ate')) {
        if (!isSimpleValue(params.ate)) result.invalidPeriod=true;
        else if (len(trim(params.ate))) {
            try {
                var suppliedDate=createObject("java","java.time.LocalDate").parse(trim(params.ate));
                if (suppliedDate.isAfter(today) OR suppliedDate.getYear() LT 2026) result.invalidPeriod=true;
                else {endDay=suppliedDate; result.until=endDay.toString();}
            } catch(any invalidDate) {result.invalidPeriod=true;}
        }
    }
    result.fromDate=endDay.minusDays(javaCast('long',result.days-1)).toString();
    result.toDate=endDay.toString();
    if (structKeyExists(params,'banner') AND NOT isSimpleValue(params.banner)) result.invalidBanner=true;
    if (structKeyExists(params,'banner') AND isSimpleValue(params.banner) AND len(trim(params.banner))) {
        var requested=lCase(trim(params.banner));
        for (var row in choices) {
            if (row.id_banner==requested) {result.banner=requested; result.name=row.nome; return result;}
        }
        result.invalidBanner=true;
    }
    return result;
}
function bannerDashboardTotals(required query metrics) {
    var result={impressions=0,clicks=0,ctr=0};
    for (var row in metrics) {result.impressions+=row.impressions; result.clicks+=row.clicks;}
    if (result.impressions>0) result.ctr=result.clicks*100/result.impressions;
    return result;
}
function bannerDashboardScopeLabel(required struct scope, required string dimension) {
    if (dimension=='regions') return scope.regions_mode=='ALL' ? 'Todo o Brasil' : arrayToList(scope.regions,', ');
    if (scope.pages_mode=='ALL') return 'Todas as páginas compatíveis';
    var labels={home='Página inicial',search='Busca de eventos',state='Eventos por estado',event='Página de evento',athlete='Página do atleta'};
    var names=[];
    for (var page in scope.pages) arrayAppend(names,structKeyExists(labels,page) ? labels[page] : page);
    return arrayToList(names,', ');
}
</cfscript>
