(() => {
  'use strict';
  const form = document.querySelector('[data-hd-reply]');
  if (!form) return;
  const get = selector => form.querySelector(selector);
  const editor = get('[name="ticket_mensagem"]');
  const feedback = get('[data-hd-feedback]');
  const count = get('[data-hd-count]');
  const status = get('[name="ticket_status"]');
  const sector = get('[name="ticket_setor_id"]');
  const manage = get('[data-hd-manage]');
  const selected = () => get('[name="message_kind"]:checked').value;
  let active = selected();
  let sending = false;

  // Drafts live only on this page, and never cross the public/private boundary.
  const current = {status: form.dataset?.status, sector: form.dataset?.sector};
  const audience = form.dataset?.recipient ? `Para ${form.dataset.recipient}` : 'Visível ao usuário';
  const afterReply = ['aberto','cliente_respondeu'].includes(current.status)
    ? 'aguardando_cliente' : current.status;
  const defaults = {
    publica: {...current, status: afterReply, text: ''},
    nota: {text: ''},
    gestao: {...current, text: ''}
  };
  const drafts = {publica: {...defaults.publica}, nota: {...defaults.nota}, gestao: {...defaults.gestao}};
  const capture = () => {
    drafts[active].text = editor.value;
    if (status && active !== 'nota') {
      drafts[active].status = status.value;
      drafts[active].sector = sector.value;
    }
  };
  const changed = key => {
    const draft = drafts[key];
    return Boolean(draft.text.trim() || draft.status !== defaults[key].status || draft.sector !== defaults[key].sector);
  };
  drafts[active].text = editor.value;
  if (form.dataset?.retry === '1') capture();

  const updateCount = () => {
    count.textContent = `${editor.value.length.toLocaleString('pt-BR')} / 12.000`;
    count.hidden = editor.value.length < 10000;
  };
  const show = (element, visible) => {
    if (!element) return;
    element.hidden = !visible;
    element.disabled = !visible;
    element.querySelectorAll('button,select,textarea').forEach(control => { control.disabled = !visible; });
  };
  const render = () => {
    const note = active === 'nota';
    const writing = active !== 'gestao';
    form.classList.toggle('is-note', note);
    form.querySelectorAll('[data-hd-public-panel]').forEach(panel => show(panel, active === 'publica'));
    show(get('[data-hd-note-button]'), note);
    show(manage, !writing);
    show(get('[data-hd-route]'), !note);
    show(get('[data-hd-writing]'), writing);
    get('[data-hd-editor-title]').textContent = note ? 'Nota interna' : 'Resposta pública';
    get('[data-hd-visibility]').textContent = note ? 'Somente a equipe vê a nota. O usuário não é notificado.'
      : writing ? audience : 'Nenhuma mensagem será enviada ao usuário.';
    editor.placeholder = note ? 'Registre orientações para a equipe.' : 'Descreva o que foi verificado e o próximo passo.';
    editor.value = drafts[active].text;
    if (status && !note) {
      status.value = drafts[active].status;
      sector.value = drafts[active].sector;
    }
    form.querySelectorAll('[name="message_kind"]').forEach(radio => {
      const pending = radio.value !== active && changed(radio.value);
      radio.parentElement.classList.toggle('has-draft', pending);
      radio.parentElement.title = pending ? 'Rascunho sem salvar' : '';
    });
    updateCount();
  };
  render();
  form.addEventListener('input', updateCount);
  form.addEventListener('change', () => {
    if (active === selected()) return;
    capture();
    active = selected();
    feedback.textContent = '';
    render();
  });

  const dialog = get('[data-hd-dialog]');
  const picker = get('[data-hd-template]');
  const insert = get('[data-hd-insert]');
  const template = () => picker.selectedOptions[0]?.dataset.text;
  if (dialog) {
    const preview = () => {
      get('[data-hd-preview]').textContent = template() || '';
      insert.disabled = !template();
    };
    picker.addEventListener('change', preview);
    get('[data-hd-models]').addEventListener('click', () => {
      preview();
      dialog.showModal();
      picker.focus();
    });
    get('[data-hd-dismiss]').addEventListener('click', () => dialog.close());
  }
  insert.addEventListener('click', () => {
    const text = template();
    if (!text || active !== 'publica') return;
    dialog?.close();
    const next = editor.value.trim() ? `${editor.value}\n\n${text}` : text;
    if (next.length > 12000) {
      feedback.textContent = 'O texto ultrapassaria 12.000 caracteres. Reduza o rascunho antes de inserir.';
      return;
    }
    editor.value = next;
    editor.dispatchEvent(new Event('input', {bubbles: true}));
    editor.focus();
    feedback.textContent = 'Modelo inserido. Revise antes de enviar.';
  });
  form.addEventListener('submit', event => {
    const action = event.submitter?.value;
    const expected = {publica:'responder_ticket', nota:'nota_ticket', gestao:'atualizar_ticket'};
    // Older pages also allow saving the status from the reply panel.
    const statusOnly = action === 'atualizar_ticket';
    if (sending || selected() !== active || (action !== expected[active] && !(statusOnly && !manage && active === 'publica'))) {
      event.preventDefault();
      return;
    }
    if (!statusOnly && (!editor.value.trim() || editor.value.length > 12000)) {
      event.preventDefault();
      feedback.textContent = 'Escreva uma mensagem entre 1 e 12.000 caracteres.';
      editor.focus();
      return;
    }
    capture();
    const labels = {publica:'Resposta pública', nota:'Nota interna', gestao:'Status e setor'};
    const discarded = Object.keys(drafts).filter(key => (key !== active || (statusOnly && key === 'publica')) && changed(key));
    if (discarded.length && !window.confirm(`As alterações em “${discarded.map(key => labels[key]).join('” e “')}” serão descartadas. Continuar?`)) {
      event.preventDefault();
      return;
    }
    sending = true;
    form.setAttribute('aria-busy','true');
    feedback.textContent = statusOnly ? 'Salvando alterações…' : active === 'nota' ? 'Salvando nota…' : 'Enviando resposta…';
  });
  window.addEventListener('beforeunload', event => {
    capture();
    if (!sending && Object.keys(drafts).some(changed)) {
      event.preventDefault();
      event.returnValue = '';
    }
  });
  window.addEventListener('pageshow', () => {
    if (sending) feedback.textContent = '';
    sending = false;
    form.removeAttribute('aria-busy');
  });
})();

