// node --test _codex/tests/estudo_confronto_anual.test.cjs
const assert=require('node:assert/strict');
const test=require('node:test');
const fs=require('node:fs');
const vm=require('node:vm');
const {prepare,initial,parse,nextSelection,compare,body,csv,paint}=require('../../estudo/anual/confronto.js');

const states=[{uf:'SP',name:'São Paulo'},{uf:'RJ',name:'Rio de Janeiro'}];
const cities=[
  [3550308,'SP','São Paulo',100000],
  [3548500,'SP','Santos',50000],
  [3304557,'RJ','Rio de Janeiro',200000],
  [3303302,'RJ','Niterói',30000],
  [3300100,'RJ','Angra dos Reis',20000]
];
function sample(edicao=800,extra=0) {
  const corte='2026-12-16';
  const locais=[['SP','sao paulo'],['SP','Santos'],['RJ','Rio de Janeiro'],['RJ','Niteroi'],['','Sem identificação']];
  const eventos=[
    [1,'2025-05-10','Prova A',0,1,800,400,1],
    [2,'2025-06-04','Prova B',2,1,1000,400,1],
    [3,'2026-05-09','Prova A',0,1,1000+extra,600,1],
    [4,'2026-06-03','Prova B',2,1,5000,2000,1],
    [5,'2026-01-05','Prova C',1,0,0,0,1],
    [6,'2026-01-06','Prova D',3,1,0,0,1],
    [7,'2026-03-04','Prova E',4,1,20,0,0]
  ];
  const row=(year,size,bin,sex,known,missing=0)=>['brasil',year,size,bin,sex,known,0,0,0,0,0,0,missing];
  const linhas=[
    row(2025,2,1,'F',400),row(2025,2,1,'M',400),
    row(2025,3,3,'F',400),row(2025,3,3,'M',600),
    row(2026,3,1,'F',600),row(2026,3,1,'M',300+extra,100),
    row(2026,4,3,'F',2000),row(2026,4,3,'M',2000),row(2026,4,3,'X',1000),
    row(2026,0,10,'M',20),
    ['pares',2026,2,1,'F',600,0,0,0,0,0,0,0],
    ['controle',2026,2,1,'F',600,0,0,0,0,0,0,0]
  ];
  return {meta:{corte},anual_publicacao:{edicao,recente:801,estado:'arquivo'},
    territorio:{edicao,corte,locais,eventos},panorama_crescimento:{edicao},panorama_perfil:{edicao,corte,linhas}};
}
const build=(data=sample())=>prepare(data,states,cities);
const view=(token,model=build())=>compare(model,parse(model,token));
const metric=(v,label,i=1)=>v.sets[i].rows.find(r=>r.label===label);

test('mesma edição e mesmo corte, sem somar universos do pareamento',()=>{
  const model=build();
  assert.equal(model.edition,800);
  assert.equal(model.period,'01/01 a 16/12 de 2025 e 2026');
  assert.deepEqual(model.roads,[1800,6000]);
  assert.deepEqual(model.national.years.map(y=>y.n),[1800,6020]);
  for (const edit of [
    d=>d.anual_publicacao.edicao++,
    d=>d.territorio.corte='2026-12-15',
    d=>d.panorama_perfil.edicao++,
    d=>d.panorama_perfil.linhas.shift(),
    d=>d.territorio.eventos[4][1]='2026-12-17',
    d=>d.meta.anual_r2={pares:{calendario:{2026:{participacoes:100}}}}
  ]) {
    const data=sample();
    edit(data);
    assert.equal(build(data),null);
  }
});

test('UF e município usam a mesma sede, a cobertura de coleta e as populações corretas',()=>{
  const uf=view('uf.SP.RJ');
  assert.deepEqual(metric(uf,'Chegadas').values,[1000,5000]);
  assert.equal(metric(uf,'Chegadas').delta,4000);
  assert.equal(metric(uf,'Variação anual').delta,375);
  assert.equal(metric(uf,'Variação anual').deltaUnit,'p.p.');
  assert.deepEqual(metric(uf,'Participação feminina').values,[60,40]);
  assert.equal(metric(uf,'Participação feminina').delta,-20);
  assert.deepEqual(metric(uf,'Cobertura de coleta').values,[50,100]);
  assert.deepEqual(metric(uf,'População de referência').values,[150000,250000]);
  const city=view('cidade.3550308.3304557');
  assert.deepEqual(metric(city,'Cobertura de coleta').values,[100,100]);
  assert.deepEqual(metric(city,'Chegadas por 100 mil habitantes').values,[1000,2500]);
  assert.equal(metric(city,'Participação na base nacional').values[0],1000/6020*100);
  assert.equal(view('uf.RJ.SP').sets[1].rows[0].delta,-4000);
});

