// Executar com node --test _codex/tests/estudo_organizadores_anual.test.cjs na raiz do Business.
const test=require('node:test');
const assert=require('node:assert/strict');
const {prepare,coverage,concentration,footprint,stages,title}=require('../../estudo/anual/organizadores.js');

const corte='2026-12-16';
const options=(changes={})=>({uf:'',scope:'todas',source:'bi',tag:'',...changes});
const totals=x=>[x.events,x.n];
const rankings=x=>x.top.map(r=>[r.k,r.events,r.n]);

function sample() {
  // Um evento pode ter dois circuitos e vários fornecedores. O mesmo fornecedor
  // pode ter papéis diferentes e o padrão do BI pode mudar entre edições.
  const linhas=[
    [1,4,51,[7,8],[7,11],['sul','volta']],
    [2,4,52,[7],[],['sul','volta']],
    [3,4,51,[],[7],['sul']],
    [4,2,0,[7],[7],['volta']],
    [5,3,0,[8],[],['sul']],
    [6,3,0,[7,8],[8],['sul']],
    [7,1,0,[],[],[]],
    [8,4,51,[],[14],['sul']],
    [9,4,53,[9],[],['volta']],
    [10,4,52,[],[],['sul']],
    [11,0,0,[],[14],['volta']],
    [12,0,0,[],[],[]],
    [13,4,54,[7],[],[]],
    [14,4,51,[17],[],[]]
  ];
  const locais={A:'SP',B:'SP',C:'SC',D:'RS',E:'SC',F:'SP'};
  const eventos=[
    [1,'A',100,'1ª Corrida Ágil 2025'],[2,'A',120,'2ª Corrida Agil 2026'],
    [3,'B',80,'Corrida da Praça'],[4,'B',90,'Corrida da Praça'],
    [5,'C',30,'Desafio Azul · Etapa 1'],[6,'C',45,'Desafio Azul · Etapa 2'],
    [7,'D',10,'Festival Circuito Regional'],[8,'D',20,'Circuito Regional'],[9,'E',0],[10,'F',300,'Corrida da Praça'],
    [11,'',20],[12,'',0],[13,'D',60],[14,'D',15]
  ].map(([id,cidade,n,nome='Prova '+id])=>{
    const ano=id%2?2025:2026,uf=locais[cidade]||'';
    return {id,cidade,chave:cidade,uf,region:!uf?'':uf==='SP'?'Sudeste':'Sul',n,nome,ano,data:ano+'-03-08'};
  });
  const pares=[1,3,5,7,13].map(i=>[eventos[i-1],eventos[i]]);
  const edicao=800,pareamento=799;
  const mercado={edicao,corte,pareamento,circuitos:[['sul','Circuito Sul'],['volta','Circuito Volta']],linhas};
  const data={anual_publicacao:{edicao},meta:{corte,anual_r2:{pares_execucao:pareamento}},
    panorama_crescimento:{edicao,pareamento},territorio:{edicao,corte,mercado}};
  return {data,eventos,pares,corte};
}

test('Cobertura separa organização, cronometragem e circuito sem repetir provas ou chegadas',()=>{
  const model=prepare(sample());
  const [a,b]=coverage(model,options());
  for(const [key,prior,current] of [
    ['total',[7,300],[7,590]],['bi',[4,240],[4,455]],['fornecedor',[4,190],[4,270]],
    ['crono',[3,200],[3,155]],['circuito',[5,230],[5,575]],['multi',[1,100],[1,45]],
    ['pista',[1,10],[0,0]],['variasRedes',[1,100],[1,120]],
    ['ambos',[3,160],[2,135]],['exclusivoBI',[1,80],[2,320]],
    ['exclusivoFornecedor',[1,30],[2,135]],['sem',[2,30],[1,0]]
  ]) {
    assert.deepEqual(totals(a[key]),prior,key+' 2025');
    assert.deepEqual(totals(b[key]),current,key+' 2026');
  }
  assert.deepEqual(a.status.map(totals),[[1,20],[1,10],[0,0],[1,30],[4,240]]);
  assert.deepEqual(b.status.map(totals),[[1,0],[0,0],[1,90],[1,45],[4,455]]);
  const source=opts=>coverage(model,options(opts)).map(v=>totals(v.total));
  assert.deepEqual(source({uf:'SP'}),[[2,180],[3,510]]);
  assert.deepEqual(source({uf:'SC',scope:'chegadas'}),[[1,30],[1,45]]);
  assert.deepEqual(source({uf:'?'}),[[1,20],[1,0]]);
  assert.deepEqual(source({uf:'?',scope:'chegadas'}),[[1,20],[0,0]]);
});

