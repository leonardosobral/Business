<cfscript>
function check(required boolean condition, required string label) {
    if (!condition) throw(message=label);
}
check(fileExists(expandPath('/services/EventConversions.cfc')), 'Serviço de conversões ausente');
service=new services.EventConversions();
data={
    id_pedido=731, status='Pago', data='19/07/2019 12:07:50', valor='1.215,35',
    evento={id_evento=28000}, participantes=[{email='ignorar@example.invalid'},{cpf='ignorar'}]
};
order=service.parseOrder(data);
check(order.status=='paid' && order.amount==121535 && order.participants==2, 'Pedido pago em centavos, com dois inscritos');
check(order.externalEvent=='28000' && order.orderId=='731' && structCount(order)==5, 'Conservar apenas campos do relatório');
data.status='Pendente';
check(service.parseOrder(data).status=='pending', 'Pedido pendente');
data.status='Pago';data.valor='0,00';
check(service.parseOrder(data).status=='courtesy', 'Cortesia, sem receita');
data.status='Pago';data.valor='-10,00';
check(structIsEmpty(service.parseOrder(data)), 'Valor inválido');
data.status='Cancelado';structDelete(data,'valor');structDelete(data,'participantes');
check(service.parseOrder(data).status=='cancelled', 'Cancelamento sem valor ou participantes');
data.status='Pago';data.valor='15,00';data.evento.id_evento='outro';
check(structIsEmpty(service.parseOrder(data)), 'Exigir código de evento');
writeOutput('EVENT_CONVERSIONS_CONTRACT_PASSED');
</cfscript>
