'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const vm=require('node:vm');
const fs=require('node:fs');
const adapter=require('../../estudos/leitor/dados.js');
const api=require('../../estudo/anual/qualidade-publicos.js');

function sample(edicao=13) {
  const corte='2026-12-18',consulta='2026-12-20',version={corte,edicao};
  const year={participacoes:600,com_concluintes:6};
  const pairs={corte,referencia:'2025-12-18',calendario:{2025:year,2026:year},
    coorte_pareada:{pares:2,concluintes_2025:150,concluintes_2026:150}};
  const meta={corte,anual_r2:{pares:pairs,pares_execucao:7},idades_anual:{corte,execucao:8},geracoes_metodo:'proximidade_v2',
    inscricoes:{execucao:9,inicio:'2026-01-01',fim:corte,calendario:6,analisadas:2,informadas:3,ausentes:3,
      simbolicas:1,zeradas:0,negativas:0,mediana:15,divergencias_json:1},
    inscricoes_geral:{execucao:10,inicio:'2026-01-01',fim:corte,calendario:6,analisadas:2,com_opcoes:4,sem_opcoes:2,
      sem_geral_identificado:2,mediana:35}};
  const prices={...version,entrada:9,geral:10,disponivel:true,consulta,agenda:[1,2,3,4,5,6],valores:[[1,1000],[2,2000]],
    ofertas:[[1,3000,10],[1,3100,21],[3,4000,21.1]],opcoes:4,meia:1};
  const data={anual_publicacao:{edicao},meta,panorama_crescimento:{...version,pareamento:7},territorio:{...version},
    panorama_perfil:{...version,idades:8,linhas:[],provas:{brasil:[[6],[6]],pares:[[2],[2]],controle:[[1],[1]]}},
    precos_anual:prices,comportamento_anual:{...version,consulta,anos:[],cobertura:[],
      retorno:[{grupo:'todos',pares:2,base:21,voltaram:12,contas:17,recorrentes:9}]}};
  const behavior=data.comportamento_anual;
  const labels=['5 km','10 km','21 km','42 km','Outras distâncias de rua','Fora do recorte de rua'];
  for(const ano of [2025,2026]) {
    const missing=ano===2025?40:10;
    const record=(type,index,all,absent)=>[type,ano,0,index,'F',all-absent,0,0,0,0,0,0,absent];
    data.panorama_perfil.linhas.push(record('pares',1,150,missing),record('controle',1,20,0));
    labels.forEach((grupo,i)=>{
      data.panorama_perfil.linhas.push(record('brasil',[1,3,5,8,2,10][i],100,missing));
      behavior.cobertura.push({ano,eixo:'distancia',grupo,chegadas:100,vinculadas:10});
    });
    for(const eixo of ['uf','genero']) behavior.cobertura.push({ano,eixo,grupo:'A',chegadas:600,vinculadas:60});
    behavior.anos.push({ano,chegadas:600,participacoes:45,vinculadas:60,contas:40,frequencia:[35,5],
      sem_anterior:11,uf_informada:33,outra_uf:5,excluidas:0,chegadas_excluidas:0});
  }
  const values={
    qualidade_idades_geral:{'Nascimento plausível':50,'Faixa da categoria':490,'Faixa ampla':10,'Sem idade informada':46,'Faixa inválida':4},
    cobertura_idades_geral:{'Faixas de 5 anos':410,'Faixas de 10 anos':540},
    geracao_criterio_2026_geral:{'Faixa atribuída por proximidade':180,'Nascimento individual':50,'Indeterminada ou ausente':65,
      'Faixa contida numa geração':305},
    geracoes_2026_geral:{'Geração indeterminada':19,'Sem idade informada':46,'Geração X':535},idades_geral:{'30–39':540}
  };
  const get=id=>({values:Object.entries(values[id]).map(([label,count])=>({label,count,denominator:600}))});
  const eventos=prices.agenda.map(id=>({id,ano:2026,road:true,n:id===3?0:50}));
  return {data,get,corte,eventos,pares:[[],[]],values};
}

