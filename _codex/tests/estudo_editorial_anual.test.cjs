const {test}=require('node:test');
const assert=require('node:assert/strict');
const {matches,order,prices,team,seasonModel,calendarFacts,intersection}=require('../../estudo/anual/editorial.js');

test('Busca distingue a equipe, conserva leitura geral e aceita termos sem acentos',()=>{
  const review={id:'maratonas-revisao',label:'Revisão dos 42 km'};
  assert.deepEqual([...team],['maratonas-revisao','plano-anual']);
  assert.ok(matches(review,'','Fontes e revisão','tudo','auditoria 42'));
  assert.ok(!matches(review,'','','leitura',''));
  assert.ok(matches(review,'','','equipe','revisao'));
  assert.ok(matches({id:'perfil'},'','Quem corre','leitura','tenis'));
  assert.ok(prices.every(id=>matches({id},'','Calendário','tudo','precos inscricoes')));
  assert.ok(!matches({id:'coleta'},'','','equipe',''));
  assert.ok(!matches({id:'fontes'},'','','tudo','<script>'));
});

test('Reúne as quatro perguntas de preço, inclusive com lacunas no acervo, sem perder páginas',()=>{
  const pages=['porte','inscricoes-geral','inscricoes-geral-2','quadro-novo','inscricoes','inscricoes-3','inscricoes-4'].map(id=>({id}));
  const refs=new Set(pages);
  order(pages);
  assert.deepEqual(pages.map(x=>x.id),['porte','inscricoes-geral','inscricoes','quadro-novo','inscricoes-3','inscricoes-geral-2','inscricoes-4']);
  assert.deepEqual(new Set(pages),refs);
});

test('Mesma célula por geração e distância exige numerador idêntico, com bases válidas',()=>{
  const a={count:7,denominator:14},b={count:7,denominator:21};
  assert.deepEqual(intersection(a,b),{n:7,distance:14,generation:21});
  assert.equal(intersection(a,{...b,count:6}),undefined);
  assert.equal(intersection(a,{...b,denominator:5}),undefined);
  assert.equal(intersection(null,b),undefined);
  assert.equal(intersection({count:0,denominator:0},{count:0,denominator:1}),undefined);
  assert.equal(intersection({...a,count:0},{...b,count:0}).n,0);
});

test('O verão cruza o início e o fim do calendário e o corte parcial vale nos dois anos',()=>{
  const rows=Array.from({length:12},(_,i)=>({mes:i+1,parcial:i===11,resultados_2026:i+1,resultados_2025:2}));
  const series={
    meses:'Jan Fev Mar Abr Mai Jun Jul Ago Set Out Nov Dez'.split(' ').map((label,i)=>({label,count:i+1,denominator:78})),
    trimestres:[6,15,24,33].map((count,i)=>({label:String(i+1),count,denominator:78})),
    estacoes:['Verão','Outono','Inverno','Primavera'].map((label,i)=>({label,count:[15,12,21,30][i],denominator:78}))
  };
  const get=id=>series[id];
  const model=seasonModel(rows,get);
  assert.deepEqual(model.totals,[24,78]);
  assert.equal(model.result[1].groups[3].partial,true);
  assert.deepEqual(model.result[2].groups[0],{label:'Verão',months:'Jan · Fev · Dez',partial:true,before:6,now:15});
  rows[11].parcial=false;
  assert.ok(seasonModel(rows,get).result.every(g=>g.groups.every(v=>!v.partial)));
  assert.equal(seasonModel(rows.slice(1),get),undefined);
  series.estacoes[0].count=16;
  assert.equal(seasonModel(rows,get),undefined);
});

test('Feriados contam cadastros, coincidências exigem sede e chegadas, trocas usam pares',()=>{
  const r={ano:2026,data:'2026-01-01',n:10,chave:'A'};
  const prior={ano:2025,data:'2025-01-01',n:2,chave:'A'};
  const next={...r,data:'2026-02-01'};
  const eventos=[r,{...r,n:7},{...r,n:0},{...r,chave:''},{...r,chave:'B'},prior,next];
  const v=calendarFacts({eventos,pares:[[prior,r],[prior,next]],feriados:['2026-01-01']});
  assert.deepEqual(v,{registered:6,holiday:5,days:1,known:4,overlap:2,moved:1,pairs:2});
  assert.equal(calendarFacts({eventos:[],pares:[],feriados:[]}).registered,0);
});
