component output=false {
    variables.keyPath="/etc/runnerhub-business-gorunners/business-actor.pem";
    variables.keyOwnerUid=0;
    variables.routePattern="^/admin/clubs/mechanics/[1-9][0-9]{0,15}/[a-z_]{1,48}$";

    public struct function verifiedActor(required struct authSession, required struct requestActor) {
        var actor=new services.BusinessAuthSession().identity(arguments.authSession);
        if (structIsEmpty(actor) || !isSimpleValue(actor.sub) || !reFind("^[A-Za-z0-9_-]{1,255}$",actor.sub)
            || actor.id NEQ (arguments.requestActor.id ?: 0)
            || !isSimpleValue(arguments.requestActor.sub ?: "") || compare(actor.sub,arguments.requestActor.sub ?: "") NEQ 0) return {};
        return {id=actor.id,sub=actor.sub};
    }

    public boolean function ready() {
        try {
            privateKey();
            return true;
        } catch (any unavailable) {
            return false;
        }
    }

    public struct function signClubMechanic(required string path, required struct actor, required string nonce,
        required boolean enabled, required string revision) {
        if (!reFind(variables.routePattern,arguments.path) || !reFind("^[a-f0-9]{64}$",arguments.nonce)
            || !reFind("^[0-9]{1,20}$",arguments.revision)) {
            throw(type="ClubMechanics.Input",message="Abra a revisão da mecânica novamente.");
        }
        var evidence=actorClaims(arguments.actor);
        evidence["nonce"]=javaCast("string",arguments.nonce);
        evidence["enabled"]=javaCast("boolean",arguments.enabled);
        evidence["expected_revision"]=javaCast("string",arguments.revision);
        return writeEnvelope(arguments.path,evidence);
    }

    public struct function profileHeaders(required string uuid, required struct actor) {
        if (!reFind("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",arguments.uuid)) {
            throw(type="GoRunners.InvalidProfile",message="Perfil inválido.");
        }
        return signedHeaders("/admin/people/" & arguments.uuid & "/profile",arguments.actor);
    }

    public struct function gateReviewHeaders(required string featureKey, required struct actor) {
        if (!reFind("^[a-z0-9_]{1,64}$",arguments.featureKey)) throw(type="GoRunners.InvalidGate",message="Recurso inválido.");
        return signedHeaders("/admin/game/gates/" & arguments.featureKey & "/edit",arguments.actor);
    }

    public struct function auditRequest(required string canonicalQuery, required struct actor) {
        if (len(arguments.canonicalQuery) GT 512 || (len(arguments.canonicalQuery)
            && !reFind("^[a-z_]+=[a-z0-9_-]+(&[a-z_]+=[a-z0-9_-]+)*$",arguments.canonicalQuery))) {
            throw(type="GoRunners.InvalidAuditQuery",message="Filtros de auditoria inválidos.");
        }
        var path="/admin/system/audit" & (len(arguments.canonicalQuery) ? "?" & arguments.canonicalQuery : "");
        return {path=path,headers=signedHeaders(path,arguments.actor)};
    }

    public struct function launchPlanHeaders(required struct actor) {
        return signedHeaders("/admin/system/launch-plan",arguments.actor);
    }

    public struct function pricingReviewHeaders(required struct actor) {
        return signedHeaders("/pricing/business-review",arguments.actor);
    }

    public struct function namingHonoreeHeaders(required string groupId,required struct actor) {
        if (!reFind("^([a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}|[1-9][0-9]{0,18})$",arguments.groupId)) {
            throw(type="Honoree.Input",message="Selecione uma homenagem válida.");
        }
        return signedHeaders("/admin/commerce/naming-rights/honorees/" & arguments.groupId,arguments.actor);
    }

    public struct function namingHonoreeManageHeaders(required struct actor) {
        return signedHeaders("/admin/commerce/naming-rights/honorees/manage",arguments.actor);
    }

    public string function signNamingHonoreeChange(required struct actor,required string nonce,required string action,
        required string groupId,required string revision,required string reason,required string dataJSON) {
        var edit=arguments.action=="edit";
        var create=arguments.action=="create";
        var remove=arguments.action=="remove";
        if (!(edit || create || remove) || !reFind("^[a-f0-9]{64}$",arguments.nonce)
            || (create && (len(arguments.groupId) || len(arguments.revision)))
            || (!create && (!reFind("^([a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}|[1-9][0-9]{0,18})$",arguments.groupId)
                || !reFind("^[a-f0-9]{64}$",arguments.revision)))
            || (remove && len(arguments.dataJSON)) || (!remove && (len(arguments.dataJSON) LT 2 || len(arguments.dataJSON) GT 32768))) {
            throw(type="Honoree.Input",message="Revise os dados da homenagem antes de confirmar.");
        }
        var parser=createObject("java","com.google.gson.JsonParser").init();
        var missing=parser.parse("null");
        var claims=parser.parse(serializeJSON(actorClaims(arguments.actor))).getAsJsonObject();
        claims.addProperty("nonce",javaCast("string",arguments.nonce));
        claims.addProperty("action",javaCast("string",arguments.action));
        claims.addProperty("reason",javaCast("string",arguments.reason));
        if (create) {
            claims.add("group_id",missing);
            claims.add("expected_revision",missing);
        } else {
            claims.addProperty("group_id",javaCast("string",arguments.groupId));
            claims.addProperty("expected_revision",javaCast("string",arguments.revision));
        }
        if (remove) claims.add("data_sha256",missing);
        else claims.addProperty("data_sha256",javaCast("string",lCase(hash(arguments.dataJSON,"SHA-256","UTF-8"))));
        var signedJSON=claims.toString();
        var wrapper=parser.parse("{}").getAsJsonObject();
        wrapper.addProperty("signed",javaCast("string",signedJSON));
        wrapper.addProperty("proof",javaCast("string",proofFor("POST","/admin/commerce/naming-rights/honorees/change",signedJSON)));
        if (remove) wrapper.add("data",missing);
        else wrapper.addProperty("data",javaCast("string",arguments.dataJSON));
        return wrapper.toString();
    }

    public struct function pricingRestoreHeaders(required numeric sourceVersion, required struct actor) {
        return signedHeaders(pricingRestorePath(arguments.sourceVersion),arguments.actor);
    }

    public struct function signPricingRestore(required struct actor, required string nonce,
        required numeric version, required numeric sourceVersion, required string reason) {
        return writeEnvelope(pricingRestorePath(arguments.sourceVersion),
            pricingChangeClaims(arguments.actor,arguments.nonce,arguments.version,arguments.reason));
    }

    public struct function signPricingReview(required struct actor, required string nonce,
        required numeric version, required string reason, required string configJSON) {
        var byteLength=createObject("java","java.lang.reflect.Array").getLength(charsetDecode(arguments.configJSON,"UTF-8"));
        if (byteLength LT 2 || byteLength GT 1048576) throw(type="Pricing.Input",message="Revise a configuração de preços.");
        var evidence=pricingChangeClaims(arguments.actor,arguments.nonce,arguments.version,arguments.reason);
        evidence["config_sha256"]=lCase(hash(arguments.configJSON,"SHA-256","UTF-8"));
        var envelope=writeEnvelope("/pricing/business-review",evidence);
        envelope["config"]=javaCast("string",arguments.configJSON);
        return envelope;
    }

    private string function pricingRestorePath(required numeric version) {
        if (arguments.version LT 1 || arguments.version GT 2147483647 || fix(arguments.version) NEQ arguments.version) {
            throw(type="Pricing.Input",message="Selecione uma versão de preços válida.");
        }
        return "/pricing/business-review/restore/" & int(arguments.version);
    }

    private struct function pricingChangeClaims(required struct actor, required string nonce, required numeric version, required string reason) {
        var auditReason=trim(arguments.reason);
        if (!reFind("^[a-f0-9]{64}$",arguments.nonce) || arguments.version LT 1 || arguments.version GTE 2147483647
            || fix(arguments.version) NEQ arguments.version
            || len(auditReason) LT 5 || len(auditReason) GT 500 || reFind("[\x00-\x1f\x7f]",auditReason)
            || find(chr(133),auditReason) || find(chr(8232),auditReason) || find(chr(8233),auditReason)) {
            throw(type="Pricing.Input",message="Revise a versão e informe um motivo de 5 a 500 caracteres em uma linha.");
        }
        var evidence=actorClaims(arguments.actor);
        evidence["nonce"]=javaCast("string",arguments.nonce);
        evidence["expected_version"]=javaCast("int",arguments.version);
        evidence["reason"]=javaCast("string",auditReason);
        return evidence;
    }

    public struct function backlogHeaders(required struct actor) {
        return signedHeaders("/admin/system/backlog",arguments.actor);
    }

    public struct function importToolsRequest(required numeric days, required struct actor) {
        if (!arrayFind([7,30,90],arguments.days)) throw(type="GoRunners.InvalidImportTools",message="Período inválido.");
        var path="/admin/imports/tools?days=" & numberFormat(arguments.days,"0");
        return {path=path,headers=signedHeaders(path,arguments.actor)};
    }

    public struct function dashboardRankingsHeaders(required struct actor) {
        return signedHeaders("/admin/dashboard/people",arguments.actor);
    }

    public struct function competitionPrizesHeaders(required string id, required struct actor) {
        if (!reFind("^[1-9][0-9]{0,9}$",arguments.id) || val(arguments.id) GT 2147483647) {
            throw(type="GoRunners.InvalidCompetition",message="Competição inválida.");
        }
        return signedHeaders("/admin/game/competitions/" & arguments.id & "/prizes",arguments.actor);
    }

    public struct function signGateMinLevel(required string featureKey, required struct actor, required string nonce,
        required string expectedRevision, required string minLevel, required string reason) {
        var auditReason=trim(arguments.reason);
        if (!reFind("^[a-z0-9_]{1,64}$",arguments.featureKey) || !reFind("^[a-f0-9]{64}$",arguments.nonce)
            || !reFind("^[1-9][0-9]{0,18}$",arguments.expectedRevision)
            || !listFind("iniciante,intermediario,avancado,elite,admin",arguments.minLevel)
            || len(auditReason) LT 5 || len(auditReason) GT 500 || reFind("[\x00-\x1f\x7f]",auditReason)) {
            throw(type="GoRunners.InvalidGate",message="Revise a configuração e o motivo.");
        }
        var evidence=actorClaims(arguments.actor);
        evidence["nonce"]=javaCast("string",arguments.nonce);
        evidence["expected_revision"]=javaCast("string",arguments.expectedRevision);
        evidence["min_level"]=javaCast("string",arguments.minLevel);
        evidence["reason"]=javaCast("string",auditReason);
        return writeEnvelope("/admin/game/gates/" & arguments.featureKey & "/set-min-level",evidence);
    }

    private struct function actorClaims(required struct actor) {
        var claims={};
        claims["actor_id"]=javaCast("long",arguments.actor.id);
        claims["google_sub"]=javaCast("string",arguments.actor.sub);
        claims["iat"]=createObject("java","java.time.Instant").now().getEpochSecond();
        return claims;
    }

    private struct function signedHeaders(required string path, required struct actor) {
        var signedJSON=serializeJSON(actorClaims(arguments.actor));
        var encoder=createObject("java","java.util.Base64").getUrlEncoder().withoutPadding();
        return {
            "X-Business-Actor-Assertion":encoder.encodeToString(charsetDecode(signedJSON,"UTF-8")),
            "X-Business-Actor-Proof":proofFor("GET",arguments.path,signedJSON)
        };
    }

    private struct function writeEnvelope(required string path, required struct evidence) {
        var signedJSON=serializeJSON(arguments.evidence);
        var envelope={};
        envelope["signed"]=signedJSON;
        envelope["proof"]=proofFor("POST",arguments.path,signedJSON);
        return envelope;
    }

    private string function proofFor(required string method, required string path, required string signedJSON) {
        var lf=chr(10);
        var canonical="business-gorunners-v1" & lf & arguments.method & lf & "/api/commerce/v1" & arguments.path & lf & arguments.signedJSON;
        return createObject("java","java.util.Base64").getUrlEncoder().withoutPadding()
            .encodeToString(signBytes(charsetDecode(canonical,"UTF-8")));
    }

    private binary function signBytes(required binary canonical) {
        // Call the public JCA methods on the provider without reflecting into Signature$Delegate.
        var clazz=createObject("java","java.lang.Class");
        var reflection=createObject("java","java.lang.reflect.Array");
        var classType=clazz.forName("java.lang.Class");
        var objectType=clazz.forName("java.lang.Object");
        var signatureType=clazz.forName("java.security.Signature");
        var types=reflection.newInstance(classType,javaCast("int",1));
        var values=reflection.newInstance(objectType,javaCast("int",1));
        var first=javaCast("int",0);
        var signer=createObject("java","java.security.Signature").getInstance("SHA256withRSA");
        reflection.set(types,first,clazz.forName("java.security.PrivateKey"));
        reflection.set(values,first,privateKey());
        signatureType.getMethod("initSign",types).invoke(signer,values);
        reflection.set(types,first,clazz.forName("[B"));
        reflection.set(values,first,arguments.canonical);
        signatureType.getMethod("update",types).invoke(signer,values);
        return signatureType.getMethod("sign",reflection.newInstance(classType,first))
            .invoke(signer,reflection.newInstance(objectType,first));
    }

    private any function privateKey() {
        var file=createObject("java","java.io.File").init(variables.keyPath);
        if (compare(file.getCanonicalPath(),variables.keyPath) NEQ 0
            || !protectedPath(file.getParentFile(),"040000","022")
            || !protectedPath(file,"100000","027")
            || file.length() GT 16384 || file.length() LTE 0) {
            throw(type="ClubMechanics.SigningUnavailable",message="A edição de mecânicas está indisponível.");
        }
        var pem=trim(fileRead(variables.keyPath,"US-ASCII"));
        var keyHeader="-----BEGIN PRIVATE KEY-----";
        var keyFooter="-----END PRIVATE KEY-----";
        if (len(pem) LTE len(keyHeader)+len(keyFooter)
            || compare(left(pem,len(keyHeader)),keyHeader) NEQ 0 || compare(right(pem,len(keyFooter)),keyFooter) NEQ 0) {
            throw(type="ClubMechanics.SigningUnavailable",message="A edição de mecânicas está indisponível.");
        }
        var encoded=reReplace(mid(pem,len(keyHeader)+1,len(pem)-len(keyHeader)-len(keyFooter)),"\s","","all");
        var keySpec=createObject("java","java.security.spec.PKCS8EncodedKeySpec").init(binaryDecode(encoded,"base64"));
        var factory=createObject("java","java.security.KeyFactory").getInstance("RSA");
        var signingKey=factory.generatePrivate(keySpec);
        var specType=createObject("java","java.lang.Class").forName("java.security.spec.RSAPrivateKeySpec");
        var rsaSpec=factory.getKeySpec(signingKey,specType);
        if (rsaSpec.getModulus().bitLength() LT 3072) {
            throw(type="ClubMechanics.SigningUnavailable",message="A edição de mecânicas está indisponível.");
        }
        return signingKey;
    }

    private boolean function protectedPath(required any file, required string fileType, required string deniedPermissions) {
        var noFollow=createObject("java","java.nio.file.LinkOption").NOFOLLOW_LINKS;
        var javaArray=createObject("java","java.lang.reflect.Array");
        var options=javaArray.newInstance(noFollow.getDeclaringClass(),javaCast("int",1));
        javaArray.set(options,javaCast("int",0),noFollow);
        var rawAttributes=createObject("java","java.nio.file.Files").readAttributes(arguments.file.toPath(),"unix:uid,mode",options);
        var attributes=createObject("java","java.util.HashMap").init(rawAttributes);
        var mode=attributes.get("mode");
        // The octal file type mask excludes permission bits.
        return attributes.get("uid") EQ variables.keyOwnerUid
            && bitAnd(mode,inputBaseN("170000",8)) EQ inputBaseN(arguments.fileType,8)
            && bitAnd(mode,inputBaseN(arguments.deniedPermissions,8)) EQ 0;
    }
}
