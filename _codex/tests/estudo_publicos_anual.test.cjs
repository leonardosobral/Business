// Executar com node --test _codex/tests/estudo_publicos_anual.test.cjs na raiz do Business.
const test=require('node:test');
const assert=require('node:assert/strict');
const {prepare,measure,decompose,generations}=require('../../estudo/anual/publicos.js');

const corte='2026-12-16';
const filters={base:'brasil',age:'50+',sex:'',region:'',size:'',km:''};
const read=(model,selection={})=>measure(model,{...filters,...selection});
function near(actual,expected) {
  assert.ok(Number.isFinite(actual)&&Math.abs(actual-expected)<1e-9,actual+' ≠ '+expected);
}

function scene() {
  // O mesmo ID pode contribuir para mais de uma distância e mais de um gênero.
  const publicos=[
    [1,5,'F',1,2,3,4,5,6,7,0],
    [1,8,'M',0,1,0,1,2,2,1,0],
    [2,5,'F',0,4,0,6,10,20,10,0],
    [2,8,'M',0,0,0,10,30,10,0,0],
    [3,5,'F',0,1,0,1,2,0,0,0],
    [3,3,'X',0,0,0,0,0,0,0,1],
    [4,5,'F',0,0,0,1,1,0,0,0],
    [5,1,'M',0,1,0,1,2,0,0,0],
    [6,4,'F',0,0,0,1,0,2,0,0],
    [6,10,'X',0,0,0,0,0,0,1,0]
  ];
  const events=[[1,2025,35,28],[2,2026,100,50],[3,2025,5,4],[4,2026,2,2],[5,2025,4,0],[6,2026,4,3]];
  const eventos=events.map(([id,ano,n,f])=>({id,ano,n,f,nome:'Prova '+id,
    region:id<=2?'Sul':'Sudeste',uf:id<=2?'RS':'MG'}));
  const pares=[[eventos[0],eventos[1]],[eventos[2],eventos[3]]];
  const data={anual_publicacao:{edicao:800},meta:{corte,idades_anual:{execucao:784},anual_r2:{pares_execucao:799}},
    panorama_crescimento:{edicao:800,pareamento:799},panorama_perfil:{edicao:800,corte,idades:784,publicos}};
  return {eventos,pares,data,corte};
}

test('As faixas exclusivas fecham a cobertura e os acumulados incluem os mais velhos uma única vez',()=>{
  const model=prepare(scene());
  assert.ok(model);
  const expected={'19':[1,0],'20':[5,4],'30':[3,0],'40':[7,18],'50':[11,41],'60':[8,32],'70+':[8,11],
    '50+':[27,84],'60+':[16,43]};
  for (const [age,amounts] of Object.entries(expected)) {
    assert.deepEqual(read(model,{age}).map(r=>r.n),amounts,age);
  }
  const [a,b]=read(model);
  assert.deepEqual([a.total,a.known,a.count,b.total,b.known,b.count],[44,43,3,106,106,3]);
  near(a.share,2700/44);
  near(a.identified,2700/43);
  near(b.share,8400/106);
  near(b.identified,b.share);
});

test('Porte nacional do ano, porte inicial nos pares e controle de idade antes dos filtros',()=>{
  const model=prepare(scene());
  const totals=opts=>read(model,opts).map(r=>[r.n,r.total,r.count]);
  assert.deepEqual(totals({size:'0'}),[[27,44,3],[4,6,2]]);
  assert.deepEqual(totals({base:'pares',size:'0'}),[[25,40,2],[81,102,2]]);
  assert.deepEqual(totals({base:'controle',size:'0'}),[[23,35,1],[80,100,1]]);
  // A lacuna no X de 10 km em 2025 exclui também o feminino de 21 km em 2026.
  for (const [base,expected] of [['pares',[[20,32,2],[41,52,2]]],['controle',[[18,28,1],[40,50,1]]]]) {
    assert.deepEqual(totals({base,sex:'F',km:'21',size:'0'}),expected);
  }
  assert.deepEqual(totals({base:'controle',region:'Sul',sex:'M',km:'42',size:'0'}),[[5,7,1],[40,50,1]]);
  assert.deepEqual(totals({region:'Sudeste',sex:'F',km:'other',age:'60+'}),[[0,0,0],[2,3,1]]);
  assert.deepEqual(totals({region:'Sudeste',sex:'X',km:'out',age:'70+'}),[[0,0,0],[1,1,1]]);
  assert.deepEqual(totals({sex:'M',km:'5',age:'20'}),[[1,4,1],[0,0,0]]);
});

test('Um percurso com idade ausente só em 2026 retira o par inteiro do controle',()=>{
  const ctx=scene();
  const male=ctx.data.panorama_perfil.publicos.find(([id,bin])=>id===2&&bin===8);
  male[7]--;
  male[10]++;
  const model=prepare(ctx);
  const opts={sex:'F',km:'21'};
  assert.deepEqual(read(model,{...opts,base:'pares'}).map(r=>r.n),[20,41]);
  assert.deepEqual(read(model,{...opts,base:'controle'}).map(r=>r.count),[0,0]);
});

