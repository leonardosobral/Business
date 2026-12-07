<cfscript>
if (!(request.gorunnersTestFixture ?: false)) abort;
function checkZoneLayer(required boolean valid,required string label) {
    if (!valid) throw(type="GoRunners.MapTest",message=label);
}
function zoneFeature(required numeric id,required string hex,required string sponsor,required string logo) {
    return {type:"Feature",properties:{zone_id:id,hex_id:hex,sponsor:sponsor,zone_name:sponsor,logo_url:logo},
        geometry:{type:"Polygon",coordinates:[[[-48.60,-27.60],[-48.58,-27.60],[-48.59,-27.57],[-48.60,-27.60]]]}};
}
mapper=new ads.gorunners.GameMapZones();
first=zoneFeature(4,"89a91b4602bffff","Zeta","/api/admin/sponsors/4/logo");
another=zoneFeature(4,"89a91b46023ffff","Zeta",first.properties.logo_url);
second=zoneFeature(2,"89a91b4602bffff","ArturRunner's","");
unsafe=zoneFeature(5,"89a91b4602bffff","Outro","//fora.example/logo.png");
external=zoneFeature(6,"89a91b4602bffff","Site","https://example.org/logo.png");
layer={type:"FeatureCollection",features:[first,second,first,another,unsafe,external]};
zones=mapper.zonesFromLayer(layer);
checkZoneLayer(arrayLen(zones)==4 && zones[1].sponsor=="ArturRunner's" && !zones[1].hasLogo,
    "agrupa por zona, preserva marca e identifica ausência de logo");
checkZoneLayer(zones[4].id==4 && zones[4].hexCount==2 && zones[4].hex==another.properties.hex_id,
    "ignora H3 repetido por zona e escolhe uma célula estável");
checkZoneLayer(zones[4].logo=="https://gorunners.roadrunners.run/api/admin/sponsors/4/logo"
    && zones[2].hasLogo && zones[2].logo=="" && zones[3].logo==external.properties.logo_url,
    "resolve logos do jogo e aceita HTTPS explícito");
for (badLogo in ["javascript:alert(1)","https://user@example.org/logo","http://example.org/logo","https://example.org:8080/logo","/\outside.example/logo"]) {
    first.properties.logo_url=badLogo;
    checkZoneLayer(mapper.zonesFromLayer({type:"FeatureCollection",features:[first]})[1].logo=="","bloqueia endereço inválido");
}
token=listLast(zones[4].mapUrl,"=");
pin=deserializeJSON(charsetEncode(createObject("java","java.util.Base64").getUrlDecoder().decode(javaCast("string",token)),"UTF-8"));
checkZoneLayer(find("https://gorunners.roadrunners.run/?p=",zones[4].mapUrl)==1 && abs(pin.lat+27.59)<0.00001
    && abs(pin.lng+48.59)<0.00001,"link compartilhado no formato nativo do mapa");
checkZoneLayer(!arrayLen(mapper.zonesFromLayer({type:"FeatureCollection",features:[]})),"camada vazia válida");
invalid=zoneFeature(4,"broken","Marca","");
try {mapper.zonesFromLayer({type:"FeatureCollection",features:[invalid]});throw(message="faltou rejeitar o H3");}
catch (GoRunners.MapLayer expected) {}
writeOutput("OK");
</cfscript>
