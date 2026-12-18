const {readLayout, assertLayout} = require('./runpro-main-width/layout.cjs');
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
    if(url.pathname==='/ads/' && ['adsGlobal','adsRestricted'].includes(url.searchParams.get('fixture'))){
        return route.fulfill({contentType:'text/html; charset=utf-8',body:view('new',url.searchParams.get('fixture'))});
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
            body=body.replace(/<!--users-fixture-header-->(?:<header class="business-shell-header"><nav id="main-sidenav"><\/nav><\/header>)?/,()=>source.slice(start,source.indexOf('<main ')));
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
    for(const f of Array.from(doc.forms)){
        if(f.querySelector('#team-lookup')){
            // Search terms may contain private addresses. Compare account context
            // across the old GET form and the POST lookup without weakening action checks.
            const target=new URL(f.getAttribute('action'),'https://localhost/administracao/contas/');
            if(f.method==='post'){
                if(target.searchParams.has('user_busca') || target.searchParams.get('conta_id')!=='12' ||
                    target.searchParams.get('tab')!=='usuarios' || target.hash!=='#conta-gerenciamento')
                    throw new Error('Unexpected lookup target');
                for(const name of ['conta_id','busca','tab']){
                    const field=doc.createElement('input');
                    field.type='hidden';field.name=name;field.value=target.searchParams.get(name);
                    f.insertBefore(field,f.querySelector('.row'));
                }
                f.method='get';f.setAttribute('action','./#conta-gerenciamento');
            }else if(!baseline) throw new Error('Search term must not be submitted in the URL');
        }
        const voucher=f.querySelector('[name=account_voucher_action]');
        if(voucher){
            if(f.method!=='post' || f.querySelector('[formmethod],[formaction]'))
                throw new Error('Voucher changes must post to the form destination');
            const legacy=baseline && !f.querySelector('[name=business_account_access_csrf]');
            if(!legacy) requireField(f,'business_account_access_csrf','demo&csrf').remove();
            if(voucher.value==='salvar'){
                if(legacy) f.querySelector('option[value=MEDICO]')?.remove();
                else requireField(f,'voucher_create_token','c'.repeat(64)).remove();
            }else{
                const id=Number(f.querySelector('[name=id_ad_voucher]').value);
                requireField(f,'voucher_version',String(5020+id));
                requireField(f,'id_conta','12');
                if(![81,82,86].includes(id) || voucher.type!=='submit' || !voucher.getAttribute('onclick')?.includes('confirm('))
                    throw new Error('Unexpected voucher status action');
                f.remove();
            }
        }
        if(f.querySelector('[name=account_event_action]')){
            if(f.method!=='post' || f.querySelector('[formmethod],[formaction]'))
                throw new Error('Event changes must post to the form destination');
            const legacy=baseline && !f.querySelector('[name=business_account_access_csrf]');
            if(!legacy) requireField(f,'business_account_access_csrf','demo&csrf').remove();
            if(f.matches('.accounts-event-row')){
                if(legacy){
                    requireField(f,'account_event_action','salvar').remove();
                    f.querySelector('a[href*="account_event_action=remover"]').remove();
                }else{
                    const id=f.querySelector('input[name=id_evento]').value;
                    requireField(f,'id_conta_evento',String(700+Number(id))).remove();
                    requireField(f,'event_version',String(5000000+Number(id))).remove();
                    const actions=Array.from(f.querySelectorAll('[name=account_event_action]'));
                    const [save,remove]=actions;
                    if(actions.length!==2 || !actions.every(e=>e.tagName==='BUTTON' && e.type==='submit' && !e.disabled)
                        || save.value!=='salvar' || remove.value!=='remover' || !remove.getAttribute('onclick')?.includes('confirm('))
                        throw new Error('Expected event POST buttons for '+id);
                    remove.remove();
                    save.removeAttribute('name');
                    save.removeAttribute('value');
                }
            }else{
                requireField(f,'account_event_action',legacy?'salvar':'vincular').value='vincular';
                if(!legacy){
                    const mixed=!!f.querySelector('[name=id_evento][value="47"]');
                    requireField(f,'event_batch_token',mixed?'b'.repeat(64):'').remove();
                    for(const field of f.querySelectorAll('button,select,[name=id_evento]')){
                        const disabled=field.name==='id_evento' ? Number(field.value)<47 : !mixed;
                        if(field.disabled!==disabled) throw new Error('Incorrect batch control state');
                        field.disabled=false;
                    }
                }
            }
        }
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
    if(doc.querySelector('a[href*="account_event_action" i]')) throw new Error('Unsafe event action link');
    if(baseline) doc.querySelectorAll('a[href*="account_voucher_action="]').forEach(link=>link.remove());
    if(doc.querySelector('a[href*="account_voucher_action" i]')) throw new Error('Unsafe voucher action link');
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

async function checkEvents(p,panel,state,width){
    const batch=panel.locator('form:has([name=account_event_action][value=vincular])');
    assert.deepEqual(await batch.locator('[name=id_evento]:disabled').evaluateAll(items=>items.map(e=>e.value)),['44','45','46']);
    if(state==='globalEdit'){
        const mark=batch.getByRole('button',{name:'Marcar todos'});
        const checked=()=>batch.locator('[name=id_evento]:checked').evaluateAll(items=>items.map(e=>e.value));
        await mark.click();
        assert.deepEqual(await checked(),['47','48']);
        await batch.getByRole('button',{name:'Limpar'}).click();
        assert.deepEqual(await checked(),[]);
        await mark.click();
        await batch.locator('[name=status]').selectOption('PENDENTE');
        const sent=await submit(p,batch.locator('button[type=submit]'));
        assert.deepEqual([sent.account_event_action,sent.id_conta,sent.status,sent.business_account_access_csrf,sent.event_batch_token],
            ['vincular','12','PENDENTE','demo&csrf','b'.repeat(64)]);
        assert.deepEqual(await p.evaluate(()=>window.lastEventIds),['47','48']);
        if([390,1440].includes(width))
            await batch.screenshot({path:path.join(dir,'events-'+width+'.png'),animations:'disabled'});
    }else{
        assert.ok(await batch.locator('button[type=submit]').isDisabled());
        assert.ok(await batch.getByText('Todos os eventos encontrados já estão vinculados.',{exact:false}).isVisible());
    }
    const row=panel.locator('form.accounts-event-row:has([name=id_evento][value="45"])');
    await row.locator('[name=status]').selectOption('ATIVO');
    const saved=await submit(p,row.locator('button[value=salvar]'));
    assert.deepEqual(saved,{account_event_action:'salvar',id_conta:'12',id_evento:'45',id_conta_evento:'745',
        event_version:'5000045',status:'ATIVO',business_account_access_csrf:'demo&csrf'});
    const remove=row.locator('button[value=remover]');
    await p.evaluate(()=>{window.lastForm=null;});
    p.once('dialog',dialog=>dialog.dismiss());
    await remove.click();
    assert.equal(await p.evaluate(()=>window.lastForm),null);
    p.once('dialog',dialog=>dialog.accept());
    assert.deepEqual(await submit(p,remove),{...saved,account_event_action:'remover'});
    for(const list of [panel.locator('.accounts-event-search-list'),panel.locator('.accounts-scroll-list'),p.locator('#accountDetailModal .modal-body')]){
        assert.ok(await list.evaluate(el=>el.scrollWidth<=el.clientWidth+1));
    }
}

async function checkVouchers(p,panel,state,width){
    if(state==='globalPermissions')
        assert.ok(await p.locator('#accountDetailModal [role=alert]').filter({hasText:'O voucher mudou.'}).isVisible());
    const create=panel.locator('form:has([name=voucher_create_token])');
    const code=create.getByLabel('Código');
    await code.fill('INVALIDO!');
    assert.ok(await code.evaluate(e=>e.validity.patternMismatch));
    await code.fill('TESTE-2027');
    await create.getByLabel('Crédito').fill('199.75');
    await create.getByLabel('Validade').fill('2027-12-31');
    const role=create.getByLabel('Papel no resgate');
    assert.deepEqual(await role.locator('option').evaluateAll(opts=>opts.map(o=>o.value)),['OWNER','ADMIN','OPERADOR','VISUALIZADOR']);
    await role.selectOption('ADMIN');
    await create.getByLabel('Observação').fill('Teste');
    const sent=await submit(p,create.locator('button[type=submit]'));
    assert.deepEqual(sent,{account_voucher_action:'salvar',id_conta:'12',codigo:'TESTE-2027',credito:'199.75',
        data_expiracao:'2027-12-31',papel_resgate:'ADMIN',observacao:'Teste',
        voucher_create_token:'c'.repeat(64),business_account_access_csrf:'demo&csrf'});
    const list=panel.locator('.accounts-voucher-list');
    assert.deepEqual(await list.locator('.accounts-status').allTextContents(),
        ['Disponível','Inativo','Reservado','Resgatado','Expirado','Expirado','Indisponível']);
    assert.deepEqual(await list.locator('[name=id_ad_voucher]').evaluateAll(items=>items.map(e=>e.value)),['81','82','86']);
    for(const [id,action] of [[81,'cancelar'],[82,'reativar'],[86,'cancelar']]){
        const button=list.getByRole('button',{name:action+' voucher PROVA-'+(id-80)});
        await p.evaluate(()=>{window.lastForm=null;});
        p.once('dialog',dialog=>dialog.dismiss());
        await button.click();
        assert.equal(await p.evaluate(()=>window.lastForm),null);
        p.once('dialog',dialog=>dialog.accept());
        assert.deepEqual(await submit(p,button),{account_voucher_action:action,id_conta:'12',id_ad_voucher:String(id),
            voucher_version:String(5020+id),business_account_access_csrf:'demo&csrf'});
        if(width<=768) assert.ok((await button.boundingBox()).height>=44);
    }
    for(const container of [panel.locator('.table-responsive'),p.locator('#accountDetailModal .modal-body')])
        assert.ok(await container.evaluate(el=>el.scrollWidth<=el.clientWidth+1));
    if([390,1440].includes(width) && state==='globalEdit')
        await list.locator('tbody tr').first().screenshot({path:path.join(dir,'voucher-'+width+'.png'),animations:'disabled'});
}

async function checkAdsVouchers(p,width){
    const base='http://localhost/ads/?view=vouchers&fixture=';
    const form=p.locator('#ads-admin-voucher-form');
    await p.goto(base+'adsRestricted');
    assert.equal(await form.count(),0);
    for(const scope of ['PROMOTIONAL','ACCOUNT']){
        await p.goto(base+'adsGlobal');
        assert.equal(await form.getAttribute('method'),'post');
        assert.equal(await form.getAttribute('action'),'./?view=vouchers#admin-vouchers');
        const account=form.getByLabel('Conta autorizada');
        assert.ok(await account.isDisabled());
        assert.ok(await account.isHidden());
        if(scope==='ACCOUNT'){
            await form.locator('[name=voucher_scope][value=ACCOUNT]').check();
            assert.ok(await account.evaluate(e=>e.required));
            await account.selectOption('12');
            await form.getByLabel('Código',{exact:true}).fill('PROMO-2027');
        }
        const button=form.getByRole('button',{name:'Criar voucher'});
        const sent=await submit(p,button);
        assert.deepEqual([sent.ads_v1_action,sent.ads_v1_csrf,sent.voucher_create_token,sent.voucher_scope,sent.voucher_redemption_role],
            ['create_admin_voucher','ads&csrf','d'.repeat(64),scope,'OWNER']);
        assert.equal(sent.voucher_account_id,scope==='ACCOUNT'?'12':undefined);
        assert.equal(sent.voucher_code,scope==='ACCOUNT'?'PROMO-2027':'');
        assert.equal(sent.voucher_amount,'100.00');
        assert.ok(await button.isDisabled());
        assert.equal(await form.getAttribute('aria-busy'),'true');
        assert.ok(await form.evaluate(f=>{
            window.lastForm=null;
            f.requestSubmit();
            return window.lastForm===null;
        }));
        assert.ok(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
        const rect=await button.boundingBox();
        assert.ok(rect.x>=0 && rect.x+rect.width<=width);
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
    assertLayout(await p.evaluate(readLayout), state+" "+width);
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
    if(!global){
        assert.equal(await p.locator('[name=account_action],[name=account_event_action],[name=account_voucher_action]').count(),0);
        assert.equal(await tab('eventos').count(),0);
        assert.equal(await tab('vouchers').count(),0);
    }
    if(restricted || ['admin','directAdmin'].includes(state)){
        assert.equal(await p.locator('[name=account_registration_action],[name=medical_access_action]').count(),0);
        assert.equal(await tab('solicitacoes').count(),0);
    }
    if(state==='none')return;
    if(detail){
        if(state==='globalEdit'){
            assert.ok(await panel('eventos').isVisible());
            assert.ok(await p.locator('#accountDetailModal [role=alert]').filter({hasText:'O vínculo mudou.'}).isVisible());
        }
        for(const name of ['dados','precadastro','acessos','vouchers','eventos','gestoras','usuarios']){
            await tab(name).click();
            assert.equal(await panel(name).isVisible(),true);
            assert.equal(new URL(p.url()).searchParams.get('tab'),name);
            if(name==='eventos') await checkEvents(p,panel(name),state,width);
            if(name==='vouchers') await checkVouchers(p,panel(name),state,width);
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
    if(!global) assert.doesNotMatch((await rows.allTextContents()).join(' '),/@/);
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
        assert.equal(await team.locator('#team-lookup').evaluate(el=>el.form.method),'post');
        assert.doesNotMatch(view('new',state),/paula(?:@|&\#(?:64|x40);|%40)example/i);
        await select.selectOption('201');
        assert.match(await select.innerText(),/201\s*-\s*Paula Reis/);
        assert.doesNotMatch(await select.innerHTML(),/@|example\.test/);
        assert.match(await team.locator('#team-match-text').innerText(),/Paula Reis/);
        assert.doesNotMatch(await team.locator('#team-match-text').innerText(),/@/);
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
    for(const width of [390,1440,320,768,2160]){
        const p=await browser.newPage({viewport:{width,height:844},hasTouch:width<1000,reducedMotion:'reduce'});
        await p.route('**/*',serve);
        await p.addInitScript(()=>document.addEventListener('submit',e=>{
            if(e.defaultPrevented) return;
            e.preventDefault();
            const fields=new FormData(e.target,e.submitter);
            window.lastForm=Object.fromEntries(fields);
            window.lastEventIds=fields.getAll('id_evento');
        }));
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
        await t.test(width+' ads vouchers',async()=>{
            errors.length=0;
            await checkAdsVouchers(p,width);
            assert.deepEqual(errors,[]);
        });
        await p.close();
    }
});
