component output=false {
    public any function init(string datasource='runner_dba',string accountDatasource='runnerhub') {
        variables.ds=arguments.datasource;
        variables.accounts=createObject('component','services.ComparadorIdentityAccounts').init(arguments.accountDatasource);
        variables.scopes=[
            {scope='principal-2025',title='Brasil que Corre Provas · 2025',year=2025,kind='principal'},
            {scope='principal-2026-q3',title='Brasil que Corre Provas · Jan–Set 2026',year=2026,kind='principal'},
            {scope='maratonas-2025',title='Maratonas do Brasil · 2025',year=2025,kind='maratonas'},
            {scope='maratonas-2026-q3',title='Maratonas do Brasil · Jan–Set 2026',year=2026,kind='maratonas'}
        ];
        return this;
    }
    private query function db(required string sql,struct params={}) {
        var result=queryExecute(arguments.sql,arguments.params,{datasource=variables.ds,timeout=15});
        return isNull(local.result)?queryNew(''):local.result;
    }
    private struct function p(required any value,string type='cf_sql_varchar') {return {value=arguments.value,cfsqltype=arguments.type};}
    private string function randomToken() {
        var bytes=binaryDecode(repeatString('00',32),'hex');
        createObject('java','java.security.SecureRandom').getInstance('NativePRNGNonBlocking').nextBytes(bytes);
        return reReplace(toBase64(bytes),'[=]','','all').replace('+','-','all').replace('/','_','all');
    }
    private string function digest(required string value) {return lCase(hash(arguments.value,'SHA-256','UTF-8'));}
    private boolean function equal(required string a,required string b) {
        return createObject('java','java.security.MessageDigest').isEqual(charsetDecode(arguments.a,'UTF-8'),charsetDecode(arguments.b,'UTF-8'));
    }
    private void function setIdentityCookie(required string name,string value='',boolean clear=false) {
        if(!listFind('__Host-rr-study-login,__Host-rr-study-identity',arguments.name)
            || (!arguments.clear && !reFind('^[A-Za-z0-9_-]{43}$',arguments.value)))
            throw(type='StudyPress.Validation',message='Sessão inválida.');
        getPageContext().getResponse().addHeader('Set-Cookie',arguments.name&'='&(arguments.clear?'':arguments.value)&'; Path=/; Secure; HttpOnly; SameSite=Lax'&(arguments.clear?'; Max-Age=0':''));
    }
    private numeric function portalUserId() {
        if(!structKeyExists(REQUEST,'Usuario') || !isObject(REQUEST.Usuario)
            || !structKeyExists(REQUEST.Usuario,'logado') || !REQUEST.Usuario.logado
            || !structKeyExists(REQUEST.Usuario,'id') || !isValid('integer',REQUEST.Usuario.id) || val(REQUEST.Usuario.id)<=0) return 0;
        return val(REQUEST.Usuario.id);
    }
    public string function csrf() {
        var userId=portalUserId();
        lock scope='session' type='exclusive' timeout=5 {
            if(!structKeyExists(SESSION,'rrStudyPressCsrf') || !isStruct(SESSION.rrStudyPressCsrf)
                || SESSION.rrStudyPressCsrf.userId!=userId)
                SESSION.rrStudyPressCsrf={token=randomToken(),userId=userId};
            return SESSION.rrStudyPressCsrf.token;
        }
    }
    public boolean function verifyCsrf(required any token) {
        REQUEST.rrStudyPressCsrfVerified=false;
        if(CGI.REQUEST_METHOD!='POST' || !isSimpleValue(arguments.token)) return false;
        var expected=csrf();
        if(!equal(toString(arguments.token),expected)) return false;
        if(structKeyExists(CGI,'HTTP_ORIGIN') && len(CGI.HTTP_ORIGIN)
            && compareNoCase(CGI.HTTP_ORIGIN,'https://'&listFirst(CGI.HTTP_HOST,':'))!=0) return false;
        REQUEST.rrStudyPressCsrfVerified=true;
        return true;
    }
    private void function requireMutation() {
        if(CGI.REQUEST_METHOD!='POST' || !structKeyExists(REQUEST,'rrStudyPressCsrfVerified') || !REQUEST.rrStudyPressCsrfVerified)
            throw(type='StudyPress.Csrf',message='Recarregue a página para continuar.');
    }
    // A legacy id cookie is only an additional restriction, never the identity authority.
    public struct function identity() {
        var userId=portalUserId();
        if(!userId || !structKeyExists(SESSION,'rrStudyPressIdentity') || !isStruct(SESSION.rrStudyPressIdentity)
            || !structKeyExists(COOKIE,'__Host-rr-study-identity')) return {};
        var saved=duplicate(SESSION.rrStudyPressIdentity);
        if(!structKeyExists(saved,'id') || saved.id!=userId || !structKeyExists(saved,'expires') || saved.expires<=now()
            || !structKeyExists(saved,'binding') || !equal(saved.binding,digest(COOKIE['__Host-rr-study-identity']&''))
            || !structKeyExists(saved,'email') || !structKeyExists(saved,'sub') || !structKeyExists(saved,'version')) return {};
        var account=variables.accounts.byVerifiedGoogle({email=saved.email,sub=saved.sub});
        if(structIsEmpty(account) || account.id!=saved.id || compare(account.version&'',saved.version&'')!=0) return {};
        return {id=account.id,nome=account.nome,email=saved.email,version=account.version};
    }
    private struct function requireIdentity() {
        var actor=identity();
        if(structIsEmpty(actor)) throw(type='StudyPress.Login',message='Confirme sua conta RoadRunners para continuar.');
        return actor;
    }
    // Atomic counters persist across sessions/restarts. Rejected attempts stay committed.
    private void function limitAttempt(required string operation,numeric verifiedUserId=0,boolean includeIP=true) {
        var buckets=[];
        if(arguments.includeIP) arrayAppend(buckets,'ip:'&CGI.REMOTE_ADDR);
        if(arguments.verifiedUserId>0) arrayAppend(buckets,'user:'&arguments.verifiedUserId);
        var allowed=true;
        for(var bucket in buckets) {
            var q=db("INSERT INTO estudo.imprensa_tentativas(chave_hash,janela_inicio,tentativas)
                VALUES(:key,clock_timestamp(),1)
                ON CONFLICT(chave_hash) DO UPDATE SET
                    tentativas=CASE WHEN estudo.imprensa_tentativas.janela_inicio<=clock_timestamp()-interval '15 minutes' THEN 1 ELSE estudo.imprensa_tentativas.tentativas+1 END,
                    janela_inicio=CASE WHEN estudo.imprensa_tentativas.janela_inicio<=clock_timestamp()-interval '15 minutes' THEN clock_timestamp() ELSE estudo.imprensa_tentativas.janela_inicio END
                RETURNING tentativas<=10 AS allowed",{key=p(digest(arguments.operation&':'&bucket))});
            if(!q.allowed[1]) allowed=false;
        }
        if(!allowed) throw(type='StudyPress.RateLimit',message='Muitas tentativas. Aguarde 15 minutos antes de tentar novamente.');
    }
    public struct function beginLogin() {
        var userId=portalUserId();
        if(!userId) throw(type='StudyPress.Login',message='Entre no RoadRunners para continuar.');
        var binding=randomToken();var loginCsrf=csrf();
        lock scope='session' type='exclusive' timeout=5 {
            SESSION.rrStudyPressLogin={userId=userId,nonce=randomToken(),csrf=loginCsrf,binding=digest(binding),expires=dateAdd('n',10,now())};
        }
        setIdentityCookie('__Host-rr-study-login',binding);
        return {nonce=SESSION.rrStudyPressLogin.nonce,csrf=SESSION.rrStudyPressLogin.csrf};
    }
    public struct function confirmLogin(required string credential,required string token) {
        if(!verifyCsrf(arguments.token)) throw(type='StudyPress.Csrf',message='Recarregue a página para continuar.');
        limitAttempt('google');
        var pending={};
        lock scope='session' type='exclusive' timeout=5 {
            if(structKeyExists(SESSION,'rrStudyPressLogin') && isStruct(SESSION.rrStudyPressLogin)) pending=duplicate(SESSION.rrStudyPressLogin);
            structDelete(SESSION,'rrStudyPressLogin',false);
        }
        setIdentityCookie('__Host-rr-study-login','',true);
        if(structIsEmpty(pending) || pending.expires<=now() || pending.userId!=portalUserId()
            || !equal(pending.csrf,arguments.token) || !structKeyExists(COOKIE,'__Host-rr-study-login')
            || !equal(pending.binding,digest(COOKIE['__Host-rr-study-login']&'')))
            throw(type='StudyPress.Login',message='A confirmação expirou. Tente novamente.');
        lock name='RoadRunners.StudyPressGoogleVerifier.v1' type='exclusive' timeout=5 {
            if(!structKeyExists(APPLICATION,'studyPressGoogleVerifierV1'))
                APPLICATION.studyPressGoogleVerifierV1=createObject('component','services.ComparadorGoogleIdentityVerifier').init();
        }
        var claims=APPLICATION.studyPressGoogleVerifierV1.verify(arguments.credential,pending.nonce);
        var account=variables.accounts.byVerifiedGoogle(claims);
        if(structIsEmpty(account) || account.id!=pending.userId)
            throw(type='StudyPress.Login',message='Use a mesma conta Google com que você está conectado no RoadRunners.');
        limitAttempt('google',account.id,false);
        var browserBinding=randomToken();
        // sessionRotate preserves the pending code hash; no code or identity enters a URL.
        sessionRotate();
        SESSION.rrStudyPressIdentity={id=account.id,email=claims.email,sub=claims.sub,version=account.version,binding=digest(browserBinding),expires=dateAdd('h',8,now())};
        SESSION.rrStudyPressCsrf={token=randomToken(),userId=account.id};
        setIdentityCookie('__Host-rr-study-identity',browserBinding);
        var confirmed={id=account.id,nome=account.nome,email=claims.email,version=account.version};
        // Complete the remembered POST intent inside this verified POST, never in the redirected GET.
        if(hasPendingCode()) redeemActorPending(confirmed);
        return confirmed;
    }
    public void function rememberCode(required string code) {
        requireMutation();
        limitAttempt('code');
        var normalized=lCase(trim(arguments.code));
        if(!reFind('^[a-z0-9][a-z0-9-]{7,63}$',normalized)) throw(type='StudyPress.Validation',message='Confira o código de imprensa recebido.');
        SESSION.rrStudyPressPendingCode={hash=digest(normalized),expires=dateAdd('n',10,now())};
    }
    public boolean function hasPendingCode() {
        return structKeyExists(SESSION,'rrStudyPressPendingCode') && isStruct(SESSION.rrStudyPressPendingCode)
            && structKeyExists(SESSION.rrStudyPressPendingCode,'hash') && structKeyExists(SESSION.rrStudyPressPendingCode,'expires')
            && SESSION.rrStudyPressPendingCode.expires>now();
    }
    public struct function redeem(required string code) {
        requireMutation();requireIdentity();rememberCode(arguments.code);return redeemPending();
    }
    public struct function redeemPending() {
        if(!hasPendingCode()) return {redeemed=false,pending=false,scopes=[]};
        if(CGI.REQUEST_METHOD!='POST') return {redeemed=false,pending=true,scopes=[]};
        requireMutation();
        return redeemActorPending(requireIdentity());
    }
    private struct function redeemActorPending(required struct actor) {
        requireMutation();
        var pending={};
        lock scope='session' type='exclusive' timeout=5 {
            if(hasPendingCode()) pending=duplicate(SESSION.rrStudyPressPendingCode);
            structDelete(SESSION,'rrStudyPressPendingCode',false);
        }
        if(structIsEmpty(pending) || !reFind('^[a-f0-9]{64}$',pending.hash))
            throw(type='StudyPress.Validation',message='Digite novamente seu código de imprensa.');
        limitAttempt('code',arguments.actor.id,false);
        var result={redeemed=false,scopes=[]};
        transaction {
            var q=db("SELECT id,status,email_destinatario,usuario_reservado_id,resgatado_por,
                (expira_em IS NULL OR expira_em>clock_timestamp()) AS valid,
                array_to_json(escopos)::text AS scopes_json
                FROM estudo.imprensa_convites WHERE codigo_hash=:hash FOR UPDATE",{hash=p(pending.hash)});
            if(!q.recordCount || q.usuario_reservado_id[1]!=actor.id || compareNoCase(q.email_destinatario[1],actor.email)!=0
                || q.status[1]=='REVOKED' || (q.status[1]=='READY' && !q.valid[1])
                || (q.status[1]=='ACTIVE' && (isNull(q.resgatado_por[1]) || q.resgatado_por[1]!=actor.id)))
                throw(type='StudyPress.Access',message='Este código não está disponível para esta conta. Use a conta que recebeu o convite.');
            if(q.status[1]=='READY') {
                db("UPDATE estudo.imprensa_convites SET status='ACTIVE',resgatado_por=:user,resgatado_em=clock_timestamp() WHERE id=:id AND status='READY'",
                    {user=p(actor.id,'cf_sql_bigint'),id=p(q.id[1],'cf_sql_bigint')});
                db("INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
                    VALUES(:actor,'PRESS_REDEEM','press_invite',:id,CAST(:details AS jsonb))",
                    {actor=p(actor.id,'cf_sql_bigint'),id=p(q.id[1],'cf_sql_bigint'),details=p(serializeJSON({scopes=deserializeJSON(q.scopes_json[1])}),'cf_sql_longvarchar')});
            }
            result={redeemed=true,scopes=deserializeJSON(q.scopes_json[1])};
        }
        return result;
    }
    private array function authorizedScopes() {
        var actor=identity();if(structIsEmpty(actor)) return [];
        // Expiration concerns an unredeemed invitation only. A granted access lasts until revocation.
        var q=db("SELECT DISTINCT unnest(escopos) AS scope FROM estudo.imprensa_convites
            WHERE status='ACTIVE' AND resgatado_por=:user AND usuario_reservado_id=:user
              AND email_destinatario=:email",{user=p(actor.id,'cf_sql_bigint'),email=p(actor.email)});
        var result=[];for(var i=1;i<=q.recordCount;i++) arrayAppend(result,q.scope[i]);return result;
    }
    // Temporary editorial opening requested on 19/10/2026. Set false to restore invitation access.
    // This only releases the four published editions below, never Business or the annual 2026 edition.
    public boolean function publicPreviewOpen() {return true;}
    public boolean function canRead(required string scope) {
        var supported=false;for(var item in variables.scopes) if(item.scope==arguments.scope) supported=true;
        return supported && (publicPreviewOpen() || arrayFind(authorizedScopes(),arguments.scope)>0);
    }
    public array function catalog() {
        if(publicPreviewOpen()) return duplicate(variables.scopes);
        var allowed=authorizedScopes();var result=[];
        for(var item in variables.scopes) if(arrayFind(allowed,item.scope)) arrayAppend(result,duplicate(item));
        return result;
    }
    public void function logout() {
        requireMutation();
        for(var key in ['rrStudyPressIdentity','rrStudyPressLogin','rrStudyPressPendingCode','rrStudyPressCsrf']) structDelete(SESSION,key,false);
        setIdentityCookie('__Host-rr-study-identity','',true);setIdentityCookie('__Host-rr-study-login','',true);
        REQUEST.rrStudyPressCsrfVerified=false;
    }
}
