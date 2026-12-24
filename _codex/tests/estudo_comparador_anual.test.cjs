// Executar com node _codex/tests/estudo_comparador_anual.test.cjs, sem banco ou navegador.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const window={EstudoData:require('../../estudos/leitor/dados.js')};
const document={getElementById:id=>id==='content'?{addEventListener(){}}:null};
const path=require.resolve('../../estudo/anual/comparador.js');
const source=fs.readFileSync(path,'utf8');
const end=source.lastIndexOf('})();');
assert.ok(end>0 && source.includes('window.ComparadorAnual'),'Conferir o módulo ComparadorAnual.');
vm.runInNewContext(source.slice(0,end)+'\nwindow.test={describe,groups,simulate(values){state={values};return simulation();}};\n'+source.slice(end),
  {window,document},{filename:path});
const {describe,groups,simulate}=window.test;

function distribution(values,target,n,flag,q1,median,q3,below,equal,percentile) {
  const d=describe(values,target);
  assert.deepEqual([d.n,d.flag,d.q1,d.median,d.q3,d.below,d.equal],
    [n,flag,q1,median,q3,below,equal]);
  if (percentile===null) assert.equal(d.percentile,null);
  else assert.ok(Number.isFinite(d.percentile)&&Math.abs(d.percentile-percentile)<1e-10,
    'Percentil calculado '+d.percentile+' · esperado '+percentile);
}

// O mínimo de cinco observações vale por indicador, após retirar os valores ausentes.
distribution([],1,0,'insuficiente',null,null,null,null,null,null);
distribution([null,0,1,2,3,NaN,Infinity,-Infinity,undefined],2,4,'insuficiente',null,null,null,null,null,null);
distribution([0,null,8,6,NaN,6,4,undefined],6,5,'pequena',4,6,6,2,2,60);
distribution([-2,0,-1,0,0],0,5,'pequena',-1,0,0,2,3,70);
distribution([3,3,3,3,3],3,5,'pequena',3,3,3,0,5,50);
// Três percentuais aparecem como 50,00%, mas só um empata com a prova.
distribution([0,49.999,50,50.001,100],50,5,'pequena',49.999,50,50.001,2,1,50);

// Amostra par em ordem arbitrária, com interpolação em cada quartil.
const even=[20,2,0,4,10,1];
distribution(even,3,6,'pequena',1.25,3,8.5,3,0,50);
distribution(even,-1,6,'pequena',1.25,3,8.5,0,0,0);
distribution(even,25,6,'pequena',1.25,3,8.5,6,0,100);
for (const missing of [null,undefined,NaN])
  distribution(even,missing,6,'pequena',1.25,3,8.5,null,null,null);
const series=Array.from({length:20},(_,i)=>i+1);
distribution(series.slice(0,19),10,19,'pequena',5.5,10,14.5,9,1,50);
distribution(series,4,20,'regular',5.75,10.5,15.25,3,1,17.5);

const row=(id,extra={})=>({id,n:500,prev:99,region:'Sudeste',uf:'SP',kind:'outras',band:0,
  month:12,type:'rua',km:new Set([5,21]),...extra});
const own={id:1,n:500,prev:99};
const simulated={...own,id:null};
const defaults={region:'',uf:'',kind:'',band:'',month:'',type:'',km:[],size:'auto',base:'auto'};
const ids=list=>Array.from(list,r=>r.id).sort((a,b)=>a-b);
function check(rows,target,filters,current,growth,wide=false) {
  const result=groups(rows,target,{...defaults,...filters},wide);
  assert.deepEqual(ids(result.current),current,'Referências de volume');
  assert.deepEqual(ids(result.growth),growth,'Referências de crescimento');
}

// Uma prova pode pertencer à referência de um ano e estar fora da outra.
const peers=[row(1),row(2),row(3,{n:999,prev:100}),row(4,{n:1000,prev:1}),row(5,{prev:null})];
check(peers,own,{},[2,3,5],[2,4]);
check(peers,simulated,{},[1,2,3,5],[1,2,4]);
check(peers,{...own,prev:null},{},[2,3,5],[]);
check(peers,{...own,prev:null},{base:''},[2,3,5],[2,3,4]);
check(peers,own,{size:'',base:''},[2,3,4,5],[2,3,4]);
check(peers,own,{size:'3',base:'1'},[4],[3]);
check([row(2,{n:0}),row(3,{prev:0}),row(4,{prev:null})],own,{size:'',base:''},[3,4],[]);

