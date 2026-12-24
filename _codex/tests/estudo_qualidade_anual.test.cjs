// ANUAL_QUALIDADE_JSON pode indicar respostas locais do leitor separadas por vírgula.
const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const {coverage,closing,confidence}=require('../../estudo/anual/qualidade.js');
const ufs='AC AL AM AP BA CE DF ES GO MA MG MS MT PA PB PE PI PR RJ RN RO RR RS SC SE SP TO'.split(' ');
function fixture(day=16) {
  const corte='2026-12-'+day,whole=day===31;
  const pares={corte,referencia:'2025-12-'+day,calendario:{},totais:{}};
  const meta={corte,anual_r2:{corte,pares,pares_execucao:10},parcial:!whole,periodo_inicio:'2026-01-01',
    periodo_fim_exclusivo:whole?'2027-01-01':'2026-12-'+(day+1),idades_anual:{corte},maratonas:{corte},maratonas_cadastro:{corte},
    mapeamento:{corte,execucao:18},edicao_trabalho:{periodo_alvo_inicio:'2026-01-01',periodo_alvo_fim:'2026-12-31'}};
  meta.inscricoes=meta.inscricoes_geral={inicio:meta.periodo_inicio,fim:corte};
  const list=()=>Array.from({length:12},(_,i)=>({mes:i+1,parcial:!whole&&i===11}));
  const comparativo={mensais:list(),provas:{mensais:list(),meses_completos:{}},meses_completos:{}};
  const linhas=[],comparacoes=[],events=[];
  const add=(serie,categoria,contagem,denominador,valor)=>comparacoes.push({serie,categoria,atual:{contagem,denominador,valor}});
  for(const y of [2025,2026]){
    const ultima_prova=y+'-12-01';
    pares.calendario[y]={com_coleta:3,cadastradas:7,com_concluintes:2,participacoes:6,ultima_prova};
    pares.totais[y]=6;
    for(const [i,n] of [2,0,0,0,0,4,0].entries()){
      events.push({id:10*y+i,ano:y,data:ultima_prova,uf:i===5?'':'RJ',coleta:[0,1,5].includes(i),n});
    }
    for(const item of [...comparativo.provas.mensais,comparativo.provas.meses_completos]) {
      for(const [k,n] of Object.entries({cadastradas:7,coletadas:3,elegiveis:2}))
        item[k+'_'+y]=item.mes&&item.mes!==12?0:n;
    }
    for(const item of [...comparativo.mensais,comparativo.meses_completos])
      item['resultados_'+y]=item.mes&&item.mes!==12?0:6;
    for(const [name,n] of [['eventos_cadastrados',7],['eventos_coletados',3],['eventos_concluintes',2],['cobertura_cadastral',3]])
      add('coleta_'+name,y+' · até '+day+'/12 · Todas as modalidades',n,7,name==='cobertura_cadastral'?100*n/7:n);
    for(const [categoria,contagem] of [['Com resultado coletado',2],['Sem coleta, com link',1],['Sem coleta/link, situação conhecida',1],
       ['Sem resultado, link ou situação conhecida',1],['Provas mapeadas',4]]) {
      linhas.push({ano:y,categoria,contagem,denominador:5});
      if(y===2026) add('mapeamento_real',categoria,contagem,5,20*contagem);
    }
  }
  const pub={edicao:12,pacote:11,cobertura:{execucao:18,corte,linhas},edicoes:[{edicao:12,corte,mapa:10,base:{...pares.calendario[2026]}}]};
  const data={meta,comparativo,comparacoes,territorio:{corte,edicao:12},totais_atuais:{resultados:6,eventos:7},anual_publicacao:pub};
  return {data,events,read:()=>coverage(data,events,ufs)};
}
test('Q01 separa as bases, inclusive coleta fora do mapa e UF normalizada',()=>{
  const {read}=fixture();
  const r=read()[2026];
  assert.deepEqual(r.map,{base:5,col:2,link:1,known:1,pending:1,mapped:4,outside:2,otherCol:1,extra:1});
  assert.equal(r.byUF.get('').n,4);
  assert.equal(r.byUF.get('RJ').col,2);
  assert.equal(r.byUF.get('SP').reg,0);
});
test('Q01 rejeita calendário incompatível, ID repetido e chegada sem coleta',()=>{
  for(const bad of [
    ({events})=>events[2].id=events[1].id,
    ({events})=>events[0].coleta=false,
    ({data})=>data.territorio.edicao++,
    ({data})=>data.comparativo.mensais[11].resultados_2025++,
    ({data})=>data.comparacoes[2].atual.denominador--,
    ({data})=>data.meta.anual_r2.pares.referencia='2025-12-31'
  ]) {const f=fixture();bad(f);assert.equal(f.read(),undefined);}
});
test('Q01/Q08 não misturam fontes nem fabricam zero quando falta o mapeamento',()=>{
  for(const change of [
    d=>delete d.anual_publicacao.cobertura,d=>d.anual_publicacao.cobertura.execucao++,
    d=>d.anual_publicacao.cobertura.corte='2026-12-01',d=>d.anual_publicacao.cobertura.linhas[6].contagem++,
    d=>d.anual_publicacao.cobertura.linhas.pop(),d=>d.comparacoes.at(-1).atual.valor=null
  ]) {
    const f=fixture();change(f.data);const result=f.read();
    assert.equal(result[2026].map,undefined);assert.equal(result[2026].all.n,6);
  }
});
test('Q09 aguarda o fim do ano e distingue corte integral de aprovação editorial',()=>{
  for(const day of [16,30,31]){
    const f=fixture(day),r=f.read(),status=closing(f.data,r);
    assert.equal(status.status,day===31?'revisao':'aguarda');
    if(day===31)assert.match(status.summary,/aprovação editorial/);
    f.data.meta.parcial=!f.data.meta.parcial;
    assert.match(closing(f.data,r).summary,/Conferir os períodos/);
  }
});
test('Q10 identifica conclusão sem base, repetição ou classificação indevida',()=>{
  const v={alvo:'inscricoes-geral',confianca:'Amostral',valor:'R$ 5',titulo:'Preço',periodo:'2026',base:'3 de 8',limite:'Oferta'};
  assert.deepEqual(confidence([v,v]).map(c=>c.ok),[true,false]);
  for(const change of [{alvo:'abc'},{confianca:'Consolidado'},{base:' '},{limite:null}])
    assert.equal(confidence([{...v,...change}])[0].ok,false);
});
for(const path of (process.env.ANUAL_QUALIDADE_JSON||'').split(',').filter(Boolean)) {
  test('Cobertura, mapa e corte na referência '+path.split('/').pop(),()=>{
    const d=JSON.parse(fs.readFileSync(path)),g=d.territorio;
    const events=g.eventos.map(([id,data,,i,c,n])=>({id,data,ano:+data.slice(0,4),uf:g.locais[i][0],coleta:!!c,n}));
    const rows=coverage(d,events,ufs);
    for(const y of [2025,2026]){
      const {all:a,byUF,map:m}=rows[y];
      assert.equal(m.pending+m.known+m.link+m.outside-m.otherCol,a.reg-a.col);
      assert.equal([...byUF.values()].reduce((s,v)=>s+v.n,0),a.n);
    }
    assert.equal(closing(d,rows).status,d.meta.parcial?'aguarda':'revisao');
  });
}
