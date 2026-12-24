// Executar com node --test _codex/tests/estudo_historico_anual.test.cjs na raiz do Business.
const test=require('node:test');
const assert=require('node:assert/strict');
const {prepare,series,search,trajectory}=require('../../estudo/anual/historico.js');

function sample() {
  const corte='2026-12-16',edicao=800,pareamento=799;
  const anteriores=[],recentes=[],eventos=[],pares=[];
  const resolve=(uf,cidade)=>cidade==='?'?null:{chave:uf+':'+cidade,cidade};
  function add(id,ano,n,f,road,km,uf,cidade,nome,coleta=true) {
    const date=ano+'-12-16';
    if (ano<2025) {
      anteriores.push([id,date,nome,uf,cidade,+coleta,n,f,+road,...km]);
    } else {
      eventos.push({id,ano,data:date,n,f,nome,road,uf,cidade,chave:resolve(uf,cidade)?.chave||'',coleta});
      recentes.push([id,...km]);
    }
  }
  const empty=[0,0,0,0,0];
  for (let i=0;i<4;i++) {
    const year=2023+i;
    add(101+i,year,100+i*50,60,true,[20,30,10,5,90],'SP','A',i?'Corrida Azul':'Corrida da Praça');
    add(201+i,year,1100-i*100,480,false,empty,'SC','B','Desafio da Serra');
    add(301+i,year,200,60,true,[30,60,20,20,150],'SP','A','Circuito do Centro');
  }
  add(500,2023,0,0,true,empty,'SP','C','Sem coleta',false);
  add(501,2023,0,0,true,empty,'SP','C','Com coleta sem chegadas');
  add(502,2026,300,150,true,[100,50,30,20,210],'SP','?','Sede sem código');
  for (const i of [0,1,2]) pares.push([eventos[i],eventos[i+3]]);
  const painel=[[101,102,103,104],[201,202,203,204]];
  const historico={edicao,corte,pareamento,apurado:'2026-12-19',anteriores,recentes,painel,vinculados:[104],
    revisao:[[2023,0,0,2,400],[2024,1,150,3,200]]};
  const data={anual_publicacao:{edicao},meta:{corte,anual_r2:{pares_execucao:pareamento}},
    panorama_crescimento:{edicao,pareamento},territorio:{edicao,corte,historico}};
  return {data,eventos,pares,corte,ui:{resolve}};
}

test('O acervo e o mapa contam cada prova uma vez e mantêm a coleta parcial',()=>{
  const model=prepare(sample());
  assert.equal(model.events.length,15);
  const {base}=series(model);
  assert.deepEqual(base.map(v=>[v.year,v.registered,v.collected,v.races,v.n,v.cities,v.missing]),[
    [2023,5,4,3,1400,2,0],[2024,3,3,3,1350,2,0],[2025,3,3,3,1300,2,0],[2026,4,4,4,1550,2,1]
  ]);
  assert.equal(base[0].coverage,80);
  assert.equal(base[0].eligible,60);
  assert.equal(base[0].median,200);
  assert.equal(base[3].median,275);
  assert.equal(base[3].mean,1550/4);
  assert.deepEqual(base.map(v=>v.large),[1,1,0,0]);
  assert.equal(model.review[0][3],2);
});

test('A participação feminina usa todas as chegadas e as quatro distâncias usam apenas a rua válida',()=>{
  const model=prepare(sample()),full=series(model).base[0],road=series(model,{scope:'rua'}).base[0];
  assert.equal(full.female,60000/1400);
  assert.equal(road.female,40);
  assert.equal(full.road,300);
  assert.equal(full.valid,240);
  assert.deepEqual(full.dist,[50,90,30,25]);
  assert.deepEqual(full.shares,full.dist.map(n=>100*n/240));
  assert.deepEqual(full.shares,road.shares);
  assert.equal(road.coverage,75);
  const sc=series(model,{uf:'SC'}).base[0];
  assert.equal(sc.races,1);
  assert.deepEqual(sc.shares,[null,null,null,null]);
});

