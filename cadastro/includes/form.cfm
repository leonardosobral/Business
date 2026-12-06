<form method="post" action="/cadastro/" class="needs-validation cadastro-form" novalidate>
    <input type="hidden" name="acao" value="solicitar_acesso"/>
    <input type="hidden" name="cadastro_csrf" value="<cfoutput>#encodeForHTMLAttribute(SESSION.cadastroGoogleCsrf)#</cfoutput>"/>

    <!--- A identidade confirmada já aparece acima do formulário. --->
    <div hidden>
        <label for="txtNomeResponsavel">Responsável confirmado</label>
        <input type="text" name="nome_responsavel" id="txtNomeResponsavel" class="cadastro-identity-field" maxlength="200"
               value="<cfoutput>#encodeForHTMLAttribute(FORM.nome_responsavel)#</cfoutput>" readonly aria-readonly="true" required/>
        <label for="txtEmailResponsavel">E-mail Google confirmado</label>
        <input type="email" name="email_responsavel" id="txtEmailResponsavel" class="cadastro-identity-field" maxlength="255"
               value="<cfoutput>#encodeForHTMLAttribute(FORM.email_responsavel)#</cfoutput>" readonly aria-readonly="true" required/>
    </div>

    <cfif VARIABLES.cadastroExistingAccountConfirmationRequired>
        <input type="hidden" name="confirmar_conta_existente" value="1"/>
        <div class="alert alert-warning cadastro-alert" role="status" data-confirm-account>
            Este CPF ou CNPJ já está vinculado à conta
            <strong><cfoutput>#encodeForHTML(VARIABLES.cadastroExistingAccountName)#</cfoutput></strong>.
            Ao continuar, você solicitará acesso a essa conta. A liberação depende da aprovação do titular ou da equipe RunnerHub.
        </div>
    </cfif>

    <div class="cadastro-form-section-heading">
        <span>Dados da conta</span>
        <small>Obrigatórios</small>
    </div>
    <div class="cadastro-fields">
        <div class="field">
            <label for="txtNomeEmpresa">Nome profissional ou da empresa</label>
            <input type="text" name="nome_empresa" id="txtNomeEmpresa" maxlength="160"
                   value="<cfoutput>#encodeForHTMLAttribute(FORM.nome_empresa)#</cfoutput>" required/>
            <div id="txtNomeEmpresa-error" class="invalid-feedback" hidden>Informe seu nome profissional ou o nome da empresa.</div>
        </div>

        <div class="field">
            <label for="selTipoPrestador">Tipo de atuação</label>
            <select name="tipo_prestador" id="selTipoPrestador" required>
                <option value="">Selecione uma opção</option>
                <cfloop list="#VARIABLES.cadastroTipoPrestadorList#" item="tipoPrestadorOption">
                    <cfset VARIABLES.cadastroTipoLabel = tipoPrestadorOption/>
                    <cfif tipoPrestadorOption EQ "Agencia">
                        <cfset VARIABLES.cadastroTipoLabel = "Agência"/>
                    <cfelseif tipoPrestadorOption EQ "Midia/Criador">
                        <cfset VARIABLES.cadastroTipoLabel = "Mídia ou criador"/>
                    <cfelseif tipoPrestadorOption EQ "Marca/Patrocinador">
                        <cfset VARIABLES.cadastroTipoLabel = "Marca ou patrocinador"/>
                    </cfif>
                    <cfoutput>
                        <option value="#encodeForHTMLAttribute(tipoPrestadorOption)#" <cfif FORM.tipo_prestador EQ tipoPrestadorOption>selected</cfif>>#encodeForHTML(VARIABLES.cadastroTipoLabel)#</option>
                    </cfoutput>
                </cfloop>
            </select>
            <div id="selTipoPrestador-error" class="invalid-feedback" hidden>Selecione seu tipo de atuação.</div>
        </div>

        <div class="field">
            <label for="selTipoTitular">Tipo de titular</label>
            <select name="tipo_titular" id="selTipoTitular" required>
                <option value="PJ" <cfif FORM.tipo_titular EQ "PJ">selected</cfif>>Pessoa jurídica</option>
                <option value="PF" <cfif FORM.tipo_titular EQ "PF">selected</cfif>>Pessoa física</option>
            </select>
            <div id="selTipoTitular-error" class="invalid-feedback" hidden>Selecione o tipo de titular.</div>
        </div>

        <div class="field">
            <label for="txtDocumentoEmpresa">CPF ou CNPJ</label>
            <input type="text" name="documento" id="txtDocumentoEmpresa" maxlength="20" inputmode="numeric"
                   value="<cfoutput>#encodeForHTMLAttribute(FORM.documento)#</cfoutput>" required/>
            <div id="txtDocumentoEmpresa-error" class="invalid-feedback" hidden>Informe o CPF ou CNPJ do titular.</div>
        </div>
    </div>

    <div class="cadastro-form-section-heading">
        <span>Informações adicionais</span>
        <small>Opcionais</small>
    </div>
    <div class="cadastro-fields">
        <div class="field">
            <label for="txtTelefoneResponsavel">Telefone</label>
            <input type="text" name="telefone_responsavel" id="txtTelefoneResponsavel" maxlength="30" inputmode="tel" autocomplete="tel"
                   value="<cfoutput>#encodeForHTMLAttribute(FORM.telefone_responsavel)#</cfoutput>"/>
        </div>

        <div class="field">
            <label for="txtSiteEmpresa">Site</label>
            <input type="text" name="site" id="txtSiteEmpresa" maxlength="256" inputmode="url" autocomplete="url"
                   value="<cfoutput>#encodeForHTMLAttribute(FORM.site)#</cfoutput>"/>
        </div>

        <div class="field">
            <label for="txtCidadeEmpresa">Cidade</label>
            <input type="text" name="cidade" id="txtCidadeEmpresa" maxlength="128" autocomplete="address-level2"
                   value="<cfoutput>#encodeForHTMLAttribute(FORM.cidade)#</cfoutput>"/>
        </div>

        <div class="field">
            <label for="txtEstadoEmpresa">Estado (UF)</label>
            <input type="text" name="estado" id="txtEstadoEmpresa" maxlength="2" autocapitalize="characters"
                   value="<cfoutput>#encodeForHTMLAttribute(FORM.estado)#</cfoutput>"/>
        </div>

        <div class="field field-wide">
            <label for="txtMensagemCadastro">Como você atua na corrida?</label>
            <textarea name="mensagem" id="txtMensagemCadastro" rows="3"><cfoutput>#encodeForHTML(FORM.mensagem)#</cfoutput></textarea>
        </div>
    </div>

    <button type="submit" class="button button-primary cadastro-submit-button" <cfif NOT VARIABLES.cadastroSolicitacaoTablesReady>disabled</cfif>>
        <b data-submit-label><cfif VARIABLES.cadastroExistingAccountConfirmationRequired>Solicitar acesso a esta conta<cfelse>Enviar solicitação</cfif></b>
        <span aria-hidden="true">→</span>
    </button>

    <cfif NOT VARIABLES.cadastroSolicitacaoTablesReady>
        <div class="alert alert-warning cadastro-alert" role="status">
            O envio de solicitações está indisponível. Tente novamente mais tarde ou fale com a equipe pelo WhatsApp.
        </div>
    </cfif>
