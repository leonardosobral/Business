// Executar com node --test _codex/tests/estudo_impacto_datas_anual.test.cjs na raiz do Business.
const assert=require('node:assert/strict');
const test=require('node:test');
const {prepare,measure,stats}=require('../../estudo/anual/impacto.js');

function race(id,data,extra={}) {
  const ano=Number(data.slice(0,4)),n=extra.n??100;
  return {id,data,ano,year:ano-2025,month:Number(data.slice(5,7))-1,n,f:Math.floor(n/2),
    coleta:n>0,uf:'SP',cidade:'Sede',chave:'1',lat:-22,lon:-47,nome:'Prova '+id,road:true,...extra};
}
function pair(id,a={},b={}) {
  const chave=String(id);
  return [race(id,a.data||'2025-05-31',{chave,...a}),race(id+1,b.data||'2026-05-31',{chave,...b})];
}
function scene(pares,others=[],corte='2026-12-16') {
  const eventos=[...pares.flat(),...others];
  const data={panorama_crescimento:{pares:pares.map(([a,b])=>({ids:[a.id,b.id],km:[['5',a.n,b.n]]}))}};
  // Escala artificial exata para testar as fronteiras de 25, 50 e 100 km.
  const distance=(a,b)=>128*Math.abs(a.lon-b.lon);
  const model=prepare({eventos,pares,corte,data,distance});
  return options=>measure(model,{radius:0,window:'day',base:'results',full:false,...options});
}
const groups=rows=>rows.slice().sort((r,s)=>r.a.id-s.a.id).map(r=>[r.a.id,r.group]);

test('Cada par entra uma vez, mesmo com várias outras provas no mesmo dia',()=>{
  const pairs=[pair(1,{},{n:110}),pair(3,{n:200},{n:160}),pair(5,{n:400},{n:400}),pair(7,{n:1000},{n:1300})];
  const read=scene(pairs,[
    race(11,'2026-05-31',{chave:'3',nome:'Prova 4'}),race(12,'2026-05-31',{chave:'3'}),
    race(13,'2025-05-31',{chave:'5'}),race(14,'2025-05-31',{chave:'7'}),race(15,'2026-05-31',{chave:'7'})
  ]);
  const rows=read();
  assert.deepEqual(groups(rows),[[1,0],[3,1],[5,2],[7,3]]);
  const {n,x,y,delta,down,q1,median,q3}=stats(rows);
  // Taxas ordenadas de −20%, 0%, 10% e 30%. Cada prova pesa uma vez na distribuição.
  assert.deepEqual([n,x,y,delta,down,q1,median,q3],[4,1700,1970,270,1,-5,5,15]);
  const empty=stats([]);
  assert.deepEqual([empty.n,empty.q1,empty.median,empty.q3],[0,null,null,null]);
  const single=stats(scene([pair(1,{n:3},{n:4})])());
  for (const v of [single.q1,single.median,single.q3]) assert.ok(Math.abs(v-100/3)<1e-10);
});

test('Outra prova pareada pode coincidir, respeitando a sede de cada edição',()=>{
  const read=scene([pair(1,{},{chave:'2'}),pair(3,{chave:'1'},{chave:'3'})]);
  assert.deepEqual(groups(read()),[[1,2],[3,2]]);
});

test('Raio inclusivo entre sedes, inclusive em outra UF, e exclusão de locais não identificados',()=>{
  const cross=km=>({uf:'MG',chave:'MG'+km,lon:-47+km/128});
  const missing={chave:'',lat:null,lon:null};
  for (const radius of [25,50,100]) {
    const read=scene([pair(1),pair(3,missing,{data:'2026-05-15'}),pair(5,{data:'2025-05-15'},missing)],[
      race(20,'2025-05-31',cross(radius+1/128)),race(21,'2026-05-31',cross(radius)),
      race(22,'2025-05-31',missing)
    ]);
    assert.deepEqual(groups(read()),[[1,0]]);
    assert.deepEqual(groups(read({radius})),[[1,1]]);
    assert.deepEqual(groups(read()),[[1,0]]);
  }
  const local=scene([pair(1)],[race(20,'2025-05-31')]);
  assert.deepEqual(groups(local({radius:25})),[[1,2]]);
});

test('Mesmo fim de semana exige sábado e domingo observáveis nos dois anos',()=>{
  const read=scene([pair(1),pair(3,{data:'2025-05-30'}),pair(5,{},{data:'2026-06-01'}),pair(7)],[
    race(10,'2025-06-01'),race(11,'2026-05-30'),
    race(12,'2025-05-30',{chave:'7'}),race(13,'2026-06-01',{chave:'7'})
  ]);
  assert.deepEqual(groups(read({window:'weekend'})),[[1,3],[7,0]]);
  const last=[pair(1,{data:'2025-12-06'},{data:'2026-12-12'})];
  assert.deepEqual(scene(last,[],'2026-12-12')({window:'weekend'}),[]);
  assert.deepEqual(groups(scene(last,[],'2026-12-13')({window:'weekend'})),[[1,0]]);
});

test('Intervalos simétricos incluem os extremos e respeitam a janela anual',()=>{
  const read=scene([pair(1),pair(3)],[
    race(10,'2025-05-24'),race(11,'2026-06-14'),
    race(12,'2025-05-16',{chave:'3'}),race(13,'2026-06-08',{chave:'3'})
  ]);
  assert.deepEqual(groups(read({window:'7'})),[[1,2],[3,0]]);
  assert.deepEqual(groups(read({window:'14'})),[[1,3],[3,1]]);
  const edge=scene([pair(1,{data:'2025-01-07'}),pair(3,{},{data:'2026-12-10'}),
    pair(5,{data:'2025-01-08'},{data:'2026-12-09'})]);
  assert.deepEqual(groups(edge({window:'7'})),[[1,0],[3,0],[5,0]]);
  assert.deepEqual(groups(edge({window:'7',full:true})),[[5,0]]);
  assert.deepEqual(edge({window:'14',full:true}),[]);
  const turn=scene([pair(1,{data:'2025-12-31'},{data:'2026-01-01'})],[],'2026-12-31');
  assert.deepEqual(groups(turn({window:'7'})),[[1,0]]);
});

test('Cadastros sem chegadas contam somente na base completa e o perfil usa o ano da prova',()=>{
  const read=scene([pair(1,{f:30},{f:80}),pair(3,{f:0},{f:50}),pair(5,{f:0},{f:50})],[
    race(10,'2025-05-31',{n:200,f:80}),race(11,'2026-05-31',{n:10,f:7}),
    race(12,'2025-05-31',{chave:'3',n:0,coleta:true}),race(13,'2026-05-31',{chave:'3',n:100000,f:60001}),
    race(14,'2025-05-31',{chave:'5',n:20,f:0}),race(15,'2026-05-31',{chave:'5',n:0})
  ]);
  assert.deepEqual(groups(read()),[[1,3],[3,1],[5,2]]);
  assert.deepEqual(groups(read({base:'all'})),[[1,3],[3,3],[5,3]]);
  assert.deepEqual(groups(read({base:'similar'})),[[1,3],[3,0],[5,2]]);
  assert.deepEqual(groups(read()),[[1,3],[3,1],[5,2]]);
});
