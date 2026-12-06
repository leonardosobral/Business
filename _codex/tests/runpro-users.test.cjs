// Generate users-test with RunProUsersPreview.java, then
// USERS_FIXTURE=/tmp/users-test node --test _codex/tests/runpro-users.test.cjs
// USERS_SHELL may point to an optional directory of RunProShellPreview output HTML.
const {test}=require('node:test');
const assert=require('node:assert/strict');
const path=require('node:path');
const fs=require('node:fs');
const dir=process.env.USERS_FIXTURE;
const view=(v,s)=>fs.readFileSync(path.join(dir,v,s+'.html'),'utf8');

async function serve(route){
    const req=route.request(), url=new URL(req.url());
    if(req.method()!=='GET') return route.abort();
    if(url.hostname!=='localhost'){
        if(process.env.USERS_FONTS && url.hostname==='use.fontawesome.com') return route.continue();
        return route.abort();
    }
    if(url.pathname==='/administracao/contas/' && url.searchParams.has('fixture')){
        const state=url.searchParams.get('fixture');
        let body=view('new',state);
        if(process.env.USERS_SHELL){
            let shell=state.startsWith('global')?'global':state;
            if(state.startsWith('direct')) shell='direct';
            if(!fs.existsSync(path.join(process.env.USERS_SHELL,shell+'.html'))) shell='owner';
            const source=fs.readFileSync(path.join(process.env.USERS_SHELL,shell+'.html'),'utf8');
            const start=source.indexOf('<link rel="stylesheet" href="/assets/css/business-shell.css');
            assert.ok(start>=0);
            body=body.replace('<!--users-fixture-header-->',()=>source.slice(start,source.indexOf('<main ')));
        }
        return route.fulfill({contentType:'text/html; charset=utf-8',body});
    }
    if(url.pathname==='/administracao/meet/status.cfm')return route.fulfill({json:{success:true,configured:true,connected:true,active:false}});
    if(/^\/(assets|lib)\//.test(url.pathname)){
        for(const root of [process.env.USERS_ROOT,process.cwd()].filter(Boolean)){
            const file=path.join(root,url.pathname);
            if(fs.existsSync(file))return route.fulfill({path:file});
        }
    }
    return route.abort();
}

function contract({markup,baseline}){
    const doc=new DOMParser().parseFromString(markup,'text/html');
    const requireField=(form,name,value)=>{
        const fields=Array.from(form.elements).filter(e=>e.name===name);
        if(fields.length!==1 || fields[0].type!=='hidden' || fields[0].disabled || fields[0].value!==value)
            throw new Error('Missing or invalid '+name);
        return fields[0];
    };
    // Validate changed fields before normalizing the two contracts for comparison.
    // All other actions, controls, role options and links must still match.
    for(const f of doc.forms){
        if(f.querySelector('[name=account_action]')){
            if(f.method!=='post' || f.querySelector('[formmethod],[formaction]'))
                throw new Error('Account changes must post to the form destination');
            if(!baseline || f.querySelector('[name=business_account_access_csrf]'))
                requireField(f,'business_account_access_csrf','demo&csrf').remove();
        }
        const review=f.querySelector('[name=account_registration_action],[name=medical_access_action]');
        if(review){
            if(f.method!=='post' || f.querySelector('[formmethod],[formaction]'))
                throw new Error('Review must post to the form destination');
            requireField(f,'business_account_access_csrf','demo&csrf');
            const role=f.querySelector('select[name=papel_solicitacao]');
            if(role){
                // MEDICO is assigned through a medical review, never an ordinary approval.
                if(baseline) role.querySelector('option[value=MEDICO]')?.remove();
                if(Array.from(role.options,o=>o.value).join(',')!=='OPERADOR,ADMIN,VISUALIZADOR')
                    throw new Error('Unexpected approval roles');
            }
        }
        if(!f.querySelector('[name=account_user_action]')) continue;
        if(f.method!=='post' || f.querySelector('[formmethod],[formaction]'))
            throw new Error('Team actions must post to the form destination');
        const legacy=baseline && !f.querySelector('[name=business_account_access_csrf]');
        if(!legacy) requireField(f,'business_account_access_csrf','demo&csrf').remove();
        if(f.matches('.accounts-user-row')){
            if(legacy){
                requireField(f,'account_user_action','salvar').remove();
                f.querySelector('a[href*="account_user_action=remover"]').remove();
            }else{
                const user=f.querySelector('input[name=id_usuario]').value;
                requireField(f,'id_conta_usuario',String(800+Number(user))).remove();
                const actions=Array.from(f.querySelectorAll('[name=account_user_action]'));
                const [save,remove]=actions;
                if(actions.length!==2 || !actions.every(e=>e.tagName==='BUTTON' && e.type==='submit' && !e.disabled)
                    || save.value!=='salvar' || save.formNoValidate || remove.value!=='remover' || !remove.formNoValidate
                    || !remove.getAttribute('onclick')?.includes('confirm('))
                    throw new Error('Expected save and confirmed removal POST buttons for '+user);
                remove.remove();
                save.removeAttribute('name');
                save.removeAttribute('value');
            }
        }else if(f.querySelector('select[name=id_usuario]')){
            requireField(f,'account_user_action',legacy?'salvar':'vincular').value='vincular';
        }else{
            requireField(f,'account_user_action','convidar');
        }
    }
    if(doc.querySelector('a[href*="account_user_action" i]')) throw new Error('Unsafe team action link');
    if(doc.querySelector('a[href*="account_registration_action" i],a[href*="medical_access_action" i]'))
        throw new Error('Unsafe review link');
    const forms=Array.from(doc.forms,f=>({
        method:f.method,action:f.getAttribute('action'),confirmation:f.getAttribute('onsubmit'),
        fields:Array.from(f.elements).filter(e=>e.name||e.type==='submit').map(e=>[
            e.type,e.name,e.value,e.checked,e.disabled,e.required,e.getAttribute('onclick'),e.getAttribute('data-confirm'),
            e.options?Array.from(e.options,o=>[o.value,o.selected,o.disabled]):null
        ])
    }));
    const links=Array.from(doc.querySelectorAll('a[href]:not([href^="#"])'),a=>
        [a.getAttribute('href'),a.target,a.getAttribute('onclick')].join('|'));
    return {forms,links:[...new Set(links)].sort()};
}

