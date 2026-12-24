const assert=require('node:assert/strict');
const window={};
require('node:vm').runInNewContext(require('node:fs').readFileSync(require.resolve('../../estudo/anual/idades.js'),'utf8'),{window});
const A=require('../../estudos/leitor/dados.js');
function render({badCount=false,badRate=false,missing=false}={}){
  const sample={
    idades_geral:[['Até 19','20–29','30–39','40–49','50–59','60–69','70+'],[0,10000,30000,30000,10000,5000,0]],
    qualidade_idades_geral:[['Nascimento plausível','Faixa da categoria','Faixa ampla','Sem idade informada','Faixa inválida'],[30000,55000,6000,8999,1]],
    cobertura_idades_geral:[['Faixas de 5 anos','Faixas de 10 anos'],[70000,85000]]
  };
  if(badCount)sample.idades_geral[1][0]=1;
  if(missing)sample.idades_geral[0].pop();
  const get=id=>({id,decimals:2,values:sample[id][0].map((label,i)=>{
    const count=sample[id][1][i];
    return {label,count,denominator:100000,value:badRate?0:count/1000};
  }).reverse()});
  const rendered=[];
  const html=window.EstudoIdadesAnual.render({data:{meta:{idades_anual:{corte:'2026-12-16'}}},
    state:{age:'geral'},get,card:(title,caption,s)=>{rendered.push(s);return title;},bars:()=>'',section:(id,num,title,description,pages)=>pages,
    note:x=>x,segments:()=>'',genderOptions:[['geral','Todos']],fmt:A.format,esc:A.escape});
  return {html,rendered};
}
const {html,rendered}=render();
assert.equal(html.length,2);
assert.equal(rendered.length,3);
assert.match(html[0].content,/85%/);
assert.match(html[1].description,/15\.000/);
assert.equal(rendered[0].values[0].label,'Até 19');
assert.equal(rendered[0].values.length,7);
assert.equal(rendered[2].decimals,4);
assert.equal(A.format(rendered[2].values[4].value,'percentual',rendered[2].decimals),'0,001%');
for(const key of ['badCount','badRate','missing']){
  const invalid=render({[key]:true});
  assert.equal(invalid.rendered.length,0);
  assert.match(invalid.html,/conferência/);
}
console.log('ESTUDO_IDADES_ANUAL_PASS');
