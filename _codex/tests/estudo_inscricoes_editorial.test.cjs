const test=require('node:test');
const assert=require('node:assert/strict');
const {questions,prepare,offersInView,navigation,coverage}=require('../../estudo/anual/inscricoes-editorial.js');

function sample(edicao=4,corte='2026-10-15') {
  const meta=(execucao,analisadas)=>({execucao,analisadas,calendario:5,fim:corte});
  return {
    anual_publicacao:{edicao},
    meta:{corte,inscricoes:meta(8,3),inscricoes_geral:meta(9,3)},
    territorio:{edicao,corte,locais:[['SP'],['RJ'],['SC']],eventos:[
      [1,corte,'',0,0,50],[2,corte,'',0,0,0],[3,corte,'',1,0,100],
      [4,corte,'',2,0,0],[5,corte,'',1,0,50],[6,corte,'',1,0,80]
    ]},
    precos_anual:{edicao,corte,disponivel:true,entrada:8,geral:9,agenda:[1,2,3,4,5],
      valores:[[1,3000],[3,4000],[4,4500]],ofertas:[
        [1,9000,5,'Completo','1º lote'],[1,8000,5,'Completo','1º lote'],
        [1,7000,10,'Kit não identificado','Lote não informado'],
        [2,6000,5,'Básico','Lote ambíguo'],[2,5000,0,'Composição ambígua','1º lote'],
        [3,5500,0.5,'Kit não identificado','Lote não informado']
      ]}
  };
}

test('Quatro perguntas alcançam as seis páginas e respeitam destinos ausentes',()=>{
  const pages=new Set(questions.flatMap(([,items])=>items.map(([id])=>id)));
  assert.equal(questions.length,4);
  assert.deepEqual([...pages],['inscricoes-geral','inscricoes','inscricoes-2','inscricoes-3','inscricoes-geral-2','inscricoes-4']);
  for (const page of pages) {
    const html=navigation(page,pages);
    assert.match(html,new RegExp('href="#'+page+'" aria-current="step"'));
    assert.equal(html.match(/aria-current/g).length,1);
    assert.equal(html.split('</nav>')[0].match(/href=/g).length,4);
    for (const [,id] of html.matchAll(/href="#([^"]+)"/g)) assert.ok(pages.has(id));
  }
  assert.match(navigation('inscricoes-geral',pages),/href="#inscricoes"/);
  assert.match(navigation('inscricoes-3',pages),/href="#inscricoes-geral-2"/);
  const partial=new Set(['inscricoes-geral','inscricoes-geral-2']);
  assert.equal(navigation('inscricoes-geral',partial).match(/href=/g).length,2);
});

test('Cobertura considera provas distintas, denominadores locais, preços em comum e porte',()=>{
  const model=prepare(sample());
  assert.equal(model.both,2);
  assert.match(coverage(model,'inscricoes-4',{}),/40,00%.*2 de 5 provas/);
  assert.match(coverage(model,'inscricoes-2',{uf:'SP'}),/50,00%.*1 de 2 provas.*1 de 1 \(100,00%\)/);
  assert.match(coverage(model,'inscricoes-2',{uf:'RJ'}),/100,00%.*1 de 1 prova.*1 de 2 \(50,00%\)/);
  assert.match(coverage(model,'inscricoes-2',{uf:'SC'}),/—.*Sem preço geral/);
  assert.match(coverage(model,'inscricoes-2',{uf:'SC',price:'entry'}),/0,00%.*Nenhuma prova tem chegadas/);
  assert.match(coverage(model,'inscricoes-2',{price:'entry'}),/66,67%.*2 de 3 provas com entrada/);
});

test('Cada filtro restringe ofertas antes da deduplicação e exige os três dados na mesma linha',()=>{
  const model=prepare(sample());
  // A prova 2 tem um lote e um kit em linhas diferentes.
  assert.deepEqual(offersInView(model.offers,{}),{selected:3,km:2,kit:2,lot:2,complete:1});
  assert.deepEqual(offersInView(model.offers,{km:'5 km'}),{selected:2,km:2,kit:2,lot:1,complete:1});
  assert.deepEqual(offersInView(model.offers,{lot:'1º lote'}),{selected:2,km:1,kit:1,lot:2,complete:1});
  assert.match(coverage(model,'inscricoes-3',{group:'kit',km:'Sem distância válida'}),/66,67%.*Kit identificado em 0 provas/);
  assert.match(coverage(model,'inscricoes-3',{group:'lot',km:'5 km',kit:'Completo'}),/33,33%.*Lote identificado em 1 prova/);
  assert.match(coverage(model,'inscricoes-3',{kit:'Básico',lot:'1º lote'}),/0,00%.*Nenhuma oferta/);
  assert.match(coverage(model,'inscricoes-geral-2',{tab:'0'}),/Kit identificado/);
  assert.match(coverage(model,'inscricoes-geral-2',{tab:'1'}),/Lote identificado/);
});

test('Nova edição calcula suas bases, sem reaproveitar fontes divergentes nem preencher valores ausentes',()=>{
  const next=sample(5,'2026-11-30');
  next.precos_anual.ofertas=[];
  next.meta.inscricoes_geral.analisadas=0;
  const model=prepare(next);
  assert.match(coverage(model,'inscricoes-3',{}),/—.*Nenhuma oferta/);
  assert.match(coverage(model,'inscricoes-4',{}),/0,00%.*0 de 5 provas/);
  for (const invalidate of [
    x=>x.precos_anual.edicao++, x=>x.territorio.corte='2026-10-10',
    x=>x.anual_publicacao.edicao++,x=>x.meta.inscricoes_geral.execucao++,
    x=>x.meta.inscricoes.calendario++,x=>x.precos_anual.ofertas[0][0]=999,
    x=>x.territorio.eventos[0][0]=2,x=>x.territorio.eventos[1][5]=null
  ]) {
    const data=sample();
    invalidate(data);
    assert.equal(prepare(data),null);
  }
});
