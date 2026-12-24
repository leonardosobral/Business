const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const window={EstudoData:require('../../estudos/leitor/dados.js')};
const file=require.resolve('../../estudo/anual/visuais.js');
vm.runInNewContext(fs.readFileSync(file,'utf8'),{window},{filename:file});
const {balance,monthly,months}=window.VisuaisAnual;

test('A cascata acumula as parcelas e desenha o saldo a partir de zero',()=>{
  const html=balance([['Alta',60],['Queda',-80]],-20,String);
  assert.match(html,/--zero:25%/);
  assert.match(html,/--base:25%;--size:75%;--level:100%/);
  assert.match(html,/--base:0%;--size:100%;--level:0%/);
  assert.match(html,/--base:0%;--size:25%;--level:0%/);
  assert.match(html,/Saldo<strong>-20<\/strong>/);
});

test('Saldos nulos, negativos ou fracionários conservam os valores dos rótulos',()=>{
  const zero=balance([['A',0],['B',0]],0,String);
  assert.doesNotMatch(zero,/Infinity|NaN/);
  assert.match(zero,/--zero:50%/);
  const html=balance([['<B>',-.5],['A',.5]],0,n=>n.toFixed(2),'Variação conjunta');
  assert.match(html,/&lt;B&gt;<strong>-0.50/);
  assert.match(html,/Variação conjunta<strong>0.00/);
  assert.match(html,/--zero:100%/);
});

test('Calendário usa a mesma escala nos dois anos e marca os segmentos parciais',()=>{
  const html=monthly([{before:0,now:10},{before:5,now:20,partial:true}]);
  assert.match(html,/x1="25" x2="75" y1="100" y2="75"/);
  assert.match(html,/x1="25" x2="75" y1="50" y2="0"/);
  assert.equal(html.match(/stroke-dasharray/g).length,2);
  assert.equal(html.match(/<i class=/g).length,4);
});

test('Um mês ou um ano sem chegadas mantém os valores acessíveis',()=>{
  const single=months(['Jan'],[0],[0],true,String);
  assert.doesNotMatch(single,/<line|NaN|Infinity/);
  assert.match(single,/Jan\* · 2025 0 · 2026 0/);
  const full=months(['Jan','Fev'],[0,0],[0,2],false,String);
  assert.doesNotMatch(full,/stroke-dasharray|NaN|Infinity/);
  assert.match(full,/Fev · 2025 0 · 2026 2/);
});
