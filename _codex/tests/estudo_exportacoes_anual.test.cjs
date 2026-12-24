// node --test _codex/tests/estudo_exportacoes_anual.test.cjs
const assert=require('node:assert/strict');
const test=require('node:test');
const {dictionary,csv,fileRows,scan,matches,printConfig,plot}=require('../../estudo/anual/exportacoes.js');

const data={meta:{corte:'2026-12-16'},anual_publicacao:{edicao:733,recente:800},
  series:[{id:'mix',ressalva:'Duas unidades por ano.'},{id:'vazio',unidade:'provas',ressalva:'Sem dados.'}]};
const dict=dictionary(data,[
  {series:'mix',label:'A',unit:'percentual',value:0,baseLabel:'Conclusões',provenance:'Coleta 1'},
  {series:'mix',label:'B',unit:'participacoes',value:null,baseLabel:'Conclusões',provenance:'Coleta 2'}
]);

test('dicionário mantém indicadores sem valor e unidades mistas, sem confundir zero e ausência',()=>{
  assert.equal(dict.length,2);
  assert.deepEqual(dict[0],['mix','Duas unidades por ano.','percentual · participacoes',2,1,'Conclusões','Coleta 1 · Coleta 2','A · B']);
  assert.deepEqual(dict[1],['vazio','Sem dados.','provas',0,0,'','','']);
  assert.equal(fileRows('dicionario',{data,dict}).length,3);
});

test('resumo em CSV preserva corte, referência do quadro, método e edição consultada',()=>{
  const conclusions=[{titulo:'Teste "nome"',valor:'+35,4%',base:'1.000 chegadas',limite:'Com coleta',periodo:'Ambos',confianca:'Comparável',alvo:'panorama'}];
  const rows=fileRows('resumo',{data,conclusions});
  assert.deepEqual(rows[1],[733,'2026-12-16','Teste "nome"','+35,4%','1.000 chegadas','Com coleta','Ambos','Comparável','panorama']);
  const text=csv(rows);
  assert.equal(text.charCodeAt(0),0xfeff);
  assert.match(text,/"Teste ""nome"""/);
  assert.match(text,/"'\+35,4%"/);
  assert.doesNotMatch(text,/800/);
  assert.match(csv([[' =1+1','@nome',-3]]),/"' =1\+1";"'@nome";"-3"/);
});

function inventory() {
  const button=(dataset,textContent,disabled=false)=>({tagName:'BUTTON',dataset,textContent,disabled,getAttribute(){},closest(){}});
  const canvas={tagName:'CANVAS',dataset:{chartRendered:'true'},getAttribute(){},closest(){return {querySelector:()=>({textContent:'Mulheres por idade'})};}};
  const controls=[
    ...['pcSave','pgCsv','export','rpFile','cpCsv','omCsv','hxCsv','puCsv','bhCsv','wmSave','dxCsv','hmSave',
      'ttFile','mkFile','ccSave','idSave','prSave','mpFile','cf16Csv'].map(k=>button({[k]:'lista'},'Seleção em CSV',k==='rpFile')),
    button({cf16Png:''},'Gráfico em PNG ↓'),button({cf16Swap:''},'Inverter'),button({index:''},'Sumário'),canvas
  ];
  const page={id:'historico',dataset:{topic:'panorama'},querySelector:name=>name==='h2'?{textContent:'Evolução por município'}:{firstChild:{textContent:'01  /  Panorama'}},
    querySelectorAll:selector=>selector.startsWith('button,')?controls:[{tagName:'SELECT',getAttribute:()=>'UF',selectedOptions:[{textContent:'São Paulo'}]}]};
  return scan({querySelectorAll:name=>{assert.match(name,/:not\(#exportacoes\)/);return [page];}});
}
test('inventário inclui complementos, séries, gráficos e ações locais sem incluir navegação nem a própria central',()=>{
  const items=inventory();
  assert.equal(items.filter(i=>i.format==='csv').length,19);
  assert.equal(items.filter(i=>i.format==='png').length,2);
  assert.equal(items.filter(i=>i.kind==='Gráfico').length,2);
  assert.equal(items.at(-1).label,'Mulheres por idade');
  assert.equal(items[0].topic,'Panorama');
  assert.equal(items[0].filters,'UF · São Paulo');
  const rows=fileRows('inventario',{data,items});
  assert.equal(rows.length,items.length+1);
  assert.ok(rows[4].includes('Não'));
  assert.ok(rows[1].includes('#historico'));
});
test('busca ignora acentos e combina tema, formato e tipo',()=>{
  const items=inventory();
  assert.equal(items.filter(item=>matches(item,{busca:'sao paulo',formato:'png',tema:'Panorama',classe:'Gráfico'})).length,2);
  assert.equal(items.filter(item=>matches(item,{busca:'municipio',formato:'csv',classe:'Complemento'})).length,18);
  assert.equal(items.filter(item=>matches(item,{tema:'Geografia'})).length,0);
});

test('PNG redesenha o gráfico fora da tela e libera a cópia mesmo se o desenho falhar',()=>{
  const callback=()=>123;
  const config={type:'bar',data:{datasets:[{label:'Total',data:[2,4],backgroundColor:['red','blue']}],labels:['A','B']},
    plugins:[{id:'studyLabels'}],options:{responsive:true,indexAxis:'y',scales:{x:{ticks:{callback}}}}};
  const copy=printConfig({config});
  assert.equal(copy.options.plugins.legend.display,true);
  assert.equal(copy.options.devicePixelRatio,2);
  assert.equal(copy.options.scales.x.ticks.callback,callback);
  copy.data.datasets[0].data[0]=888;
  assert.equal(config.data.datasets[0].data[0],2);
  const item={title:'Título',label:'Chegadas',subtitle:'Brasil',topic:'Panorama',id:'panorama',el:{}};
  const labels=[];
  let disposed=0,fail=false;
  class Chart {
    static getChart(el) {if(el===item.el) return {config};}
    constructor(canvas,settings) {
      assert.equal(settings.options.responsive,false);
      canvas.width*=settings.options.devicePixelRatio;
      canvas.height*=settings.options.devicePixelRatio;
    }
    destroy(){disposed++;}
  }
  const createCanvas=()=>({getContext:()=>({fillText:text=>labels.push(text),fillRect(){},drawImage(){if(fail)throw Error('Falha ao desenhar');}})});
  const create=()=>plot(item,{edition:733,cut:'2026-12-16'},Chart,createCanvas);
  const image=create();
  assert.equal(image.width,2560);
  assert.ok(image.height>1440);
  assert.ok(labels.some(t=>t.includes('733')&&t.includes('16/12/2026')));
  assert.equal(disposed,1);
  fail=true;
  assert.throws(create,/Falha/);
  assert.equal(disposed,2);
  assert.equal(config.options.responsive,true);
});

