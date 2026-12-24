// Executar com node _codex/tests/estudo_distancias_comparaveis.test.cjs
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const window={EstudoData:require('../../estudos/leitor/dados.js'),MalhaBrasil:{states:[{uf:'SP',region:'Sudeste'}]}};
const pages=new Map(),handlers={};
const target={after(){}},result={};
const main={
  addEventListener(kind,f){handlers[kind]=f;},
  querySelector(){return result;}
};
result.querySelector=()=>null;
const document={
  getElementById:()=>main,
  createElement(tag){assert.equal(tag,'template');return {content:{children:[]}};}
};
const script=require.resolve('../../estudo/anual/evolucao-distancias.js');
vm.runInNewContext(fs.readFileSync(script,'utf8'),{window,document},{filename:script});
function render(data) {
  pages.clear();
  window.EvolucaoDistancias.render({getElementById:()=>target},{data,section(id,n,title,lead,body){
    assert.doesNotMatch(body,/\b(undefined|NaN|Infinity|null)\b/);
    pages.set(id,body);
    return '';
  }});
  return pages.size;
}
function filter(key,value) {
  handlers.change({target:{dataset:{dx:key},value}});
  assert.doesNotMatch(result.innerHTML,/\b(undefined|NaN|Infinity|null)\b/);
  return result.innerHTML;
}
function fixture(edicao=1,extra=0) {
  const pair=(id,km,tipo='rua')=>({ids:[id,id+10],tipo,uf:'SP',cidade:'A & B',nomes:['Antes','<Prova '+id+'>'],km,vinculo:true,completas:id!==2});
  const pares=[
    pair(1,[['5',60,40+extra],['5.5',40,50],['10.5',100,60],['21.1',300,350]]),
    pair(2,[['5',50,60],['10',50,40]]),
    pair(3,[['5',9,10],['10',0,5]]),
    pair(4,[['5',4,4],['10',2,2]],'trilha'),
    pair(5,[['5',50,50]]),
    pair(6,[['10',6,5]])
  ];
  const linhas=[],dupla={pares:2,controle:1,linhas:[]};
  for (const [y,a,b,c] of [[2025,209,156,300],[2026,210+extra,110,350]]) {
    for (const [band,n] of [[1,a],[3,b],[5,c]]) {
      for (const sample of ['brasil','pares']) {
        linhas.push([sample,y,0,band,'F',n+(sample==='brasil'&&y===2026?80:0),0,0,0,0,0,0,0]);
      }
    }
    for (const [km,n,m] of [[5,y===2025?150:150+extra,y===2025?100:90+extra],[10,y===2025?150:100,y===2025?100:60]]) {
      dupla.linhas.push(['pares',y,km,'F',m,0,0,0,0,0,0,n-m],['controle',y,km,'F',m,0,0,0,0,0,0,0]);
    }
  }
  const corte='2026-12-16';
  return {meta:{corte},anual_publicacao:{edicao},panorama_crescimento:{edicao,pares},panorama_perfil:{edicao,corte,linhas,dupla}};
}
assert.equal(render(fixture()),5);
const body=id=>pages.get('distancias-'+id);
assert.match(body(5),/sinal se inverte/);
assert.match(body(6),/100,00%/);
assert.match(body(6),/Em 1 prova, essa parcela cresceu/);
assert.match(body(6),/−50/);
assert.match(body(7),/16,67%/);
assert.match(body(9),/&lt;Prova 1&gt;/);
assert.doesNotMatch(body(9),/&lt;Prova [34]&gt;/);
assert.match(filter('axis','idade'),/1 prova ·/);
assert.match(filter('base','pares'),/Sem faixa/);
assert.match(filter('grupo','so5'),/Prova 5/);
assert.doesNotMatch(result.innerHTML,/Prova 3/);
assert.match(filter('grupo','so10'),/Prova 6/);
assert.match(filter('grupo','soDupla'),/Prova 2/);
assert.match(filter('grupo','dupla'),/2 provas/);
assert.match(filter('movimento','mm'),/Prova 1/);
assert.match(filter('movimento','zero'),/Nenhuma prova/);
assert.match(filter('grupo','com5'),/4 provas/);
assert.match(filter('grupo','com10'),/3 provas/);
assert.equal(render(fixture(2,10)),5);
assert.match(body(6),/−40/);
assert.match(body(6),/Não houve empates/);
for (const breakSource of [
  d=>delete d.panorama_perfil.dupla,
  d=>d.panorama_perfil.dupla.pares++,
  d=>d.panorama_perfil.dupla.linhas[0][4]++,
  d=>d.panorama_perfil.corte='2026-12-15',
  d=>d.anual_publicacao.edicao++,
  d=>d.panorama_crescimento.pares[0].km[0][2]++
]) {
  const data=fixture(); breakSource(data);
  assert.equal(render(data),0);
}
const empty=fixture();
empty.panorama_crescimento.pares=[];
empty.panorama_perfil.linhas=[];
empty.panorama_perfil.dupla={linhas:[],pares:0,controle:0};
assert.equal(render(empty),5);
assert.match(body(7),/Nenhuma prova/);
console.log('Distâncias comparáveis, composição, recortes e mudança de edição conferidos.');
