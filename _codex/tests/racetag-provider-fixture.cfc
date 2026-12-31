component output="false" {
    public struct function get(required string sourceUrl,required numeric seconds,required numeric maxBytes,boolean catalogue=false) {
        var key=hash(arguments.sourceUrl,"SHA-256");
        if (!structKeyExists(request,"fixtureProvider") OR !structKeyExists(request.fixtureProvider,key))
            throw(type="TestFixture",message="Unexpected provider request");
        arrayAppend(request.fixtureReads,arguments.sourceUrl);
        return {statusCode="200 OK",fileContent=serializeJSON(request.fixtureProvider[key])};
    }
}
