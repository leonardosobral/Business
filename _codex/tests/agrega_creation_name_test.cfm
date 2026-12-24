<cfprocessingdirective pageencoding="utf-8" />
<!--- Include after the review backend in a read-only test request. --->
<cfscript>
creationNameCases = [
    {base="Corrida de São Sebastião", city="Dom Aquino", taken=true, expected="Corrida de São Sebastião - Dom Aquino"},
    {base="Corrida de São Sebastião", city="Dom Aquino", taken=false, expected="Corrida de São Sebastião"},
    {base="Prova", city="   ", taken=true, expected="Prova"},
    {base="Prova", city="  São Luís  ", taken=true, expected="Prova - São Luís"},
    {base="Prova - São Luís", city="SÃO LUÍS", taken=true, expected="Prova - São Luís"},
    {base="   ", city="Dom Aquino", taken=true, expected=""},
    {base=repeatString("x", 256), city="Dom Aquino", taken=true, expected=repeatString("x", 243) & " - Dom Aquino"}
];
for (creationCase in creationNameCases) {
    actualName = agregaReviewCreationName(creationCase.base, creationCase.city, creationCase.taken);
    if (compare(actualName, creationCase.expected) NEQ 0) {
        throw(message="Sugestão de nome incorreta para " & creationCase.base);
    }
}
</cfscript>
