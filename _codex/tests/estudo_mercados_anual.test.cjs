// Executar com node _codex/tests/estudo_mercados_anual.test.cjs, sem banco ou navegador.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const window={EstudoData:require('../../estudos/leitor/dados.js')};
const document={getElementById:id=>id==='content'?{addEventListener(){}}:null};
const path=require.resolve('../../estudo/anual/mercados.js');
const source=fs.readFileSync(path,'utf8');
const end=source.lastIndexOf('})();');
assert.ok(end>0 && source.includes('window.MercadosAnual'),'Conferir o módulo MercadosAnual.');
vm.runInNewContext(source.slice(0,end)+'\nwindow.test={prepare};\n'+source.slice(end),
  {window,document},{filename:path});
const {prepare}=window.test;

function fixture(edicao) {
  const eventos=[],pares=[];
  function add(location,year,n,month=0,coleta=n>0) {
    const {chave,uf,cidade,capital,rm,band}=location;
    const id=eventos.length+1;
    const event={location,chave,uf,cidade,capital,rm,band,id,year,n,month,coleta,nome:'Prova '+id};
    eventos.push(event);
    return event;
  }
  return {add,pares,run:()=>prepare({eventos,pares,corte:'2026-12-16',edicao})};
}
function check(actual,expected) {
  for (const [key,want] of Object.entries(expected)) {
    const value=actual[key];
    if (Array.isArray(want)) assert.deepEqual(Array.from(value),want,key);
    else if (typeof want==='number' && !Number.isInteger(want))
      assert.ok(Number.isFinite(value) && Math.abs(value-want)<1e-10,key+' '+value+' / '+want);
    else assert.equal(value,want,key);
  }
}

const capital={chave:'1000001',uf:'SP',cidade:'Capital',pop:2000000,band:3,capital:true,rm:'RM'};
const metro={chave:'1000002',uf:'SP',cidade:'Sede',pop:50000,band:0,capital:false,rm:'RM'};
const outra={...metro,chave:'1000003',uf:'SC',pop:80000,band:1,rm:''};
const antiga={...outra,chave:'1000004',cidade:'Antiga',pop:150000,band:2};
const vazia={...outra,chave:'1000005',cidade:'Sem chegadas'};
const semSede={chave:'',uf:'SP',cidade:'A confirmar'};
const {add,pares,run}=fixture(1);
const ida=add(capital,0,500,11),volta=add({...capital},1,300,11);
const mudou=add(capital,0,100),outraSede=add(metro,1,75,3);
add(capital,0,0,7,true);add(capital,0,0,8);
add(capital,1,150,11);add(capital,1,180);add(capital,1,0,2);
add(metro,0,0);
add(outra,1,120,4);
add(antiga,0,999,3);add(antiga,1,0,5,true);
add(vazia,0,0,5,true);add(vazia,1,0);
const antes=add(semSede,0,20,4),depois=add(semSede,1,40,7);
add({chave:'',uf:'SC',cidade:''},1,10,7);
pares.push([ida,volta],[mudou,outraSede],[antes,depois]);

const {cities,unknown,all}=run();
const index=new Map(cities.map(c=>[c.chave,c]));
assert.equal(cities.length,5);
assert.equal(index.size,5);
assert.equal(index.has(''),false);
for (const [location,kind,status,trend] of [
  [capital,'capital','ambos','1:-1'],[metro,'metro','anterior',''],[outra,'outras','nova',''],
  [antiga,'outras','saida',''],[vazia,'outras','nenhum','']
]) {
  const {chave,cidade,uf,pop,band}=location;
  check(index.get(chave),{chave,cidade,uf,pop,band,kind,status,trend});
}

// A capital também integra uma RM. A maior prova, a mediana e os meses ativos ignoram os zeros.
const {a,b}=index.get(capital.chave);
check(a,{count:4,collected:3,races:2,n:600,coverage:1/2,mean:300,median:300,active:2,
  share:5/6,repeat:1,recurrence:1/2,bins:[0,1,1,0,0],raceRate:0.1,volumeRate:30});
check(b,{count:4,collected:3,races:3,n:630,coverage:3/4,mean:210,median:180,active:2,
  share:300/630,repeat:1,recurrence:1/3,bins:[0,3,0,0,0],raceRate:0.15,volumeRate:31.5});
check(index.get(metro.chave).b,{repeat:0,recurrence:0,raceRate:2,volumeRate:150,share:1});
check(index.get(outra.chave).a,{count:0,coverage:null,mean:null,median:null,share:null,recurrence:null});
check(index.get(vazia.chave).a,{count:1,collected:1,races:0,n:0,active:0,coverage:0,
  mean:null,median:null,share:null,recurrence:null,bins:[0,0,0,0,0]});

// Mudança de município e duas chaves vazias não comprovam recorrência na mesma sede.
check(unknown,{chave:'',trend:''});
check(unknown.a,{count:1,n:20,repeat:0,recurrence:0,raceRate:null,volumeRate:null});
check(unknown.b,{count:2,n:50,active:1,repeat:0,recurrence:0,raceRate:null,volumeRate:null});
check(all[0],{count:8,collected:6,races:4,n:1619,mean:1619/4,median:300,repeat:1,bins:[1,1,2,0,0]});
check(all[1],{count:10,collected:8,races:7,n:875,mean:125,median:120,repeat:1,bins:[3,4,0,0,0]});
for (const [i,key] of ['a','b'].entries()) {
  for (const field of ['count','collected','races','n','repeat'])
    assert.equal(cities.reduce((s,c)=>s+c[key][field],unknown[key][field]),all[i][field],field);
}

// As nove combinações incluem empates em um ou nos dois indicadores.
const grid=fixture(2),trends=new Map();
for (const races of [-1,0,1]) for (const mean of [-1,0,1]) {
  const chave=String(2000000+trends.size);
  const local={...outra,chave,cidade:'Sede '+chave};
  trends.set(chave,races+':'+mean);
  for (let i=0;i<3;i++) grid.add(local,0,100);
  for (let i=0;i<3+races;i++) grid.add(local,1,100+mean);
}
const gridCities=grid.run().cities;
assert.equal(gridCities.length,9);
for (const city of gridCities) assert.equal(city.trend,trends.get(city.chave),city.chave);

// As duas médias aparecem como 100,03 com duas casas decimais.
const precision=fixture(3);
for (const year of [0,1]) for (let i=0;i<30+year;i++) precision.add(capital,year,i===0?101:100);
const exact=precision.run().cities[0];
assert.equal(exact.a.mean.toFixed(2),exact.b.mean.toFixed(2));
assert.equal(exact.trend,'1:-1');

const empty=fixture(4).run();
assert.equal(empty.cities.length,0);
for (const s of empty.all) check(s,{count:0,collected:0,races:0,n:0,mean:null,median:null,
  coverage:null,active:0,share:null,repeat:0,recurrence:null,bins:[0,0,0,0,0]});

const sizes=fixture(5);
for (const n of [0,1,99,100,120,499,500,550,750,999,1000,1001,1500,3000,4999,5000]) sizes.add(outra,1,n);
check(sizes.run().cities[0].b,{count:16,races:15,bins:[2,3,4,5,1],active:1});
console.log('Mercados municipais · sedes, cobertura, tendências, recorrência e portes conferidos.');
