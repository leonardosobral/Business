component output=false {
    public any function init(required any api, required any reader, required any proof) {
        variables.api=arguments.api;
        variables.reader=arguments.reader;
        variables.proof=arguments.proof;
        return this;
    }

    public struct function selectedClub(required struct matrix, required any clubId) {
        var id=variables.reader.normalizeId(arguments.clubId);
        if (len(id) && arguments.matrix.status EQ "ready") {
            for (var club in arguments.matrix.rows) {
                if (compare(club.id,id) EQ 0 && arrayLen(club.edits)) return club;
            }
        }
        throw(type="ClubMechanics.Input",message="O clube não está disponível para edição. Consulte a matriz novamente.");
    }

    public struct function review(required struct club, required any feature) {
        if (isSimpleValue(arguments.feature)) {
            for (var mechanic in arguments.club.edits) {
                if (compare(mechanic.key,arguments.feature) EQ 0) {
                    return {clubId=arguments.club.id,clubName=arguments.club.name,
                        feature=mechanic.key,label=mechanic.label,enabled=!mechanic.enabled,revision=mechanic.revision};
                }
            }
        }
        throw(type="ClubMechanics.Input",message="Selecione uma mecânica do clube para revisar.");
    }

    public void function save(required struct snapshot, required struct actor, required string nonce) {
        var current=review(selectedClub(variables.reader.load(),arguments.snapshot.clubId),arguments.snapshot.feature);
        if (compare(current.revision,arguments.snapshot.revision) NEQ 0 || current.enabled NEQ arguments.snapshot.enabled) {
            throw(type="ClubMechanics.Input",message="A mecânica mudou desde a revisão. Abra o clube novamente para conferir o estado atual.");
        }
        var path="/admin/clubs/mechanics/" & current.clubId & "/" & current.feature;
        var envelope=variables.proof.signClubMechanic(path,arguments.actor,arguments.nonce,current.enabled,current.revision);
        try {
            var answer=variables.api.call("POST",path,envelope);
            if (compare(variables.reader.normalizeId(answer.club_id ?: ""),current.clubId) EQ 0
                && isSimpleValue(answer.feature ?: "") && compare(answer.feature,current.feature) EQ 0
                && structKeyExists(answer,"enabled") && isInstanceOf(answer.enabled,"java.lang.Boolean") && answer.enabled EQ current.enabled
                && structKeyExists(answer,"revision") && variables.reader.isRevision(answer.revision)
                && compare(answer.revision,current.revision) NEQ 0) return;
        } catch (any failed) {}
        throw(type="ClubMechanics.Unconfirmed",message="O GoRunners não confirmou a alteração. Consulte a matriz para conferir o estado atual.");
    }
}
