<dialog class="ri-review ri-express-batch" id="result-import-express-batch" aria-labelledby="express-batch-title" aria-describedby="express-batch-help">
  <header class="ri-review-top">
    <div class="ri-review-line">
      <h2 id="express-batch-title" class="h5 m-0">Cadastro expresso em lote</h2>
      <button type="button" class="btn btn-sm btn-outline-light" data-eb-close>Fechar</button>
    </div>
    <p class="small mt-2 mb-0" id="express-batch-help" data-eb-help></p>
  </header>
  <div class="ri-review-scroll" tabindex="0" role="region" aria-label="Provas para cadastro" data-eb-scroll>
    <div data-eb-list></div>
    <p class="p-4 text-center" role="status" data-eb-empty></p>
  </div>
  <footer class="ri-review-line">
    <div class="small">
      <strong role="status" data-eb-summary></strong>
      <div class="text-muted">O cadastro salva o vínculo. O cron só importa com autorização do provedor.</div>
    </div>
    <div class="ri-review-tools">
      <button type="button" class="btn btn-sm btn-outline-light" data-eb-back hidden>Voltar à edição</button>
      <button type="button" class="btn btn-sm btn-warning" data-eb-review disabled>Revisar seleção</button>
      <button type="button" class="btn btn-sm btn-warning" data-eb-confirm hidden disabled>Criar e vincular</button>
    </div>
  </footer>
  <template data-eb-template>
    <fieldset class="ri-eb-row">
      <legend class="visually-hidden" data-eb-legend></legend>
      <div class="ri-eb-source">
        <label>
          <input type="checkbox" autocomplete="off" data-eb-check/>
          <strong data-eb-title></strong>
        </label>
        <div data-eb-info></div>
        <div class="ri-eb-links">
          <a target="_blank" rel="noopener noreferrer" data-eb-detail></a>
          <a target="_blank" rel="noopener noreferrer" data-eb-public hidden>Resultado</a>
          <a target="_blank" rel="noopener noreferrer" data-eb-url hidden>event.json</a>
        </div>
        <div class="ri-eb-warning" data-eb-warning></div>
      </div>
      <div class="ri-eb-event">
        <label>Nome da prova
          <input type="text" class="form-control form-control-sm" minlength="3" maxlength="180" autocomplete="off" required data-eb-name/>
        </label>
        <label>Início
          <input type="date" class="form-control form-control-sm" required data-eb-start/>
        </label>
        <label>Fim
          <input type="date" class="form-control form-control-sm" data-eb-end/>
        </label>
      </div>
      <div class="ri-eb-place">
        <label>UF
          <select class="form-select form-select-sm" required data-eb-uf>
            <option value="">UF</option>
            <cfloop list="AC,AL,AP,AM,BA,CE,DF,ES,GO,MA,MT,MS,MG,PA,PB,PR,PE,PI,RJ,RN,RS,RO,RR,SC,SP,SE,TO" index="resultImportBatchExpressUf">
              <cfoutput><option value="#resultImportBatchExpressUf#">#resultImportBatchExpressUf#</option></cfoutput>
            </cfloop>
          </select>
        </label>
        <label class="ri-eb-search">Buscar município
          <input type="search" class="form-control form-control-sm" maxlength="100" autocomplete="off" data-eb-search/>
        </label>
        <label class="ri-eb-city">Município no catálogo
          <select class="form-select form-select-sm" required data-eb-city></select>
        </label>
        <label>Tipo
          <select class="form-select form-select-sm" required data-eb-type>
            <option value="">Escolha</option>
            <option value="rua">Rua</option>
            <option value="trail">Trail</option>
            <option value="treino">Treino</option>
          </select>
        </label>
      </div>
      <div class="ri-eb-note" role="status" data-eb-note></div>
    </fieldset>
  </template>
</dialog>
