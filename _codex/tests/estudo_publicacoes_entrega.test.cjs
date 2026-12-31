// Consultas reais contra PostgreSQL em memória. Nunca emite licença ou altera o site.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const fs = require('node:fs');
const read = file => fs.readFileSync(path.join(__dirname, '../..', file), 'utf8');
const control = read('estudo/includes/StudyControl.cfc');
const release = read('estudo/includes/StudyRelease.cfc');
const delivery = read('estudos/entrega/index.cfm');
const queries = Array.from(release.matchAll(/queryExecute\("([^"]+)"/g), match=>match[1]);
function query(prefix, fields={}) {
  const q = queries.find(s=>s.includes(prefix));
  assert.ok(q, prefix);
  const params=[];
  return [q.replace(/:(scope|id|edition|signature|actor|note)\b/g, (_,key)=>{
    assert.ok(Object.hasOwn(fields,key), key);
    params.push(fields[key]);
    return '$'+params.length;
  }),params];
}
async function fixture(t) {
  const {PGlite} = await import(process.env.ESTUDO_PGLITE || '@electric-sql/pglite');
  const db = new PGlite();
  t.after(()=>db.close());
  await db.exec(`
    CREATE SCHEMA estudo;
    CREATE TABLE public.tb_usuarios(id bigint PRIMARY KEY, name text);
    INSERT INTO public.tb_usuarios VALUES (11,'Editorial');
    CREATE TABLE estudo.produtos(id bigint PRIMARY KEY, codigo text,tipo text DEFAULT 'ANUAL',status text DEFAULT 'DRAFT');
    INSERT INTO estudo.produtos(id,codigo) VALUES(1,'anual-2026'),(2,'previa-anual-2026');
    CREATE TABLE estudo.auditoria_comercial(
      id bigserial PRIMARY KEY, ator_id bigint, acao text, entidade text, entidade_id bigint,
      detalhes jsonb, criado_em timestamptz DEFAULT now()
    );
    CREATE TABLE estudo.notebook_cells(id bigint PRIMARY KEY, source_key text);
    CREATE TABLE estudo.notebook_runs(id bigint PRIMARY KEY,cell_id bigint,result jsonb,
      frozen boolean DEFAULT true,status text DEFAULT 'ok',truncated boolean DEFAULT false,row_count integer DEFAULT 1);
    INSERT INTO estudo.notebook_cells VALUES(1,'bqc-2026-anual-output'),(2,'outra');
  `);
  const schema=read('_codex/sql/2026-12-28_estudos_licencas.sql');
  await db.exec(schema.slice(schema.indexOf('CREATE VIEW estudo.publicacoes_licenciaveis'),schema.indexOf('CREATE VIEW estudo.pessoas_licenca')));
  return db;
}
test('Conferências valem para o arquivo, edição, pacote e revisões aprovados',()=>{
  assert.match(control,/view.selected.edicao!=piece.edicao \|\| view.selected.pacote!=piece.pacote/);
  assert.match(control,/compare\(f.signature,versions\[f.item\]\)/);
  assert.match(control,/compare\(note.signature,r.signatures\[note.item\]\)/);
  assert.match(control,/note\["recordedState"\]=note.state;[\s\S]*note.state="revisao"/);
  assert.match(control,/view.selected.corte!="2026-12-31"/);
  assert.match(control,/listFind\("web,editorial,resumo,q09",key\)/);
  assert.match(control,/if \(!audit.complete\)[\s\S]+audit.blocked>0[\s\S]+!audit.final_cut/);
  assert.match(control,/manifest.reviews=arrayToList\(versions,";"\)/);
  assert.match(release,/item.webHash & "\|" & item.pdfHash/);
  assert.match(release,/manifest.web.signature[\s\S]+manifest.editorial.signature[\s\S]+manifest.resumo.signature[\s\S]+manifest.reviews/);
  assert.doesNotMatch(release,/\b(UPDATE estudo|DELETE FROM)\b/i);
  assert.equal(release.match(/INSERT INTO/g).length,1);
  assert.match(release,/INSERT INTO estudo.auditoria_comercial[\s\S]+?'STUDY_DELIVERY','study_delivery'/);
});
test('Entrega restrita a cada solicitação e separada da revisão, da imprensa e do arquivo offline',()=>{
  assert.match(delivery,/CGI.request_method!="GET"/);
  assert.match(delivery,/!listFindNoCase\("id,formato",deliveryKey\)/);
  assert.match(delivery,/!studyActor[\s\S]*?401/);
  assert.match(delivery,/\.delivery\(studyActor,url.id,url.formato\)/);
  assert.match(delivery,/cfcontent reset="true".+variable="#deliveryPacket.content#"/);
  assert.doesNotMatch(delivery,/file=|_guard|revisao|estudo\/anual|admin/i);
  assert.match(release,/format=="dados"\?"export":format/);
  assert.match(release,/\.authorize\(actor,id,permission\)[\s\S]+approved\(id,grant\)[\s\S]+filePacket\(grant,manifest,id,format\)[\s\S]+trackDelivery\(actor,id,grant,format\)/);
  assert.match(release,/permission=="pdf" && !grant.canPdf/);
  assert.match(release,/permission=="export" && \(grant.kind!="FULL" \|\| !grant.canExport\)/);
  assert.match(release,/grant.kind=="PRESS"\?"resumo":"editorial"/);
  assert.match(release,/compare\(sha\(bytes\),item\[format & "Hash"\]\)/);
  assert.match(release,/data:application\/pdf/);
  assert.match(release,/findNoCase\("\/estudo\/anual\/",html\)/);
  assert.match(release,/compare\(data.checksum,web.frozen\)/);
  assert.doesNotMatch(release,/\.schedule\(|currentScope\(|\.controlIndex\(/);
  const shell=read('_codex/staging/bqc-foto-piloto-v2/leitor.html');
  assert.ok(shell.includes('id="rr-index"') && shell.includes('<nav aria-label="Sumário do estudo">'));
  assert.match(shell,/<a href="<!--PDF-->" download=/);
  for(const item of ['editorial','resumo','tendencias-2027']){
    const names={editorial:'livro.pdf',resumo:'resumo.pdf','tendencias-2027':'relatorio.pdf'};
    for (const file of ['index','pdf']){
      const text=read('estudo/anual/'+item+'/'+file+'.cfm');
      assert.ok(text.includes('/'+item+'/'));
      assert.ok(text.includes('/'+(file==='pdf'?names[item]:'index.html')+'"'));
    }
  }
});
test('Entrega recusa outra aprovação, nova revisão do mesmo pacote e reabertura explícita',async t=>{
  const db=await fixture(t);
  const scope='anual-2026/901/11',signature='a'.repeat(64);
  const event=async(details,kind='launch',product=1)=>{
    const [action,entity]=kind==='launch'?['LAUNCH_STEP_VALIDATION','launch_checklist']:['STUDY_REVIEW','study_control'];
    const answer=await db.query(`INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
      VALUES (11,$1,$2,$3,$4::jsonb) RETURNING id::text`,[action,entity,product,JSON.stringify(details)]);
    return answer.rows[0].id;
  };
  const approved={step:'aprovacao-anual',completed:true,reviewed_scope:scope,signature,manifest:{web:{frozen:'a',cutoff:'2026-12-31'}}};
  const first=await event(approved);
  const eligible=async(id,opts={})=>(await db.query(...query("AS snapshot",{id,scope,signature,...opts}))).rows.length===1;
  assert.ok(await eligible(first));
  assert.equal(await eligible(first,{scope:'anual-2026/901/10'}),false);
  assert.equal(await eligible(first,{signature:'b'.repeat(64)}),false);
  const other=await event(approved,'launch',2);
  assert.equal(await eligible(other),false);
  await event({...approved,reviewed_scope:'anual-2026/902/11'});
  await event({scope,item:'quadro-1'},'review');
  await event({scope:'anual-2026/902/11',item:'web'},'review');
  assert.ok(await eligible(first),'uma nova consolidação preserva o direito à edição anterior');
  const receipt={formato:'web',tipo:'FULL',scope};
  await db.query(...query('STUDY_DELIVERY',{actor:11,id:first,note:JSON.stringify(receipt)}));
  const result=(await db.query("SELECT entidade_id::text AS id,detalhes FROM estudo.auditoria_comercial WHERE entidade='study_delivery'")).rows;
  assert.deepEqual(result,[{id:first,detalhes:receipt}]);
  assert.ok(await eligible(first),'o registro de uso não altera as aprovações');
  const second=await event(approved);
  assert.equal(await eligible(first),false);
  assert.ok(await eligible(second));
  await event({scope,item:'q03',state:'revisao'},'review');
  assert.equal(await eligible(second),false);
  const third=await event(approved);
  assert.ok(await eligible(third));
  await event({step:'aprovacao-anual',completed:false,previous_version:third,reviewed_scope:'',signature:''});
  assert.equal(await eligible(third),false);
  const trail=(await db.query(...query('AS author'))).rows;
  assert.equal(trail.length,5);
  assert.equal(trail[0].scope,scope);
  assert.equal(trail[0].signature,signature);
  assert.equal(trail[0].author,'Editorial');
  assert.equal(trail[0].completed,false);
});
test('Exportação usa só o anual congelado correto e detecta mudança na saída',async t=>{
  const db=await fixture(t);
  const doc={meta:{ano:2026,corte:'2026-12-31',edicao_trabalho:{edicao:'anual-2026'},
    anual_r2:{pares:{calendario:{2025:{participacoes:19},2026:{participacoes:23}},coorte_pareada:{pares:2}}}},interno:'não distribuir'};
  const source={rows:[{payload:doc}]};
  await db.query('INSERT INTO estudo.notebook_runs(id,cell_id,result) VALUES(901,1,$1),(902,2,$1)',[JSON.stringify(source)]);
  const data=async edition=>(await db.query(...query('WITH fixed AS MATERIALIZED',{edition}))).rows;
  const [record]=await data(901);
  assert.match(record.checksum,/^[0-9a-f]{64}$/);
  assert.equal(record.cutoff,'2026-12-31');
  assert.equal(JSON.parse(record.calendar)[2025].participacoes,19);
  assert.equal(JSON.parse(record.matched).pares,2);
  assert.doesNotMatch(JSON.stringify(record),/interno|não distribuir/);
  assert.deepEqual(await data(902),[]);
  doc.meta.anual_r2.pares.calendario[2026].participacoes=24;
  await db.query('UPDATE estudo.notebook_runs SET result=$1 WHERE id=901',[JSON.stringify(source)]);
  assert.notEqual((await data(901))[0].checksum,record.checksum);
  await db.exec('UPDATE estudo.notebook_runs SET frozen=false WHERE id=901');
  assert.deepEqual(await data(901),[]);
});
