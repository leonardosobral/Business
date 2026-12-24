(function () {
  'use strict';
  const groups=['Até 19 anos','20–29','30–39','40–49','50–59','60–69','70+'];
  const sources=['Nascimento plausível','Faixa da categoria','Faixa ampla','Sem idade informada','Faixa inválida'];
  const widths=['Faixas de 5 anos','Faixas de 10 anos'];

  function render({data,state,get,card,bars,section,note,segments,genderOptions,fmt,esc}){
    const cut=data.meta.idades_anual.corte.split('-').reverse().join('/');
    const gender=genderOptions.find(([key])=>key===state.age)[1];
    const sorted=(prefix,order)=>{
      const series=get(prefix+state.age);
      return {...series,values:order.map(name=>series.values.find(row=>row.label===name || (name==='Até 19 anos' && row.label==='Até 19'))).filter(Boolean)};
    };
    const age=sorted('idades_',groups),quality=sorted('qualidade_idades_',sources),coverage=sorted('cobertura_idades_',widths);
    // A pequena fração de intervalos inválidos não deve virar zero por arredondamento.
    if(quality.values.some(v=>v.value>0 && v.value<0.005)){
      quality.decimals=4;
      quality.values=quality.values.map(v=>v.value>0 && v.value<0.005?{...v,decimals:4}:v);
    }
    const [five,ten]=coverage.values;
    const control=segments('age',genderOptions);
    const period='Participações no Brasil de 01/01 a '+cut+' · '+gender;
    const number=n=>fmt(n,'participacoes');
    // Counts come from the same frozen sample. Never add the rounded percentages.
    const count=v=>v==null || String(v).trim()===''?NaN:Number(v);
    const base=count(ten?.denominator),covered=count(ten?.count),gain=covered-count(five?.count);
    const consistent=s=>s.values.every(v=>Number.isFinite(v.value) && v.value>=0 && v.value<=100 &&
      count(v.denominator)===base && Number.isSafeInteger(count(v.count)) && count(v.count)>=0 && count(v.count)<=base &&
      Math.abs(v.value-100*count(v.count)/base)<0.000051);
    const sum=values=>values.reduce((n,v)=>n+count(v.count),0);
    if(!Number.isSafeInteger(base) || base<1 || age.values.length!==groups.length || quality.values.length!==sources.length ||
       coverage.values.length!==widths.length || ![age,quality,coverage].every(consistent) || gain<0 ||
       sum(age.values)!==covered || sum(quality.values)!==base || sum(quality.values.slice(0,2))!==covered){
      return section('idades','02','Faixas etárias',period,note('As contagens de idade e cobertura deste recorte precisam de conferência. Revise o congelamento antes de divulgar os percentuais.'),false,control);
    }
    const missing=base-covered;
    const aside='<aside class="editorial-aside"><span class="aside-label">COBERTURA POR IDADE</span><strong>'+
      esc(missing && ten.value>=99.95?'>99,9%':fmt(ten.value,'percentual',1))+'</strong><h3>das participações têm faixa identificada.</h3><p>'+
      esc(number(covered))+' de '+esc(number(base))+' participações puderam ser classificadas.'+
      (missing?' Outras '+esc(number(missing))+' continuam na base do cálculo, fora das barras.':'')+'</p></aside>';
    const gainText=gain?'Ao passar de cinco para dez anos por faixa, conseguimos classificar mais '+number(gain)+' participações na mesma base.':
      'Neste recorte, os dois agrupamentos classificam a mesma quantidade de participações.';
    return section('idades','02','Faixas etárias',period,[
      {content:'<div class="grid age-layout">'+card('Participações por faixa etária','Percentual de todas as participações do recorte',
        age,bars(age,['#25728e','#178d9e','#11a8ac','#60c493','#b3ca68','#e6a153','#dc6d73'],{wide:true}))+aside+'</div>'+
        note('A idade de referência é a de 31 de dezembro do ano da prova. Cada conclusão entra em no máximo uma faixa. Uma pessoa pode ter concluído várias provas.')},
      {title:'Quanto muda ao agrupar por década?',description:gainText,content:
        '<div class="grid grid-2">'+
        card('Cobertura por tamanho de faixa','Percentual classificável em cada cenário · '+gender,
          coverage,bars(coverage,['#999999','#f5b21b'],{maximum:100,wide:true}))+
        card('De onde vem a idade','Origem da classificação e motivos de ausência · '+gender,
          quality,bars(quality,['#f5b21b','#11a8ac','#e98466','#bcbcbc','#666666'],{wide:true}))+'</div>'+
        note('Usamos a data de nascimento quando ela é anterior ou igual à data da prova e indica idade entre 0 e 120 anos. Nos demais casos, a faixa da categoria precisa caber inteira em um grupo. Assim, a categoria de 30 a 39 anos entra na faixa de dez anos sem estimar quantos têm até 34.')+
        note('As faixas de cinco anos seguem o recorte anterior, que separa menores de 14 e 14 a 19 anos. O novo recorte reúne quem tem até 19 anos. A partir dos 70 anos, os dois cenários usam um grupo único.')+
        note('Faixas que atravessam dois ou mais grupos, idades ausentes e faixas inválidas ficam sem classificação. Os dois cenários usam as mesmas '+number(base)+' participações até '+cut+'.'+(data.meta.anual_r2?'':' Esse corte vale apenas para este capítulo.'))}
    ],false,control);
  }
  window.EstudoIdadesAnual={render};
})();