(() => {
  'use strict';
  const desk = document.querySelector('.hd-desk');
  if (!desk) return;

  const menus = [...desk.querySelectorAll('.hd-pop')];
  const closeOthers = target => {
    menus.forEach(menu => {
      if (menu.open && !menu.contains(target)) menu.open = false;
    });
  };
  document.addEventListener('click', event => closeOthers(event.target));
  document.addEventListener('focusin', event => closeOthers(event.target));
  desk.addEventListener('keydown', event => {
    const menu = event.target.closest('.hd-pop[open]');
    if (event.key !== 'Escape' || !menu) return;
    event.preventDefault();
    menu.open = false;
    menu.querySelector('summary').focus();
  });

  // Scroll only the relevant panel. Long messages open at their beginning.
  const thread = desk.querySelector('.hd-thread');
  if (thread?.lastElementChild) {
    const last = thread.lastElementChild;
    thread.scrollTop += last.getBoundingClientRect().top - thread.getBoundingClientRect().top - 12;
  }
  const ticket = desk.querySelector('.hd-ticket.is-active');
  if (ticket) {
    const list = ticket.parentElement;
    list.scrollTop += ticket.getBoundingClientRect().top - list.getBoundingClientRect().top
      - Math.max(0, (list.clientHeight - ticket.offsetHeight) / 2);
  }
  // A redirect to the editor should never hide a conflict or save confirmation.
  const notice = desk.parentElement.querySelector('.alert');
  if (notice && window.location.hash) {
    window.addEventListener('load', () => window.scrollTo(0, 0), {once:true});
  }
})();
