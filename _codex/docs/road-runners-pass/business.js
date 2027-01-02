(() => {
  'use strict';

  const byId = id => document.getElementById(id);
  const modal = byId('modal');
  const form = byId('editor');
  const fields = form.elements;
  const br = new Intl.DateTimeFormat('pt-BR', {
    dateStyle: 'short', timeStyle: 'medium', timeZone: 'America/Sao_Paulo'
  });
  const localDay = () => new Intl.DateTimeFormat('sv-SE', {timeZone:'America/Sao_Paulo'}).format(new Date());
  const date = iso => iso.split('-').reverse().join('/');
  const uses = n => n === null ? 'Sem limite' : n === 1 ? '1 uso' : n + ' usos';
  const text = (id, value) => { byId(id).textContent = value; };
  let demo = PassDemo.create();
  let scanned = false;
  let sequence = 0;

  function make(tag, className, content) {
    const item = document.createElement(tag);
    if (className) item.className = className;
    if (content != null) item.textContent = content;
    return item;
  }

  function icon(id) {
    const ns = 'http://www.w3.org/2000/svg';
    const svg = document.createElementNS(ns, 'svg');
    const use = document.createElementNS(ns, 'use');
    svg.setAttribute('aria-hidden','true');
    use.setAttribute('href', '#' + id);
    svg.append(use);
    return svg;
  }

  const money = cents => cents === null ? 'Sem teto' :
    (cents / 100).toLocaleString('pt-BR', {style:'currency', currency:'BRL'});
  const scenario = byId('scenario');
  const eventFilter = byId('event-filter');
  const reportSelect = byId('report-select');
  const amount = c => c.quantity + ({item:' un.',rp:' RP',ticket:c.quantity === 1 ? ' ticket' : ' tickets'}[c.kind]);
  function cents(value) {
    const match = /^(\d{1,7})(?:[,.](\d{1,2}))?$/.exec(value.trim());
    if (!match) throw new Error('Use um valor em reais, por exemplo 15,50.');
    return Number(match[1])*100 + Number((match[2] || '').padEnd(2, '0'));
  }
  function filters() {
    const lastEvent = eventFilter.value;
    const lastReport = reportSelect.value;
    const events = [...new Set(demo.campaigns.map(c => c.event))];
    byId('events').replaceChildren(...events.map(name => new Option(name,name)));
    eventFilter.replaceChildren(new Option('Todos os eventos',''), ...events.map(name => new Option(name,name)));
    if (events.includes(lastEvent)) eventFilter.value = lastEvent;
    reportSelect.replaceChildren(...demo.campaigns.map(c => new Option(c.name + ' · ' + c.event, c.id)));
    if (demo.campaigns.some(c => c.id === lastReport)) reportSelect.value = lastReport;
    text('org',demo.context.organization);
    text('unit',demo.context.unit);
    text('operator',demo.context.role + ' · ' + demo.context.operator);
    text('owner',demo.context.organization + ' · ' + demo.context.unit + ' · Brasília');
  }

  function features(c) {
    const badge = make('span', 'symbol');
    badge.append(icon(c.kind !== 'item' ? 'reward' : {'2':'drop', '3':'tag'}[c.id] || 'gift'));
    const copy = make('span', 'copy');
    copy.append(make('strong', '', c.name), make('span','', c.kind === 'item' && c.quantity === 1 ? c.benefit : amount(c) + ' · ' + c.benefit));
    return [badge, copy];
  }

  function campaignStatus(c, today) {
    if (!c.active) return 'Pausada';
    if (today < c.start) return 'Agendada';
    if (today > c.end) return 'Encerrada';
    const status = demo.status(c.id);
    if (status.stock < c.quantity) return 'Esgotada';
    if (status.budgetCents !== null && status.budgetCents < c.costCents) return 'Sem orçamento';
    return 'Ativa';
  }

  function benefits(error = '') {
    const list = byId('benefits');
    list.replaceChildren();
    const today = localDay();
    const current = demo.campaigns.filter(c => c.active && today >= c.start && today <= c.end &&
      (!eventFilter.value || eventFilter.value === c.event));
    const offers = new Map(demo.offers().map(offer => [offer.id,offer]));
    text('stage', error ? 'Leitura recusada' : scanned ? 'Passe consultado · ID 123456' : 'Antes da leitura');
    text('offers-title', error ? 'Atendimento indisponível' : scanned ? 'Benefícios de Ana Costa' : 'Campanhas em andamento');
    text('offers-info', error || (scanned ? 'Selecione um benefício para consultar saldo e validade.' : 'Simule a leitura para consultar o saldo da atleta.'));
    byId('offers-info').classList.toggle('error',!!error);
    byId('read').lastElementChild.textContent = scanned ? 'Encerrar consulta' : 'Simular leitura do QR';
    byId('read').className = scanned ? 'secondary' : 'primary';
    byId('read').querySelector('use').setAttribute('href', scanned ? '#close' : '#scan');
    text('hint', scanned ? 'O saldo só muda após a confirmação.' : 'A consulta não consome benefícios.');
    if (error) return;
    if (!current.length) text('offers-info', 'Nenhuma campanha em andamento. Verifique o evento ou a aba Campanhas.');
    const unavailable = [];
    for (const c of current) {
      const status = offers.get(c.id);
      const row = make(status ? 'button' : 'div', 'entry benefit');
      const [symbol, copy] = features(c);
      const state = campaignStatus(c, today);
      if (status && !status.ok) {
        if ((scenario.value === 'unlinked' && c.kind !== 'item') ||
            (scenario.value === 'unregistered' && c.audience === 'inscritos')) {
          if (!unavailable.includes(status.reason)) unavailable.push(status.reason);
          continue;
        }
        copy.append(make('small','error',status.reason));
      } else if (status || !eventFilter.value) {
        copy.append(make('small','', status ? c.venue : c.event));
      }
      const qty = status ? status.remaining : c.limit;
      const quota = make('span', 'quota', state === 'Ativa' ? uses(qty) : state);
      if (status?.ok && qty !== null) quota.append(make('small', '', qty === 1 ? 'restante' : 'restantes'));
      row.append(symbol,copy,quota);
      if (status) {
        row.type = 'button';
        if (!status.ok) {
          row.classList.add('blocked');
          quota.textContent = 'Ver motivo';
        }
        row.append(icon('chevron'));
        row.onclick = () => review(c);
      }
      list.append(row);
    }
    if (scanned && current.length && !list.querySelector('button:not(.blocked)')) {
      text('offers-info', 'Nenhum benefício disponível para resgate.');
    }
    for (const reason of unavailable) list.append(make('p','pending',reason));
  }

  function catalog() {
    const list = byId('catalog');
    list.replaceChildren();
    const today = localDay();
    for (const c of demo.campaigns) {
      const row = make('article', 'entry campaign');
      const [symbol, copy] = features(c);
      copy.append(make('small','',c.event + ' · ' + c.venue));
      const state = campaignStatus(c, today);
      const dates = make('div','dates');
      dates.append(make('strong',state === 'Ativa' ? 'success' : '',state),make('span','',date(c.start) + ' a ' + date(c.end)));
      const stock = make('div','stock');
      const status = demo.status(c.id);
      stock.append(make('strong','', status.stock + ' de ' + c.stock + ' em estoque'),
        make('span','', uses(c.limit) + ' por atleta'),make('span','', 'Saldo · ' + money(status.budgetCents)));
      const action = make('button','secondary',c.active ? 'Pausar' : 'Retomar');
      action.type = 'button';
      action.setAttribute('aria-label', action.textContent + ' ' + c.name);
      action.onclick = () => {
        demo.toggle(c.id);
        catalog();
        list.children[Number(c.id)-1].querySelector('button').focus({preventScroll:true});
        text('notice',c.name + (c.active ? ' retomada.' : ' pausada.'));
      };
      dates.append(make('span','', c.audience === 'inscritos' ? 'Só inscritos' : 'Todos os atletas'));
      if (c.cooldown) stock.append(make('span','', 'Intervalo de ' + c.cooldown + ' s'));
      row.append(symbol,copy,dates,stock,action);
      list.append(row);
    }
  }

  function receipts() {
    text('counter', demo.receipts.length);
    const list = byId('history');
    list.replaceChildren();
    const visible = demo.receipts.filter(r => !byId('pending-only').checked || r.status === 'pendente');
    if (!visible.length) {
      const empty = make('div','empty');
      const link = make('a','', 'Validar passe de exemplo');
      link.href = '#validar';
      empty.append(icon('time'), make('strong','', byId('pending-only').checked ? 'Nenhum crédito pendente' : 'Nenhum resgate confirmado'), link);
      list.append(empty);
    }
    for (const r of visible) {
      const row = make('button','entry receipt');
      row.type = 'button';
      const copy = make('span','copy');
      copy.append(make('strong','',r.benefit), make('span','', r.name + ' · Ana Costa'));
      copy.append(make('small', r.status === 'pendente' ? 'pending' : 'success',
        amount(r) + ' · ' + (r.status === 'pendente' ? 'Crédito pendente' : 'Confirmado')));
      row.append(make('code','',r.id), copy, make('span','',br.format(new Date(r.at))),icon('chevron'));
      row.onclick = () => showReceipt(r);
      list.append(row);
    }
  }

  function details(lines) {
    const dl = make('dl');
    for (const [key,value] of lines) dl.append(make('dt','',key),make('dd','',value));
    return dl;
  }

  function report() {
    const id = reportSelect.value;
    const campaign = demo.campaigns.find(c => c.id === id);
    const stats = demo.stats(id);
    const status = demo.status(id);
    const panel = byId('summary');
    panel.replaceChildren();
    const addBlock = (title, lines) => {
      const box = make('article');
      box.append(make('h3','',title),details(lines));
      panel.append(box);
    };
    addBlock('Atendimentos',[
      ['Consultas',stats.checks],['Atletas únicos',stats.unique],['Entregas confirmadas',stats.confirmed],
      ['Créditos pendentes',stats.pending],['Recusas',stats.refused]
    ]);
    addBlock('Estoque e orçamento',[
      ['Estoque inicial',campaign.stock],['Unidades reservadas ou entregues',campaign.stock-status.stock],
      ['Estoque disponível',status.stock],['Custo por resgate',money(campaign.costCents)],
      ['Valor comprometido',money(campaign.costCents*status.used)],['Orçamento restante',money(status.budgetCents)]
    ]);
    if (stats.refused) addBlock('Motivos de recusa',demo.refusals(id).map(entry => [entry.reason,entry.count]));
  }

  function route() {
    const keys = ['validar','campanhas','historico','relatorios'];
    const key = keys.includes(location.hash.slice(1)) ? location.hash.slice(1) : 'validar';
    if (modal.open) modal.close();
    scanned = false;
    demo.endScan();
    text('notice','');
    for (const id of keys) {
      byId(id).hidden = id !== key;
      const link = document.querySelector('nav a[href="#' + id + '"]');
      if (id === key) link.setAttribute('aria-current','page');
      else link.removeAttribute('aria-current');
    }
    ({validar:benefits, campanhas:catalog, historico:receipts, relatorios:report})[key]();
    window.scrollTo(0,0);
  }

  function dialog(title, lines, accept, callback) {
    text('dialog-title',title);
    const review = byId('review');
    review.replaceChildren();
    form.hidden = !!lines;
    byId('actions').hidden = !lines;
    byId('cancel').hidden = !callback;
    if (lines) {
      review.append(details(lines));
      text('accept',accept);
      byId('accept').onclick = callback || (() => modal.close());
    }
    if (!modal.open) modal.showModal();
    if (lines) byId('dismiss').focus();
    else fields.event.focus();
    modal.scrollTop = 0;
  }

  function showReceipt(r) {
    const pending = r.status === 'pendente';
    const lines = [
      ['Recibo',r.id],['Situação', pending ? 'Aguardando o Go Runners. Não faça outro resgate.' : 'Entrega confirmada'],
      ['Titular','Ana Costa · ID 123456'],['Evento', r.event],['Campanha',r.name],['Benefício',r.benefit],
      ['Quantidade',amount(r)],['Unidade',r.unit + ' · ' + r.venue],['Operador',r.operator],
      ['Brasília',br.format(new Date(r.at))]
    ];
    if (pending && !byId('historico').hidden) {
      dialog('Crédito pendente', lines, 'Simular retorno do jogo', () => {
        const result = demo.settle(r.id);
        receipts();
        if (result.ok) showReceipt(result.receipt);
        else dialog('Falha na simulação', [['Motivo',result.reason]], 'Voltar');
      });
    } else {
      if (pending) lines.push(['Próximo passo','Abra o recibo no Histórico para simular o retorno.']);
      dialog(pending ? 'Crédito pendente' : 'Resgate confirmado', lines, 'Concluir');
    }
  }

  function review(c) {
    const status = demo.check(c.id);
    if (!status.ok) {
      benefits();
      dialog('Resgate indisponível',[['Campanha',c.name],['Motivo',status.reason]],'Voltar');
      return;
    }
    const requestId = globalThis.crypto?.randomUUID?.() || 'sim-' + (++sequence);
    const lines = [
      ['Titular','Ana Costa · ID 123456'],['Evento',c.event],['Campanha', c.name],['Benefício',c.benefit],
      ['Quantidade',amount(c)],['Local',c.venue],['Válido até',date(c.end) + ' · Brasília'],
      ['Saldo após resgate',c.limit === null ? 'Sem limite' : uses(status.remaining - 1)],
      ['Estoque após resgate', status.stock - c.quantity]
    ];
    if (status.budgetCents !== null) lines.push(['Orçamento restante',money(status.budgetCents - c.costCents)]);
    if (c.kind !== 'item') lines.push(['Crédito','Aguardar retorno do Go Runners.']);
    lines.push(['Confirmação','Válida por 2 minutos']);
    dialog('Revisar resgate', lines,'Confirmar resgate',() => {
      const result = demo.confirm(status.confirmationId,requestId);
      if (result.ok) scanned = false;
      benefits();
      if (!result.ok) { dialog('Resgate indisponível',[['Motivo',result.reason]],'Voltar'); return; }
      text('counter', demo.receipts.length);
      showReceipt(result.receipt);
    });
  }

  function endReading() {
    demo.endScan();
    scanned = false;
    benefits();
  }
  byId('read').onclick = () => {
    if (scanned) { endReading(); return; }
    const reading = demo.scan(scenario.value);
    scanned = reading.ok;
    benefits(reading.reason);
    byId('offers-title').focus();
  };
  scenario.onchange = eventFilter.onchange = endReading;
  byId('pending-only').onchange = receipts;
  reportSelect.onchange = report;
  byId('new').onclick = () => {
    form.reset();
    fields.limit.disabled = false;
    fields.event.value = eventFilter.value || demo.campaigns[0].event;
    fields.start.value = fields.end.value = localDay();
    text('error','');
    dialog('Nova campanha');
  };
  fields.unlimited.onchange = () => { fields.limit.disabled = fields.unlimited.checked; };
  form.onsubmit = event => {
    event.preventDefault();
    const data = Object.fromEntries(new FormData(form));
    try {
      const newCampaign = demo.add({...data, name:data.campaign, limit:fields.unlimited.checked ? null : data.limit,
        costCents:cents(data.cost), budgetCents:data.budget.trim() ? cents(data.budget) : null});
      filters();
      eventFilter.value = newCampaign.event;
      reportSelect.value = newCampaign.id;
    } catch (error) {
      text('error',error.message);
      return;
    }
    modal.close();
    catalog();
    byId('catalog').lastElementChild.scrollIntoView({block:'nearest'});
    text('notice','Campanha criada nesta simulação.');
  };
  byId('dismiss').onclick = byId('cancel').onclick = () => modal.close();
  byId('reset').onclick = () => dialog('Reiniciar demonstração?', [
    ['Esta sessão','As campanhas de exemplo voltam ao estado inicial. Os novos cadastros e recibos serão apagados.']
  ],'Reiniciar',() => {
    demo = PassDemo.create();
    scenario.value = 'ok';
    byId('pending-only').checked = false;
    eventFilter.value = '';
    filters();
    reportSelect.selectedIndex = 0;
    text('counter',0);
    if (location.hash !== '#validar') location.hash = '#validar';
    route();
  });
  modal.addEventListener('close', () => {
    if (!document.activeElement || document.activeElement === document.body) {
      document.querySelector('nav [aria-current]').focus({preventScroll:true});
    }
  });
  filters();
  window.addEventListener('hashchange', route);
  route();
})();
