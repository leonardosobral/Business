const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '../..');
const route = 'estudo/anual/tendencias-2027/';
const read = name => fs.readFileSync(path.join(root, name), 'utf8');

test('Só o menu Equipe do anual dá acesso às duas versões de Tendências', () => {
  const annual = read('estudo/anual/index.cfm');
  const team = annual.match(/<details class="team">[\s\S]*?<\/details>/)[0];
  assert.ok(team.includes('href="/' + route + '"'));
  assert.ok(team.includes('href="/' + route + 'pdf.cfm"'));
  assert.ok(!annual.replace(team, '').includes(route));
  assert.ok(!read('estudos/index.cfm').includes(route));
});

test('O leitor e o PDF dependem da autorização anual e servem somente arquivos privados fixos', () => {
  const dir = '/mnt/linode-dados/runnerhub-business-anual/tendencias-2027/800-11/';
  assert.deepEqual(fs.readdirSync(path.join(root, route)).sort(), ['index.cfm', 'pdf.cfm']);
  for (const [template, asset, mime] of [
    ['index.cfm', 'index.html', 'text/html; charset=utf-8'],
    ['pdf.cfm', 'relatorio.pdf', 'application/pdf']
  ]) {
    const code = read(route + template);
    assert.ok(code.startsWith('<cfinclude template="../_guard.cfm"/>'));
    assert.match(code, /structCount\(URL\) GT 0><cfheader statuscode="400"\/><cfabort\/>/);
    assert.ok(code.includes('<cfcontent type="' + mime + '" file="' + dir + asset + '"'));
    assert.equal(code.match(/<cfcontent/g).length, 1);
  }
  assert.match(read(route + 'pdf.cfm'), /attachment; filename=RunnerHub-Tendencias-Corrida-de-Rua-2027\.pdf/);
});

test('Leitor de 15 telas mantém as nove decisões, os destinos internos e a proposta da RunTV', () => {
  const book = read('_codex/staging/tendencias-2027/conteudo.html');
  const pages = [...book.matchAll(/<section [^>]*id="p(\d+)"[^>]*>([\s\S]*?)<\/section>/g)];
  assert.deepEqual(pages.map(p => +p[1]), Array.from({length: 15}, (_, i) => i + 1));
  for (const [, id] of book.matchAll(/href="#p(\d+)"/g)) assert.ok(pages[+id-1]);
  for (const [, , text] of pages.slice(3, 12)) {
    for (const label of ['Organizadores','Marcas','O que medir']) assert.ok(text.includes('<h3>' + label + '</h3>'));
  }
  assert.match(pages[7][2], /RunTV/);
  assert.equal(pages[12][2].match(/class="bet"/g).length, 9);
  assert.equal(pages[14][2].match(/class="ref"/g).length, 9);
});

