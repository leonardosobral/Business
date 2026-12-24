// Formas compartilhadas do estudo anual. O texto e os totais vêm sempre do recorte ativo.
(function () {
  'use strict';
  const {escape:esc}=window.EstudoData;

  // Cada parcela começa onde a anterior terminou. A última coluna parte de zero.
  function balance(parts,total,format,summary='Saldo') {
    const steps=[];
    let sum=0;
    for (const [label,value] of parts) {
      steps.push({label,value,start:sum,end:sum+value});
      sum+=value;
    }
    steps.push({label:summary,value:total,start:0,end:total});
    const levels=[0,...steps.map(s=>s.end)];
    const low=Math.min(...levels),high=Math.max(...levels);
    const y=n=>high===low?50:100*(n-low)/(high-low);
    return `<div class="va-balance${steps.length<=4?' va-compact':''}">
      <div class="va-waterfall" aria-hidden="true" style="--zero:${y(0)}%">
        ${steps.map(({value,start,end},i)=>`<div class="va-step${value<0?' va-loss':''}"
          style="--base:${y(Math.min(start,end))}%;--size:${Math.abs(y(end)-y(start))}%;--level:${y(end)}%">
          <span></span><small>${i===parts.length?'=':i+1}</small></div>`).join('')}
      </div>
      <ol>${steps.map(({label,value},i)=>`<li class="${value<0?'va-loss':''}"><small aria-hidden="true">${i===parts.length?'=':i+1}</small>
        ${esc(label)}<strong>${esc(format(value))}</strong></li>`).join('')}</ol>
    </div>`;
  }

  // Abscissas no meio de cada mês. Os botões do calendário compartilham a mesma malha.
  function monthly(points) {
    const ceiling=Math.max(1,...points.flatMap(p=>[p.before,p.now]));
    const x=i=>(i+.5)*100/points.length;
    const y=n=>100*(1-n/ceiling);
    const line=key=>points.map((p,i)=>i?`<line x1="${x(i-1)}" x2="${x(i)}" y1="${y(points[i-1][key])}" y2="${y(p[key])}"
      vector-effect="non-scaling-stroke"${p.partial?' stroke-dasharray="4 5"':''}/>`:'').join('');
    return `<div class="va-series" aria-hidden="true">
      <svg viewBox="0 0 100 100" preserveAspectRatio="none" focusable="false">
        <g class="va-then">${line('before')}</g><g class="va-now">${line('now')}</g>
      </svg>${points.map((p,i)=>`<span style="left:${x(i)}%">
        <i class="va-then" style="top:${y(p.before)}%"></i><i class="va-now" style="top:${y(p.now)}%"></i></span>`).join('')}
    </div>`;
  }
  function months(labels,a,b,partial,format) {
    const points=labels.map((m,i)=>({month:m,partial:partial&&i===labels.length-1,before:a[i],now:b[i]}));
    return `<div class="va-months">${monthly(points)}<div class="va-labels">${points.map(p=>{
      const label=`${p.month}${p.partial?'*':''}`;
      const text=`${label} · 2025 ${format(p.before)} · 2026 ${format(p.now)}`;
      return `<span title="${esc(text)}">${esc(label)}<span class="va-sr">${esc(text.slice(label.length))}</span></span>`;
    }).join('')}</div></div>`;
  }

  window.VisuaisAnual={balance,monthly,months};
})();
