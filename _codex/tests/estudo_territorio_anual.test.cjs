// Executar com Node na raiz do Business, sem banco nem dados de participantes.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const window = {EstudoData:require('../../estudos/leitor/dados.js')};
const pages = new Map();
const destination = {after(){}};
const document = {
  getElementById(id){return id==='content'?{addEventListener(){}}:null;},
  createElement(tag){assert.equal(tag,'template');return {content:{children:[]}};}
};
const context = vm.createContext({window,document});
for (const name of ['cartografia','municipios','concorrencia','territorio']) {
  const file = require.resolve('../../estudo/anual/'+name+'.js');
  vm.runInContext(fs.readFileSync(file,'utf8'),context,{filename:file});
}
const ref=window.MunicipiosAnual;
assert.equal(ref.length,5571);
assert.equal(ref.reduce((n,r)=>n+r[3],0),213421037);
assert.equal(ref.filter(r=>r[4]).length,27);
assert.equal(ref.filter(r=>r[7]).length,1368);
assert.equal(new Set(ref.map(r=>r[1]+r[2].normalize('NFD').toLowerCase().replace(/[^a-z0-9]/g,''))).size,ref.length);

function render(edicao,corte,extra,ids=[1,2]) {
  const profile=n=>[0,0,n,0,0,0,0,0,n,0,0,0,0];
  const locais=[['SP','sao paulo',profile(60),profile(80+extra)],
    ['SP','Santos',profile(0),profile(40)],['','',profile(0),profile(0)]];
  const eventos=[[1,'2025-09-14','Etapa municipal',0,1,60,30,1],
    [2,'2026-10-11','Etapa municipal',0,1,80+extra,51,1],
    [3,'2026-10-11','Outra prova',0,0,0,0,1],[4,'2026-10-11','Prova local',1,1,40,10,1],
    [5,'2026-10-11','A confirmar',2,0,0,0,0]];
  const data={meta:{corte},territorio:{edicao,corte,locais,eventos},
    panorama_crescimento:{edicao,pares:[{ids}]}};
  pages.clear();
  window.TerritorioAnual.render({getElementById:()=>destination},{data,
    section(id,n,label,desc,html){
      assert.doesNotMatch(html,/\b(undefined|NaN|Infinity|null)\b/);
      pages.set(id,html.replace(/<[^>]*>/g,' ').replace(/\s+/g,' '));
      return '';
    }});
}
render(800,'2026-12-16',0);
assert.equal(pages.size,7);
assert.match(pages.get('geografia-6'),/\+20\b/);
assert.match(pages.get('geografia-7'),/33,33%/);
assert.match(pages.get('geografia-8'),/40 chegadas/);
assert.match(pages.get('geografia-9'),/De 1 para 2 municípios/);
assert.match(pages.get('calendario-7'),/2 de 3 provas/);
assert.match(pages.get('calendario-8'),/1 de 1 prova/);
render(801,'2026-12-31',50);
assert.match(pages.get('geografia-6'),/\+70\b/);
assert.match(pages.get('geografia-7'),/116,67%/);
assert.match(pages.get('calendario-6'),/31\/12/);
render(802,'2026-12-31',50,[1,999]);
assert.equal(pages.size,0);
console.log('ESTUDO_TERRITORIO_ANUAL_PASS');