// Limites inclusivos dos cinco portes, com distribuições invertidas entre os anos.
const limits=[1,99,100,499,500,999,1000,4999,5000,25000];
const edges=limits.map((n,i)=>row(i+1,{n,prev:limits[limits.length-1-i]}));
for (let i=0;i<5;i++) {
  const expected=[2*i+1,2*i+2],previous=[9-2*i,10-2*i];
  check(edges,simulated,{size:String(i),base:String(i)},expected,previous);
  check(edges,{id:null,n:limits[2*i],prev:limits[2*i+1]},{},expected,previous);
}

// Isolar cada filtro, inclusive janeiro, faixa populacional zero e a sede desconhecida.
const places=[row(1),row(2),row(3,{uf:'MG'}),row(4,{region:'Sul',uf:'PR'})];
check(places,own,{region:'Sudeste'},[2,3],[2,3]);
check(places,own,{uf:'SP'},[2],[2]);
const kinds=[row(2),row(3,{kind:'metro'}),row(4,{kind:'capital'}),row(5,{kind:'',band:undefined})];
check(kinds,own,{kind:'interior'},[2,3],[2,3]);
check(kinds,own,{kind:'metro'},[3],[3]);
check(kinds,own,{kind:'capital'},[4],[4]);
check(kinds,own,{kind:'outras'},[2],[2]);
check([row(2),row(3,{band:1}),row(4,{band:undefined})],own,{band:'0'},[2],[2]);
check([row(2),row(3,{month:1})],own,{month:'1'},[3],[3]);

// Distâncias cumulativas. A ampliação preserva modalidade, porte de cada ano e exclusão da própria prova.
const rows=[...peers,row(6,{km:new Set([5])}),row(7,{km:new Set([21])}),
  row(8,{km:new Set([21,10,5])}),row(9,{type:'trail'}),
  row(10,{region:'Sul',uf:'PR',kind:'capital',band:3,month:1,km:new Set([10])})];
const filters={region:'Sudeste',uf:'SP',kind:'interior',band:'0',month:'12',type:'rua',km:[5,21]};
check(rows,own,filters,[2,3,5,8],[2,4,8]);
check(rows,own,filters,[2,3,5,6,7,8,10],[2,4,6,7,8,10],true);
check(rows,own,filters,[2,3,5,8],[2,4,8]);
check(rows,own,{type:'trail'},[9],[9]);
function valid(values) {
  const {row,error}=simulate({n:'920',...values});
  assert.ok(!error,error);
  return row;
}
function invalid(values) {
  assert.ok(simulate({n:'920',...values}).error,'Deveria rejeitar '+JSON.stringify(values));
}

// Uma entrada em branco não equivale a uma medição de zero.
const sparse=valid({prev:' ',price:'',female:'0',km5:'0',age0:''});
assert.deepEqual([sparse.id,sparse.n,sparse.growth,sparse.female,sparse.km5],[null,920,null,0,0]);
for (const key of ['prev','price','other','age0']) assert.ok(sparse[key]==null,key);
const full=valid({prev:'800',price:'99,90',female:'51.25',km5:'20,50',km10:'35',km21:'10',km42:'0'});
assert.deepEqual([full.growth,full.price,full.female,full.other],[15,99.9,51.25,34.5]);
for (const bad of [{n:''},{n:'0'},{prev:'0'},{n:'1.000'},{n:'5,5'},{price:'-1'},
  {female:'100,01'},{female:'50,005'},{price:'NaN'},{coverage:'101'},{age0:'12'}]) invalid(bad);

// A cobertura de 80% habilita a comparação etária, mesmo com só uma faixa informada.
const eligible=valid({coverage:'80',age0:'0',age1:'25,50'});
assert.deepEqual([eligible.age0,eligible.age1],[0,25.5]);
assert.ok(eligible.age2==null);
for (const coverage of ['79','79,99']) {
  const excluded=valid({coverage,age0:'12',age1:'5'});
  assert.ok(excluded.age0==null && excluded.age1==null);
  assert.equal(excluded.coverage,Number(coverage.replace(',','.')));
}

// Os percentuais publicados com duas casas da prova 33486 somam 100,01%.
const ages={coverage:'98,99',age0:'0,33',age1:'17,05',age2:'37,50',
  age3:'31,52',age4:'10,76',age5:'2,56',age6:'0,29'};
assert.equal(valid(ages).age6,0.29);
assert.equal(valid({...ages,age6:'0,25'}).age6,0.25);
invalid({...ages,age6:'0,24'});
invalid({...ages,age6:'0,32'});
const distances={km5:'33,34',km10:'33,34',km21:'33,33',km42:'0'};
assert.equal(valid(distances).other,0);
assert.equal(valid({...distances,km21:'33,31'}).other,0.01);
invalid({...distances,km21:'33,35'});
console.log('Comparador anual · quartis, percentis, referências por ano, filtros e simulação conferidos.');