test('Q05 separa bases sobrepostas, saldo sem faixa e atribuições por proximidade',()=>{
  const ctx=sample(),a=api.ages(ctx);
  assert.equal(a.status,'ressalva');
  assert.deepEqual(a.lines.slice(2,6).map(r=>r.slice(2,4)),[[110,150],[140,150],[20,20],[20,20]]);
  assert.match(a.notes.join(' '),/\+30 com década identificada e −30 sem classificação/);
  assert.match(a.notes.join(' '),/180 chegadas \(30,00%/);
  ctx.values.cobertura_idades_geral['Faixas de 5 anos']=541;
  assert.throws(()=>api.ages(ctx),/classificação das faixas/);
  ctx.values.cobertura_idades_geral['Faixas de 5 anos']=400;
  ctx.data.panorama_perfil.linhas[1][12]++;
  assert.throws(()=>api.ages(ctx),/controle de cobertura/);
});
test('Q06 distingue opções, provas, preços mínimos, porte e distância exata',()=>{
  const ctx=sample(),result=api.prices(ctx);
  assert.equal(result.status,'revisao');
  assert.equal(result.lines[1][6],15);
  assert.equal(result.lines[4][6],35);
  assert.deepEqual(result.lines[7].slice(2,4),[1,2]);
  assert.equal(result.lines[8][6],31);
  assert.deepEqual(result.lines[9].slice(2,4),[1,4]);
  ctx.data.precos_anual.meia=0;
  assert.equal(api.prices(ctx).status,'ressalva');
  ctx.data.precos_anual.ofertas.push([3,50,21]);
  assert.throws(()=>api.prices(ctx),/medianas/);
  ctx.data.precos_anual.disponivel=false;
  assert.throws(()=>api.prices(ctx),/fontes/);
});
test('Q07 confere o km anual ainda que duas diferenças no Brasil se anulem',()=>{
  const ctx=sample(),b=ctx.data.comportamento_anual;
  const result=api.accounts(ctx);
  assert.deepEqual(result.lines.slice(2,4).map(r=>r.slice(0,4)),[[2025,'5 km',10,100],[2026,'5 km',10,100]]);
  assert.deepEqual(result.lines.slice(-2).map(r=>r.slice(2,4)),[[12,21],[9,17]]);
  b.cobertura[0].chegadas++;
  b.cobertura[1].chegadas--;
  assert.throws(()=>api.accounts(ctx),/distâncias com o perfil/);
  b.cobertura[0].chegadas--;
  b.cobertura[1].chegadas++;
  b.cobertura[0].vinculadas--;
  b.cobertura[1].vinculadas++;
  assert.throws(()=>api.accounts(ctx),/totais dos vínculos/);
});

function reader() {
  let click;
  const window={},document={getElementById:()=>({addEventListener:(name,fn)=>{if(name==='click') click=fn;}})};
  vm.runInNewContext(fs.readFileSync(require.resolve('../../estudo/anual/qualidade-publicos.js'),'utf8'),{window,document});
  const press=id=>click({target:{closest:()=>({dataset:{cqpcCsv:id}})}});
  function draw(ctx) {
    const html={},files={};
    const root={getElementById:id=>({querySelector:()=>({insertAdjacentHTML:(_,s)=>{html[id]=s;}})})};
    const ui={table:()=>'',esc:adapter.escape,csv:(name,rows)=>{files[name]=rows;}};
    const cards=Array.from(window.QualidadePublicos({...ctx,root,ui}));
    for(const result of cards) assert.match(html[result.target],/^<details class="cq-extra cq-panel">/);
    return {html,files,cards};
  }
  return {draw,press};
}
function verify(ctx,reader) {
  const {press,draw}=reader,{cards,html,files}=draw(ctx);
  assert.deepEqual(cards.map(x=>x.id),['Q05','Q06','Q07']);
  assert.deepEqual(cards.map(x=>x.status),['ressalva',ctx.data.precos_anual.meia?'revisao':'ressalva','ressalva']);
  for(const {id,target} of cards) {
    assert.ok(html[target].includes('data-cqpc-csv="'+id+'"'));
    press(id);
  }
  assert.equal(Object.keys(files).length,3);
  for(const rows of Object.values(files)) {
    assert.ok(rows.slice(1).every(r=>r.length===rows[0].length&&r[0]===ctx.data.anual_publicacao.edicao&&r[1]===ctx.corte));
  }
}
test('CSV usa a edição atual após serialização e suspende só o arquivo divergente',()=>{
  const same=reader();
  verify(sample(),same);
  verify(sample(14),same);
  const broken=sample(15);
  broken.data.precos_anual.edicao=14;
  const {files,html}=same.draw(broken);
  assert.doesNotMatch(html['inscricoes-4'],/data-cqpc-csv/);
  same.press('Q06');
  assert.deepEqual(files,{});
  same.press('Q07');
  assert.equal(Object.keys(files).length,1);
});
for(const file of (process.env.ANUAL_PUBLICOS_JSON||'').split(',').filter(Boolean)) {
  test('Conferir o leitor em '+file.split('/').pop(),()=>{
    const data=JSON.parse(fs.readFileSync(file,'utf8'));
    verify({data,get:id=>adapter.series(data,id,'atual'),corte:data.meta.corte,pares:data.panorama_crescimento.pares,
      eventos:data.territorio.eventos.map(([id,date,,,,n,,road])=>({id,n,ano:Number(date.slice(0,4)),road:!!road}))},reader());
  });
}
