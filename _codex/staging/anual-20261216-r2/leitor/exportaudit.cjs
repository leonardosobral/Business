const fs=require('fs');
const path=require('path');
const assert=require('assert/strict');
const A=require(path.resolve(__dirname,'../../../../estudos/leitor/dados.js'));
const a=JSON.parse(fs.readFileSync(path.resolve(__dirname,process.argv[2]||'../candidate.json'),'utf8'));
const all=A.exportAll(a,'atual');
const list=(msg,items)=>console.log(msg,items.length,[...new Set(items.map(r=>r.series))].slice(0,9));
list('missing',all.filter(r=>r.value==null));
list('no source',all.filter(r=>r.value!=null&&!r.provenance));
const bad=/\b(?:30\/09|26\/09|2026-09-(26|30)|q3|jan[–-]set|janeiro (?:a|até) setembro|setembro parcial|janeiro a agosto|três trimestres|piloto|inativos?|undefined|NaN)\b/i;
const stale=all.filter(row=>bad.test(JSON.stringify(row)));
list('dates',stale);
for (const r of stale.slice(0,2))console.log(JSON.stringify(r).match(/.{0,60}(?:30\/09|26\/09|2026-09-(?:26|30)|q3|jan[–-]set|janeiro a setembro|setembro parcial|janeiro a agosto|três trimestres|piloto|inativos?|undefined|NaN).{0,90}/i)?.[0]);
const seen=new Set,twice=[];
for(const r of all){
 const key=r.series+'|'+r.label;
 if(seen.has(key))twice.push(r);
 seen.add(key);
}
list('duplicate labels',twice);
list('bad numeric',all.filter(r=>typeof r.value==='number'&& !Number.isFinite(r.value)));
const unsummed=all.filter(r=>r.unit==='percentual'&&r.denominator>0&&r.count!=null&&r.value!=null&&Math.abs(r.count*100/r.denominator-r.value)>.05);
list('percentages',unsummed);
for(const r of unsummed.slice(0,4))console.log(r.series,r.label,r.count,r.denominator,r.value);
console.log('highlights',A.highlights(a,'atual').map(v=>[v.label,v.display]));
console.log('rows',all.length,'series',a.series.length,'unique',new Set(a.series.map(x=>x.id)).size);
console.log('NYRR',all.find(r=>r.series==='maratonas_destaques'&&r.label==='New York')?.value);
const ages=all.filter(r=>r.series==='idades_geral');
console.log('age',ages.reduce((n,x)=>n+x.count,0),ages[0]?.denominator);
const pair=a.meta.anual_r2.pares;
for(const y of [2025,2026]){
 function sum(k,arr=a.comparativo.mensais){return arr.reduce((n,x)=>n+Number(x[k+'_'+y]),0);}
 for(const [k,key] of [['cadastradas','cadastradas'],['coletadas','com_coleta'],['resultados','participacoes']]){
  const m=k==='resultados'?undefined:a.comparativo.provas.mensais;
  console.log(k,y,sum(k,m),pair.calendario[y][key]);
  if(!process.argv[2])assert.equal(sum(k,m),pair.calendario[y][key]);
 }
}
