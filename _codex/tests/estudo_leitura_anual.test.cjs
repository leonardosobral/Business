'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const {links}=require('../../estudo/anual/leitura.js');
const {address,difference}=require('../../estudo/anual/guia.js');
const {notaLeitura}=require('../../estudo/anual/editorial.js');
const EstudoData=require('../../estudos/leitor/dados.js');
const AberturaAnual=require('../../estudo/anual/abertura.js');
const base='https://example.org/estudo/anual/?ano=2026';
const pinned=base+'&edicao=889&pacote=11';
const code=file=>fs.readFileSync(require.resolve('../../estudo/anual/'+file),'utf8');

test('Links da equipe preservam a edição, a seleção e a âncora, sem ativar revisão nos capítulos do leitor',()=>{
  const href=pinned+'&local=RJ&rota=imprensa';
  for (const id of ['resumo','edicoes','fontes','mapeamento','metodologia','controle-q11','constructor','']) {
    const page=links(href+'#'+id);
    assert.equal(page.revisao,null);
    assert.equal(page.central,'https://example.org/estudo/central/?aba=qualidade&edicao=889&pacote=11');
  }
  for (const id of ['plano-anual','maratonas-revisao',...Array.from({length:10},(_,i)=>'controle-q'+String(i+1).padStart(2,'0'))]) {
    const page=links(href+'#'+id);
    assert.equal(page.revisao,href+'&revisao=1#'+id);
    const back=links(page.revisao);
    assert.equal(back.leitura,page.leitura);
    assert.equal(links(back.leitura).revisao,null);
  }
  assert.equal(links(base+'#plano-anual').central,'https://example.org/estudo/central/?aba=qualidade');
});

test('Filtros podem manter a revisão, links compartilhados e citações começam em leitura',()=>{
  const item={edicao:889,pacote:11},old={edicao:888,pacote:11};
  assert.equal(address(pinned+'&revisao=1',item,'resumo'),pinned+'#resumo');
  assert.equal(address(pinned,item,'resumo',{local:'SC',revisao:true}),base+'&revisao=1&edicao=889&pacote=11&local=SC#resumo');
  const prior={...old,pares:70,mapa:91},next={...item,pares:77,mapa:92,correcao:5};
  assert.match(difference(next,prior),/Pares \+7.*R09.*Pareamento 91/);
  assert.equal(difference(next,prior,false),'Desde a edição 888 · Pares +7.');
});

test('Metodologia conserva datas, populações, unidades e ressalvas',()=>{
  assert.equal(notaLeitura('Notebook · célula 11 rev2 · congelamento 91 · coleta 17/12/2026'),'coleta 17/12/2026');
  assert.equal(notaLeitura('Idades até 10/12 · notebook, execução 12. Inclui idades desconhecidas.'),'Idades até 10/12. Inclui idades desconhecidas.');
  assert.equal(notaLeitura('RaceTag, célula 321, execução 45. Critérios distintos.'),'RaceTag. Critérios distintos.');
  assert.equal(notaLeitura('?? indica revisão. Os números ficam congelados no notebook até a próxima atualização.'),'?? indica revisão. O link fixo preserva os números desta edição.');
});

