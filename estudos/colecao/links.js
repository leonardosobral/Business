// Manter os atalhos antigos da biblioteca, inclusive após o login.
(() => {
  const go = () => {
    if (['#anual','#biblioteca','#gestao'].includes(location.hash)) {
      location.replace('/estudos/?interesse=anual' + location.hash);
    }
  };
  go();
  addEventListener('hashchange', go);
})();
