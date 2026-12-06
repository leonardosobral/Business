component output=false {
    public any function init(required any api) {
        variables.api=arguments.api;
        return this;
    }
    private void function check(required boolean valid,required string message) {
        if (!valid) throw(type="Pricing.Input",message=message);
    }
    private any function jsonNode(required string json) {
        return createObject("java","com.google.gson.JsonParser").init().parse(javaCast("string",json));
    }
    private numeric function readVersion(required struct data) {
        check(isNumeric(data.version ?: "") && data.version>=1 && fix(data.version)==data.version,"Versão de preços inválida no GoRunners.");
        return data.version;
    }
    private struct function full(required string raw) {
        var document=deserializeJSON(raw);
        var version=readVersion(document);
        var tree=jsonNode(raw).getAsJsonObject().getAsJsonObject("config");
        check(isStruct(document.config.products.sponsor_zone ?: "") && document.config.currency=="BRL" && document.config.version==version,
            "O GoRunners não confirmou a configuração comercial completa.");
        return {version:version,zone:document.config.products.sponsor_zone,source:"pricing",configJSON:tree.toString(),
            canWrite:variables.api.pricingScope("write"),needsRead:false};
    }
    public struct function current() {
        if (variables.api.pricingScope("read")) {
            try {return full(variables.api.pricingJSON("GET"));}
            catch (Pricing.Scope denied) {} // The catalog is available with its own permission.
        }
        var catalog=variables.api.call("GET","/catalog");
        var summary=catalog.pricing_summary ?: {};
        check((catalog.currency ?: "")=="BRL" && isStruct(summary.sponsor_zone ?: "") && summary.pricing_version==catalog.pricing_version,
            "O catálogo não confirmou a tabela de preços das zonas.");
        return {version:readVersion({version:catalog.pricing_version}),zone:summary.sponsor_zone,source:"catalog",
            configJSON:"",canWrite:false,needsRead:true};
    }

    private any function inputNumber(required struct fields,required string field,required string label,boolean optional=false) {
        check(structKeyExists(fields,field) && isSimpleValue(fields[field]),"Confira o campo " & label & ".");
        var raw=replace(trim(fields[field] & ""),",",".","all");
        if (!len(raw) && optional) return jsonNode("null");
        check(len(raw)<=40 && reFind("^(0|[1-9][0-9]*)([.][0-9]+)?([eE][+-]?[0-9]{1,3})?$",raw)>0 && isNumeric(raw),
            "Informe um número válido para " & label & ".");
        var parsed=jsonNode(raw);
        check(createObject("java","java.lang.Double").isFinite(javaCast("double",parsed.getAsDouble())),"Número fora dos limites em " & label & ".");
        return parsed;
    }
    private boolean function applyNumber(required any object,required string key,required any newValue,required string label,required struct revision) {
        var old=object.get(javaCast("string",key));
        var wasEmpty=old.isJsonNull();
        var isEmpty=newValue.isJsonNull();
        if (wasEmpty && isEmpty) return false;
        if (!wasEmpty && !isEmpty && old.getAsBigDecimal().compareTo(newValue.getAsBigDecimal())==0) return false;
        arrayAppend(revision.changes,{label:label,before:wasEmpty ? "Sem limite" : old.getAsString(),after:isEmpty ? "Sem limite" : newValue.getAsString()});
        object.add(javaCast("string",key),newValue);
        return true;
    }
    public struct function review(required struct current,required struct fields) {
        check(current.canWrite && len(current.configJSON),"A publicação precisa de pricing:read e pricing:write.");
        check(isNumeric(fields.version ?: "") && fields.version==current.version,"A tabela foi atualizada. Revise os valores da versão vigente.");
        var tree=jsonNode(current.configJSON).getAsJsonObject();
        var zone=tree.getAsJsonObject("products").getAsJsonObject("sponsor_zone");
        var discount=zone.getAsJsonObject("duration_discount");
        var tiers=zone.getAsJsonArray("tiers");
        // Adobe ColdFusion copies array arguments. The revision owns the shared list of changes.
        var revision={version:current.version,changes:[]};
        var base=inputNumber(fields,"base_brl","preço-base");
        check(base.getAsDouble()>0,"O preço-base precisa ser maior que zero.");
        var baseChanged=applyNumber(zone,"base_price_brl",base,"Preço-base por hexágono/dia (R$)",revision);
        var rate=inputNumber(fields,"discount_rate","desconto por dia");
        var cap=inputNumber(fields,"discount_cap","desconto máximo");
        check(cap.getAsDouble()<=100,"O desconto máximo pode chegar a 100%.");
        applyNumber(discount,"rate_per_day_pct",rate,"Desconto por dia (%)",revision);
        applyNumber(discount,"cap_pct",cap,"Desconto máximo por duração (%)",revision);
        var previousMax=-1;
        var changedLimits=false;
        for (var i=1;i<=tiers.size();i++) {
            var tier=tiers.get(javaCast("int",i-1)).getAsJsonObject();
            var label=tier.get("label").getAsString();
            var low=inputNumber(fields,"min_"&i,label & " · início");
            var high=inputNumber(fields,"max_"&i,label & " · fim",i==tiers.size());
            var multiplier=inputNumber(fields,"mult_"&i,label & " · multiplicador");
            check(low.getAsDouble()>previousMax && (high.isJsonNull() || high.getAsDouble()>=low.getAsDouble()),
                "Confira os limites e a ordem da faixa " & label & ".");
            check(multiplier.getAsDouble()>0,"O multiplicador precisa ser maior que zero na faixa " & label & ".");
            var minChanged=applyNumber(tier,"min",low,label & " · início",revision);
            var maxChanged=applyNumber(tier,"max",high,label & " · fim",revision);
            changedLimits=changedLimits || minChanged || maxChanged;
            var factorChanged=applyNumber(tier,"multiplier",multiplier,label & " · multiplicador",revision);
            if (baseChanged || factorChanged) {
                var daily=base.getAsDouble()*multiplier.getAsDouble();
                check(isNumeric(daily) && createObject("java","java.lang.Double").isFinite(javaCast("double",daily)) && daily>=0.005,
                    "A diária da faixa " & label & " precisa resultar em pelo menos R$ 0,01 após o arredondamento.");
            }
            if (!high.isJsonNull()) previousMax=high.getAsDouble();
        }
        if (changedLimits) {
            var expectedStart=0;
            for (i=1;i<=tiers.size();i++) {
                tier=tiers.get(javaCast("int",i-1)).getAsJsonObject();
                low=tier.get("min");high=tier.get("max");
                check(low.getAsDouble()==expectedStart && (i==tiers.size() ? high.isJsonNull()
                    : (!high.isJsonNull() && high.getAsBigDecimal().stripTrailingZeros().scale()<=0 && high.getAsDouble()<9007199254740991)),
                    "As faixas precisam cobrir contagens inteiras desde zero, sem lacunas, com a última faixa sem limite.");
                if (!high.isJsonNull()) expectedStart=high.getAsDouble()+1;
            }
        }
        check(arrayLen(revision.changes)>0,"Os valores coincidem com a tabela vigente.");
        var naming=tree.getAsJsonObject("products").get("naming_right");
        var coversNaming=!isNull(naming) && naming.isJsonObject() && naming.getAsJsonObject().has("mode")
            && naming.getAsJsonObject().get("mode").getAsString()=="traffic_tiers";
        revision.configJSON=tree.toString();
        revision.coversNaming=coversNaming;
        return revision;
    }

    private struct function editorField(required string name,required string label,required string kind,required array path,
            boolean requiredValue=true,any minimum="",any maximum="",array options=[]) {
        return {name:name,label:label,kind:kind,path:path,required:requiredValue,min:minimum,max:maximum,
            step:kind=="integer" ? 1 : "any",options:options};
    }

    private struct function editorChoice(required string name,required string label,required array path,required array options) {
        return editorField(name,label,"choice",path,true,"","",options);
    }

    private array function periodFields(required string prefix) {
        return [
            editorField(prefix & "_min_days","Duração mínima (dias)","integer",["min_days"],true,1),
            editorField(prefix & "_max_days","Duração máxima (dias)","integer",["max_days"],true,1),
            editorChoice(prefix & "_rounding","Arredondamento da duração",["days_rounding"],[
                {value:"ceil",label:"Para cima"},{value:"round",label:"Inteiro mais próximo"},{value:"floor",label:"Para baixo"}
            ])
        ];
    }

    private array function editorSections(required any document) {
        var zone=[
            editorField("base_brl","Preço-base por hexágono/dia (R$)","decimal",["base_price_brl"],true,0),
            editorChoice("traffic_metric","Métrica de tráfego",["traffic_metric"],[
                {value:"captured_count",label:"Histórico acumulado de passagens"},
                {value:"visits_90d",label:"Passagens nos últimos 90 dias"}
            ]),
            editorField("discount_rate","Desconto a cada dia (%)","decimal",["duration_discount","rate_per_day_pct"],true,0),
            editorField("discount_cap","Desconto máximo por duração (%)","decimal",["duration_discount","cap_pct"],true,0,100)
        ];
        var naming=[
            editorChoice("nr_mode","Modelo de preço",["mode"],[
                {value:"traffic_tiers",label:"Faixas de tráfego das zonas"},{value:"flat",label:"Preço fixo"}
            ]),
            editorField("nr_monthly","Preço mensal fixo (R$)","decimal",["flat","monthly_brl"],true,0),
            editorField("nr_yearly","Preço anual fixo (R$)","decimal",["flat","yearly_brl"],true,0)
        ];
        var competition=[
            editorField("sc_fee","Taxa fixa (R$)","decimal",["fee_brl"],false,0),
            editorField("sc_per_day","Preço por dia (R$)","decimal",["per_day_brl"],false,0)
        ];
        var challenge=[
            editorField("sh_fee","Taxa fixa (R$)","decimal",["fee_brl"],false,0),
            editorField("sh_per_day","Preço por dia (R$)","decimal",["per_day_brl"],false,0),
            editorField("sh_per_target","Preço por área-alvo (R$)","decimal",["per_target_hex_brl"],false,0)
        ];
        var plan=[];
        var levels=document.getAsJsonObject("products").getAsJsonObject("user_plan").getAsJsonObject("monthly_by_level");
        for (var level in levels.keySet().toArray()) {
            arrayAppend(plan,editorField("plan_level_" & (arrayLen(plan)+1),"Preço mensal (R$) · " & level,"decimal",
                ["monthly_by_level",level],true,0));
        }
        arrayAppend(zone,periodFields("sz"),true);
        arrayAppend(naming,periodFields("nr"),true);
        arrayAppend(competition,periodFields("sc"),true);
        arrayAppend(challenge,periodFields("sh"),true);
        arrayAppend(plan,periodFields("plan"),true);
        return [
            {id:"sponsor_zone",label:"Zonas patrocinadas",fields:zone},
            {id:"naming_right",label:"Direito de nome",fields:naming},
            {id:"sponsored_competition",label:"Competições patrocinadas",fields:competition},
            {id:"sponsored_challenge",label:"Desafios patrocinados",fields:challenge},
            {id:"user_plan",label:"Planos por nível",fields:plan},
            {id:"seller",label:"Regras comerciais",fields:[
                editorField("seller_discount","Desconto máximo do vendedor (%)","decimal",["max_discount_pct"],true,0,100),
                editorChoice("seller_override","Permitir preço negociado",["allow_price_override"],[
                    {value:"true",label:"Sim"},{value:"false",label:"Não"}
                ]),
                editorField("seller_floor","Piso do preço negociado em relação à tabela (%)","decimal",["min_price_floor_pct"],true,0,100)
            ]}
        ];
    }

    private any function sectionObject(required any document,required string sectionId) {
        if (arguments.sectionId=="seller") return document.getAsJsonObject("seller");
        return document.getAsJsonObject("products").getAsJsonObject(javaCast("string",arguments.sectionId));
    }

    private any function fieldParent(required any target,required array path) {
        var parent=target;
        for (var segment=1;segment<arrayLen(path);segment++) parent=parent.getAsJsonObject(javaCast("string",path[segment]));
        return parent;
    }

    private string function shownValue(required any node,struct field={}) {
        if (node.isJsonNull()) return "";
        var raw=node.getAsString();
        for (var option in (field.options ?: [])) if (compare(option.value,raw)==0) return option.label;
        return raw;
    }

    public struct function editorFields(required struct current) {
        var view={available:false,sections:[],tiers:[],cities:[],tierLimit:100,cityLimit:200};
        if (!len(current.configJSON ?: "")) return view;
        var document=jsonNode(current.configJSON).getAsJsonObject();
        view.available=true;
        view.sections=editorSections(document);
        for (var section in view.sections) {
            var object=sectionObject(document,section.id);
            for (var field in section.fields) {
                var parent=fieldParent(object,field.path);
                var value=parent.get(javaCast("string",field.path[arrayLen(field.path)]));
                field.value=shownValue(value);
                structDelete(field,"path");
            }
        }
        var zone=sectionObject(document,"sponsor_zone");
        var tiers=zone.getAsJsonArray("tiers");
        for (var index=0;index<tiers.size();index++) {
            var tier=tiers.get(javaCast("int",index)).getAsJsonObject();
            arrayAppend(view.tiers,{id:tier.get("id").getAsString(),label:tier.get("label").getAsString(),
                min:shownValue(tier.get("min")),max:shownValue(tier.get("max")),multiplier:shownValue(tier.get("multiplier"))});
        }
        var cities=zone.getAsJsonObject("city_multipliers");
        for (var city in cities.keySet().toArray()) {
            arrayAppend(view.cities,{name:city,multiplier:shownValue(cities.get(city))});
        }
        view.tierLimit=max(view.tierLimit,arrayLen(view.tiers));
        view.cityLimit=max(view.cityLimit,arrayLen(view.cities));
        return view;
    }

    private string function inputText(required struct fields,required string name,required string label,required numeric limit,
            boolean optional=false) {
        check(structKeyExists(fields,name) && isSimpleValue(fields[name]),"Confira o campo " & label & ".");
        var raw=fields[name] & "";
        check((optional || len(trim(raw))) && len(raw)<=limit && !reFind("[[:cntrl:]]",raw),"Confira o campo " & label & ".");
        return raw;
    }

    private numeric function rowCount(required struct fields,required string name,required string label,
            required numeric minimum,required numeric maximum) {
        var count=inputText(fields,name,label,8);
        check(reFind("^(0|[1-9][0-9]*)$",count) && val(count)>=minimum && val(count)<=maximum,"Confira a quantidade de " & label & ".");
        return val(count);
    }

    private any function inputField(required struct fields,required struct field) {
        if (field.kind=="choice") {
            var choice=inputText(fields,field.name,field.label,40);
            for (var option in field.options) {
                if (!compare(choice,option.value)) {
                    if (field.name=="seller_override") return jsonNode(choice);
                    return createObject("java","com.google.gson.JsonPrimitive").init(javaCast("string",choice));
                }
            }
            check(false,"Confira o campo " & field.label & ".");
        }
        var number=inputNumber(fields,field.name,field.label,!field.required);
        if (number.isJsonNull()) return number;
        var numericValue=number.getAsDouble();
        check((field.kind!="integer" || (number.getAsBigDecimal().stripTrailingZeros().scale()<=0 && numericValue<=9007199254740991))
            && (!len(field.min & "") || numericValue>=field.min) && (!len(field.max & "") || numericValue<=field.max),
            "Valor fora dos limites em " & field.label & ".");
        if (field.name=="base_brl") check(numericValue>0,"O preço-base precisa ser maior que zero.");
        return number;
    }

    private void function replaceField(required any object,required string key,required any value,required string label,
            required struct revision,struct field={}) {
        var old=object.get(javaCast("string",key));
        if (old.equals(value)) return;
        var before=shownValue(old,field);
        var after=shownValue(value,field);
        arrayAppend(revision.changes,{label:label,before:len(before) ? before : "Sem valor",after:len(after) ? after : "Sem valor"});
        object.add(javaCast("string",key),value);
    }

    private void function reviewTiers(required any zone,required struct fields,required struct revision,required boolean baseChanged) {
        var oldTiers=zone.getAsJsonArray("tiers");
        var length=rowCount(fields,"tier_count","faixas de tráfego",1,max(100,oldTiers.size()));
        var oldById=jsonNode("{}").getAsJsonObject();
        var seen=jsonNode("{}").getAsJsonObject();
        var nextTiers=jsonNode("[]").getAsJsonArray();
        var previousMax=-1;
        var previousMultiplier=0;
        var maxIdLength=120;
        for (var index=0;index<oldTiers.size();index++) {
            var old=oldTiers.get(javaCast("int",index)).getAsJsonObject();
            var oldId=old.get("id").getAsString();
            oldById.add(oldId,old);
            maxIdLength=max(maxIdLength,len(oldId));
        }
        var generatedId=1;
        for (var index=1;index<=length;index++) {
            var id=inputText(fields,"tier_id_" & index,"identificador da faixa " & index,maxIdLength,true);
            var isNew=!len(id);
            if (isNew) {
                while (oldById.has("t" & generatedId) || seen.has("t" & generatedId)) generatedId++;
                id="t" & generatedId;
            }
            check((isNew || oldById.has(id)) && !seen.has(id),"Confira a identificação da faixa " & index & ".");
            seen.addProperty(id,javaCast("boolean",true));
            var tier=isNew ? jsonNode('{"label":null,"min":null,"max":null,"multiplier":null}').getAsJsonObject()
                : oldById.getAsJsonObject(id).deepCopy();
            if (isNew) tier.addProperty("id",javaCast("string",id));
            var nameLimit=isNew ? 120 : max(120,len(tier.get("label").getAsString()));
            var label=inputText(fields,"tier_label_" & index,"nome da faixa " & index,nameLimit);
            var low=inputNumber(fields,"tier_min_" & index,"início da faixa " & index);
            var high=inputNumber(fields,"tier_max_" & index,"fim da faixa " & index,index==length);
            var multiplier=inputNumber(fields,"tier_mult_" & index,"multiplicador da faixa " & index);
            var beginning=low.getAsDouble();
            var factor=multiplier.getAsDouble();
            check(beginning>previousMax && (high.isJsonNull() || high.getAsDouble()>=beginning),
                "Confira os limites e a ordem da faixa " & label & ".");
            check(factor>0,"O multiplicador precisa ser maior que zero na faixa " & label & ".");
            if (index==1 && beginning!=0) arrayAppend(revision.warnings,"A primeira faixa começa acima de zero.");
            if (index>1 && beginning>previousMax+1) arrayAppend(revision.warnings,"Há uma lacuna antes da faixa " & label & ".");
            if (index>1 && factor<previousMultiplier) arrayAppend(revision.warnings,"A faixa " & label & " tem multiplicador menor que o da faixa anterior.");
            if (index==length && !high.isJsonNull()) arrayAppend(revision.warnings,"A última faixa tem limite máximo de tráfego.");
            if (factor>5) arrayAppend(revision.warnings,"Confira o multiplicador acima de 5 na faixa " & label & ".");
            if (isNew || baseChanged || !tier.get("multiplier").equals(multiplier)) {
                var daily=zone.get("base_price_brl").getAsDouble()*factor;
                check(createObject("java","java.lang.Double").isFinite(javaCast("double",daily)) && daily>=0.005,
                    "A diária da faixa " & label & " precisa resultar em pelo menos R$ 0,01 após o arredondamento.");
            }
            if (isNew) arrayAppend(revision.changes,{label:"Faixas de tráfego",before:"Sem faixa",after:label});
            replaceField(tier,"label",createObject("java","com.google.gson.JsonPrimitive").init(javaCast("string",label)),"Faixa " & index & " · nome",revision);
            replaceField(tier,"min",low,label & " · início",revision);
            replaceField(tier,"max",high,label & " · fim",revision);
            replaceField(tier,"multiplier",multiplier,label & " · multiplicador",revision);
            if (!high.isJsonNull()) previousMax=high.getAsDouble();
            previousMultiplier=factor;
            nextTiers.add(tier);
        }
        for (var index=0;index<oldTiers.size();index++) {
            var original=oldTiers.get(javaCast("int",index)).getAsJsonObject();
            if (!seen.has(original.get("id").getAsString())) {
                arrayAppend(revision.changes,{label:"Faixas de tráfego",before:original.get("label").getAsString(),after:"Faixa removida"});
            }
        }
        zone.add("tiers",nextTiers);
    }

    private void function reviewCities(required any zone,required struct fields,required struct revision) {
        var before=zone.getAsJsonObject("city_multipliers");
        var after=jsonNode("{}").getAsJsonObject();
        var length=rowCount(fields,"city_count","multiplicadores municipais",0,max(200,before.size()));
        var oldCities=before.keySet().toArray();
        var nameLimit=200;
        for (var name in oldCities) nameLimit=max(nameLimit,len(name));
        for (var index=1;index<=length;index++) {
            var name=inputText(fields,"city_name_" & index,"nome da cidade " & index,nameLimit);
            check(!after.has(name),"A cidade " & name & " aparece mais de uma vez.");
            var multiplier=inputNumber(fields,"city_mult_" & index,"multiplicador de " & name);
            check(multiplier.getAsDouble()>0,"O multiplicador precisa ser maior que zero para " & name & ".");
            if (multiplier.getAsDouble()>5) arrayAppend(revision.warnings,"Confira o multiplicador acima de 5 para " & name & ".");
            after.add(name,multiplier);
            if (!before.has(name)) {
                arrayAppend(revision.changes,{label:"Multiplicador · " & name,before:"Sem valor",after:multiplier.getAsString()});
            } else if (!before.get(name).equals(multiplier)) {
                arrayAppend(revision.changes,{label:"Multiplicador · " & name,before:before.get(name).getAsString(),after:multiplier.getAsString()});
            }
        }
        for (var name in oldCities) {
            if (!after.has(name)) arrayAppend(revision.changes,{label:"Multiplicador · " & name,before:before.get(name).getAsString(),after:"Removido"});
        }
        zone.add("city_multipliers",after);
    }

    public struct function reviewFull(required struct current,required struct fields) {
        check(len(current.configJSON),"A revisão precisa da configuração completa do GoRunners.");
        check(isNumeric(fields.version ?: "") && fields.version==current.version,"A tabela foi atualizada. Revise os valores da versão vigente.");
        var document=jsonNode(current.configJSON).getAsJsonObject();
        var revision={version:current.version,changes:[],warnings:[],changedProducts:[],sellerChanged:false};
        for (var section in editorSections(document)) {
            var start=arrayLen(revision.changes);
            var object=sectionObject(document,section.id);
            var baseChanged=false;
            var fixedPriceChanged=false;
            for (var field in section.fields) {
                var parent=fieldParent(object,field.path);
                var key=field.path[arrayLen(field.path)];
                var value=inputField(fields,field);
                var fieldChanged=!parent.get(javaCast("string",key)).equals(value);
                if (field.name=="base_brl") baseChanged=fieldChanged;
                if (field.name=="discount_cap" && fieldChanged) check(value.getAsDouble()<100,"O desconto máximo por duração precisa ser menor que 100%.");
                if (listFind("nr_mode,nr_monthly,nr_yearly",field.name) && fieldChanged) fixedPriceChanged=true;
                replaceField(parent,key,value,section.label & " · " & field.label,revision,field);
            }
            if (section.id!="seller") {
                check(object.get("max_days").getAsDouble()>=object.get("min_days").getAsDouble(),
                    "A duração máxima precisa ser maior ou igual à mínima em " & section.label & ".");
            }
            if (section.id=="sponsor_zone") {
                reviewTiers(object,fields,revision,baseChanged);
                reviewCities(object,fields,revision);
            }
            if (section.id=="naming_right" && fixedPriceChanged && object.get("mode").getAsString()=="flat") {
                var flat=object.getAsJsonObject("flat");
                check(flat.get("monthly_brl").getAsDouble()>0 && flat.get("yearly_brl").getAsDouble()>0,
                    "Informe preços mensal e anual maiores que zero para o modo de preço fixo do direito de nome.");
            }
            if (arrayLen(revision.changes)>start) {
                if (section.id=="seller") revision.sellerChanged=true;
                else arrayAppend(revision.changedProducts,section.id);
            }
        }
        check(arrayLen(revision.changes)>0,"Os valores coincidem com a tabela vigente.");
        revision.configJSON=document.toString();
        revision.coversNaming=sectionObject(document,"naming_right").get("mode").getAsString()=="traffic_tiers";
        return revision;
    }

    public numeric function publish(required struct draft,required numeric actorId) {
        check(variables.api.pricingScope("read") && variables.api.pricingScope("write"),"A publicação precisa de pricing:read e pricing:write.");
        var publishedVersion=0;
        // The provider accepts a full replacement and has no conditional-write parameter.
        lock name="runnerhub-business-gorunners-pricing" type="exclusive" timeout=22 {
            var live=full(variables.api.pricingJSON("GET"));
            check(live.version==draft.version,"A tabela mudou desde a revisão. Confira a versão vigente antes de publicar.");
            var requested=jsonNode(draft.configJSON).getAsJsonObject();
            var envelope=jsonNode("{}").getAsJsonObject();
            envelope.add("config",requested);
            envelope.addProperty("note",javaCast("string","Business · zonas patrocinadas · administrador " & int(actorId)));
            var response=full(variables.api.pricingJSON("POST",envelope.toString()));
            var stored=jsonNode(response.configJSON).getAsJsonObject();
            check(response.version==draft.version+1 && stored.getAsJsonObject("products").getAsJsonObject("sponsor_zone").equals(requested.getAsJsonObject("products").getAsJsonObject("sponsor_zone")),
                "A resposta não confirmou os preços revisados. Confira a versão vigente antes de tentar novamente.");
            publishedVersion=response.version;
        }
        return publishedVersion;
    }
}
