// Executar com node _codex/tests/estudo_meias_anual.test.cjs, sem conexão ao banco.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const window={EstudoData:require('../../estudos/leitor/dados.js'),MalhaBrasil:{states:[{uf:'SP',region:'Sudeste'}]},
  MunicipiosAnual:[[1,'SP','São Paulo']]};
const pages=new Map(),listeners={};
const panel={querySelector:()=>null};
const main={addEventListener:(event,fn)=>{listeners[event]=fn;},querySelector:()=>panel};
const document={getElementById:()=>main,createElement(){return {content:{children:[]}};}};
const path=require.resolve('../../estudo/anual/meias.js');
vm.runInNewContext(fs.readFileSync(path,'utf8'),{document,window},{filename:path});
function render(data) {
  pages.clear();
  window.MeiasAnual.render({getElementById:()=>({after(){}})},{data,section(id,chapter,title,text,body){
    assert.doesNotMatch(body,/\b(?:undefined|NaN|Infinity|null)\b/);
    assert.equal(chapter,id==='maratonas-meias'?'06':'03');
    pages.set(id,body);
    return '';
  }});
  return pages.size;
}
function change(hm,value) {
  listeners.change({target:{dataset:{hm},value}});
  assert.doesNotMatch(panel.innerHTML,/\b(?:undefined|NaN|Infinity|null)\b/);
  return panel.innerHTML;
}
function fixture(edicao=7,delta=10) {
  const corte='2026-12-16',pareamento=edicao-1;
  const linhas=[],perfis=[],provas=[],eventos=[],pares=[],auditoria=[];
  for (const [i,n] of [100+delta,100,100,100,100,100].entries()) {
    const a=i+1,b=i+11;
    pares.push({ids:[a,b],tipo:'rua',km:[['21.097',100,n]]});
    for (const [id,y,v] of [[a,2025,100],[b,2026,n]]) {
      const hasMar=i===0||(i===1&&y===2026);
      if (hasMar||i===4) auditoria.push({id_evento:id,ano:y,nome_evento:'Prova '+id,elegiveis:hasMar?42:0});
      // Seis situações. Maratona em ambos, em um, ausência de cadastro, 42 km
      // fora do ranking, maratona sem elegíveis e por fim independente.
      const raw=hasMar||i===3?42:0;
      const age=[v,0,0,0,0,0,0,0];
      const name=i===2?'<Prova sem cadastro>':'Prova '+id;
      eventos.push([id,y+'-01-01',name,0,1,v+raw,v,1]);
      linhas.push(['brasil',y,1,5,'F',...age]);
      perfis.push([id,v,v,0,age]);
      provas.push([id,0,0,v,raw,v,i===2?0:1,0,1,1]);
    }
  }
  return {meta:{corte,anual_r2:{pares_execucao:pareamento},maratonas_cadastro:{corte,auditoria}},
    anual_publicacao:{edicao},panorama_crescimento:{edicao,pareamento,pares},panorama_perfil:{edicao,corte,linhas,meias:{perfis,provas,consulta:corte}},
    territorio:{edicao,corte,locais:[['SP','Sao Paulo']],eventos},
    maratonas_panorama:{edicao,pares:[[1,11]],perfil:{floripa:{id_evento:11,total:41}}}};
}
assert.equal(render(fixture()),6);
assert.match(pages.get('meias-2'),/100,00%/);
assert.match(pages.get('maratonas-meias'),/42 → 41/);
assert.match(pages.get('meias-4'),/&lt;Prova sem cadastro&gt;/);
assert.match(change('scope','pares'),/São Paulo/);
assert.match(change('group','solo'),/1 → 1 prova/);
assert.match(change('group','open'),/3 → 3 provas/);
assert.match(change('group','once'),/1 → 1 prova/);
assert.match(change('group','mar'),/100 → 110/);
assert.match(change('rank','ganhos'),/5 pares/);
assert.equal(render(fixture(8,0)),6);
assert.match(pages.get('meias-4'),/Nenhum par/);
assert.equal(render(fixture(9,-5)),6);
assert.match(pages.get('meias-2'),/−5/);
for (const modify of [
  d=>d.panorama_perfil.edicao++,
  d=>d.meta.maratonas_cadastro.corte='2026-12-15',
  d=>d.panorama_perfil.meias.provas.pop(),
  d=>d.panorama_perfil.meias.perfis[0][4][1]++,
  d=>d.panorama_crescimento.pares[0].km[0][1]++,
  d=>d.maratonas_panorama.pares.pop(),
  d=>delete d.panorama_perfil.meias
]) {
  const data=fixture();modify(data);
  assert.equal(render(data),0);
}
console.log('Meias maratonas · interseções, filtros, saldos, ajuste oficial e consistência entre edições conferidos.');
