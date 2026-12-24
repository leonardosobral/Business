const {readFileSync:read,writeFileSync:write}=require('fs');
const {runInNewContext}=require('node:vm');
const {resolve}=require('path');
const assert=require('assert/strict');
const B=resolve(__dirname,'../../../..');
const W=resolve(__dirname,'..');
function parse(name){return JSON.parse(read(resolve(W,name),'utf8'));}
function exercise(payload,{draft=true,legacy=false}={}){
  const map={},event={};const stub=key=>map[key]??={id:key,matches(){return false},classList:{add(){}},setAttribute(){},remove(){},querySelectorAll(){return []},append(){},focus(){}};
  const body={dataset:{annualDraft:draft?'true':'false',endpoint:'dados.cfm'}};
  const document={body,addEventListener:(name,fn)=>event[name]=fn,getElementById:stub,querySelector:stub,querySelectorAll(){return []}};
  const window={addEventListener(){}};
  const context={document,window,console,fetch:async()=>({ok:true,json:async()=>payload}),URL,location:{href:'https://example.invalid/?ano=2026',hash:''}};
  for(const asset of ['dados.js','graficos.js','parcial.js','idades.js','estudo.js']){
    const f=legacy&&!['dados.js','graficos.js'].includes(asset)?__dirname+'/'+asset:B+'/'+(asset==='idades.js'?'estudo/anual/':'estudos/leitor/')+asset;
    let js=read(f,'utf8').replace('catch(error){\n      data=null;','catch(error){console.error(error);throw error;\n      data=null;');
    if(asset==='graficos.js')js=js.replace('    pending.forEach(({id,spec})=>{','    return;pending.forEach(({id,spec})=>{');
    runInNewContext(js,context,{filename:f});
  }
  return new Promise(done=>setImmediate(()=>{
    const html=map.content.innerHTML;
    assert.match(html,/id="panorama"/);
    for(const control of ['age','generation','performance']){
      event.click({target:{closest:()=>({dataset:{control,value:'F'}})}});
      event.click({target:{closest:()=>({dataset:{control,value:'M'}})}});
    }
    event.change({target:{id:'region',value:'Norte'}});
    const rows=window.EstudoData.exportAll(payload,'atual');
    done({html,rows,map});
  }));
}
const q3=parse('../fechamento-q3-20261109/comparativo-profissional/after-payload.json');
const annual=parse('annual.json');
function fixture(){
  const a=structuredClone(annual),p=parse('pares.json');
  const cutoff=p.corte;
  a.meta.anual_r2={corte:cutoff,pares:p,pares_execucao:999};
  a.meta.ultima_data_evento=p.calendario[2026].ultima_prova;
  a.meta.corte=cutoff;
  a.meta.edicao_trabalho.temas=[];
  delete a.meta.escopo_trimestres;
  Object.assign(a.comparativo.meses_completos,{resultados_2025:p.totais[2025],resultados_2026:p.totais[2026]});
  Object.assign(a.comparativo.provas.meses_completos,{cadastradas_2025:p.calendario[2025].cadastradas,cadastradas_2026:p.calendario[2026].cadastradas});
  a.series.push(...q3.series.filter(s=>s.id.startsWith('comparativo_pareadas')));
  for(const r of q3.comparacoes.filter(c=>c.serie.startsWith('comparativo_pareadas'))){
    r.atual.valor=({'2025':p.coorte_pareada.concluintes_2025,'2026':p.coorte_pareada.concluintes_2026,'2026 / 2025':p.coorte_pareada.variacao_pct,'Pares de edições':p.coorte_pareada.pares})[r.categoria];
    a.comparacoes.push(r);
  }
  return a;
}
(async()=>{
  const old=await exercise(annual,{legacy:true});
  const current=await exercise(annual);
  const oldQ=await exercise(q3,{draft:false,legacy:true});
  const currentQ=await exercise(q3,{draft:false});
  for (const [a,b] of [[old,current],[oldQ,currentQ]]){
    console.log('historical',a.html.length,b.html.length,a.rows.length,b.rows.length);
    assert.equal(a.rows.length,b.rows.length);
    assert.equal((a.html.match(/<canvas /g)||[]).length,(b.html.match(/<canvas /g)||[]).length);
    assert.equal((a.html.match(/<section /g)||[]).length,(b.html.match(/<section /g)||[]).length);
    assert.ok(a.html===b.html,'Saída histórica divergente');
    if(a.html!==b.html){
      const index=[...a.html].findIndex((x,i)=>a.html[i]!==b.html[i]);
      console.log('first change',a.html.slice(index-30,index+100),b.html.slice(index-30,index+100));
    }
  }
  const candidate=process.argv[2]?parse(process.argv[2]):fixture();
  if(!process.argv[2])write(resolve(__dirname,'fixture.json'),JSON.stringify(candidate));
  const {html,rows,map}=await exercise(candidate);
  const plain=html.replace(/<details[^>]*>[\s\S]*?<\/details>/g,'').replace(/<[^>]*>/g,' ').replace(/ +/g,' ');
  console.log('r2',html.length,rows.length);
  console.log('r2 date conflicts',plain.match(/.{0,70}(?:30\/09|26\/09|09-30|Q3|janeiro a setembro|Jan–Set|Jan–Ago|fora do (?:corte|total)|setembro parcial|O terceiro trimestre|inativ|\bundefined\b|\bNaN\b).{0,100}/gi)?.slice(0,10));
  console.log('missing',plain.match(/.{0,45}\?\?.{0,65}/g)?.slice(0,10));
  assert.match(html,/\+1,28%/);assert.match(html,/982 pares/);assert.match(html,/710<\/td>/);
  assert.match(map['source-description'].textContent,/16\/12\/2026/);
  const broken=structuredClone(candidate);broken.meta.anual_r2.pares.coorte_pareada.pares++;
  const degraded=await exercise(broken);assert.match(degraded.html,/class="paired-unavailable"/);
  assert.doesNotMatch(degraded.html,/982 pares/);
  console.log('R2 VM pass');
})();
