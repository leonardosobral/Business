component output=false {
    // 88278 é o identificador externo da Ticket. O vínculo interno desta edição é 47147.
    variables.inbox = "/var/lib/runnerhub/ticketsports-webhook/88278/inbox";
    variables.ufs = "AC,AL,AP,AM,BA,CE,DF,ES,GO,MA,MT,MS,MG,PA,PB,PR,PE,PI,RJ,RN,RS,RO,RR,SC,SP,SE,TO";
    variables.extras = {
        "gravação de medalha" = "Gravação de medalha",
        "par de meias oficiais maratona de floripa 2027" = "Meias oficiais",
        "camiseta finisher maratona de floripa 2027" = "Camiseta Finisher",
        "boné trucker maratona de floripa 2027" = "Boné trucker",
        "área vip atletas" = "Área VIP",
        "corta-vento maratona de floripa 2027" = "Corta-vento"
    };

    // A Ticket alterna entre pt-BR e en-US. O total do pedido já inclui seus itens.
    private numeric function cents(required string amount) {
        var value = trim(arguments.amount);
        if (reFind("^[0-9]{1,10}$",value)) return val(value)*100;
        if (!reFind("^([0-9]{1,10}|[0-9]{1,3}(\.[0-9]{3}){1,3}),[0-9]{2}$",value)
            && !reFind("^([0-9]{1,10}|[0-9]{1,3}(,[0-9]{3}){1,3})\.[0-9]{2}$",value)) return -1;
        return val(reReplace(value,"[.,]","","all"));
    }

    private string function distance(required string title) {
        var half = reFindNoCase("\b21\s*k",title);
        var full = reFindNoCase("\b42\s*k",title);
        var shortRace = reFindNoCase("\b0?5\s*k",title);
        if (findNoCase("desafio",title)) {
            if (half && full && !shortRace) return "Desafio 21K + 42K";
            if (half && shortRace && !full) return "Desafio 21K + 5K";
            return "Outro desafio";
        }
        if (half && !full && !shortRace) return "21K";
        if (full && !half && !shortRace) return "42K";
        if (shortRace && !full && !half) return "5K";
        return "Outra ou sem identificação";
    }

    // Somente dimensões de catálogo e chaves técnicas. Nenhuma resposta livre ou dado de contato.
    private struct function registration(required struct p) {
        var uf = uCase(trim(p.uf ?: ""));
        var group = reReplace(uCase(trim(p.categoria ?: "")),"\s+"," ","all");
        var r = {race=distance(p.modalidade ?: ""),uf="Sem UF válida",category="Outra categoria",items=[],unmapped=0};
        if (reFind("^[A-Z]{2}$",uf) && listFind(variables.ufs,uf)) r.uf=uf;
        if (group == "LOTES - INSCRIÇÃO GERAL") r.category="Inscrição geral";
        else if (group == "LOTES - GRUPOS / ASSESSORIAS") r.category="Grupos e assessorias";
        else if (find("PCD",group)) r.category="PCD";
        for (var item in (p.itens ?: [])) {
            if (!isStruct(item) || trim(item.tipo ?: "") != "Produto") continue;
            var title = reReplace(lCase(trim(item.titulo ?: "")),"\s+"," ","all");
            if (reFind("^camiseta (meia maratona 21km|maratona 42km|corrida 5km|(5|21|42)k desafio)$",title)) continue;
            if (!structKeyExists(variables.extras,title)) { r.unmapped++; continue; }
            var label=variables.extras[title];
            if (!arrayFind(r.items,label)) arrayAppend(r.items,label);
        }
        return r;
    }

    private struct function project(required struct o) {
        if (!isStruct(o.evento ?: {}) || compare(o.evento.id_evento ?: "","88278")
            || !reFind("^[1-9][0-9]{0,18}$",o.id_pedido ?: "")) throw(type="TicketSports.InvalidReceipt");
        var status = lCase(trim(o.status ?: ""));
        if (!listFind("pago,cancelado,cortesia,pendente,estornado",status)) status="desconhecido";
        var order={id="o" & o.id_pedido,status=status,participants={},issues=0,day="Sem data"};
        if (status != "pago") return order;
        order.cents=cents(o.valor ?: "");
        var day = trim(o.data_pagamento ?: "");
        if (reFind("^\d{2}/\d{2}/\d{4}$",day)) {
            try {
                var iso=right(day,4) & "-" & mid(day,4,2) & "-" & left(day,2);
                order.day=createObject("java","java.time.LocalDate").parse(iso).toString();
            } catch(any invalidDay) { order.day="Sem data"; }
        }
        if (!isArray(o.participantes ?: "") || !arrayLen(o.participantes)) { order.issues++; return order; }
        for (var p in o.participantes) {
            if (!isStruct(p) || !reFind("^[1-9][0-9]{0,18}$",p.num_inscricao ?: "")) {
                order.issues++;
                continue;
            }
            if (trim(p.status ?: "") != "Pago") {
                if (!listFindNoCase("Cancelado,Pendente,Cortesia,Estornado",trim(p.status ?: ""))) order.issues++;
                continue;
            }
            var key="i" & p.num_inscricao;
            if (structKeyExists(order.participants,key)) { order.issues++; continue; }
            order.participants[key]=registration(p);
        }
        return order;
    }

    private void function increment(required struct counts, required string label) {
        counts[label]=(counts[label] ?: 0)+1;
    }

    private array function ranked(required struct counts) {
        var rows=[];
        for (var label in counts) arrayAppend(rows,{label=label,n=counts[label]});
        arraySort(rows,function(a,b){
            return a.n == b.n ? compareNoCase(a.label,b.label) : b.n-a.n;
        });
        if (arrayLen(rows)>10) {
            var rest=0;
            while (arrayLen(rows)>10) {
                rest+=rows[arrayLen(rows)].n;
                arrayDeleteAt(rows,arrayLen(rows));
            }
            arrayAppend(rows,{label="Outros",n=rest});
        }
        return rows;
    }

    private struct function summarize(required struct orders) {
        var result={paid=0,registrations=0,cents=0,missingValues=0,issues=0,repeated=0,unmapped=0,
            pending=0,canceled=0,courtesy=0,unknown=0,withProducts=0,days=[],groups=[]};
        var seen={};
        var daily={};
        var distances={};
        var categories={};
        var products={};
        var states={};
        // A notificação mais recente define a classificação de uma inscrição repetida.
        var keys=structKeyArray(orders);
        for (var pos=arrayLen(keys); pos>0; pos--) {
            var key=keys[pos];
            var order=orders[key];
            if (order.status == "pendente") {result.pending++;continue;}
            if (order.status == "cancelado" || order.status == "estornado") {result.canceled++;continue;}
            if (order.status == "cortesia") {result.courtesy++;continue;}
            if (order.status != "pago") {result.unknown++;continue;}
            result.paid++;
            result.issues+=order.issues;
            if (!structKeyExists(daily,order.day)) daily[order.day]={day=order.day,paid=0,n=0,cents=0,missing=0};
            var d=daily[order.day];
            d.paid++;
            if (order.cents<0) {result.missingValues++;d.missing++;}
            else {result.cents+=order.cents;d.cents+=order.cents;}
            for (var id in order.participants) {
                if (structKeyExists(seen,id)) {result.repeated++;continue;}
                seen[id]=true;
                var p=order.participants[id];
                d.n++;
                result.registrations++;
                increment(distances,p.race);
                increment(states,p.uf);
                increment(categories,p.category);
                result.unmapped+=p.unmapped;
                if (arrayLen(p.items)) result.withProducts++;
                for (var product in p.items) increment(products,product);
            }
        }
        for (var dateKey in structKeyArray(daily)) arrayAppend(result.days,daily[dateKey]);
        arraySort(result.days,function(a,b){
            if (a.day == "Sem data" || b.day == "Sem data") return compare(a.day,b.day);
            return compare(b.day,a.day);
        });
        result.groups=[
            {title="Distâncias",rows=ranked(distances)},
            {title="Estados",rows=ranked(states)},
            {title="Categorias",rows=ranked(categories)},
            {title="Produtos adicionais",rows=ranked(products)}
        ];
        return result;
    }

    public struct function snapshot() {
        // Lock curto para leitores do Business. O receptor publica os JSONs por renomeação atômica.
        var result={};
        lock name="business.webhook.88278.summary" type="exclusive" timeout=8 {
            var listing=directoryList(variables.inbox,false,"query","*.json","dateLastModified asc,name asc");
            var prior=application.tsFloripaReceiptsV1 ?: {};
            var cache={};
            var orders=structNew("ordered");
            var first="";
            var last="";
            var bad=0;
            for (var row in listing) {
                var name=row.name;
                try {
                    if (!reFind("^[a-f0-9]{64}\.json$",name) || row.size>1048576) throw(type="TicketSports.InvalidReceipt");
                    if (!structKeyExists(prior,name)) {
                        var raw=fileReadBinary(variables.inbox & "/" & name);
                        if (compareNoCase(hash(raw,"SHA-256"),left(name,64))) throw(type="TicketSports.InvalidReceipt");
                        cache[name]=project(deserializeJSON(charsetEncode(raw,"utf-8")));
                    } else cache[name]=prior[name];
                } catch(any malformed) {
                    bad++;
                    continue;
                }
                if (!isDate(first)) first=row.dateLastModified;
                last=row.dateLastModified;
                var entry=cache[name];
                var previous=orders[entry.id] ?: {};
                // Uma notificação de pendência atrasada não deve reabrir um pedido já liquidado.
                if (listFind("cancelado,estornado",previous.status ?: "")) continue;
                if (entry.status=="pendente" && (previous.status ?: "")=="pago") continue;
                structDelete(orders,entry.id);
                orders[entry.id]=entry;
            }
            result=summarize(orders);
            result.receipts=listing.recordCount-bad;
            result.invalid=bad;
            result.first=first;
            result.last=last;
            application.tsFloripaReceiptsV1=cache;
        }
        return result;
    }
}
