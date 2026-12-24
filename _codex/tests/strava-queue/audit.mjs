// Exercise the actual INSERT in a disposable PostgreSQL database.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
const {PGlite} = createRequire(import.meta.url)('@electric-sql/pglite');
const source = readFileSync(new URL('../../../administracao/fila-strava/includes/service.cfm',import.meta.url),'utf8');
const query = /function sqAudit\([\s\S]*?queryExecute\("([^"]+)"/.exec(source)[1];
const db = new PGlite();
try {
  await db.exec(`
    create table tb_usuarios(id integer primary key, strava_id bigint, is_admin boolean);
    create table tb_usuarios_gestao(id_usuario integer primary key, ativo boolean, excluido boolean);
    create table tb_usuarios_gestao_auditoria(id_auditoria serial primary key, id_usuario_alvo int, id_usuario_autor int, acao text, dados_novos jsonb);
    insert into tb_usuarios values (1,null,true),(2,101,false),(3,102,false);
  `);
  async function attempt(actor,target,athlete,stage='solicitado') {
    const params={actor,target,athlete,context:JSON.stringify({referencia:'test',resultado:stage})};
    const values=[];
    const sql=query.replace(/:(actor|target|athlete|context)\b/g,(_,key)=>'$'+values.push(params[key]));
    return (await db.query(sql,values)).rows.length;
  }
  assert.equal(await attempt(3,2,101),0);
  assert.equal(await attempt(1,2,102),0);
  assert.equal(await attempt(1,2,101),1);
  assert.equal(await attempt(1,2,101,'processado'),1);
  await db.exec('insert into tb_usuarios_gestao values (2,false,false)');
  assert.equal(await attempt(1,2,101),0);
  await db.exec('update tb_usuarios_gestao set ativo=true, excluido=true');
  assert.equal(await attempt(1,2,101),0);
  const result=await db.query("SELECT dados_novos->>'resultado' as state FROM tb_usuarios_gestao_auditoria WHERE id_usuario_alvo=2 and id_usuario_autor=1 ORDER BY id_auditoria");
  assert.deepEqual(result.rows,[{state:'solicitado'},{state:'processado'}]);
  console.log('7 queue audit checks passed');
} finally { await db.close(); }
