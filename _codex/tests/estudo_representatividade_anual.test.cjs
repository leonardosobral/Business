// Executar com node _codex/tests/estudo_representatividade_anual.test.cjs, sem conexão ao banco.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const window={EstudoData:require('../../estudos/leitor/dados.js'),MalhaBrasil:{states:[]},MunicipiosAnual:[]};
const document={getElementById:()=>null};
const path=require.resolve('../../estudo/anual/representatividade.js');
const source=fs.readFileSync(path,'utf8');
const marker='window.RepresentatividadeAnual=';
assert.ok(source.includes(marker),'Conferir a exportação de RepresentatividadeAnual.');
vm.runInNewContext(source.replace(marker,'window.test={split,between,stats,aggregate};'+marker),
  {document,window},{filename:path});
const {split,between,stats,aggregate}=window.test;

// O universo inclui os zeros. A média e a mediana usam só as provas com chegadas.
function checkStats(events,count,collected,active,total,avg,median) {
  const s=stats(events);
  assert.deepEqual([s.count,s.collected,s.active,s.total,s.avg,s.median],[count,collected,active,total,avg,median]);
}
const event=(n,collected=true)=>({n,collected});
checkStats([],0,0,0,0,null,null);
checkStats([event(0,false),event(0)],2,1,0,0,null,null);
checkStats([event(0),event(7)],2,2,1,7,7,7);
checkStats([event(8),event(0,false),event(100),event(2),event(0)],5,4,3,110,110/3,8);
checkStats([event(100),event(5),event(0),event(2),event(8)],5,5,4,115,28.75,6.5);

function parts(row,group,a,b,kept,added,lost) {
  assert.equal(typeof group==='string'?row.type:row.n,group);
  assert.deepEqual([row.a,row.b,row.kept,row.added,row.lost,row.delta],[a,b,kept,added,lost,b-a]);
  assert.equal(row.kept+row.added+row.lost,row.delta);
  return row;
}
// Classificar pelos percursos que entram e saem, inclusive quando o saldo tem outro sinal.
const synthetic=[
  parts(split([['5',12,15],['10',18,14]]),'same',30,29,-1,0,0),
  parts(split([['5',24,17],['10',0,6]]),'gain',24,23,-7,6,0),
  parts(split([['5',32,47],['10',6,0]]),'loss',38,47,15,0,-6),
  parts(split([['5',10,8],['10',8,0],['10.1',0,10]]),'both',18,18,-2,10,-8)
];
parts(aggregate(synthetic),4,110,117,5,16,-14);
parts(aggregate([]),0,0,0,0,0,0);

const pair=(ids,km)=>({ids,km,vinculo:true,completas:true,tipo:'rua'});
const curitiba=pair([27104,43657],[['5',2196,2263],['10',2795,2854],['21',5541,5864],['42',3040,0],['42.195',0,2799]]);
const vitoria=pair([27635,39414],[['5',1277,1848],['10',1316,1612],['21',2238,3194],['42',752,0],['42.19',0,821]]);
const indaial=pair([31522,43409],[['5',353,319],['21',125,0],['21.097',0,96]]);
const aracaju=pair([25481,39399],[['5',2136,3659],['10',1879,2652],['15',837,0],['21',2563,0],['21.1',0,5255],['42',1372,0],['42.2',0,1952]]);
const santaMaria=pair([34269,43072],[['5',1210,1091],['10',798,849],['21',855,1140],['42',160,214],['42.195',0,30]]);

function evidence() {
  const audit=new Map(),matches=new Map();
  for (const [p,a,b] of [[curitiba,3022,2763],[vitoria,744,809],[aracaju,1363,1923],[santaMaria,160,244]]) {
    matches.set(...p.ids);
    p.ids.forEach((id,i)=>audit.set(id,{id_evento:id,ano:2025+i,cadastrado:true,
      elegiveis:i?b:a,bloqueado:p===curitiba}));
  }
  const halves=new Map([
    [31522,353,0,125,0,125,1,0,1,1],[43409,319,0,96,0,96,1,0,1,1],
    [25481,2136,1879,2563,1372,2563,1,1,1,1],[39399,3659,2652,5255,1952,5255,1,1,1,1]
  ].map(row=>[row[0],row]));
  return {audit,matches,halves};
}
function verify(p,expected,refs=evidence()) {
  const units=Array.from(between(p,refs));
  assert.deepEqual(units.slice().sort((a,b)=>a-b),expected,p.ids.join('/'));
  return units;
}

// É a contagem do Panorama que se conserva, inclusive quando a auditoria tem menos elegíveis.
const decimal=[],equivalent=[];
for (const [p,units,a,b,first,second] of [
  [curitiba,[42],13572,13780,['both',449,2799,-3040],['same',208,0,0]],
  [vitoria,[42],5583,7475,['both',1823,821,-752],['same',1892,0,0]],
  [indaial,[21],478,415,['both',-34,96,-125],['same',-63,0,0]],
  [aracaju,[21,42],8787,13518,['both',2296,7207,-4772],['loss',5568,0,-837]]
]) {
  const original=structuredClone(p);
  decimal.push(parts(split(p.km),first[0],a,b,...first.slice(1)));
  equivalent.push(parts(split(p.km,verify(p,units)),second[0],a,b,...second.slice(1)));
  assert.deepEqual(p,original,'A leitura complementar deve preservar os rótulos decimais.');
}
parts(aggregate(decimal),4,28420,35188,4534,10923,-8689);
parts(aggregate(equivalent),4,28420,35188,7605,0,-837);

// Santa Maria registra simultaneamente 42 e 42,195 km em 2026.
parts(split(santaMaria.km,verify(santaMaria,[])),'gain',3023,3324,271,30,0);
for (const change of [{vinculo:false},{completas:false},{tipo:'trail'}]) verify({...aracaju,...change},[]);
for (const change of [
  r=>r.audit.delete(25481),r=>r.audit.get(39399).cadastrado=false,
  r=>r.audit.get(25481).elegiveis=0,r=>r.matches.set(25481,999)
]) {
  const refs=evidence();change(refs);verify(aracaju,[21],refs);
}
for (const change of [
  r=>r.halves.delete(39399),r=>r.halves.get(25481)[6]=0,r=>r.halves.get(39399)[8]=0,
  r=>r.halves.get(25481)[9]=0,r=>r.halves.get(39399)[5]--
]) {
  const refs=evidence();change(refs);verify(aracaju,[42],refs);
}
verify(pair(indaial.ids,[['21.0975',125,0],['21',0,96]]),[21]);
verify(pair(indaial.ids,[['21',125,0],['21.098',0,96]]),[]);
verify(pair(curitiba.ids,[['42',3040,0],['42.1',0,2799]]),[]);
verify(pair(curitiba.ids,[['42',3040,2799]]),[]);
verify(pair(curitiba.ids,[['42',3040,0],['5',0,2799]]),[]);
console.log('Representatividade · cobertura, medianas, saldos e equivalências de distância conferidos.');