test('Os maiores por provas e por chegadas podem ser diferentes e as lacunas ficam no denominador',()=>{
  const context=sample();
  context.eventos.find(e=>e.id===13).n=500;
  const model=prepare(context);
  const [a]=concentration(model,options());
  assert.deepEqual(totals(a.total),[7,740]);
  assert.deepEqual(totals(a.assigned),[4,680]);
  assert.equal(a.active,3);
  assert.deepEqual(a.distribution,[2,1,0,0]);
  assert.deepEqual(rankings(a),[[1,2,500],[5,4,680],[10,4,680],[20,4,680]]);
  const [restricted]=concentration(model,options({scope:'chegadas'}));
  assert.deepEqual(totals(restricted.total),[6,740]);
  assert.deepEqual(totals(restricted.assigned),[3,680]);
  assert.equal(restricted.active,2);
  assert.deepEqual(restricted.distribution,[1,1,0,0]);
});

test('Faixas de atividade e maiores 1, 5, 10 e 20 usam os limites inclusivos corretos',()=>{
  const ctx=sample();
  for(let j=1;j<=21;j++) {
    for(let i=0;i<j;i++) {
      const id=1000+100*j+i;
      ctx.eventos.push({...ctx.eventos[0],id,uf:'PR',cidade:'G',chave:'G',region:'Sul',n:2});
      ctx.data.territorio.mercado.linhas.push([id,4,j,[],[],[]]);
    }
  }
  const [year]=concentration(prepare(ctx),options({uf:'PR'}));
  assert.equal(year.active,21);
  assert.deepEqual(year.distribution,[1,3,5,12]);
  assert.deepEqual(totals(year.assigned),[231,462]);
  assert.deepEqual(rankings(year),[[1,21,42],[5,95,190],[10,165,330],[20,230,460]]);
});

test('Organizações múltiplas dividem créditos, mas cada participação conta um vínculo na distribuição',()=>{
  const [a,b]=concentration(prepare(sample()),options({source:'fornecedor'}));
  assert.deepEqual(totals(a.assigned),[4,190]);
  assert.deepEqual(totals(b.assigned),[4,270]);
  assert.deepEqual(rankings(a),[[1,1.5,110],[5,4,190],[10,4,190],[20,4,190]]);
  assert.deepEqual(rankings(b),[[1,2.5,232.5],[5,4,270],[10,4,270],[20,4,270]]);
  assert.deepEqual(a.distribution,[1,2,0,0]);
  assert.deepEqual(b.distribution,[2,1,0,0]);
});

test('Pares atribuídos exigem a mesma fonte nos dois anos, mesmo com troca de organizador',()=>{
  const model=prepare(sample());
  const pairs=(source,uf='')=>concentration(model,options({source,uf,scope:'pares'})).map(r=>{
    assert.deepEqual(totals(r.total),totals(r.assigned));
    return totals(r.total);
  });
  assert.deepEqual(pairs('bi'),[[2,160],[2,135]]);
  assert.deepEqual(pairs('fornecedor'),[[3,190],[3,180]]);
  assert.deepEqual(pairs('bi','SP'),[[1,100],[1,120]]);
  assert.deepEqual(pairs('fornecedor','SC'),[[1,30],[1,45]]);
  assert.deepEqual(pairs('bi','SC'),[[0,0],[0,0]]);
  for(const r of concentration(model,options({uf:'?'}))) {
    assert.equal(r.active,0);
    assert.deepEqual(totals(r.assigned),[0,0]);
    assert.deepEqual(r.distribution,[0,0,0,0]);
    assert.ok(r.top.every(t=>t.events===0&&t.n===0));
  }
});