test('A restrição por método só afeta o painel e o filtro de modalidade preserva os grupos de quatro anos',()=>{
  const model=prepare(sample()),all=series(model),linked=series(model,{method:'vinculo'}),title=series(model,{method:'nome'});
  assert.deepEqual(linked.base,all.base);
  assert.deepEqual(title.base,all.base);
  assert.deepEqual(all.panel.map(v=>v.n),[1200,1150,1100,1050]);
  assert.deepEqual(linked.panel.map(v=>v.n),[100,150,200,250]);
  assert.deepEqual(title.panel.map(v=>v.n),[1100,1000,900,800]);
  assert.deepEqual(series(model,{scope:'rua'}).panel,linked.panel);
  assert.deepEqual(series(model,{uf:'SC'}).panel,title.panel);
  assert.equal(all.panel[0].big,50);
  assert.equal(all.panel[0].median,600);
});

test('A busca encontra títulos antigos, sedes e identificadores de qualquer ano e respeita trajetória e ordem',()=>{
  const model=prepare(sample()),ids=f=>search(model,f).map(r=>r.last.id);
  assert.deepEqual(ids(),[204,104]);
  assert.deepEqual(ids({sort:'saldo'}),[104,204]);
  assert.deepEqual(ids({sort:'nome'}),[104,204]);
  assert.deepEqual(ids({search:'corrida da PRACA'}),[104]);
  assert.deepEqual(ids({search:'201'}),[204]);
  assert.deepEqual(ids({trend:'alta',method:'vinculo'}),[104]);
  assert.deepEqual(ids({trend:'queda'}),[204]);
  assert.deepEqual(ids({trend:'alta',uf:'SC'}),[]);
  assert.deepEqual(ids({scope:'rua',method:'nome'}),[]);
  assert.equal(trajectory([1,2,2,4]),'misto');
  assert.equal(trajectory([3,3,3,3]),'igual');
  assert.equal(trajectory([3,5,3,2]),'misto');
});

test('A falta de base e o painel vazio preservam o histórico e produzem razões nulas',()=>{
  const ctx=sample(),h=ctx.data.territorio.historico;
  h.anteriores=h.anteriores.filter(r=>r[1].startsWith('2024'));
  h.painel=[];h.vinculados=[];
  delete h.revisao;
  const model=prepare(ctx),{base,panel}=series(model);
  assert.equal(base[0].coverage,null);
  assert.equal(base[0].female,null);
  assert.equal(base[0].mean,null);
  assert.equal(base[0].median,null);
  assert.equal(base[1].n,1350);
  assert.ok(panel.every(v=>v.big===null&&v.female===null&&v.median===null));
  assert.equal(search(model).length,0);
});

test('A janela inclui o dia final, inclusive no fechamento anual, e aceita o dia bissexto',()=>{
  const ctx=sample(),h=ctx.data.territorio.historico;
  h.anteriores.find(r=>r[0]===102)[1]='2024-02-29';
  assert.ok(prepare(ctx));
  h.anteriores[0][1]='2023-12-31';
  assert.equal(prepare(ctx),null);
  ctx.corte=ctx.data.meta.corte=ctx.data.territorio.corte=h.corte='2026-12-31';
  assert.ok(prepare(ctx));
});

test('Rejeita versões incompatíveis, repetição de provas, datas inválidas, distâncias incoerentes e vínculos sem par',()=>{
  for (const mutate of [
    (h,ctx)=>delete ctx.data.territorio.historico,(h,ctx)=>ctx.data.anual_publicacao.edicao++,
    (h,ctx)=>ctx.data.meta.anual_r2.pares_execucao++,h=>h.pareamento++,h=>h.corte='2026-12-31',
    h=>h.apurado='2026-11-31',h=>h.anteriores[0][1]='2023-02-29',h=>h.anteriores[0][0]=103,
    h=>h.anteriores[0][7]=101,h=>h.anteriores[0][5]=0,h=>h.anteriores[0][8]=0,
    h=>h.anteriores[0][13]=64,h=>h.recentes.pop(),h=>h.recentes[0][1]=-1,h=>h.recentes[0][5]=201,
    h=>h.recentes[0][0]=104,h=>h.painel.push(h.painel[0]),h=>h.painel[0][0]=500,h=>h.painel[0][0]=202,
    h=>h.vinculados.push(104),h=>h.vinculados.push(103),(h,ctx)=>ctx.pares.shift(),h=>h.anteriores[0][3]='RJ',
    h=>h.revisao[0][1]=-1
  ]) {
    const ctx=sample();
    mutate(ctx.data.territorio.historico,ctx);
    assert.equal(prepare(ctx),null,String(mutate));
  }
});
