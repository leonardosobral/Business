component output=false {
    public array function current() {
        var response={};
        cfhttp(url="https://gorunners.roadrunners.run/api/territories/sponsor-zones",
            method="GET",result="local.response",timeout=8,throwonerror=false,redirect=false) {
            cfhttpparam(type="header",name="Accept",value="application/json");
        }
        if (val(response.statusCode)!=200)
            throw(type="GoRunners.MapLayer",message="O jogo não confirmou a camada de patrocínios.");
        var body=isBinary(response.fileContent) ? charsetEncode(response.fileContent,"UTF-8") : response.fileContent;
        return zonesFromLayer(deserializeJSON(body));
    }

    private string function logoUrl(required string value) {
        var address=trim(value);
        if (!len(address)) return "";
        if (left(address,1)=="/" && left(address,2)!="//") address="https://gorunners.roadrunners.run" & address;
        try {
            var uri=createObject("java","java.net.URI").init(javaCast("string",address));
            if (isNull(uri.getScheme()) || compareNoCase(uri.getScheme(),"https")
                || isNull(uri.getHost()) || !isNull(uri.getUserInfo()) || (uri.getPort()!=-1 && uri.getPort()!=443)) return "";
            return uri.toASCIIString();
        } catch (any invalidUrl) {return "";}
    }

    // The game shares a point as /?p=base64url({"lat":number,"lng":number}).
    private string function mapLink(required struct feature) {
        var geometry=feature.geometry;
        if (geometry.type!="Polygon" || !isArray(geometry.coordinates) || !arrayLen(geometry.coordinates))
            throw(type="GoRunners.MapLayer",message="Geometria de zona inválida.");
        var ring=geometry.coordinates[1];
        if (!isArray(ring) || arrayLen(ring)<4)
            throw(type="GoRunners.MapLayer",message="Geometria de zona inválida.");
        var count=arrayLen(ring)-1;
        var latitude=0; var longitude=0; var originLng=0;
        for (var i=1;i<=count;i++) {
            var point=ring[i];
            if (!isArray(point) || arrayLen(point)<2 || !isNumeric(point[1]) || !isNumeric(point[2])
                || abs(point[1])>180 || abs(point[2])>90)
                throw(type="GoRunners.MapLayer",message="Coordenadas de zona inválidas.");
            if (i==1) originLng=point[1];
            var delta=point[1]-originLng;
            if (delta>180) delta-=360;
            else if (delta < -180) delta+=360;
            longitude+=delta;
            latitude+=point[2];
        }
        longitude=originLng+longitude/count;
        if (longitude>180) longitude-=360;
        else if (longitude < -180) longitude+=360;
        var json='{"lat":' & serializeJSON(latitude/count) & ',"lng":' & serializeJSON(longitude) & '}';
        var token=createObject("java","java.util.Base64").getUrlEncoder().withoutPadding()
            .encodeToString(charsetDecode(json,"UTF-8"));
        return "https://gorunners.roadrunners.run/?p=" & token;
    }

    public array function zonesFromLayer(required struct layer) {
        if ((layer.type ?: "")!="FeatureCollection" || !isArray(layer.features ?: ""))
            throw(type="GoRunners.MapLayer",message="Camada de patrocínios inválida.");
        var groups={};
        for (var feature in layer.features) {
            var info=feature.properties;
            var id=trim(info.zone_id ?: "");
            var hex=lCase(trim(info.hex_id ?: ""));
            if (!reFind("^[1-9][0-9]*$",id) || !reFind("^89[0-9a-f]{13}$",hex))
                throw(type="GoRunners.MapLayer",message="Identificador de zona ou hexágono inválido.");
            if (!structKeyExists(groups,id)) {
                var logo=trim(info.logo_url ?: "");
                groups[id]={id:id,sponsor:trim(info.sponsor ?: ""),name:trim(info.zone_name ?: ""),
                    logo:logoUrl(logo),hasLogo:len(logo)>0,hexes:{},hex:"",mapUrl:""};
            }
            var zone=groups[id];
            zone.hexes[hex]=true;
            // Use the same representative cell even if the layer returns the cells in a new order.
            if (!len(zone.hex) || compare(hex,zone.hex)<0) {
                zone.hex=hex;
                zone.mapUrl=mapLink(feature);
            }
        }
        var result=[];
        for (var zoneId in groups) {
            var item=groups[zoneId];
            item.hexCount=structCount(item.hexes);
            structDelete(item,"hexes");
            arrayAppend(result,item);
        }
        arraySort(result,function(a,b) {
            var byBrand=compareNoCase(a.sponsor,b.sponsor);
            return byBrand ? byBrand : compare(a.id,b.id);
        });
        return result;
    }
}
