component output=false {

    public struct function payload(required struct sale, required numeric version, required struct fields) {
        var format = arguments.sale.format;
        var allowed = {rocket="body_logo", airliner="body_logo", tow="body_logo,banner_art", fireworks="burst_logo"};
        if (!structKeyExists(allowed,format)) invalid("Formato inválido.");

        var result = {
            "version": arguments.version, "name": arguments.sale.name, "format": format,
            "starts_on": arguments.sale.startsOn, "ends_on": arguments.sale.endsOn,
            "palette": {}, "assets": {}
        };
        var colors = format == "fireworks" ? "" : (format == "tow" ? "base,secondary,accent,banner,text" : "base,secondary,accent,text");
        for (var color in listToArray(colors)) {
            var value = arguments.fields["palette_" & color] ?: "";
            if (!isSimpleValue(value)) invalid("Informe uma cor hexadecimal de seis dígitos.");
            value = trim(value);
            if (len(value)) {
                if (!reFindNoCase("^##[a-f0-9]{6}$",value)) invalid("Informe as cores no formato ##RRGGBB.");
                result.palette[color] = uCase(value);
            }
        }

        for (var slot in listToArray(allowed[format])) {
            if (isSimpleValue(arguments.fields[slot] ?: "") && len(arguments.fields[slot] ?: ""))
                result.assets[slot] = readArt(slot);
        }
        if (format == "fireworks" && !structKeyExists(result.assets,"burst_logo")) invalid("Envie o símbolo para os fogos.");
        return result;
    }

    private string function readArt(required string slot) {
        var directory = getTempDirectory() & "/gr-animation-" & createUUID();
        directoryCreate(directory);
        try {
            var uploaded = fileUpload(directory,arguments.slot,"image/png,image/webp","makeUnique");
            var path = directory & "/" & uploaded.serverFile;
            var size = getFileInfo(path).size;
            if (size < 30 || size > 3000000) invalid("Cada arte deve ter até 3 MB e ser um PNG ou WebP válido.");
            var bytes = fileReadBinary(path);
            var buffer = createObject("java","java.io.ByteArrayInputStream").init(bytes);
            var header = lCase(binaryEncode(buffer.readNBytes(javaCast("int",32)),"hex"));
            var info = imageHeader(header);
            if (info.width < 1 || info.height < 1 || info.width > 4096 || info.height > 4096)
                invalid("Envie PNG ou WebP com até 4096 px em cada dimensão.");
            return "data:image/" & info.type & ";base64," & binaryEncode(bytes,"base64");
        } catch (MapAnimation.Input err) {
            rethrow;
        } catch (any err) {
            invalid("Não foi possível ler a arte. Envie um PNG ou WebP válido.");
        } finally {
            directoryDelete(directory,true);
        }
    }

    private struct function imageHeader(required string header) {
        if (left(arguments.header,32) == "89504e470d0a1a0a0000000d49484452")
            return {type="png",width=inputBaseN(mid(arguments.header,33,8),16),height=inputBaseN(mid(arguments.header,41,8),16)};
        if (left(arguments.header,8) == "52494646" && mid(arguments.header,17,8) == "57454250") {
            switch (mid(arguments.header,25,8)) {
                case "56503858":
                    return {type="webp",width=1+littleEndian(arguments.header,49,3),height=1+littleEndian(arguments.header,55,3)};
                case "5650384c":
                    if (mid(arguments.header,41,2) == "2f") {
                        var bits = littleEndian(arguments.header,43,4);
                        return {type="webp",width=1+(bits mod 16384),height=1+(fix(bits/16384) mod 16384)};
                    }
                    break;
                case "56503820":
                    if (mid(arguments.header,47,6) == "9d012a")
                        return {type="webp",width=littleEndian(arguments.header,53,2) mod 16384,
                            height=littleEndian(arguments.header,57,2) mod 16384};
            }
        }
        invalid("A arte precisa ser um PNG ou WebP válido.");
    }

    private numeric function littleEndian(required string header,required numeric position,required numeric count) {
        var value = 0;
        for (var offset=0; offset<arguments.count; offset++)
            value += inputBaseN(mid(arguments.header,arguments.position+2*offset,2),16)*256^offset;
        return value;
    }

    private void function invalid(required string message) {
        throw(type="MapAnimation.Input",message=arguments.message);
    }
}
