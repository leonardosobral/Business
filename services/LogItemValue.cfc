component output="false" {
    public string function limit(required string value, required numeric maxCharacters) {
        if (len(arguments.value) <= arguments.maxCharacters) return arguments.value;

        var text = createObject("java", "java.lang.String").init(toString(arguments.value));
        var characters = min(arguments.maxCharacters, text.codePointCount(0, text.length()));
        return text.substring(0, text.offsetByCodePoints(0, characters));
    }
}
