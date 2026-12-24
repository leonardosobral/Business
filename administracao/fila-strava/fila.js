(() => {
  'use strict';
  const el = key => document.getElementById('sq-' + key);
  const format = n => Number(n).toLocaleString('pt-BR');
  const labels = { tsd:'Todo Santo Dia', go:'GoRunners', foco:'Foco', legacy:'Foco anterior' };
  const messages = {
    processado:'Reprocessamento concluído.',
    ocupado:'Já há uma sincronização em andamento. Aguarde o próximo lote.',
    cota:'A proteção de cota adiou a sincronização. Consulte a fila no próximo ciclo.',
    reconectar:'O atleta precisa reconectar o Strava para concluir a importação.',
    ausente:'A pendência já saiu da fila ou a conta deixou de ser elegível.',
    pausado:'A sincronização está pausada. Confira o agendamento do lote.',
    invalido:'O vínculo mudou ou a conta está indisponível.',
    parcial:'Alguns itens foram adiados ou não puderam ser importados. Confira a fila no próximo lote.',
    falha:'A sincronização falhou. Confira o vínculo e o histórico antes de tentar novamente.',
    incerto:'Não foi possível confirmar o resultado. Confira a fila antes de repetir a operação.'
  };
  const pageSize = 25;
  const dialog = el('confirm');
  let state, page = 1, loading = false, busy = false, selected, stale = false;
  document.title = 'Fila Strava · Road Runners Business';

  function text(id, value) { el(id).textContent = value; }
  function node(tag, value, css) {
    const item = document.createElement(tag);
    if (value != null) item.textContent = value;
    if (css) item.className = css;
    return item;
  }
  function cell(tr, label, value, css) {
    const td = node('td', value, css);
    td.dataset.label = label;
    tr.append(td);
    return td;
  }
  function delay(seconds) {
    const minutes = Math.floor(seconds / 60);
    if (minutes < 1) return '< 1 min';
    if (minutes < 60) return minutes + ' min';
    return Math.floor(minutes / 60) + 'h ' + String(minutes % 60).padStart(2,'0') + 'min';
  }
  function since(row) {
    const match = /^(\d{4})-(\d\d)-(\d\d) (\d\d:\d\d)/.exec(row.oldest);
    return match ? match[3] + '/' + match[2] + ' às ' + match[4] : '—';
  }
  function fold(value) {
    return value.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().trim();
  }
  function notice(id, message, css = '') {
    el(id).className = css;
    text(id, message);
    el(id).hidden = !message;
  }
  function setTab(tab) {
    const runs = tab === 'lotes';
    el('queue').hidden = runs;
    el('runs').hidden = !runs;
    el(runs ? 'runs-tab' : 'queue-tab').setAttribute('aria-current','page');
    el(runs ? 'queue-tab' : 'runs-tab').removeAttribute('aria-current');
  }
  function syncUrl(push = false) {
    const url = new URL(location.href);
    const params = url.searchParams;
    if (!el('runs').hidden) params.set('aba','lotes');
    else params.delete('aba');
    for (const key of ['challenge','age']) {
      const value = el(key).value;
      if (value && value !== '0') params.set(key,value);
      else params.delete(key);
    }
    // Do not put names or account identifiers in links or access logs.
    if (page > 1 && !el('q').value) params.set('pagina',page);
    else params.delete('pagina');
    history[push ? 'pushState' : 'replaceState'](null,'',url);
  }
  function restore() {
    const params = new URLSearchParams(location.search);
    for (const key of ['challenge','age']) {
      const field = el(key);
      field.value = params.get(key) || '';
      if (field.selectedIndex < 0) field.selectedIndex = 0;
    }
    page = Math.max(1,parseInt(params.get('pagina'),10) || 1);
    setTab(params.get('aba'));
    renderRows();
  }
  function meter(key, amount) {
    const gauge = el(key + '-meter');
    gauge.value = Math.max(0,amount);
    text(key, amount >= 0 ? format(amount) + ' / ' + format(gauge.max) : 'Sem leitura');
    el(key).classList.toggle('sq-danger', amount >= 0 && amount <= 25);
  }
  function summary() {
    const { rows, runs } = state;
    const longest = rows.reduce((max,row) => !max || row.wait > max.wait ? row : max, null);
    const avg = rows.length ? rows.reduce((a,r) => a + r.wait,0) / rows.length : 0;
    const overHour = rows.filter(r => r.wait >= 3600).length;
    text('total',format(rows.length));
    text('badge',format(rows.length));
    const pending = rows.reduce((a,r) => a + r.pending,0);
    text('pending',format(pending) + (pending === 1 ? ' item pendente' : ' itens pendentes'));
    text('avg',rows.length ? delay(avg) : '—');
    text('max',longest ? delay(longest.wait) : '—');
    text('hour',format(overHour) + ' há pelo menos 1h');
    text('oldest',longest ? 'Desde ' + since(longest) : 'Fila vazia');
    text('fresh','Atualizado às ' + state.updated + ' · Horário de Brasília');
    const sample = runs.find(run => run.window >= 0 && run.daily >= 0);
    meter('window',sample ? sample.window : -1);
    meter('day',sample ? sample.daily : -1);
    text('sample',sample ? (sample.age >= 900 || runs[0] !== sample ? 'Última leitura · ' : '') + sample.finished : 'Aguardando leitura');
    el('sample').classList.toggle('sq-long',Boolean(sample && sample.age >= 900));
    text('job', !state.active ? 'Sincronização pausada' :
      runs[0]?.status === 'running' ? 'Lote em andamento' :
      state.next ? 'Próxima previsão · ' + state.next : 'Agendamento ativo');
    text('note','Janela de ' + (state.days * 24) + ' horas · Até 50 atletas por lote, conforme a cota do Strava e o tempo disponível');
    for (const option of el('challenge').options) {
      if (option.value) option.textContent = labels[option.value] + ' (' + format(rows.filter(r => r[option.value]).length) + ')';
    }
    el('history').replaceChildren();
    el('no-runs').hidden = runs.length > 0;
    text('no-runs','Ainda não há lotes registrados.');
    for (const run of runs) {
      const tr = node('tr');
      cell(tr,'Início',run.at);
      const running = run.status === 'running';
      const good = run.status === 'success' && run.http === '200';
      const quotaPause = run.window < 0 || run.daily < 0 ? 'Pausa sem saldo confirmado' : 'Cota limitada';
      const status = running ? 'Em andamento' : run.limited ? quotaPause : run.timeLimited ? 'Limite de tempo'
        : run.http === '207' ? 'Parcial' : good ? 'Concluído' : 'Falha';
      const tone = running || run.limited || run.timeLimited ? 'sq-long' : good ? 'sq-success' : 'sq-danger';
      cell(tr,'Resultado',status + (run.http ? ' · ' + run.http : ''),tone);
      cell(tr,'Atletas',run.processed || '—');
      cell(tr,'Duração',run.duration ? format(Math.round(run.duration/100)/10) + ' s' : '—');
      cell(tr,'Saldo 15 min',run.window >= 0 ? format(run.window) : '—');
      cell(tr,'Saldo dia',run.daily >= 0 ? format(run.daily) : '—');
      el('history').append(tr);
    }
  }
  function renderRows() {
    if (!state) return;
    const q = fold(el('q').value);
    const source = el('challenge').value;
    const minimum = Number(el('age').value) * 60;
    const rows = state.rows.filter(r => (!source || r[source]) && r.wait >= minimum &&
      (!q || fold(r.name).includes(q) || String(r.user) === q || String(r.athlete) === q));
    const pages = Math.max(1,Math.ceil(rows.length / pageSize));
    page = Math.min(pages,page);
    const offset = (page-1)*pageSize;
    const end = Math.min(offset + pageSize,rows.length);
    text('results',rows.length === 1 ? '1 atleta' : rows.length ? format(offset+1) + '–' + format(end) + ' de ' + format(rows.length) + ' atletas' : 'Nenhum atleta');
    text('page','Página ' + page + ' de ' + pages);
    el('prev').disabled = page === 1;
    el('next').disabled = page === pages;
    const tbody = el('athletes');
    tbody.replaceChildren();
    el('empty').hidden = rows.length > 0;
    text('empty',state.rows.length ? 'Nenhum atleta corresponde aos filtros.' : 'Nenhum atleta aguarda sincronização nesta janela.');
    for (const row of rows.slice(offset,end)) {
      const tr = node('tr');
      cell(tr,'Posição',row.rank + 'º');
      const identity = cell(tr,'');
      const link = node('a',row.name || 'Conta ' + row.user);
      link.href = '/administracao/usuarios/?aba=conta&user_id=' + row.user;
      identity.append(link,node('small','ID ' + row.user + ' · Strava ' + row.athlete));
      const origins = cell(tr,'');
      for (const [key,label] of Object.entries(labels)) {
        if (row[key]) origins.append(node('span',label,'sq-tag'));
      }
      const count = cell(tr,'Itens',format(row.pending));
      if (row.streams) count.append(node('small','Percurso'));
      const age = cell(tr,'Espera',delay(row.wait),row.wait >= 3600 ? 'sq-long' : '');
      age.append(node('small',since(row)));
      const btn = node('button','Reprocessar','sq-btn');
      btn.type = 'button';
      btn.setAttribute('aria-label','Reprocessar ' + (row.name || row.user));
      btn.disabled = busy || stale || !state.active;
      btn.addEventListener('click',() => {
        if (busy || stale || !state.active) return;
        selected = row;
        text('target',(row.name || 'Atleta') + ' · ID ' + row.user + ' · Strava ' + row.athlete);
        dialog.returnValue = '';
        dialog.showModal();
      });
      cell(tr,'').append(btn);
      tbody.append(tr);
    }
  }
  async function api(options = {}) {
    const response = await fetch('/administracao/fila-strava/dados.cfm',{
      cache:'no-store',credentials:'same-origin',redirect:'error',headers:{Accept:'application/json'},...options
    });
    if ([401,403].includes(response.status)) throw new Error('session');
    if (!response.ok) throw new Error('unavailable');
    return response.json();
  }
  const sessionMessage = 'Sessão expirada ou sem acesso. Entre novamente com uma conta de administração global.';
  async function refresh() {
    if (loading || busy || dialog.open) return;
    loading = true;
    el('refresh').disabled = true;
    el('refresh').setAttribute('aria-busy','true');
    try {
      const data = await api();
      if (!data.ok || !Array.isArray(data.rows) || !Array.isArray(data.runs)) throw new Error('shape');
      if (busy || dialog.open) return;
      data.rows.forEach((r,i) => { r.rank = i + 1; });
      state = data;
      stale = false;
      summary();
      renderRows();
      syncUrl();
      notice('alert','');
    } catch (error) {
      stale = true;
      const expired = error.message === 'session';
      if (expired) {
        state = null;
        el('athletes').replaceChildren();
        el('history').replaceChildren();
        el('auto').checked = false;
      }
      notice('alert',expired ? sessionMessage : 'Não foi possível atualizar a fila. Tente novamente em instantes.');
      text('fresh',state ? 'Dados desatualizados · Última consulta às ' + state.updated : 'Consulta indisponível');
      if (!state) { el('empty').hidden=false; text('empty','Fila indisponível'); text('no-runs','Histórico indisponível'); }
      renderRows();
    } finally {
      loading = false;
      el('refresh').disabled = busy;
      el('refresh').removeAttribute('aria-busy');
    }
  }
  dialog.addEventListener('close',async () => {
    const target = selected;
    selected = null;
    if (dialog.returnValue !== 'retry' || !target || busy || stale) return;
    busy = true;
    el('refresh').disabled = true;
    renderRows();
    const who = (target.name || 'Atleta ' + target.user) + ' · ';
    notice('feedback',who + 'Consultando o Strava…','sq-long');
    el('feedback').scrollIntoView({block:'nearest'});
    try {
      const response = await api({method:'POST',body:new URLSearchParams({
        action:'retry', userId:target.user, athleteId:target.athlete, csrf:el('csrf').value
      })});
      notice('feedback',who + (messages[response.outcome] || messages.incerto),response.ok ? 'sq-success' : 'sq-long');
    } catch (error) {
      notice('feedback',error.message === 'session' ? sessionMessage : who + messages.incerto,'sq-danger');
    } finally {
      busy = false;
      el('refresh').disabled = false;
      await refresh();
    }
  });
  function filter() { page = 1; renderRows(); syncUrl(); }
  el('reset').onclick = () => { el('q').value = ''; el('challenge').value = ''; el('age').value = '0'; filter(); };
  el('q').oninput = filter;
  el('challenge').onchange = filter;
  el('age').onchange = filter;
  for (const key of ['prev','next']) {
    el(key).onclick = () => {
      page += key === 'prev' ? -1 : 1;
      renderRows();
      syncUrl();
      el('queue').scrollIntoView({block:'start'});
    };
  }
  for (const [id,tab] of [['queue-tab','fila'],['runs-tab','lotes']]) {
    el(id).onclick = event => {
      if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
      event.preventDefault();
      setTab(tab);
      syncUrl(true);
    };
  }
  el('refresh').onclick = refresh;
  window.addEventListener('popstate',restore);
  restore();
  refresh();
  setInterval(() => {
    if (el('auto').checked && !document.hidden && !el('athletes').contains(document.activeElement)) refresh();
  },60000);
})();
