from comum import *
def modify(name,pairs):
 p=B/name
 t=p.read_text()
 for a,b in pairs:
  assert a in t,(p,a)
  t=t.replace(a,b)
 p.write_text(t)
modify('estudos/includes/StudyAccess.cfc',[
 ('• Preparar a base versionada com os dados disponíveis até 16/12. Manter os congelamentos anteriores.', '• Controle mensal congelado no notebook (execução 360). Em 16/12, 6.876.963 participações de 2026, com resultados até 13/12. Conferir a carga física e o recibo antes de validar.'),
 ('• Reprocessar desde janeiro. A consulta de 16/12 encontrou 451.641 participações adicionais entre janeiro e setembro.', '• Reprocessar desde janeiro. Na consulta de 16/12, o mesmo período da prévia antiga ganhou 451.641 participações. Não somar apenas o último trimestre.'),
 ('• Conferir os pré-cadastros e representantes na página de primeiro acesso. Os 95 vouchers do lote anterior venceram sem resgate.', '• Landing mantida. Nova campanha em rascunho. Conferir pré-cadastros e representantes. Os 95 vouchers do lote anterior venceram sem resgate.'),
 ("(c.status='ACTIVE' AND (c.inicio_em IS NULL", "(p.codigo<>'previa-2026-q3' AND c.status='ACTIVE' AND (c.inicio_em IS NULL"),
 ('            var changed=db("UPDATE estudo.campanhas SET status=', '''            if(status=="ACTIVE"){
                var setup=one(db("SELECT c.codigo,p.codigo AS produto,p.status,p.publicacao_id FROM estudo.campanhas c
                    JOIN estudo.produtos p ON p.id=c.produto_id WHERE c.id=:id FOR SHARE OF p",{id=idp(campaignId)}));
                if(setup.produto=="previa-2026-q3") throw(type="StudyAccess.Conflict",message="A distribuição desta edição foi encerrada.");
                if(setup.status!="ACTIVE" || !len(setup.publicacao_id)) throw(type="StudyAccess.Conflict",message="Publique primeiro o conteúdo autorizado para esta campanha.");
                if(setup.codigo=="abraceo-anual-2026" && !partnerReady())
                    throw(type="StudyAccess.Conflict",message="Confira a aprovação do contrato e a versão dos destaques públicos antes de ativar a campanha.");
            }
            var changed=db("UPDATE estudo.campanhas SET status='''),
 ('SELECT id,produto_id,status FROM estudo.campanhas WHERE id=:id FOR SHARE','SELECT c.id,c.produto_id,c.status,p.codigo AS produto FROM estudo.campanhas c JOIN estudo.produtos p ON p.id=c.produto_id WHERE c.id=:id FOR SHARE OF c,p'),
 ('if(campaign.status!="ACTIVE")','if(campaign.produto=="previa-2026-q3" || campaign.status!="ACTIVE")'),
 ('    public struct function adminCampaign(','''    // The partner sees only the approved public extract. The paid reader has its own product.
    public boolean function partnerReady() {
        var q=db("SELECT c.id FROM estudo.campanhas c
            JOIN estudo.produtos p ON p.id=c.produto_id
            JOIN estudo.produtos annual ON annual.id=c.beneficio_produto_id AND annual.codigo='anual-2026'
            JOIN estudo.web_publicacoes w ON w.id=p.publicacao_id AND w.ano=p.ano
            JOIN estudo.notebook_runs r ON r.id=w.run_id AND r.frozen AND r.status='ok' AND NOT r.truncated
            WHERE c.codigo='abraceo-anual-2026' AND c.beneficio_percentual=50
              AND p.codigo='previa-anual-2026' AND p.status='ACTIVE' AND p.tipo='PREVIA'
              AND w.payload->>'edicao'='previa-anual-2026' AND w.payload->>'periodo_inicio'='2026-01-01'
              AND w.payload->>'periodo_fim'='2026-12-31' AND jsonb_typeof(w.payload->'indicadores')='array'
              AND w.payload=r.result->'rows'->0->'payload' AND jsonb_array_length(w.payload->'indicadores')>0
              AND (SELECT a.detalhes->>'completed' FROM estudo.auditoria_comercial a
                WHERE a.entidade='launch_checklist' AND a.entidade_id=annual.id AND a.acao='LAUNCH_STEP_VALIDATION'
                AND a.detalhes->>'release'=:release AND a.detalhes->>'step'='acordo-abraceo' ORDER BY a.id DESC LIMIT 1)='true'",
            {release=p(launchReleaseKey())});
        return q.recordCount==1;
    }
    public struct function adminCampaign(''')])
