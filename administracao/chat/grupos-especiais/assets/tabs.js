(() => {
  'use strict';
  const tabs = [...document.querySelectorAll('[data-sg-tab]')];
  const current = tabs.find(tab => tab.hasAttribute('aria-current'));
  if (!current) return;

  // Native links keep each view bookmarkable and preserve browser navigation.
  for (const [index, tab] of tabs.entries()) {
    tab.addEventListener('keydown', event => {
      const target = {ArrowLeft:index-1, ArrowRight:index+1, Home:0, End:tabs.length-1}[event.key];
      if (!Number.isInteger(target)) return;
      event.preventDefault();
      tabs[(target + tabs.length) % tabs.length].focus();
    });
  }
  const ids = ['communitySearch', 'communityModeFilter', 'communityStatusFilter'];
  const key = 'business.chat.communities.';
  const isReport = current.dataset.sgTab === 'estatisticas';
  try {
    if (isReport) {
      const query = new URLSearchParams(location.search);
      const saved = new URLSearchParams({aba:'estatisticas'});
      for (const name of ['grupo','periodo','origem','pagina']) {
        if (query.has(name)) saved.set(name, query.get(name));
      }
      sessionStorage.setItem(key+'report', saved.toString());
    } else {
      const saved = sessionStorage.getItem(key+'report');
      const report = tabs.find(tab => tab.dataset.sgTab === 'estatisticas');
      if (saved && report) report.search = saved;
      const previous = JSON.parse(sessionStorage.getItem(key+'filters') || '{}');
      ids.forEach(id => {
        const input = document.getElementById(id);
        if (previous[id]) input.value = previous[id];
        input.addEventListener('input', () => {
          const filters = Object.fromEntries(ids.map(k => [k,document.getElementById(k).value]));
          sessionStorage.setItem(key+'filters', JSON.stringify(filters));
        });
      });
      document.getElementById(ids[0]).dispatchEvent(new Event('input'));
    }
  } catch { /* The manager and server-side filters work without storage. */ }

  const method = document.getElementById('metodo');
  const explain = () => { if (method && location.hash === '#metodo') method.open = true; };
  document.querySelector('.sg-info-link')?.addEventListener('click', () => { method.open = true; });
  window.addEventListener('hashchange', explain);
  explain();
})();