async function reveal(form){
    for(const parent of await form.locator('xpath=ancestor::details').all()){
        if(await parent.getAttribute('open')===null) await parent.locator(':scope > summary').click();
    }
}

async function submit(p,selector){
    await p.evaluate(()=>{window.lastForm=null;});
    await selector.click();
    const result=await p.evaluate(()=>window.lastForm);
    assert.ok(result,'form submit not observed');
    return result;
}

async function checkDecisions(p,global,width){
    const expected=global ? [17,18,19,71] : [17,18];
    assert.equal(await p.locator('form:has([name=account_registration_action],[name=medical_access_action])').count(),expected.length);
    for(const id of expected){
        const medical=id===17;
        const agency=id===71;
        const action=medical?'medical_access_action':'account_registration_action';
        const idField=medical?'id_solicitacao_medica':'id_solicitacao';
        const form=p.locator('form:has([name="'+action+'"]):has([name="'+idField+'"][value="'+id+'"])');
        await reveal(form);
        if(!agency) await form.locator('textarea').fill('Exemplo');
        if(!medical && !agency) await form.locator('[name=papel_solicitacao]').selectOption('VISUALIZADOR');
        const approval=await submit(p,form.locator('button[value=aprovar]'));
        assert.deepEqual([approval[action],approval[idField],approval.business_account_access_csrf],['aprovar',String(id),'demo&csrf']);
        if(agency) assert.deepEqual([approval.expectedVersion,approval.capabilities],['2','events.view']);
        else if(medical) assert.equal(approval.observacao_revisor_medica,'Exemplo');
        else {
            assert.equal(approval.papel_solicitacao,'VISUALIZADOR');
            assert.equal(approval.observacao_revisor,'Exemplo');
            assert.equal(approval.id_conta_existente,id===19?'':undefined);
        }
        const decline=form.locator('button[value=recusar]');
        if(!agency){
            await p.evaluate(()=>{window.lastForm=null;});
            p.once('dialog',dialog=>dialog.dismiss());
            await decline.click();
            assert.equal(await p.evaluate(()=>window.lastForm),null);
        }
        const confirm=dialog=>dialog.accept();
        p.on('dialog',confirm);
        try {
            const refusal=await submit(p,decline);
            assert.deepEqual(refusal,{...approval,[action]:'recusar'});
        } finally {
            p.off('dialog',confirm);
        }
        assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth),width);
    }
}

