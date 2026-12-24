const {test}=require('node:test');
const assert=require('node:assert/strict');
const {routes,address,encode,decode,difference}=require('../../estudo/anual/guia.js');

test('Seis roteiros com destinos identificáveis por âncora',()=>{
  assert.deepEqual(Object.keys(routes),['organizador','marca','patrocinador','prefeitura','assessoria','imprensa']);
  for (const [,question,list] of Object.values(routes)) {
    assert.match(question,/\?$/);
    assert.ok(list.length>=5);
    assert.equal(list.length,new Set(list).size);
    assert.ok(list.every(id=>/^[a-z][a-z0-9-]*$/.test(id)));
  }
});
test('Endereço gerado inclui apenas a seleção permitida e diferencia a referência fixa',()=>{
  const url='https://pessoa:senha@example.com/estudo/anual/?ano=2025&token=privado&edicao=777&pacote=8#perfil';
  const end='https://example.com/estudo/anual/?ano=2026';
  const opts={local:'MG',rota:'marca',confronto:'uf.RJ.MG',q:'busca',nome:'privado'};
  assert.equal(address(url,null,'geografia-7',opts),end+'&local=MG&rota=marca&confronto=uf.RJ.MG#geografia-7');
  assert.equal(address(url,{edicao:800,pacote:11},'resumo'),end+'&edicao=800&pacote=11#resumo');
  assert.equal(address(url,null,'#login=nome',{local:'XX',rota:'constructor',confronto:'livre',selecao:'?token=1'}),end);
});
test('Seletores aceitam acentos e rejeitam carga adulterada ou extensa',()=>{
  const fields=[['meias-3','hm.city','São José · SC'],['meias-3','hm.uf','SC']];
  const token=encode(fields);
  assert.match(token,/^[A-Za-z0-9_-]+$/);
  assert.deepEqual(decode(token),fields);
  for(const v of ['','false','*',encode([['x',{}]]),encode([['a','b','c'.repeat(181)]]),'a'.repeat(1401)])
    assert.deepEqual(decode(v),[]);
});
test('Catálogo diferencia mudanças em volume, mapa, revisão e cobertura',()=>{
  const a={base:{participacoes:6814468,com_coleta:7969},pares:991,edicao:733,mapa:729,idade:670};
  const b={...a,edicao:798,base:{...a.base,participacoes:6813461},mapa:791,idade:784,correcao:1007};
  const c={...b,edicao:800,pares:1611,mapa:799};
  assert.match(difference(a),/Primeira edição/);
  assert.match(difference(b,a),/Chegadas −1\.007.*R09.*Idades 670 → 784/);
  assert.match(difference(c,b),/Pares \+620.*Pareamento 791 → 799/);
  assert.doesNotMatch(difference(c,b),/Chegadas/);
  assert.match(difference({...c,base:{...c.base,com_coleta:7972}},c),/Com coleta \+3/);
});