test('Sem idade conhecida, sem chegadas e nenhuma chegada da faixa têm denominadores distintos',()=>{
  const model=prepare(scene());
  const [missing,empty]=read(model,{sex:'X',km:'10'});
  assert.deepEqual([missing.n,missing.known,missing.total,missing.count,missing.share,missing.identified],[0,0,1,1,0,null]);
  assert.deepEqual([empty.n,empty.known,empty.total,empty.count,empty.share,empty.identified],[0,0,0,0,null,null]);
  const [,zero]=read(model,{age:'70+',sex:'M',km:'42'});
  assert.deepEqual([zero.n,zero.known,zero.count,zero.share,zero.identified],[0,50,1,0,0]);
});

test('A mudança no peso das provas pode inverter o sinal do componente interno',()=>{
  const ctx=scene();
  // As participações passam de 50% para 30% e de 10% para 20%.
  // Os pesos passam de 25% para 75% e de 75% para 25%.
  const {eventos,pares,data}=ctx;
  for (const [id,n,older] of [[7,100,50],[8,300,90],[9,300,30],[10,100,20]]) {
    eventos.push({id,ano:id%2?2025:2026,n,f:n,region:'Sudeste',uf:'MG',nome:'Prova '+id});
    data.panorama_perfil.publicos.push([id,1,'F',0,n-older,0,0,older,0,0,0]);
  }
  pares.push(eventos.slice(6,8),eventos.slice(8,10));
  const model=prepare(ctx);
  const selection={age:'50+',region:'Sudeste',size:''};
  const result=decompose(model,selection);
  assert.deepEqual([result.n,result.up,result.down,result.equal],[2,1,1,0]);
  near(result.within,-5);
  near(result.weight,12.5);
  near(result.change,7.5);
  near(result.within+result.weight,result.change);
  const young=decompose(model,{...selection,age:'20'});
  near(young.change,-7.5);
  near(young.weight,-12.5);
  near(young.within,5);
  const flat=decompose(model,{...selection,age:'70+'});
  assert.deepEqual([flat.n,flat.up,flat.down,flat.equal],[2,0,0,2]);
  near(flat.change,0);
  const single=decompose(model,{...selection,region:'',size:'0'});
  assert.equal(single.n,1);
  near(single.weight,0);
  near(single.within,80-2300/35);
  const empty=decompose(model,{...selection,size:'0'});
  if (empty!==null) assert.deepEqual([empty.n,empty.change,empty.within,empty.weight],[0,null,null,null]);
});

test('A edição, o mapa, o corte, a origem e os totais por prova precisam coincidir',()=>{
  for (const alter of [
    ({data})=>data.anual_publicacao.edicao++,
    ({data})=>data.panorama_crescimento.pareamento++,
    ({data})=>data.panorama_perfil.corte='2026-12-17',
    ({data})=>data.panorama_perfil.idades++,
    ({data})=>delete data.panorama_perfil.publicos,
    ({data})=>data.panorama_perfil.publicos.pop(),
    ({eventos})=>eventos[0].ano=2024,
    ({eventos})=>eventos[0].f++,
    ({eventos})=>eventos[0].n++,
    ({data})=>data.panorama_perfil.publicos[0][1]=11,
    ({data})=>data.panorama_perfil.publicos[0][2]='?',
    ({data})=>data.panorama_perfil.publicos[0].splice(3,2,-1,4),
    ({data})=>data.panorama_perfil.publicos[0].splice(3,2,1.5,1.5),
    ({data})=>{
      // Dividir a mesma célula em duas linhas conserva todos os totais.
      const rows=data.panorama_perfil.publicos;
      rows[0][3]--;
      rows.push([1,5,'F',1,0,0,0,0,0,0,0]);
    }
  ]) {
    const ctx=scene();
    alter(ctx);
    assert.equal(prepare(ctx),null,String(alter));
  }
});

function generationData() {
  const comparacoes=[];
  for (const [key,total,alpha,z,approx,delta] of [['geral',300,9,60,30,1.5],['F',200,5,30,24,-2.25],['M',100,4,30,6,0]]) {
    const add=(serie,categoria,contagem,valor=100*contagem/total)=>comparacoes.push({
      serie:serie+'_'+key,categoria,atual:{contagem,denominador:total,valor:String(valor)}});
    add('geracoes_2026','Alfa',alpha);
    add('geracoes_2026','Geração Z',z);
    add('geracao_criterio_2026','Faixa atribuída por proximidade',approx);
    add('alfa_z_variacao_pp','Versus 2025',alpha+z,delta);
  }
  return {meta:{geracoes_metodo:'proximidade_v2'},comparacoes};
}

test('A parcela de Alfa e Z em 2025 decorre da diferença em pontos percentuais de cada gênero',()=>{
  const data=generationData();
  for (const [key,a,b,delta,alpha,z,approx,total] of [
    ['geral',21.5,23,1.5,9,60,30,300],['F',19.75,17.5,-2.25,5,30,24,200],['M',34,34,0,4,30,6,100]
  ]) {
    const result=generations(data,key);
    near(result.a,a);
    near(result.b,b);
    near(result.delta,delta);
    assert.deepEqual([result.alpha,result.z,result.approx,result.total],[alpha,z,approx,total]);
  }
  for (const alter of [
    d=>d.meta.geracoes_metodo='outro',
    d=>d.comparacoes.shift(),
    d=>d.comparacoes[1].atual.denominador++,
    d=>d.comparacoes[3].atual.contagem++,
    d=>d.comparacoes[3].atual.valor=null,
    d=>d.comparacoes[3].atual.valor='25'
  ]) {
    const altered=generationData();
    alter(altered);
    assert.equal(generations(altered,'geral'),null,String(alter));
  }
});
