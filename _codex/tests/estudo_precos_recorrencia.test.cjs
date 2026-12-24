// Ensaios sem banco ou resultados reais. Executar a partir da raiz do Business.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const window={EstudoData:require('../../estudos/leitor/dados.js'),
  MunicipiosAnual:[[1,'SP','Santos',1,false]],MalhaBrasil:{states:[{uf:'SP',region:'Sudeste'}]}};
const pages=new Map();
const destination={after(){},querySelector(){return {insertAdjacentHTML(){}};}};
const fragment={getElementById:()=>destination,querySelectorAll:()=>[destination]};
const document={
  getElementById:()=>({addEventListener(){}}),
  createElement(tag){assert.equal(tag,'template');return {content:{children:[]}};}
};
const context=vm.createContext({window,document});
for (const name of ['comportamento','precos']) {
  const script=require.resolve('../../estudo/anual/'+name+'.js');
  vm.runInContext(fs.readFileSync(script,'utf8'),context,{filename:script});
}
function fixture(edicao,corte) {
  const ano=ano=>({ano,contas:100,chegadas:5000,vinculadas:300,participacoes:275,provas:80,
    uf_informada:200,outra_uf:70,frequencia:[40,20,20,10,10],com_intervalo:55,intervalo:24});
  const cohort=y=>({inicio:y+'-01-01',fim:y+'-06-19',dias:180,base:100,outra:73,dez:62,meia:40,maratona:15,intervalo:30});
  const ids=[1,2,3];
  return {
    meta:{corte,inscricoes:{execucao:10,calendario:3,analisadas:3},inscricoes_geral:{execucao:20,analisadas:3}},
    panorama_crescimento:{edicao,pares:[{tipo:'rua',ids:[4,1]}]},
    territorio:{edicao,corte,locais:[['SP','Santos']],eventos:ids.map(id=>[id,corte,'Prova',0,1,90,50,1])},
    precos_anual:{edicao,corte,disponivel:true,agenda:ids,entrada:10,geral:20,meia:0,consulta:corte,
      historico:{valores:[],opcoes:[]},valores:[[1,1000],[2,5000],[3,10000]],opcoes:4,
      ofertas:[[1,9000,5],[1,16000,10],[2,5000,5],[3,11500,5]].map(a=>[...a,'Básico','1º lote'])},
    comportamento_anual:{edicao,corte,consulta:corte,anos:[ano(2025),{...ano(2026),sem_anterior:37}],
      cobertura:[{ano:2026,eixo:'distancia',grupo:'A & B',chegadas:200,vinculadas:20}],
      retorno:[{grupo:'todos',pares:100,pares_base:70,pares_ambos:50,base:200,voltaram:40,mesma:15,contas:150,recorrentes:30}],
      progressao:cohort(2025),progressao_atual:cohort(2026)}
  };
}
function render(data) {
  pages.clear();
  const helpers={data,section(id,n,label,desc,html){
    assert.doesNotMatch(html,/\b(undefined|NaN|Infinity|null)\b/);
    pages.set(id,html.replace(/<[^>]*>/g,' ').replace(/\s+/g,' ').trim());
    return '';
  }};
  window.ComportamentoAnual.render(fragment,helpers);
  window.PrecosAnual.render(fragment,helpers);
}
const a=fixture(1,'2026-12-16');
render(a);
assert.equal(pages.size,7);
assert.match(pages.get('comportamento'),/6,00%/);
assert.match(pages.get('comportamento'),/35,0%/);
assert.match(pages.get('comportamento'),/A &amp; B/);
assert.match(pages.get('comportamento-2'),/60,0%/);
assert.match(pages.get('comportamento-3'),/37,5%/);
assert.match(pages.get('comportamento-4'),/73,0%/);
// Uma única observação por prova. A mediana das diferenças é 15, a das gerais é 90.
assert.match(pages.get('inscricoes-2'),/R\$ 90,00/);
assert.match(pages.get('inscricoes-4'),/R\$ 15,00/);
const b=fixture(2,'2026-12-31');
b.comportamento_anual.retorno[0].voltaram=80;
b.comportamento_anual.progressao_atual.base=0;
b.precos_anual.valores[0][1]=9000;
render(b);
assert.match(pages.get('comportamento-3'),/40,0%/);
assert.match(pages.get('comportamento-4'),/amostra disponível/);
assert.match(pages.get('inscricoes-4'),/R\$ 0,00/);
assert.match(pages.get('inscricoes-4'),/31\/12\/2026/);
b.comportamento_anual.edicao=1;
b.precos_anual.corte=a.meta.corte;
render(b);
assert.equal(pages.size,0);
console.log('Preços e comportamento · denominadores, diferenças, troca de edição e incompatibilidades conferidos.');