async function check(p,state,width){
    const global=state.startsWith('global');
    const detail=global && !['global','globalNew'].includes(state);
    const restricted=['operator','medical','viewer','directViewer'].includes(state);
    const tab=name=>p.locator('[data-account-tab="'+name+'"]');
    const panel=name=>p.locator('[data-account-tab-panel="'+name+'"]');
    const photo=async label=>{
        if([390,1440].includes(width))
            await p.screenshot({path:path.join(dir,state+'-'+width+label+'.png'),animations:'disabled'});
    };
    const url='http://localhost/administracao/contas/?fixture='+state;
    await p.goto(url);
    await p.evaluate(()=>document.fonts.ready);
    if(detail)await p.locator('#accountDetailModal.show').waitFor();
    else if(width<1200 && process.env.USERS_SHELL) await p.locator('#main-navbar [data-mdb-target]').first().click({trial:true});
    await photo('');
    assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth),width);
    if(global && !detail){
        assert.ok(await p.locator('[name=account_registration_action]').count());
        if(state==='global') await checkDecisions(p,true,width);
        if(state==='globalNew'){
            const create=p.locator('form:has([name=account_action][value=salvar])');
            await create.locator('[name=nome_conta]').fill('Circuito da Ilha');
            await create.locator('[name=nome_titular]').fill('Marina Almeida');
            const data=await submit(p,create.locator('button[type=submit]'));
            assert.deepEqual([data.account_action,data.id_conta,data.status,data.business_account_access_csrf],
                ['salvar','','PENDENTE','demo&csrf']);
        }
        return;
    }
    if(!global) assert.equal(await p.locator('[name=account_action]').count(),0);
    if(restricted || ['admin','directAdmin'].includes(state)){
        assert.equal(await p.locator('[name=account_registration_action],[name=medical_access_action]').count(),0);
        assert.equal(await tab('solicitacoes').count(),0);
    }
    if(state==='none')return;
    if(detail){
        for(const name of ['dados','precadastro','acessos','vouchers','eventos','gestoras','usuarios']){
            await tab(name).click();
            assert.equal(await panel(name).isVisible(),true);
            assert.equal(new URL(p.url()).searchParams.get('tab'),name);
            if(name==='dados'){
                const account=panel(name).locator('form:has([name=account_action][value=salvar])');
                const data=await submit(p,account.locator('button[type=submit]'));
                assert.deepEqual([data.account_action,data.id_conta,data.business_account_access_csrf],['salvar','12','demo&csrf']);
                const remove=panel(name).locator('form:has([name=account_action][value=excluir])');
                p.once('dialog',dialog=>dialog.accept());
                assert.deepEqual(await submit(p,remove.locator('button[type=submit]')),
                    {account_action:'excluir',id_conta:'12',business_account_access_csrf:'demo&csrf'});
            }
            if(name==='acessos'){
                const permission=panel(name).locator('form:has(input[name=account_access_action])');
                await permission.locator('[name=permission_22_ADMIN]').check();
                const fields=await submit(p,permission.locator('[type=submit]'));
                assert.deepEqual([fields.account_access_action,fields.permission_22_ADMIN,fields.business_account_access_csrf],
                    ['salvar_permissoes','1','demo&csrf']);
            }
        }
        assert.equal(await panel('acessos').locator('[name="permission_22_OWNER"]').isChecked(),true);
    } else {
        assert.equal(await tab('acessos').count(),0);
        if(state==='manager') {
            await panel('gestoras').waitFor();
            await tab('usuarios').click();
        }
    }
    const team=panel('usuarios');
    await team.waitFor();
    const rows=team.locator('.accounts-user-row');
    assert.equal(await rows.count(),state==='empty'?0:5);
    const changing=team.locator('form.accounts-user-row');
    assert.equal(await changing.count(),restricted||state==='empty'?0:global?5:4);
    if(!global)assert.equal(await changing.locator('input[name=id_usuario][value="101"]').count(),0);
    if(state!=='empty' && state!=='longName'){
        const filter=team.locator('[data-team-filter]');
        const visible=team.locator('.accounts-user-row:visible');
        await filter.fill('sofia');
        assert.equal(await visible.count(),1);
        await filter.fill('medico');
        assert.equal(await visible.count(),1);
        await filter.fill('inexistente');
        assert.equal(await visible.count(),0);
        await filter.fill('');
        assert.equal(await visible.count(),5);
    }
    const invite=team.locator('form:has([name="account_user_action"][value="convidar"])');
    if(restricted){
        assert.equal(await invite.count(),0);
        assert.equal(await tab('solicitacoes').count(),0);
        return;
    }
    await reveal(invite);
    const allowed=await invite.locator('select[name=papel] option').evaluateAll(opts=>opts.map(o=>o.value));
    assert.equal(allowed.includes('OWNER'),global);
    await invite.locator('[name=nome_usuario]').fill('Paula Reis');
    await invite.locator('[name=email_usuario]').fill('paula@example.test');
    await invite.locator('[name=papel]').selectOption('MEDICO');
    const sent=await submit(p,invite.locator('[type=submit]'));
    assert.deepEqual([sent.papel,sent.account_user_action,sent.id_conta],['MEDICO','convidar','12']);
    assert.equal(sent.business_account_access_csrf,'demo&csrf');
    if(state==='owner')await photo('-invite');
    if(state==='owner' || detail){
        const member=team.locator('form.accounts-user-row:has(input[name=id_usuario][value="103"])');
        await member.locator('[name=papel]').selectOption('ADMIN');
        await member.locator('[name=status]').selectOption('ATIVO');
        const saved=await submit(p,member.locator('button[value=salvar]'));
        assert.deepEqual([saved.papel,saved.status,saved.account_user_action,saved.id_usuario],['ADMIN','ATIVO','salvar','103']);
        assert.deepEqual([saved.id_conta,saved.id_conta_usuario,saved.business_account_access_csrf],['12','903','demo&csrf']);
        if(state==='owner') await photo('-member');
        const remove=member.locator('button[value=remover]');
        await p.evaluate(()=>{window.lastForm=null;});
        p.once('dialog',dialog=>dialog.dismiss());
        await remove.click();
        assert.equal(await p.evaluate(()=>window.lastForm),null);
        p.once('dialog',dialog=>dialog.accept());
        const removed=await submit(p,remove);
        assert.deepEqual(removed,{...saved,account_user_action:'remover'});
    }
    if(state==='search'){
        const select=team.locator('select[name=id_usuario]');
        await select.selectOption('201');
        const fields=await submit(p,team.locator('form:has(select[name=id_usuario]) button[type=submit]'));
        assert.deepEqual([fields.account_user_action,fields.id_conta,fields.id_usuario,fields.business_account_access_csrf],
            ['vincular','12','201','demo&csrf']);
    }
    if(state==='owner' || state==='longName'){
        await tab('solicitacoes').click();
        assert.equal(await team.isVisible(),false);
        if(state==='owner')await photo('-requests');
        await checkDecisions(p,false,width);
        await tab('usuarios').click();
        await team.waitFor();
        await p.goto(url+'#solicitacoes-saude');
        await p.reload();
        await p.locator('#solicitacoes-saude').waitFor();
        assert.equal(await team.isVisible(),false);
    }
}

