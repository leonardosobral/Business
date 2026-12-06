(() => {
    const byId = id => document.getElementById(id);
    const area = byId('demo-area');
    const order = byId('demo-order');
    const hexInput = byId('zone-hex-ids');
    const start = byId('demo-start');
    const end = byId('demo-end');
    const brand = byId('demo-brand');
    const next = byId('demo-next');
    const edit = byId('demo-edit');
    const money = new Intl.NumberFormat('pt-BR', {style: 'currency', currency: 'BRL'});
    const displayDate = new Intl.DateTimeFormat('pt-BR', {timeZone: 'UTC'});
    const dayMs = 86400000;
    const dailyPrice = 10;
    let step = '';

    function showStep(name, title, message, action) {
        step = name;
        byId('demo-title').textContent = title;
        byId('demo-message').textContent = message;
        byId('demo-sponsor').hidden = step !== 'reserved';
        edit.hidden = step !== 'quoted';
        next.textContent = action;
        area.hidden = true;
        order.hidden = false;
        byId('demo-title').focus();
    }
    byId('demo-quote').addEventListener('click', () => {
        const hexes = JSON.parse(hexInput.value);
        if (!hexes.length || hexes.length > 2500) {
            byId('demo-error').textContent = 'Selecione um ou mais hexágonos ou use a área de exemplo.';
            return;
        }
        byId('demo-error').textContent = '';
        if (!start.reportValidity() || !end.reportValidity()) return;
        const days = (end.valueAsNumber - start.valueAsNumber) / dayMs;
        if (days <= 0) return;
        byId('demo-period').textContent = displayDate.format(start.valueAsNumber) + ' a ' + displayDate.format(end.valueAsNumber)
            + ' (término exclusivo) · ' + (days === 1 ? '1 dia' : days + ' dias');
        byId('demo-price').textContent = 'Valor simulado: ' + money.format(days * hexes.length * dailyPrice);
        showStep('quoted', 'Cotação de exemplo', hexes.length + (hexes.length === 1 ? ' hexágono' : ' hexágonos') + ' × ' + money.format(dailyPrice) + ' por dia. Na venda, o GoRunners calcula o preço e verifica a disponibilidade.', 'Simular reserva');
    });
    edit.addEventListener('click', () => {
        order.hidden = true;
        area.hidden = false;
        window.dispatchEvent(new Event('resize'));
        area.querySelector('h2').focus();
    });
    next.addEventListener('click', () => {
        switch (step) {
            case 'quoted':
                showStep('reserved', 'Reserva simulada', 'Escolha uma marca fictícia para o pedido.', 'Criar pedido de exemplo');
                break;
            case 'reserved':
                brand.value = brand.value.trim();
                brand.setCustomValidity(brand.value.length < 2 ? 'Informe uma marca com ao menos duas letras.' : '');
                if (!brand.reportValidity()) return;
                showStep('ordered', 'Pedido de exemplo criado', 'Patrocinador: ' + brand.value + '. O pedido aguarda o pagamento simulado.', 'Abrir pagamento simulado');
                break;
            case 'ordered':
                showStep('checkout', 'Pagamento simulado', 'Confirme o valor acima para testar a aprovação. Você não precisa informar dados de cartão ou Pix.', 'Simular aprovação do pagamento');
                break;
            case 'checkout':
                showStep('paid', 'Pagamento simulado aprovado', 'Fluxo concluído para ' + brand.value + '. A zona de exemplo não é publicada no mapa do jogo.', 'Iniciar outra simulação');
                break;
            case 'paid':
                window.location.reload();
                break;
        }
    });
    brand.addEventListener('input', () => brand.setCustomValidity(''));
})();
