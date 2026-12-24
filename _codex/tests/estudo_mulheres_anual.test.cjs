// Executar com node _codex/tests/estudo_mulheres_anual.test.cjs, sem conexão ao banco.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const window={EstudoData:require('../../estudos/leitor/dados.js'),MalhaBrasil:{states:[]},MunicipiosAnual:[]};
const document={getElementById:()=>null};
const path=require.resolve('../../estudo/anual/mulheres.js');
const source=fs.readFileSync(path,'utf8');
const marker='window.MulheresAnual=';
assert.ok(source.includes(marker),'Conferir a exportação de MulheresAnual.');
vm.runInNewContext(source.replace(marker,'window.test={prepare,stats,compare,market}; '+marker),
  {document,window},{filename:path});
const {compare,stats}=window.test;
const entry=(f,n,x=0)=>({f,n,x});
const matrixOf=result=>Array.from(result.matrix,row=>Array.from(row));

function pair(a,b,transition,share,volume) {
  const row=compare(a,b);
  assert.deepEqual([row.transition,row.share,row.volume],[transition,share,volume],
    `${a.f}/${a.n} → ${b.f}/${b.n}`);
  assert.ok(Number.isFinite(row.pp));
  assert.equal(Math.sign(row.pp),share);
  return row;
}

// Os registros fora de F/M entram no denominador. Exatamente metade é empate.
const rows=[
  pair(entry(50,100,4),entry(51,100,4),'entrou',1,1),
  pair(entry(52,100),entry(50,100,1),'saiu',-1,-1),
  pair(entry(51,100),entry(60,110),'manteve',1,1),
  pair(entry(0,90),entry(0,85),'sem',0,0),
  pair(entry(1,2),entry(2,4),'sem',0,1),
  pair(entry(49,100),entry(51,110),'sem',-1,1),
  pair(entry(50,100),entry(45,75),'entrou',1,-1),
  pair(entry(60,100),entry(61,125),'saiu',-1,1)
];
const result=stats(rows);
for (const [key,expected] of Object.entries({
  n:8,ma:3,mb:3,ta:3,tb:2,fa:313,fb:320,na:692,nb:709,entrou:2,saiu:2,manteve:1,sem:3
})) assert.equal(result[key],expected,key);
assert.deepEqual(matrixOf(result),[[2,0,1],[1,1,0],[2,0,1]]);

// Ambas as participações aparecem como 50,00% com duas casas decimais.
const below=entry(49999,100000),above=entry(50001,100000);
const tiny=stats([pair(below,above,'entrou',1,1),pair(above,below,'saiu',-1,-1)]);
assert.deepEqual([tiny.ta,tiny.tb,tiny.ma,tiny.mb],[0,0,1,1]);

// Frequências diferentes nas nove combinações detectam inversões dos eixos.
const grid=[];
for (const [i,[f,n]] of [
  [60,100],[50,80],[40,70],
  [60,120],[50,100],[40,80],
  [60,150],[50,120],[40,100]
].entries()) {
  for (let count=0;count<=i;count++) grid.push(compare(entry(50,100),entry(f,n)));
}
assert.deepEqual(matrixOf(stats(grid)),[[1,2,3],[4,5,6],[7,8,9]]);
assert.deepEqual(matrixOf(stats([])),[[0,0,0],[0,0,0],[0,0,0]]);
console.log('Transformação feminina · maiorias, empates, precisão, volumes e matriz conferidos.');
