// Opcional: ANUAL_PROVAS_JSON com uma ou mais respostas do leitor separadas por vírgula.
'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const vm=require('node:vm');
const fs=require('node:fs');
const api=require('../../estudos/leitor/dados.js');
const file=require.resolve('../../estudo/anual/qualidade-provas.js');
let click;
const window={};
const document={getElementById:()=>({addEventListener:(name,fn)=>{if(name==='click')click=fn;}})};
vm.runInNewContext(fs.readFileSync(file,'utf8'),{window,document},{filename:file});
const press=key=>click({target:{closest:()=>({dataset:{cqProvasCsv:key}})}});
const fmt=new Intl.NumberFormat('pt-BR').format;
function render(data) {
  const html={},tables={},downloads={};
  const root={getElementById:id=>({querySelector:()=>({insertAdjacentHTML:(where,s)=>{html[id]=s;}})})};
  const eventos=data.territorio.eventos.map(([id,date,nome,i,flag,n])=>({
    id,ano:Number(date.slice(0,4)),data:date,nome,uf:data.territorio.locais[i][0],n
  }));
  const results=window.QualidadeProvas({root,data,get:id=>api.series(data,id,'atual'),eventos,corte:data.meta.corte,
    ui:{esc:api.escape,fmt,table:(title,columns,rows)=>{tables[title]=rows;return '';},
      csv:(name,rows)=>{downloads[name]=rows;},signed:fmt}});
  for (const [target,s] of Object.entries(html)) {
    assert.match(s,/^<details class="cq-extra cq-panel">/);
    const button=s.match(/data-cq-provas-csv="([^"]+)"/);
    if (!button) continue;
    press(button[1]);
    const rows=downloads[button[1]];
    assert.ok(rows.length>1,target);
    assert.ok(rows.every(r=>r.length===rows[0].length),target);
    assert.ok(rows.slice(1).every(r=>r[0]===data.anual_publicacao.edicao&&r[1]===data.meta.corte),target);
  }
  return {html,tables,downloads,results};
}
function example() {
  const corte='2026-05-15',edicao=7;
  const data={anual_publicacao:{edicao},meta:{ano:2026,corte,anual_r2:{pares_execucao:3},porte:{fim:corte,
    calendario:2,provas:1,participacoes:10,maiores_provas:1,maiores_participacoes:10,media:10,mediana:10}},
    territorio:{edicao,corte,locais:[['SC','Florianópolis']],eventos:[
      [1,corte,'A',0,1,10],[2,corte,'B',0,1,3],[3,corte,'C',0,0,0],[4,corte,'D',0,1,4]],
      comparador:[[1,[],[[5,10]]],[2,[],[[5.1,3]]],[4,[],[[5,4]]]]},
    panorama_crescimento:{edicao,pareamento:3,escopo:[['rua',true,true,[1,3]],['rua',false,true,[2]],['trail',true,true,[4]]]},
    comparacoes:[],series:[]};
  const bands=['1–99','100–499','500–999','1.000–4.999','5.000+'];
  for(const [serie,denominador,labels] of [['distancias_detalhe',13,['5 km']],['porte_provas',1,bands],['porte_participacoes',10,bands]]) {
    data.series.push({id:serie,unidade:'percentual',valores:labels.map(rotulo=>({rotulo}))});
    labels.forEach((categoria,i)=>data.comparacoes.push({serie,categoria,atual:{denominador,valor:i?0:100,contagem:i?0:denominador}}));
  }
  return data;
}
test('Q02 · inclui rua, preserva cadastros zerados e discrimina o veto de ranking',()=>{
  const t=render(example()),rows=t.downloads['q02-rua-porte'];
  assert.equal(t.results[0].status,'ressalva');
  assert.equal(rows.length,4);
  assert.equal(rows[2][11],3);
  assert.equal(rows[3][13],'Sem chegada');
  assert.equal(t.results[1].status,'revisao');
  assert.equal(t.results[2].status,'revisao');
});
test('Q02 · marca inversão do ranking e não herda um CSV após mudança de edição',()=>{
  const d=example();
  d.panorama_crescimento.escopo[1][1]=true;
  const t=render(d);
  assert.equal(t.results[0].status,'revisao');
  delete t.downloads['q02-rua-porte'];
  d.territorio.edicao++;
  const stale=render(d);
  assert.ok(stale.results.every(r=>r.status==='revisao'));
  press('q02-rua-porte');
  assert.equal(Object.keys(t.downloads).length,0);
});
test('Q02 · duplicidade ou saldo de percursos incompatível não produz lista de elegibilidade',()=>{
  for (const change of [d=>d.panorama_crescimento.escopo[1][3].push(1),d=>d.territorio.comparador[1][2][0][1]++]) {
    const d=example(); change(d);
    const t=render(d);
    assert.equal(t.results[0].status,'revisao');
    assert.equal(Object.keys(t.downloads).length,0);
  }
});
for (const path of (process.env.ANUAL_PROVAS_JSON||'').split(',').filter(Boolean)) {
  const load=()=>JSON.parse(fs.readFileSync(path,'utf8'));
  test('Q02–Q04 · conferência da edição '+path.split('/').pop(),()=>{
    const d=load(),t=render(d),[q2,q3,q4]=t.results;
    const street=t.downloads['q02-rua-porte'],audit=t.downloads['q03-maratonas'],times=t.downloads['q04-tempos-faixas'];
    if (d.panorama_crescimento.escopo&&d.territorio.comparador) {
      assert.equal(q2.status,'ressalva');
      assert.equal(street.length-1,12046);
      const out=street.slice(1).filter(r=>r[11]);
      assert.equal(out.length,1);
      assert.equal(out[0][3],40615);
      assert.equal(out[0][11],1338);
      assert.equal(audit.slice(1).reduce((n,r)=>n+r[10],0),79561);
      assert.equal(audit.slice(1).filter(r=>r[12]).length,30);
      assert.equal(times.find(r=>r[2]===42)[17],80713);
    } else {
      assert.equal(q2.status,'revisao');
      assert.equal(street,undefined);
      assert.equal(audit[1][10],null);
    }
    assert.match(q3.summary,/79\.106.*79\.090/);
    assert.equal(audit.length-1,126);
    assert.equal(audit.slice(1).filter(r=>r[13]).length,1);
    assert.equal(audit.find(r=>r[4]===34529)[13],-16);
    assert.equal(audit.slice(1).reduce((n,r)=>n+r[14],0),79090);
    assert.equal(audit.slice(1).filter(r=>r[15]>0&&r[15]<=10).reduce((n,r)=>n+r[14],0),50743);
    assert.match(q4.summary,/79\.614.*80\.359/);
    assert.equal(times.length-1,83);
    assert.equal(times.find(r=>r[2]===42&&r[4]==='Branca')[5],'A partir de 4h00');
    assert.equal(times.find(r=>r[2]===5&&r[4]==='Preta')[5],'0h15 a menos de 0h17');
    const bad=load();
    bad.meta.maratonas.floripa.concluintes_operacionais++;
    bad.comparacoes.find(r=>r.serie==='cna_42k').atual.contagem++;
    const fail=render(bad);
    assert.match(fail.results[1].summary,/substituição/);
    assert.equal(fail.downloads['q03-maratonas'][1][14],'');
    assert.match(fail.results[2].summary,/cna_42k/);
    const changed=load();
    changed.meta.maratonas_revisao.casos[0].elegiveis++;
    changed.meta.maratonas.top10_concluintes++;
    assert.match(render(changed).results[1].summary,/triagem.*classificação/);
  });
}