test('RunPro users and requests',{skip:!dir},async t=>{
    const browser=await require('playwright').chromium.launch({channel:'chrome'});
    t.after(()=>browser.close());
    const comparator=await browser.newPage();
    for(const file of fs.readdirSync(path.join(dir,'old')).filter(f=>f.endsWith('.html'))){
        const state=path.basename(file,'.html');
        await t.test('forms and links '+state,async()=>{
            // An internal administrator acting within an account must inherit
            // the controls of its scoped role, even when the old UI leaked global controls.
            const expectedRole={directAdmin:'admin', directViewer:'viewer'}[state] || state;
            const before=await comparator.evaluate(contract,{markup:view('old',expectedRole),baseline:true});
            const after=await comparator.evaluate(contract,{markup:view('new',state),baseline:false});
            assert.deepEqual(after,before);
        });
    }
    await comparator.close();
    for(const width of [390,1440,320,768]){
        const p=await browser.newPage({viewport:{width,height:844},hasTouch:width<1000,reducedMotion:'reduce'});
        await p.route('**/*',serve);
        await p.addInitScript(()=>document.addEventListener('submit',e=>{
            e.preventDefault();
            window.lastForm=Object.fromEntries(new FormData(e.target,e.submitter));
        },true));
        p.setDefaultTimeout(2500);
        const errors=[];
        p.on('pageerror',e=>errors.push(e.message));
        p.on('request',r=>{if(r.method()!=='GET')errors.push(r.method()+' '+r.url());});
        const states=[390,1440].includes(width)?'owner longName admin operator viewer medical simulation directAdmin directViewer search manager empty alerts global globalNew globalEdit globalPermissions':'owner longName globalEdit';
        for(const state of states.split(' '))await t.test(width+' '+state,async()=>{
            errors.length=0;
            await check(p,state,width);
            assert.deepEqual(errors,[]);
        });
        await p.close();
    }
});