modify("estudos/includes/FirstAccess.cfc",[
 ("abraceo-primeiro-acesso","abraceo-anual-2026"),("previa-2026-q3","previa-anual-2026"),
 ("private void function available() {","public boolean function isOpen() {"),
 ("if(!q.recordCount) throw(type='StudyAccess.Access',message='O primeiro acesso à prévia está temporariamente indisponível.');","""return q.recordCount==1 && variables.study.partnerReady();
    }
    private void function available() {
        if(!isOpen()) throw(type='StudyAccess.Access',message='O acesso antecipado da ABRACEO ainda não está aberto.');"""),
 ("c.beneficio_percentual IN (0,50)","c.beneficio_percentual=50"),
 ("var result={'user':u,'companies':[],'representatives':[]};","var result={'user':u,'companies':[],'representatives':[],'available':isOpen()};"),
 ("'reader_url':'/estudos/leitor/?ano=2026'","'reader_url':'/estudos/previa-anual/'"),
 ("abraceo-20261011-v1","abraceo-anual-2026-v1"),
 ("metodo,nome,email,funcao,observacoes)","metodo,nome,email,funcao,observacoes,declaracao_versao)"),
 ("VALUES(:c,:u,:a,:m,:n,:e,:f,:o)","VALUES(:c,:u,:a,:m,:n,:e,:f,:o,'abraceo-anual-2026-v1')"),
 ("var saved=db(\"INSERT INTO estudo.primeiro_acesso_representantes","""if(!structKeyExists(annualBenefit,'status') || annualBenefit.status!='ELIGIBLE' || annualBenefit.percentual!=50 || annualBenefit.produto_codigo!='anual-2026')
                throw(type='StudyAccess.Conflict',message='A equipe precisa conferir o benefício antes de concluir o acesso.');
            var saved=db("INSERT INTO estudo.primeiro_acesso_representantes"""),
 ("private struct function cnpjGrant(required struct u)", "private struct function cnpjGrant(required struct u,required any companyId)"),
 ("access=cnpjGrant(u);","access=cnpjGrant(u,c.id_conta);"),
 ("voucherId=q.id[1];","""voucherId=q.id[1];
            var binding=db("SELECT id_conta FROM estudo.primeiro_acesso_convites WHERE voucher_id=:v",{v=p(voucherId,'cf_sql_bigint')});
            if(binding.recordCount && binding.id_conta[1]!=companyId) throw(type='StudyAccess.Access',message='Confira a empresa vinculada ao seu convite.');"""),
 ("voucherId=created.id[1];","""voucherId=created.id[1];
            db('INSERT INTO estudo.primeiro_acesso_convites(voucher_id,id_conta) VALUES(:v,:c)',{v=p(voucherId,'cf_sql_bigint'),c=p(companyId,'cf_sql_bigint')});""")])
modify("estudos/primeiro-acesso/index.cfm",[
 ("<cfinclude template=\"../_context.cfm\"/>",'''<cfinclude template="../_context.cfm"/>
<cfset campaignOpen=new estudos.includes.FirstAccess().init().isOpen()/>'''),
 ("20261009-3","anual-20261216"),("20261104-beneficio50","anual-20261216"),
 ("Sua empresa já está <br>um passo à frente.","O ano da corrida, <br>em primeira mão."),
 ("Encontre seu pré-cadastro, confira os dados e confirme quem representa a empresa. A prévia profissional do Brasil que Corre Provas espera por você.","Conheça os destaques de <strong>Brasil que Corre Provas 2026</strong> antes da divulgação pública. A prévia traz uma seleção de dados do ano e comparações com 2025."),
 ("50% na compra antecipada do anual.","50% de desconto no estudo completo."),
 ("Ao resgatar seu convite ou confirmar o primeiro acesso por CNPJ, o direito à compra antecipada da edição anual de 2026 com 50% de desconto fica registrado na sua conta pessoal.","Quando a campanha abrir, confirme sua empresa com o voucher ou CNPJ. Sua conta pessoal terá acesso antecipado à prévia pública e o desconto ficará registrado para a compra da edição anual completa."),
 ("<cfif NOT studyActor>",'''<cfif NOT campaignOpen><section class="card"><span class="tag">EM PREPARAÇÃO</span><h2>Resgates ainda não disponíveis.</h2><p>A abertura depende da confirmação da parceria. Os convites da edição anterior expiraram.</p><a class="button secondary" href="/estudos/?interesse=anual">Registrar interesse no anual →</a></section></cfif>
<cfif NOT studyActor AND campaignOpen>'''),
 ('<cfelse>\n<input type="hidden" id="csrf"', '<cfelseif studyActor>\n<input type="hidden" id="csrf"'),
 ('id="lookup-panel" class="card"','id="lookup-panel" class="card" hidden'),
 ('<form id="issue">','<form id="issue" hidden>'),
 ('<a href="/estudos/#convite">Não encontrou sua empresa?</a>', 'Se sua empresa não aparecer, confira os dados com a equipe responsável pelo convite.'),
 ('Abrir prévia profissional','Abrir destaques da edição anual'),('/estudos/leitor/?ano=2026','/estudos/previa-anual/'),('Janeiro a setembro de 2026','Janeiro a dezembro de 2026'),('na compra antecipada do anual de 2026','na compra do anual de 2026')])
modify('estudos/primeiro-acesso/primeiro-acesso.js',[
 ("admin=Boolean(data.user.is_admin);","admin=Boolean(data.user.is_admin);$('lookup-panel').hidden=!data.available;$('issue').hidden=!data.available||!admin;")])
modify('estudos/index.cfm',[('50% de desconto na compra antecipada do estudo anual completo','50% de desconto na compra do estudo anual completo')])
modify('estudos/biblioteca.js',[('Você tem 50% de desconto na compra antecipada.', 'Você tem 50% de desconto na compra do anual.'),("benefit+'% na compra antecipada'", "benefit+'% na compra do anual'")])
modify('services/accountDelegation/RequestBoundary.cfc',[("var studyReader=listFind('/estudos/leitor/,","var studyReader=listFind('/estudos/previa-anual/,/estudos/previa-anual/index.cfm,/estudos/leitor/,")])
modify('estudo/anual/index.cfm',[('Base disponível: Jan–Set. Temas em revisão; não divulgar como fechamento anual.', 'Leitor com a base histórica até setembro. Confira os novos dados de dezembro na carga anual.'), ('<a href="/estudo/">Notebook e fontes →','<a href="/estudo/anual/carga.cfm">Conferir carga anual →')])
