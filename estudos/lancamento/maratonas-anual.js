(function () {
  'use strict';
  const reader = window.EstudoParcial;
  const source = window.EstudoData;
  // A tabela e o CSV de cada gráfico continuam sob responsabilidade do leitor.
  window.EstudoData = {...source, exportAll(data, type) {
    return source.exportAll(data, type).filter(row => row.series.startsWith('maratonas_'));
  }};

  function render(helpers) {
    const template = document.createElement('template');
    template.innerHTML = reader.render(helpers);
    const root = template.content;
    const pages = Array.from({length:7}, (_,i) => root.getElementById(i ? 'maratonas-'+(i+1) : 'maratonas'));
    if (!pages.every(Boolean)) throw new Error('Recorte de maratonas incompleto');
    root.replaceChildren(...pages);
    window.MaratonasAnual?.render(root, helpers);
    pages.forEach((page,i) => {
      page.classList.add('section-dark');
      page.classList.toggle('chapter-start', !i);
      page.querySelector('.section-number').innerHTML = 'Maratonas · 2026 <span>'+(i+1)+' de 7</span>';
      page.querySelectorAll('.table-scroll').forEach(table => {
        table.tabIndex=0;
        table.setAttribute('role','region');
        table.setAttribute('aria-label', page.dataset.label || page.querySelector('h2').textContent);
      });
    });
    queueMicrotask(trackSection);
    return template.innerHTML;
  }

  function trackSection() {
    const pages = Array.from(document.querySelectorAll('#content > section'));
    const nav = document.querySelector('.chapter-nav');
    const bar = nav.closest('.reader-bar');
    let active;
    function mark() {
      const line = bar.offsetHeight+100;
      const current = pages.find(page=>page.getBoundingClientRect().bottom>line) || pages.at(-1);
      if (active===current) return;
      active=current;
      for (const link of nav.children) {
        if (link.hash==='#'+current.id) {
          link.setAttribute('aria-current','location');
          nav.scrollLeft = link.offsetLeft-(nav.clientWidth-link.offsetWidth)/2;
        } else link.removeAttribute('aria-current');
      }
    }
    window.addEventListener('scroll',mark,{passive:true});
    window.addEventListener('resize',mark);
    document.fonts.ready.then(mark);
    mark();
  }

  function shell(data) {
    if (document.body.dataset.endpoint!=='/estudo/anual/dados.cfm') return;
    const m=data.meta.maratonas, supplement=data.maratonas_panorama;
    if (!m || !supplement || !/^2026-\d{2}-\d{2}$/.test(m.corte)) throw new Error('Edição de maratonas incompleta');
    const end=new Date(m.corte+'T12:00:00Z').toLocaleDateString('pt-BR',{day:'numeric',month:'long',timeZone:'UTC'});
    const excluded=supplement.perfil.revezamentos_excluidos;
    const status=Number.isSafeInteger(excluded)?' · Revezamentos excluídos pela regra de modalidade':
      m.execucao===676?' · Antes da revisão dos revezamentos':'';
    document.title='Maratonas do Brasil · Desempenho em 2026 · Até '+end;
    document.querySelector('[data-period]').textContent='entre 1º de janeiro e '+end;
    document.querySelector('.marathon-cover small').textContent=
      'Uso interno · Edição anual em preparação · Execução '+supplement.edicao+status;
  }

  window.EstudoParcial = {...reader, shell, render};
})();
