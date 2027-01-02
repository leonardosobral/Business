// Same isolated PGlite setup as test_funnel_coupons.mjs. No application or database connection.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
const {PGlite} = await import(pathToFileURL(process.env.FUNNEL_SQL_PGLITE_MODULE).href);
const sql = (await readFile(new URL('../../desafios/includes/todosantodia_2027_funil.sql', import.meta.url), 'utf8'))
    .replaceAll(':days', '$1').replaceAll(':entry', '$2');
const db = new PGlite();
const site = '/desafio/todosantodia/', signup = site + 'inscricao/', login = '/login/';
const id = n => '00000000-0000-4000-8000-' + String(n).padStart(12, '0');
const at = seconds => new Date(Date.now() - 3 * 86400000 + seconds * 1000);
const event = async (visitor, page, path, content, t, {session=visitor, source='direct', ref='', campaign=''}={}) => {
    const action = content.startsWith('handoff_') || content === 'enroll';
    const key = action ? 'content_open:tsd_2027:' + content : 'page_view:page';
    await db.query('INSERT INTO audience.events VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$8,$9,$10,$11)',
        [id(visitor),id(session),id(page),path,action?'content_open':'page_view',key,content,at(t),source,ref,campaign]);
};
const offer = async (visitor, page, path, t, origin) => {
    await event(visitor,page,path,path === site?'visit_guest':'google_inapp',t,origin);
    await event(visitor,page,path,'handoff_offer',t+1,origin);
};
const resume = (visitor,page,origin,t,context,path=login) => event(visitor,page,path,'handoff_resume.'+id(origin),t,context);
const pay = async (user, page, t) => {
    await db.query('INSERT INTO tb_usuarios VALUES ($1,false,false)',[user]);
    await db.query('INSERT INTO desafios VALUES ($1,\'todosantodia\',$2)',[user,{tsd_checkout_2027:{
        product:'todosantodia2027',edition:'2027',state:'paid',paymentMethod:'pix',amount:2990,providerOrder:'or_test',
        id:id(user),validFrom:'2027-01-01',validUntil:'2028-01-01',audience_page_view_id:id(page),
        created:Math.floor(at(t).getTime()/1000),paidAt:at(t+30).toISOString()}}]);
};
const report = async (entry='all') => {
    const row = (await db.query(sql,[7,entry])).rows[0];
    const channels = JSON.parse(row.channels), group = JSON.parse(row.segments).find(s=>s.entry===entry);
    for (const key of ['visitors','started','paid']) assert.equal(channels.reduce((sum,c)=>sum+c[key],0),group[key],key);
    assert.ok(channels.every(c=>c.resumed_paid<=c.paid));
    return {row,channels,group,handoff:JSON.parse(row.handoff),
        channel:(channel,campaign='')=>channels.find(c=>c.channel===channel && c.campaign===campaign)};
};
try {
    await db.exec(`
        CREATE SCHEMA audience;
        CREATE TABLE audience.events(visitor_id uuid,session_id uuid,page_view_id uuid,page_path text,event_kind text,
          event_key text,content_id text,occurred_at timestamptz,received_at timestamptz,source text,referrer_host text,
          campaign text,environment text DEFAULT 'prod',is_internal boolean DEFAULT false,page_family text DEFAULT 'tsd_funnel',
          market_uf text DEFAULT '',content_type text DEFAULT 'tsd_2027',PRIMARY KEY(page_view_id,event_key));
        CREATE TABLE public.tb_usuarios(id int PRIMARY KEY,is_admin boolean,is_dev boolean);
        CREATE TABLE public.desafios(id_usuario int,desafio text,body jsonb);
    `);
    const ig = {source:'ig'}, tagged = {source:'IG',campaign:'janeiro'};
    await offer(1,11,site,0,ig);
    await offer(1,12,site,2,ig);
    const first = await report();
    assert.equal(first.group.started,0);
    assert.equal(first.handoff.offered,2);
    assert.equal(first.handoff.hotsite_browsers,1);
    await event(1,12,site,'handoff_open',6,ig);
    await event(1,12,site,'enroll',6,ig);
    await event(2,21,login,'google_resumed',7);
    await resume(2,21,12,8);
    await event(2,22,signup,'payment_ready',10);
    await pay(2,22,20);
    await pay(22,22,22); // two receipts in one browser count once in channels
    await event(3,31,site,'visit_guest',0,{source:'referral',ref:'l.instagram.com'});
    await offer(3,32,login,8,ig);
    await event(3,32,login,'handoff_copy',9,ig);
    await event(4,41,signup,'payment_ready_app',10);
    await resume(4,41,32,11,{},signup); // event arrives after the checkout page view
    await pay(4,41,12);
    await offer(5,51,site,50,tagged);
    await resume(6,61,51,60);
    await event(6,62,signup,'payment_ready',3600,{session:66});
    await pay(6,62,3620);
    const result = await report();
    assert.deepEqual(result.channel('Instagram'),{channel:'Instagram',campaign:'',visitors:2,started:2,paid:2,resumed_paid:2});
    assert.equal(result.channel('Instagram','janeiro').resumed_paid,1);
    assert.equal(result.channel('direct').paid,0);
    assert.equal(result.group.paid,3);
    assert.equal(Number(result.row.operational_sales),4);
    assert.equal(result.handoff.resumed,2);
    assert.equal(result.handoff.resumed_without_action,1);
    assert.equal((await report('guest')).group.paid,0);
    assert.equal((await report('direct')).group.paid,3);
    // Old, missing, late or ambiguous routes and competing campaign retain native attribution.
    await resume(7,71,12,90000);
    await resume(8,81,999,20);
    await resume(9,91,12,50);
    await resume(10,101,12,20);
    await resume(10,102,51,60);
    await resume(11,111,12,20);
    for (const v of [7,8,9,10,11]) {
        const context = v===10?{session:100}:v===11?{session:110,source:'email'}:{};
        const t = v===7?90020:v===10?180:v===9?30:100;
        await event(v,10*v+3,signup,'payment_ready',t,context);
        await pay(v,10*v+3,t+10);
    }
    const negative = await report();
    assert.equal(negative.channel('direct').paid,4);
    assert.equal(negative.channel('email').paid,1);
    assert.equal(negative.group.paid,8);
    // Same session with several distinct resumes. One payment goes to the latest linked source only.
    await resume(12,121,12,10);
    await resume(12,122,51,62);
    await event(12,123,signup,'payment_ready',65);
    await pay(12,123,72);
    const final = await report();
    assert.equal(final.channel('Instagram','janeiro').paid,2);
    assert.equal(final.channel('Instagram').paid,2);
    assert.equal(final.group.paid,9);
    // Neither a previous nor a subsequent hotsite visit can change the login offer's campaign.
    for (const v of [13,15]) {
        await event(v,10*v+1,site,'visit_guest',v===13?1:190,{source:'email',campaign:'outro',session:10*v});
        await offer(v,10*v+2,login,100,tagged);
        await resume(v+1,10*v+3,10*v+2,110);
        await event(v+1,10*v+4,signup,'payment_ready',120);
        await pay(v+1,10*v+4,130);
    }
    const campaigns = await report();
    assert.equal(campaigns.channel('Instagram','janeiro').paid,4);
    assert.equal(campaigns.channel('email','outro').paid,0);
    assert.equal(campaigns.group.paid,11);
    // Two distinct origins at the same instant in one session are ambiguous.
    await resume(17,171,12,100);
    await resume(17,172,51,100);
    await db.exec("UPDATE audience.events SET occurred_at=now()-interval '3 days'+interval '100 seconds' WHERE visitor_id='" + id(17) + "'");
    await event(17,173,signup,'payment_ready',120);
    await pay(17,173,130);
    const ambiguous = await report();
    assert.equal(ambiguous.channel('direct').paid,5);
    assert.equal(ambiguous.channel('Instagram','janeiro').paid,4);
    console.log('OK: ofertas, retomadas, campanhas, janela de 24h, prioridades, filtros e totais por navegador.');
} finally { await db.close(); }
