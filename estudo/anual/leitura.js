// A revisão é uma visualização interna do mesmo anual, sempre sob _guard.cfm.
// Fragmentos antigos não chegam ao servidor. Só as âncoras exclusivas da
// equipe reabrem a página com os recursos da revisão.
(function () {
  'use strict';
  const destinos = {
    'plano-anual':'fontes', 'maratonas-revisao':'maratonas',
    'controle-q01':'mapeamento', 'controle-q02':'porte', 'controle-q03':'maratonas',
    'controle-q04':'faixas', 'controle-q05':'idades-2', 'controle-q06':'inscricoes-4',
    'controle-q07':'comportamento', 'controle-q08':'metodologia', 'controle-q09':'edicoes',
    'controle-q10':'metodologia'
  };

  function links(href) {
    const leitura=new URL(href);
    const central=new URL('/estudo/central/?aba=qualidade',leitura);
    for (const key of ['edicao','pacote']) {
      if (leitura.searchParams.has(key)) central.searchParams.set(key,leitura.searchParams.get(key));
    }
    const id=leitura.hash.slice(1);
    const tecnica=Object.hasOwn(destinos,id);
    const revisao=new URL(href);
    revisao.searchParams.set('revisao','1');
    for (const key of [...leitura.searchParams.keys()]) {
      if (key.toLowerCase()==='revisao') leitura.searchParams.delete(key);
    }
    leitura.searchParams.set('ano','2026');
    if (tecnica) leitura.hash=destinos[id];
    return {central:central.href,leitura:leitura.href,revisao:tecnica?revisao.href:null};
  }

  if (typeof module!=='undefined' && module.exports) {
    module.exports={links};
    return;
  }
  const revisao=document.currentScript.dataset.revisao==='1';
  window.LeituraAnual={revisao};
  function atualizar() {
    const destino=links(location.href);
    if (!revisao) {
      if (destino.revisao) location.replace(destino.revisao);
      return;
    }
    document.querySelector('[data-central-anual]').href=destino.central;
    document.querySelector('[data-voltar-leitura]').href=destino.leitura;
  }
  if (revisao) {
    document.addEventListener('DOMContentLoaded',()=>{
      atualizar();
      // Um roteiro pode mudar a URL via replaceState sem evento de hash.
      document.querySelector('.team').addEventListener('toggle',atualizar);
    },{once:true});
  } else atualizar();
  window.addEventListener('hashchange',atualizar);
})();