test('O alcance de circuitos deduplica provas e conta apenas as sedes resolvidas',()=>{
  const model=prepare(sample());
  const geography=footprint(model);
  assert.deepEqual(geography.years.map(y=>y.duplicate),[1,1]);
  assert.deepEqual(geography.cities.find(v=>v.key==='A').years.map(totals),[[1,100],[1,120]]);
  assert.deepEqual(geography.regions.find(v=>v.key==='Sudeste').years.map(totals),[[2,180],[3,510]]);
  assert.deepEqual(geography.regions.find(v=>v.key==='Sem região').years.map(totals),[[1,20],[0,0]]);
  const groups=opts=>footprint(model,options(opts)).years.map(y=>
    [y.events,y.n,y.cities.size,y.states.size,y.regions.size,y.missing]);
  assert.deepEqual(groups({}),[[5,230,4,2,2,1],[5,575,5,3,2,0]]);
  assert.deepEqual(groups({tag:'sul'}),[[3,210,3,2,2,0],[4,485,4,3,2,0]]);
  assert.deepEqual(groups({tag:'volta'}),[[3,120,2,2,2,1],[2,210,2,1,1,0]]);
  assert.deepEqual(groups({tag:'volta',scope:'chegadas'}),[[2,120,1,1,1,1],[2,210,2,1,1,0]]);
  assert.deepEqual(groups({tag:'sul',uf:'SP'}),[[2,180,2,1,1,0],[2,420,2,1,1,0]]);
});

test('A recorrência usa o par oficial e a mesma tag, sem inferir uma etapa pelo título',()=>{
  const model=prepare(sample());
  const entries=opts=>stages(model,options(opts)).map(r=>[r.tag,r.a?.id||0,r.b?.id||0,r.changed]).sort();
  assert.deepEqual(entries({}),[
    ['sul',1,2,false],['volta',1,2,false],['sul',3,0,null],['volta',0,4,null],
    ['sul',5,6,true],['sul',0,8,null],['volta',9,0,null],['sul',0,10,null],['volta',11,0,null]
  ].sort());
  assert.deepEqual(entries({tag:'volta',uf:'SP'}),[['volta',1,2,false],['volta',0,4,null]].sort());
  const rows=stages(model);
  assert.equal(rows.find(r=>r.a?.id===3).other?.id,4);
  assert.equal(rows.find(r=>r.b?.id===4).other?.id,3);
  assert.equal(rows.find(r=>r.b?.id===10).other,null);
  assert.equal(title('4ª Edição · Corrida do Açude 2025'),title('corrida DO ACUDE - 2026'));
  assert.notEqual(title('1ª Etapa Desafio'),title('2ª Etapa Desafio'));
  assert.notEqual(title('Prova 5 km'),title('Prova 10 km'));
});

test('Inconsistências de edição, chaves, papéis e vínculos impedem a leitura do complemento',()=>{
  for(const breakIt of [
    (m,d)=>d.anual_publicacao.edicao++,
    (m,d)=>d.meta.anual_r2.pares_execucao++,
    (m,d)=>d.territorio.edicao++,
    (m,d)=>delete d.territorio.mercado,
    m=>m.corte='2026-12-15',
    m=>m.pareamento++,
    m=>m.linhas.pop(),
    m=>m.linhas[0][0]=m.linhas[1][0],
    m=>m.linhas[0][1]=5,
    m=>m.linhas[0][2]=0,
    m=>m.linhas[3][2]=15,
    m=>m.linhas[0][3].push(7),
    m=>m.linhas[0][4].push(-1),
    m=>m.linhas[0][5].push('volta'),
    m=>m.linhas[0][5].push('ausente'),
    m=>m.circuitos.push(['sul','outro']),
    (m,d,ctx)=>ctx.pares.push(ctx.pares[0]),
    (m,d,ctx)=>ctx.eventos[0].uf='RN',
    (m,d,ctx)=>ctx.eventos[0].n=0,
    (m,d,ctx)=>ctx.eventos[0].ano=2024
  ]) {
    const ctx=sample();
    breakIt(ctx.data.territorio.mercado,ctx.data,ctx);
    assert.equal(prepare(ctx),null,String(breakIt));
  }
});
