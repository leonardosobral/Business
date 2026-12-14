'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');

const root = path.resolve(__dirname, '../..');
const backend = fs.readFileSync(path.join(root, 'administracao/vicky/includes/backend.cfm'), 'utf8');
const page = fs.readFileSync(path.join(root, 'administracao/vicky/home.cfm'), 'utf8');
const upload = fs.readFileSync(path.join(root, 'administracao/vicky/includes/knowledge_batch.cfm'), 'utf8');
const repair = fs.readFileSync(path.join(root, 'administracao/vicky/includes/knowledge_rebuild.cfm'), 'utf8');

const health = fs.readFileSync(path.join(root, 'administracao/vicky/includes/knowledge_index_status.cfm'), 'utf8');

test('the knowledge page can offer an authenticated repair independently of failed document counts', () => {
  assert.match(backend, /rebuild_knowledge_index/);
  assert.match(backend, /knowledge_index_status\.cfm/);
  const form = page.match(/<form\b[^>]*\bdata-vicky-repair-form\b[^>]*>[\s\S]*?<\/form>/i)?.[0];
  assert.ok(form, 'the repair action must be available on the knowledge page');
  assert.match(form, /method="post"/i);
  assert.match(form, /name="action" value="rebuild_knowledge_index"/);
  assert.match(form, /name="csrf_token"[^>]*>[\s\S]*?vickyAdminCsrfToken/);
  assert.match(page, /data-vicky-repair-form[\s\S]*button\.disabled=true/);
  assert.match(repair, /compare\(FORM\.csrf_token&"",VARIABLES\.vickyAdminCsrfToken\)/);
  const section = page.slice(page.indexOf('Base de conhecimento'), page.indexOf(form));
  assert.match(section, /vickyKnowledgeIndexState NEQ "ready" OR qVickyDocumentSummary\.failed GT 0/);
  assert.match(section, /listFindNoCase\("ready,missing,expired",VARIABLES\.vickyKnowledgeIndexState\)/);
});

test('index health checks use a read-only request and distinguish absence, expiration and temporary failure', () => {
  assert.match(health, /method="get" url="https:\/\/api\.openai\.com\/v1\/vector_stores\//i);
  assert.doesNotMatch(health, /method="(?:post|put|patch|delete)"|\b(?:INSERT INTO|UPDATE tb_|DELETE FROM)\b/i);
  assert.match(health, /knowledgeStoreHttp EQ 404>[\s\S]*?vickyKnowledgeIndexState="missing"/);
  assert.match(health, /status EQ "expired">[\s\S]*?vickyKnowledgeIndexState="expired"/);
  assert.match(health, /vickyKnowledgeIndexState="unavailable"/);
  assert.match(health, /compare\(VARIABLES\.knowledgeStorePayload\.id,VARIABLES\.vectorStoreId\) EQ 0/);
});

test('uses registered OpenAI file IDs to rebuild a missing or expired index', () => {
  const check = repair.indexOf('knowledge_index_status.cfm');
  const registeredFile = repair.indexOf('https://api.openai.com/v1/files/#urlEncodedFormat(VARIABLES.rebuildFileId)#');
  const create = repair.indexOf('method="post" url="https://api.openai.com/v1/vector_stores"');
  assert.ok(check >= 0 && check < registeredFile && registeredFile < create);
  assert.match(repair, /compare\(VARIABLES\.rebuildFile\.id,VARIABLES\.rebuildFileId\) EQ 0/);
  assert.match(repair, /createStorePayload\["file_ids"\]/);
  assert.doesNotMatch(repair, /v1\/files\?purpose=|rebuildSizeMatches/);
});

test('reuses an unambiguous existing Vicky store with the same file IDs before considering creation', () => {
  const list = repair.indexOf('result="vickyRebuildCatalogResponse"');
  const reuse = repair.indexOf('rebuildTargetStoreId=VARIABLES.rebuildExistingStoreId');
  const create = repair.indexOf('method="post" url="https://api.openai.com/v1/vector_stores"');
  assert.ok(list >= 0 && list < reuse && reuse < create);
  assert.match(repair, /arrayFind\(VARIABLES\.rebuildCatalogCursors,VARIABLES\.rebuildCatalogPage\.last_id\)/);
  assert.match(repair, /NOT arrayFind\(VARIABLES\.rebuildCandidateMembers,qVickyLockedDocuments\.openai_file_id/);
});

test('compares and locks the configured store before publishing, then checks membership before attachment', () => {
  const lock = repair.indexOf('WHERE id_config=1 FOR UPDATE');
  const publish = repair.indexOf('SET openai_vector_store_id=');
  assert.ok(lock >= 0 && lock < publish);
  assert.match(repair, /WHERE id_config=1 AND trim\(coalesce\(openai_vector_store_id,''\)\)=<cfqueryparam/);
  const membership = repair.indexOf('method="get" url="#VARIABLES.rebuildFilesUrl#/');
  const attach = repair.indexOf('method="post" url="#VARIABLES.rebuildFilesUrl#');
  assert.ok(membership >= 0 && membership < attach);
  assert.match(repair.slice(membership,attach), /rebuildMemberHttp EQ 404/);
});

test('validates the index before uploading and preserves a file when attachment fails', () => {
  const validation = upload.indexOf('knowledge_index_status.cfm');
  const localUpload = upload.indexOf('<cffile action="uploadAll"');
  const persist = upload.indexOf('<cfset VARIABLES.documentPersisted=true/>');
  const attach = upload.indexOf('result="vickyAttachResponse"');
  assert.ok(validation >= 0 && validation < localUpload, 'vector store must be validated before receiving files');
  assert.ok(persist >= 0 && persist < attach, 'the uploaded OpenAI file must be recorded before attachment');
  assert.match(upload, /status='failed'[\s\S]*RETURNING id_vicky_documento/);
  assert.match(upload, /len\(VARIABLES\.openAiFileId\) AND NOT VARIABLES\.documentPersisted/);
  assert.match(upload, /Use “Reparar índice” para tentar novamente sem reenviar o arquivo/);
});
