(() => {
  'use strict';
  const root = document.getElementById('strava-inativos');
  if (!root || root.dataset.mounted) return;
  root.dataset.mounted = 'true';
  const field = id => root.querySelector('#si-' + id);
  const filters = document.getElementById('si-filters');
  const fields = document.getElementById('si-fields');
  const pending = document.getElementById('si-pending');
  const search = field('search'), all = field('all'), review = field('review');
  const reviewAll = field('review-all'), preview = field('preview-message');
  const allHint = field('all-hint'), defaultHint = allHint.textContent;
  const dialog = field('dialog'), confirm = field('confirm'), start = field('start');
  const summary = field('summary'), progress = field('progress'), stop = field('stop');
  const normalize = value => value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim();
  const rows = Array.from(root.querySelectorAll('tr[data-id]'), tr => {
    const name = tr.querySelector('.si-name').textContent;
    const strava = tr.querySelector('.si-strava').textContent;
    const {id, revision} = tr.dataset;
    return {
      tr, id, revision, eligible: tr.dataset.eligible === '1',
      pick: tr.querySelector('.si-pick'), result: tr.querySelector('.si-result'),
      match: normalize([name, tr.querySelector('.si-email').textContent, id, strava].join(' '))
    };
  });
  const pageRows = new Map(rows.map(row => [row.id, row]));
  const context = root.dataset.context;
  let running = false, stopping = false, blocked = false, preparing = false, batch = null;

  // Compare against the filters used by the server, including after history restoration.
  const changed = () => Array.from(fields.querySelectorAll('select, input')).some(control =>
    control.tagName === 'SELECT' ? !control.selectedOptions[0]?.defaultSelected : control.value !== control.defaultValue);
  const available = () => rows.filter(row => row.eligible && !row.tr.hidden && !row.tr.dataset.status);
  const selected = () => available().filter(row => row.pick.checked);
  function update() {
    const dirty = changed();
    const busy = running || preparing;
    const locked = busy || blocked || dirty || !context;
    pending.hidden = !dirty;
    fields.disabled = busy;
    if (dirty) for (const row of rows) row.pick.checked = false;
    const choices = available(), count = selected().length;
    field('visible').textContent = choices.length;
    field('selected').textContent = count === 1 ? '1 selecionado' : count + ' selecionados';
    all.checked = choices.length > 0 && count === choices.length;
    all.indeterminate = count > 0 && count < choices.length;
    all.disabled = locked || !choices.length;
    review.disabled = field('clear').disabled = locked || !count;
    reviewAll.disabled = locked || !!search.value.trim() || !(Number(root.dataset.total) > 0);
    allHint.textContent = search.value.trim() ? 'Limpe o filtro rápido para revisar todas as páginas.' : defaultHint;
    search.disabled = busy || dirty;
    for (const row of rows) {
      row.pick.disabled = locked || !row.eligible || !!row.tr.dataset.status;
    }
  }
  function filter() {
    const term = normalize(search.value);
    for (const row of rows) {
      row.tr.hidden = !row.match.includes(term);
      if (row.tr.hidden) row.pick.checked = false;
    }
    field('empty').hidden = rows.some(row => !row.tr.hidden);
    update();
  }
  function selectAll(checked) {
    for (const row of rows) row.pick.checked = checked && row.eligible && !row.tr.hidden && !row.tr.dataset.status;
    update();
  }
  filters.addEventListener('input', update);
  filters.addEventListener('change', update);
  filters.addEventListener('submit', event => {
    if (running || preparing) event.preventDefault();
  });
  search.addEventListener('input', filter);
  all.addEventListener('change', () => selectAll(all.checked));
  field('clear').addEventListener('click', () => selectAll(false));
  for (const row of rows) row.pick.addEventListener('change', update);

  async function post(payload, timeoutMs) {
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), timeoutMs);
    try {
      const response = await fetch('./?aba=strava_inativos', {
        method: 'POST', credentials: 'same-origin', mode: 'same-origin', redirect: 'error',
        signal: controller.signal, headers: { Accept: 'application/json' },
        body: new URLSearchParams({
          user_manager_csrf: root.dataset.csrf, strava_context: context, ...payload
        })
      });
      const data = await response.json();
      if (!response.ok && !['error', 'uncertain'].includes(data.status)) throw new Error();
      return data;
    } finally {
      clearTimeout(timeout);
    }
  }

  // The server snapshot, not the current page, defines the exact list for confirmation.
  function checkPreview(data, scope, selection) {
    if (data.status !== 'ok' || !Array.isArray(data.items) || !Number.isSafeInteger(data.skipped) || data.skipped < 0) throw new Error();
    const requested = new Map(selection.map(row => [row.id, row.revision]));
    const seen = new Set();
    for (const item of data.items) {
      if (!['id', 'revision', 'strava_id', 'name', 'ticket'].every(k => typeof item[k] === 'string' && item[k].trim())
          || !['recent', 'challenge', 'go'].every(k => typeof item[k] === 'boolean')
          || !/^[1-9]\d*$/.test(item.id) || !/^[1-9]\d*$/.test(item.strava_id) || seen.has(item.id)
          || (scope === 'page' && requested.get(item.id) !== item.revision)) throw new Error();
      seen.add(item.id);
    }
  }

  const title = item => item.name + ' · RR #' + item.id + ' · Strava ' + item.strava_id;
  function showPreview({scope, items, skipped}) {
    const count = items.length === 1 ? '1 atleta' : items.length + ' atletas';
    field('count').textContent = field('confirm-count').textContent = count;
    field('scope').textContent = scope === 'all' ? 'Todas as páginas dos resultados filtrados' : 'Seleção desta página';
    const labels = Array.from(fields.querySelectorAll('select'), select =>
      select.parentElement.firstChild.textContent.trim() + ' — ' + select.selectedOptions[0].textContent);
    const term = fields.querySelector('[name="si_busca"]').value;
    if (term) labels.push('Busca por “' + term + '”');
    if (search.value.trim()) labels.push('Filtro da página “' + search.value.trim() + '”');
    field('applied').textContent = labels.join(' · ');

    let recent = 0, challenge = 0, go = 0;
    const list = document.createDocumentFragment();
    for (const item of items) {
      const signals = [];
      if (item.recent) { recent++; signals.push('atividade recente'); }
      if (item.challenge) { challenge++; signals.push('desafio'); }
      if (item.go) { go++; signals.push('Go Runners'); }
      const li = document.createElement('li');
      li.textContent = title(item) + (signals.length ? ' · ' + signals.join(', ') : '');
      list.append(li);
    }
    field('risk').textContent = recent + ' com registro nos últimos 6 meses · ' + challenge + ' com inscrição em desafios · '
      + go + ' com Go Runners' + (skipped ? ' · ' + skipped + ' fora da revisão' : '');
    field('list').replaceChildren(list);
    confirm.checked = false;
    start.disabled = true;
    dialog.showModal();
    dialog.scrollTop = field('list').scrollTop = 0;
  }

  async function prepare(scope) {
    if (preparing || running || blocked || changed() || dialog.open || !context) return;
    const selection = scope === 'page' ? selected().map(({id, revision}) => ({id, revision})) : [];
    if (scope === 'page' ? !selection.length : reviewAll.disabled || search.value.trim()) return;
    preparing = true;
    update();
    preview.textContent = 'Verificando as contas para a revisão…';
    try {
      const batchId = window.crypto.randomUUID();
      const data = await post({
        user_manager_action: 'preparar_strava_lote', batch_id: batchId, strava_scope: scope,
        strava_selection: JSON.stringify(selection)
      }, 65000);
      if (data.status === 'error' && typeof data.message === 'string' && data.message) {
        preview.textContent = data.message;
        return;
      }
      checkPreview(data, scope, selection);
      if (!data.items.length) {
        preview.textContent = 'Nenhuma das contas está disponível para a desvinculação. Atualize a lista.';
        return;
      }
      if (changed()) return;
      batch = {scope, batchId, items: data.items, skipped: data.skipped};
      preview.textContent = '';
      showPreview(batch);
    } catch {
      batch = null;
      preview.textContent = 'Não foi possível validar a seleção. Atualize a lista e confira sua sessão. Nenhuma revogação foi enviada.';
    } finally {
      preparing = false;
      update();
    }
  }
  review.addEventListener('click', () => prepare('page'));
  reviewAll.addEventListener('click', () => prepare('all'));
  field('cancel').addEventListener('click', () => dialog.close());
  dialog.addEventListener('close', () => {
    batch = null;
    field('list').replaceChildren();
  });
  confirm.addEventListener('change', () => { start.disabled = !confirm.checked; });

  async function send(item, batchId) {
    try {
      const data = await post({
        user_manager_action: 'desvincular_strava_lote', batch_id: batchId, user_id: item.id,
        strava_revision: item.revision, strava_ticket: item.ticket, strava_confirmed: '1'
      }, 45000);
      if (!['ok', 'skipped', 'error', 'uncertain'].includes(data.status) || typeof data.message !== 'string') throw new Error();
      return data;
    } catch {
      // A lost response can occur after the remote revocation. Never retry here.
      return {status: 'uncertain', message: 'Resposta não confirmada. Confira a ficha e a sessão antes de prosseguir.'};
    }
  }
  function warnOnLeave(event) {
    event.preventDefault();
    event.returnValue = '';
  }
  stop.addEventListener('click', () => {
    stopping = true;
    stop.disabled = true;
    stop.textContent = 'Aguardando o atleta atual';
  });
  start.addEventListener('click', async () => {
    if (running || preparing || blocked || changed() || !dialog.open || !confirm.checked || !batch) return;
    const {items, batchId, scope} = batch;
    if (scope === 'all' && search.value.trim()) return;
    if (scope === 'page' && items.some(item => {
      const row = pageRows.get(item.id);
      return !row?.eligible || row.tr.hidden || !row.pick.checked || row.tr.dataset.status || row.revision !== item.revision;
    })) return;
    start.disabled = true;
    batch = null;
    dialog.close();
    running = true;
    stopping = false;
    window.addEventListener('beforeunload', warnOnLeave);
    selectAll(false);
    field('report').hidden = false;
    field('issues').hidden = true;
    field('exceptions').replaceChildren();
    progress.max = items.length;
    progress.value = 0;
    stop.hidden = stop.disabled = false;
    stop.textContent = 'Parar após o atleta atual';
    stop.focus();
    let ok = 0, skipped = 0;
    for (const item of items) {
      if (stopping) break;
      summary.textContent = 'Processando ' + (progress.value + 1) + ' de ' + items.length + ' · RR #' + item.id;
      const row = pageRows.get(item.id);
      if (row) row.result.textContent = 'Processando…';
      const {status, message} = await send(item, batchId);
      if (row) {
        row.tr.dataset.status = status;
        row.result.textContent = message;
      }
      progress.value++;
      if (status === 'ok') {
        ok++;
        continue;
      }
      const issue = document.createElement('li');
      issue.textContent = title(item) + ' · ' + message;
      field('exceptions').append(issue);
      field('issues').hidden = false;
      if (status === 'skipped') skipped++;
      else {
        blocked = true;
        field('alert').textContent = 'RR #' + item.id + ' · ' + message + ' Atualize a lista antes de iniciar outro lote.';
        break;
      }
    }
    window.removeEventListener('beforeunload', warnOnLeave);
    running = false;
    stop.hidden = true;
    const remaining = items.length - progress.value;
    summary.textContent = (blocked || remaining ? 'Lote interrompido' : 'Lote concluído')
      + ' · ' + ok + (ok === 1 ? ' desvinculado' : ' desvinculados')
      + ' · ' + skipped + (skipped === 1 ? ' ignorado' : ' ignorados')
      + (blocked ? ' · 1 requer revisão' : '')
      + ' · ' + remaining + (remaining === 1 ? ' não processado' : ' não processados');
    update();
  });

  // Do not resume an interrupted batch or restore a confirmation from browser history.
  window.addEventListener('pagehide', () => { stopping = true; });
  window.addEventListener('pageshow', event => {
    if (event.persisted && dialog.open) dialog.close();
    if (!running) selectAll(false);
  });
  filter();
})();
