<cfprocessingdirective pageencoding="utf-8"/>
<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="403"/><cfabort/></cfif>
<cfscript>
noticeCourse=toString(qModalidades.id_evento_percurso);
noticeItem=VARIABLES.startNoticeEditor[noticeCourse];
noticeSamePost=VARIABLES.startNoticePost && compare(FORM.id_evento_percurso,noticeCourse)==0;
noticeData=noticeItem.saved;
noticeLabel="Sem comunicado";
if (noticeItem.published) {
    noticeReview=mid(noticeData.reviewed,9,2) & "/" & mid(noticeData.reviewed,6,2) & "/" & left(noticeData.reviewed,4) & " às " & right(noticeData.reviewed,5);
    noticeDeadline=mid(noticeData.validUntil,9,2) & "/" & mid(noticeData.validUntil,6,2) & "/" & left(noticeData.validUntil,4) & " às " & right(noticeData.validUntil,5);
    noticeExpired=compare(noticeItem.currentTime,noticeData.validUntil)>=0;
    noticeLabel=noticeExpired ? "Revisão vencida" : (noticeData.status=="confirmed" ? "Confirmada" : "A confirmar");
}
noticeCsrf=csrfGenerateToken(VARIABLES.startNoticeService.csrfKey(VARIABLES.startNoticeAccess,noticeCourse,noticeItem.stamp));
noticeFormUrl="/eventos/?id_evento=" & noticeItem.id_evento & "&sessao=percursos";
for (noticeFilter in ["preset","periodo","busca","regiao","cidade","estado","id_agrega_evento","agregador_tag","mostrar"]) {
    if (structKeyExists(URL,noticeFilter) && isSimpleValue(URL[noticeFilter]) && len(URL[noticeFilter]))
        noticeFormUrl &= "&" & noticeFilter & "=" & encodeForURL(URL[noticeFilter]);
}
noticeFormUrl &= "##comunicado-" & noticeCourse;
</cfscript>
<cfoutput>
<details class="mt-3 border-top pt-3" id="comunicado-#noticeCourse#"<cfif noticeSamePost> open</cfif>>
    <summary class="fw-bold mb-2">Largada e kit · #encodeForHTML(noticeLabel)#</summary>
    <cfif noticeSamePost AND VARIABLES.startNoticeSuccess>
        <div class="alert alert-success" role="status">
            <cfif FORM.notice_operation EQ "withdraw">Comunicado retirado.<cfelse>Comunicado publicado para este percurso.</cfif>
        </div>
    </cfif>
    <cfif noticeItem.published>
        <p class="small">Revisado em #encodeForHTML(noticeReview)#. Validade até #encodeForHTML(noticeDeadline)#, no horário de Brasília.</p>
    </cfif>
    <cfif NOT noticeItem.canPublish>
        <p class="small">Confira em Dados se o site oficial começa com https:// e se a prova e o dia do percurso estão ativos e dentro do prazo.</p>
    </cfif>
</cfoutput>
<cfif noticeItem.canPublish OR noticeItem.published>
    <form method="post" action="<cfoutput>#encodeForHTMLAttribute(noticeFormUrl)#</cfoutput>">
        <cfinclude template="../../includes/parts/business_delegation_form.cfm"/>
        <cfoutput>
        <input type="hidden" name="action" value="salvar_comunicado_largada">
        <input type="hidden" name="id_evento" value="#noticeItem.id_evento#">
        <input type="hidden" name="id_evento_percurso" value="#noticeCourse#">
        <input type="hidden" name="notice_csrf" value="#encodeForHTMLAttribute(noticeCsrf)#">
        <input type="hidden" name="notice_stamp" value="#encodeForHTMLAttribute(noticeItem.stamp)#">
        <cfif noticeItem.canPublish>
            <p>O aviso vale por até sete dias. Para renovar, confira a fonte oficial e publique de novo.</p>
            <div class="row g-3">
                <label class="col-12 col-lg-7 text-break">Comunicado oficial em #encodeForHTML(noticeItem.host)#
                    <input class="form-control" type="url" name="notice_url" maxlength="2048" required placeholder="https://#encodeForHTMLAttribute(noticeItem.host)#/..." value="#encodeForHTMLAttribute(noticeData.url ?: '')#">
                </label>
                <label class="col-12 col-lg-5">Situação da largada
                    <select class="form-select" name="notice_status">
                        <option value="pending">A confirmar</option>
                        <option value="confirmed"<cfif (noticeData.status ?: '') EQ "confirmed"> selected</cfif>>Confirmada</option>
                    </select>
                </label>
                <p class="small mb-0">Se a largada estiver a confirmar, só o comunicado será divulgado. Para confirmar, preencha horário e local.</p>
                <label class="col-12 col-md-4">Hora local
                    <input type="time" class="form-control" name="notice_time" value="#encodeForHTMLAttribute(noticeData.startTime ?: noticeItem.listed_time)#">
                </label>
                <label class="col-12 col-md-8">Local da largada
                    <input class="form-control" name="notice_place" maxlength="220" value="#encodeForHTMLAttribute(noticeData.place ?: '')#">
                </label>
                <label class="col-12 col-md-6">Local anterior, se mudou
                    <input class="form-control" name="notice_previous_place" maxlength="220" value="#encodeForHTMLAttribute(noticeData.previousPlace ?: '')#">
                </label>
                <label class="col-12 col-md-6">Acesso pelo Google Maps
                    <input class="form-control" type="url" name="notice_route" maxlength="2048" placeholder="https://www.google.com/maps/dir/..." value="#encodeForHTMLAttribute(noticeData.route ?: '')#">
                </label>
                <fieldset class="col-12">
                    <legend class="h6">Retirada do kit (opcional)</legend>
                    <div class="row g-2">
                        <label class="col-12 col-lg-4">Local
                            <input class="form-control" name="notice_kit_place" maxlength="220" value="#encodeForHTMLAttribute(noticeData.kitPlace ?: '')#">
                        </label>
                        <label class="col-12 col-lg-4">Dias e horários
                            <input class="form-control" name="notice_kit_window" maxlength="220" placeholder="Sábado, das 9h às 18h" value="#encodeForHTMLAttribute(noticeData.kitWindow ?: '')#">
                        </label>
                        <label class="col-12 col-lg-4">Encerramento (Brasília)
                            <input class="form-control" name="notice_kit_until" type="datetime-local" value="#encodeForHTMLAttribute(replace(noticeData.kitUntil ?: '',' ','T'))#">
                        </label>
                    </div>
                </fieldset>
            </div>
            <label class="d-block my-3"><input type="checkbox" required name="notice_checked" value="1"> Conferi o comunicado oficial desta prova e deste percurso.</label>
            <button class="btn btn-primary" type="submit" name="notice_operation" value="publish">Publicar comunicado</button>
        </cfif>
        <cfif noticeItem.published>
            <details class="mt-3">
                <summary>Retirar comunicado</summary>
                <p class="small mt-2">A ficha voltará a usar os dados cadastrados do percurso.</p>
                <button type="submit" class="btn btn-outline-danger" formnovalidate name="notice_operation" value="withdraw">Confirmar retirada</button>
            </details>
        </cfif>
        </cfoutput>
    </form>
</cfif>
</details>