</form>

<script>
    (() => {
        'use strict';

        const form = document.querySelector('.cadastro-form');
        const fields = form.querySelectorAll('[required]:not([readonly])');
        const confirmation = form.elements.confirmar_conta_existente;
        if (confirmation) {
            const documentField = form.elements.documento;
            const warning = form.querySelector('[data-confirm-account]');
            const label = form.querySelector('[data-submit-label]');
            const originalLabel = label.textContent;
            const digits = value => value.replace(/\D/g, '');
            function updateConfirmation() {
                const sameAccount = digits(documentField.value) === digits(documentField.defaultValue);
                confirmation.value = sameAccount ? '1' : '0';
                warning.hidden = !sameAccount;
                label.textContent = sameAccount ? originalLabel : 'Enviar solicitação';
            }
            documentField.addEventListener('input', updateConfirmation);
            form.addEventListener('submit', updateConfirmation);
            updateConfirmation();
        }

        function showValidity(field) {
            const message = document.getElementById(field.id + '-error');
            message.hidden = field.validity.valid;
            if (message.hidden) {
                field.removeAttribute('aria-invalid');
                field.removeAttribute('aria-describedby');
            } else {
                field.setAttribute('aria-invalid', 'true');
                field.setAttribute('aria-describedby', message.id);
            }
        }

        fields.forEach(field => field.addEventListener('input', () => {
            if (form.classList.contains('was-validated')) showValidity(field);
        }));

        form.addEventListener('submit', event => {
            form.classList.add('was-validated');
            fields.forEach(showValidity);
            if (!form.checkValidity()) {
                event.preventDefault();
                event.stopPropagation();
                form.querySelector(':invalid').focus();
            }
        });
    })();
</script>