test('mudança de porte, limites inclusivos, km inteiros e cobertura de idade',()=>{
  const porte=view('porte.1000.5000');
  assert.deepEqual(metric(porte,'Chegadas',0).values,[1000,null]);
  assert.deepEqual(metric(porte,'Chegadas').values,[1000,5000]);
  assert.deepEqual(metric(porte,'Variação anual').values,[0,null]);
  assert.equal(metric(porte,'Variação anual').delta,null);
  assert.deepEqual(metric(porte,'Mediana por prova').values,[1000,5000]);
  assert.deepEqual(metric(porte,'Cobertura de faixa etária').values,[90,100]);
  const km=view('km.5.10');
  assert.equal(km.sets[1].base,6000);
  assert.deepEqual(metric(km,'Chegadas').values,[1000,5000]);
  assert.deepEqual(metric(km,'Variação anual').values,[25,400]);
  assert.deepEqual(metric(km,'Participação feminina').values,[60,40]);
  assert.equal(metric(km,'Provas cadastradas'),undefined);
});

test('separa falta de cadastro, ausência de coleta, coleta sem chegadas e km sem base',()=>{
  const model=build();
  const both=view('cidade.3548500.3303302',model);
  assert.deepEqual(both.sets[1].status,['Sem coleta','Sem chegadas registradas']);
  assert.deepEqual(metric(both,'Cobertura de coleta').values,[0,100]);
  assert.equal(metric(both,'Chegadas').delta,null);
  const none=view('cidade.3300100.3304557',model);
  assert.equal(none.sets[1].status[0],'Sem prova cadastrada');
  assert.equal(metric(none,'Cobertura de coleta').values[0],null);
  const missing=view('km.21.42',model);
  for (const x of [none,both,missing]) {
    assert.equal(metric(x,'Variação anual').delta,null);
    const html=body(model,x);
    assert.match(html,/Sem base para calcular/);
    assert.doesNotMatch(html,/NaN|Infinity|undefined|−100,0%/);
  }
});

test('aceita apenas códigos de catálogo distintos e preserva a ordem de A e B',()=>{
  const m=build();
  for (const token of ['uf.SP.SP','uf.ZZ.RJ','uf.SP.RJ.fim','cidade.Santos.3304557','cidade.3550308.1111111',
    'porte.10.1000','km.5.8','__proto__.SP.RJ','uf.SP.<img>','km.05.10',undefined]) assert.equal(parse(m,token),null);
  assert.deepEqual(nextSelection(m,initial(m),'a','RJ'),{mode:'uf',a:'RJ',b:'SP'});
  const city=nextSelection(m,initial(m),'modo','cidade');
  assert.deepEqual(nextSelection(m,city,'ufa','RJ'),{mode:'cidade',a:'3300100',b:'3304557'});
  const km=nextSelection(m,city,'modo','km');
  assert.deepEqual(km,parse(m,'km.5.10'));
  assert.deepEqual(nextSelection(m,km,'swap'),parse(m,'km.10.5'));
  assert.deepEqual(nextSelection(m,km,'reset'),initial(m));
});

test('CSV e gráfico de alta resolução reproduzem o corte e os números selecionados',()=>{
  const v=view('km.5.10');
  const text=csv(v);
  assert.match(text,/800;"2026-12-16"/);
  assert.match(text,/"Variação anual";"%";25;400;375;"p.p."/);
  assert.match(text,/"Chegadas de rua com distância positiva no Brasil";6000/);
  assert.doesNotMatch(text,/Prova A|Prova B|NaN|Infinity/);
  const labels=[];
  const canvas={getContext:()=>({fillText:t=>labels.push(t),fillRect(){}})};
  paint(canvas,v);
  assert.equal(canvas.width,2560);
  assert.equal(canvas.height,1440);
  assert.ok(labels.includes('1.000'));
  assert.ok(labels.includes('5.000'));
  assert.ok(labels.some(t=>t.includes('Edição 800') && t.includes('16/12')));
  const tampered=view('uf.SP.RJ');
  tampered.groups[0].name='=1+1<img>';
  assert.match(csv(tampered),/"'=1\+1<img>"/);
  assert.doesNotMatch(body(build(),tampered),/<img>/);
});

test('integração da página, filtros compartilháveis e atualização ao carregar a edição seguinte',()=>{
  const window={MalhaBrasil:{states},MunicipiosAnual:cities};
  let html='',title='',area={querySelector(){return null;}};
  const main={addEventListener(){},querySelector(){return area;}};
  const document={getElementById:()=>main,createElement:()=>({content:{firstElementChild:{classList:{add(){}},dataset:{}}}})};
  vm.runInNewContext(fs.readFileSync(require.resolve('../../estudo/anual/confronto.js'),'utf8'),{window,document});
  const api=window.ConfrontoAnual;
  const root={append(){}};
  const section=(id,num,t,lead,content)=>{
    assert.deepEqual([id,num,lead],['confronto','00','']);
    title=t;html=content;return content;
  };
  api.render(root,{data:sample(),section});
  assert.equal(title,'Comparar lado a lado');
  assert.match(html,/data-cf16-csv/);
  assert.match(html,/data-cf16-png/);
  assert.equal(api.selection(),'uf.SP.RJ');
  assert.ok(api.restore('km.5.10'));
  assert.match(area.innerHTML,/A · 5 km/);
  assert.equal(api.restore('km.5.5'),false);
  api.render(root,{data:sample(801,23),section});
  assert.equal(api.selection(),'km.5.10');
  assert.match(html,/Edição 801/);
  assert.match(html,/1\.023/);
  api.reset();
  assert.equal(api.selection(),'uf.SP.RJ');
});

