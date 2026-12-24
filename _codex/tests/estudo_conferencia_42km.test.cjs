// Etapa 17.05. Para conferir também uma edição, informar ANUAL_42_JSON com
// o caminho local da resposta já autorizada do leitor. Não salvar dados no Git.
'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const annual=require('../../estudos/leitor/dados.js');
const script=require.resolve('../../estudos/lancamento/maratonas-anual.js');
const window={EstudoData:annual};
vm.runInNewContext(fs.readFileSync(script,'utf8'),{window},{filename:script});
const special=window.EstudoData;

const bands=['Até 3:00','3:00–3:30','3:30–4:00','4:00–4:30','4:30+'];
const sum=rows=>rows.reduce((n,row)=>n+row.count,0);
const select=(rows,id)=>rows.filter(r=>r.series===id);

function reconcile(data){
  const book=annual.exportAll(data,'atual'), races=special.exportAll(data,'atual');
  const distribution={};
  for(const key of ['geral','F','M']){
    const id='performance_42k_'+key;
    const rows=select(book,id);
    assert.deepEqual(rows.map(r=>r.label).sort(),[...bands].sort());
    const base=sum(rows);
    for(const r of rows) {
      assert.equal(r.denominator,base);
      assert.ok(Number.isSafeInteger(r.count)&&r.count>=0);
      assert.ok(Math.abs(100*r.count/base-r.value)<=0.000051);
    }
    const through4=sum(rows.filter(r=>bands.slice(0,3).includes(r.label)));
    distribution[key]={through4,base};
    assert.equal(select(races,id).length,0,'Se o especial incorporar a distribuição, reavaliar a equivalência das três séries');
  }
  const volumes=select(races,'maratonas_concluintes');
  const sub4=select(races,'maratonas_sub4_contagem');
  const fractions=select(races,'maratonas_sub4_percentual');
  assert.ok(volumes.length>0);
  assert.equal(new Set(volumes.map(r=>r.label)).size,volumes.length);
  assert.equal(volumes.length,sub4.length);
  assert.equal(volumes.length,fractions.length);
  for(const row of volumes){
    const count=sub4.find(r=>r.label===row.label);
    const rate=fractions.find(r=>r.label===row.label);
    assert.equal(count.denominator,row.count);
    assert.equal(rate.denominator,row.count);
    assert.equal(count.value,count.count);
    assert.equal(count.value,rate.count);
    assert.ok(Math.abs(rate.value-100*count.value/row.count)<1e-7);
  }
  assert.equal(sum(volumes),data.meta.maratonas.top10_concluintes);
  assert.equal(data.meta.corte,data.meta.maratonas.corte);
  assert.equal(annual.csv(book.filter(r=>r.series.startsWith('maratonas_'))),special.csv(races));
  return {distribution,below4:sum(sub4),base:sum(volumes),specialRows:races.length,bookRows:book.length};
}

function example(){
  const data={series:[],comparacoes:[],meta:{ano:2026,corte:'2026-06-30',maratonas:{corte:'2026-06-30',top10_concluintes:20}}};
  function add(id,labels,counts,base,unit='percentual'){
    data.series.push({id,unidade:unit,valores:labels.map(rotulo=>({rotulo}))});
    labels.forEach((categoria,i)=>data.comparacoes.push({serie:id,categoria,
      atual:{contagem:counts[i],denominador:base,valor:unit==='percentual'?100*counts[i]/base:counts[i]}}));
  }
  add('performance_42k_geral',bands,[1,2,7,6,9],25);
  add('performance_42k_F',bands,[0,1,2,1,4],8);
  add('performance_42k_M',bands,[1,1,4,5,5],16);
  add('maratonas_concluintes',['A'],[20],20,'participacoes');
  add('maratonas_sub4_contagem',['A'],[6],20,'participacoes');
  add('maratonas_sub4_percentual',['A'],[6],20);
  return data;
}

test('O CSV do especial preserva o sub-4h por prova e deixa as três distribuições por faixa no anual',()=>{
  const result=reconcile(example());
  assert.deepEqual(result.distribution,{geral:{through4:10,base:25},F:{through4:3,base:8},M:{through4:6,base:16}});
  assert.equal(result.below4,6);
  assert.equal(result.specialRows,3);
  assert.equal(result.bookRows,18);
});

test('A conferência detecta denominador trocado, faixa ausente e corte divergente',()=>{
  for(const breakCase of [
    data=>{data.comparacoes[0].atual.denominador=20;},
    data=>{data.series[1].valores.pop();data.comparacoes.splice(9,1);},
    data=>{data.meta.maratonas.corte='2026-06-29';}
  ]){
    const data=example();
    breakCase(data);
    assert.throws(()=>reconcile(data),assert.AssertionError);
  }
});

if(process.env.ANUAL_42_JSON) test('Conferir edição local sem imprimir as linhas dos resultados',t=>{
  const data=JSON.parse(fs.readFileSync(process.env.ANUAL_42_JSON,'utf8'));
  t.diagnostic(JSON.stringify({edicao:data.anual_publicacao.edicao,corte:data.meta.corte,...reconcile(data)}));
});