test('Guard continua administrativo e só aceita revisão no índice do anual',()=>{
  const guard=code('_guard.cfm');
  assert.match(guard,/if\(!annualIdentity\.is_admin\)/);
  assert.match(guard,/if \(isAnnualPage\) \{\s*if \(key=='revisao' && !compare\(URL\[key\],'1'\) && reFindNoCase\('\/estudo\/anual\/index/);
  const page=code('index.cfm');
  const reader=page.replace(/<cfif emRevisaoAnual>([\s\S]*?)<\/cfif>/g,(_,text)=>text.split('<cfelse>')[1]||'');
  assert.doesNotMatch(reader,/ed17-team|class="team"|data-ed17-view|qualidade-provas.js|qualidade-publicos.js|\/estudos\/lancamento|data-revisao/);
  assert.match(reader,/data-endpoint="\/estudo\/anual\/dados.cfm"/);
  assert.match(reader,/id="ed17-busca"/);
  assert.match(page,/href="\/estudo\/central\/\?aba=qualidade"/);
});

// Um fragmento mínimo captura o HTML ainda fora do documento e simula a
// montagem síncrona do leitor compartilhado antes da publicação do snapshot.
async function panel(data,revisao) {
  const html=[],events=[],ids=new Set(),controls=new Map();
  const sink={
    insertAdjacentHTML:(_,text)=>{
      html.push(text);
      for(const [,id] of text.matchAll(/id="(controle-q\d+)"/g)) ids.add(id);
    },
    querySelector:()=>null
  };
  const root={
    querySelectorAll:()=>[],querySelector:()=>sink,
    getElementById:id=>{
      if(id.startsWith('controle-')&&!ids.has(id)) return null;
      if(!controls.has(id)) controls.set(id,{
        matches:()=>false,
        get id(){return this.key;},
        set id(v){this.key=v;ids.add(v);}
      });
      return {querySelector:sel=>sel==='.cq-panel'?controls.get(id):sink};
    }
  };
  const window={LeituraAnual:{revisao},EstudoData,AberturaAnual,dispatchEvent:e=>events.push(e.type)};
  const document={getElementById:()=>({addEventListener(){}}),querySelector:()=>html.some(s=>s.includes('cq-board'))};
  const ctx={window,document,location:{hash:''},CustomEvent:class {constructor(type){this.type=type;}},structuredClone,queueMicrotask};
  // Mesmo que as duas extensões estejam disponíveis, a leitura ignora a auditoria.
  for(const key of ['qualidade-provas.js','qualidade-publicos.js','qualidade.js'])vm.runInNewContext(code(key),ctx,{filename:key});
  const api=window.QualidadeAnual;
  if (revisao) assert.equal(api.snapshot(),null);
  const fmt=new Intl.NumberFormat('pt-BR').format;
  const territorio=data.territorio;
  const eventos=territorio?.eventos.map(([id,date,nome,i,c,n,,r])=>({
    id,nome,data:date,ano:Number(date.slice(0,4)),uf:territorio.locais[i][0],coleta:!!c,n,road:!!r
  }))||[];
  const ufs='AC AL AM AP BA CE DF ES GO MA MG MS MT PA PB PE PI PR RJ RN RO RR RS SC SE SP TO'.split(' ');
  api.prepare({root,data,corte:data.meta.corte,eventos,pares:data.panorama_crescimento?.pares,get:id=>EstudoData.series(data,id,'atual'),
    ui:{esc:EstudoData.escape,fmt,signed:fmt,ufs,table:()=>'',option:()=>''}});
  api.finish(root,{data});
  if (revisao) assert.equal(api.snapshot(),null);
  await Promise.resolve();
  return {api,events,html:html.join('')};
}

test('A leitura não anuncia aprovação e a revisão aponta bases incompletas sem inventar resultados',async()=>{
  const data={meta:{corte:'2026-12-01',edicao_trabalho:{temas:[]}},anual_publicacao:{pacote:11,edicao:10,edicoes:[]},series:[]};
  const read=await panel(data,false);
  assert.equal(read.api.snapshot,undefined);
  assert.deepEqual(read.events,[]);
  assert.doesNotMatch(read.html,/Q0[1-9]|Q10|controle-q|plano-anual|cq-board/);
  const review=await panel(data,true);
  assert.deepEqual(review.events,['qualidade-anual-pronta']);
  const snapshot=review.api.snapshot();
  assert.equal(snapshot.controles.length,10);
  assert.ok(snapshot.controles.every(c=>c.status==='revisao'));
  snapshot.controles[0].status='conferido';
  assert.equal(review.api.snapshot().controles[0].status,'revisao');
});

if(process.env.ANUAL_LEITURA_JSON) test('Leitura e revisão usam a mesma referência real e separam os controles da metodologia',async t=>{
  const data=JSON.parse(fs.readFileSync(process.env.ANUAL_LEITURA_JSON,'utf8'));
  const read=await panel(data,false);
  assert.match(read.html,/Do cadastro à chegada por UF/);
  assert.match(read.html,/O que é possível comparar com o ano publicado/);
  assert.match(read.html,/Onde cada conclusão se sustenta/);
  assert.doesNotMatch(read.html,/Q0[1-9]|Q10|controle-q|plano-anual|cq-board|Aprovação/);
  const review=await panel(data,true);
  const snapshot=review.api.snapshot();
  assert.equal(snapshot.edicao,data.anual_publicacao.edicao);
  assert.equal(snapshot.pacote,data.anual_publicacao.pacote);
  assert.equal(snapshot.corte,data.meta.corte);
  assert.deepEqual(snapshot.publicacao,data.anual_publicacao);
  assert.deepEqual(snapshot.temas,data.meta.edicao_trabalho.temas);
  assert.equal(snapshot.controles.length,10);
  for(const c of snapshot.controles) {
    assert.equal(c.target,'controle-'+c.id.toLowerCase());
    assert.ok(c.title&&c.summary&&c.status);
  }
  t.diagnostic('Edição '+snapshot.edicao+' · '+snapshot.controles.map(c=>c.id+' '+c.status).join(', '));
});
