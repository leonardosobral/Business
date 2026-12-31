const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const read = file => fs.readFileSync(path.join(__dirname, '../..', file), 'utf8');
const index = read('estudos/index.cfm');
const [catalog, library] = index.split('<cfinclude template="_context.cfm"/>');
const products = ['inicio','colecao-2027','brasil-2025','brasil-2026','elas','meias','interior','maratonas','longevidade','calendario','organizadores','precos'];

test('Somente as fichas públicas sem interesse seguem para o domínio fixo, sem sessão', () => {
  assert.deepEqual(catalog.match(/catalogoPaginas="([^"]+)"/)[1].split(','), products);
  assert.match(catalog, /listFindNoCase\(catalogoPaginas,trim\(url.produto\)\) : 1/);
  assert.match(catalog, /NOT structKeyExists\(url,"interesse"\) AND catalogoChave GT 0/);
  assert.match(catalog, /catalogoPagina=listGetAt\(catalogoPaginas,catalogoChave\)/);
  assert.match(catalog, /destinoCatalogo="https:\/\/roadrunners\.run\/estudos\/"/);
  assert.match(catalog, /catalogoPagina NEQ "inicio".*"\?produto=" & catalogoPagina/);
  assert.match(catalog, /<cflocation url="#destinoCatalogo#" statuscode="302" addtoken="false"/);
  assert.doesNotMatch(catalog, /cfcontent|query_string|#url\.|checkout|R\$/i);
  assert.match(library, /<h1>Minha biblioteca<\/h1>/);
  assert.match(library, /interesse=editorial' : '\/estudos\/\?interesse=anual'/);
});

test('HEAD só pode chegar ao redirecionamento público, nunca à biblioteca ou às APIs', () => {
  const boundary = read('services/accountDelegation/RequestBoundary.cfc');
  assert.match(boundary, /catalogHead=studyPage && uCase\(method\)=='HEAD' && !structKeyExists\(arguments.query,'interesse'\)/);
  assert.match(boundary, /\(studyApi \|\| firstAccessApi\)\?uCase\(method\)=='POST':\(uCase\(method\)=='GET' \|\| catalogHead\)/);
  assert.match(catalog, /<cflocation[\s\S]+CGI.request_method NEQ "GET"><cfheader statuscode="403"\/><cfabort/);
});

test('HTMLs antigos têm destino correspondente, sem reaproveitar parâmetros ou capturar amostras', () => {
  const rules = read('estudos/colecao/.htaccess');
  const rewrites = [...rules.matchAll(/^RewriteRule (\S+) (\S+) \[R=302,L,QSD\]$/gm)];
  assert.equal(rewrites.length, 3);
  assert.equal(rules.match(/RewriteCond %\{REQUEST_METHOD\} \^\(GET\|HEAD\)\$/g).length, rewrites.length);
  const match = file => rewrites.flatMap(([,pattern,url]) => {
    const re = new RegExp(pattern);
    return re.test(file) ? [file.replace(re, url)] : [];
  });
  const base = 'https://roadrunners.run/estudos/';
  assert.deepEqual(match(''), [base]);
  for (const id of products) {
    const file = (id === 'colecao-2027' ? 'especiais' : id) + '.html';
    assert.deepEqual(match(file), [id === 'inicio' ? base : base+'?produto='+id]);
  }
  for (const file of ['outra.html','amostras/elas.pdf','links.js','x/elas.html','anual-2026.html']) assert.deepEqual(match(file), []);
});

test('Leitor, prévia, primeiro acesso e lançamento usam atalhos diretos do Business', () => {
  for (const file of ['leitor/index','previa-anual/index','primeiro-acesso/index','lancamento/_admin','lancamento/index']) {
    const html = read('estudos/'+file+'.cfm');
    assert.doesNotMatch(html, /(?:href|url)="\/estudos\/["#]/);
    const hash = ['leitor/index','lancamento/_admin'].includes(file) ? '##' : '#';
    assert.ok(html.includes('/estudos/?interesse=anual'+hash+'biblioteca'),file);
    if (/lancamento|primeiro-acesso/.test(file)) assert.ok(html.includes('/estudos/?interesse=anual'+hash+'gestao'),file);
  }
});
