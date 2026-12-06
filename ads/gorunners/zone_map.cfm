<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"/><cfabort/></cfif>
<cfparam name="zoneMapSelectionOnly" default="false"/>
<cfparam name="zoneMapSelectionField" default="pricing-hex-ids"/>
<cfparam name="zoneMapSelectionLimit" type="integer" default="96"/>
<link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" integrity="sha256-p4NxAoJBhIIN+hmNHrzRCf9tD/miZyoHS5obTRR9BMY=" crossorigin="anonymous">
<link rel="stylesheet" href="/ads/gorunners/map.css?v=3">
<div id="zone-picker"<cfif zoneMapSelectionOnly><cfoutput> data-selection-field="#encodeForHTMLAttribute(zoneMapSelectionField)#" data-selection-limit="#int(zoneMapSelectionLimit)#"</cfoutput></cfif>>
    <div class="zone-toolbar">
        <div class="zone-searchbox">
            <button id="zone-search" type="button" aria-label="Buscar local"><i class="fas fa-search" aria-hidden="true"></i></button>
            <input id="zone-place" type="search" maxlength="180" placeholder="Buscar cidade, bairro ou ID H3" aria-label="Cidade, bairro, coordenadas ou ID do hexágono" role="combobox" aria-autocomplete="list" aria-controls="zone-results" aria-expanded="false" autocomplete="off" />
            <div id="zone-results" role="listbox" aria-label="Sugestões de locais" hidden></div>
        </div>
        <cfif !zoneMapSelectionOnly><details id="zone-filters" class="zone-filters">
            <summary aria-label="Período e filtros do mapa"><i class="far fa-calendar-alt" aria-hidden="true"></i> <span id="zone-period">Período</span> <i class="fas fa-chevron-down zone-caret" aria-hidden="true"></i></summary>
            <div class="zone-filter-panel">
                <strong>Período da campanha</strong>
                <div class="zone-dates">
                <cfif zoneMapDemo>
                    <label>Primeiro dia<input class="form-control" id="demo-start" type="date" required></label>
                    <label>Término exclusivo<input class="form-control" id="demo-end" type="date" required></label>
                <cfelse>
                    <cfoutput><label>Primeiro dia<input class="form-control" id="zone-start" name="zone_start" type="date" value="#encodeForHTMLAttribute(zoneDraft.starts_on)#" required></label>
                    <label>Término exclusivo<input class="form-control" id="zone-end" name="zone_end" type="date" value="#encodeForHTMLAttribute(zoneDraft.ends_on)#" required></label></cfoutput>
                </cfif>
                </div>
                <p>O término é o primeiro dia fora da campanha.</p>
                <label class="zone-check"><input type="checkbox" id="zone-show-empty" aria-controls="zone-map"> <span id="zone-empty-option">Mostrar áreas sem passagens</span></label>
                <button class="zone-tool" type="button" id="zone-close-filters">Concluir</button>
            </div>
        </details></cfif>
    </div>
    <span id="zone-search-status" role="status"></span>
    <div class="zone-grid">
        <div class="zone-canvas">
            <div class="zone-map-frame">
                <div id="zone-map" role="region" tabindex="0" aria-label="Mapa de hexágonos do GoRunners" aria-describedby="zone-help zone-key-help zone-status"></div>
                <span class="zone-aim" aria-hidden="true"></span>
                <div class="zone-map-tools">
                    <button type="button" class="zone-tool" id="zone-locate" title="Minha localização" aria-label="Minha localização"><i class="fas fa-crosshairs" aria-hidden="true"></i></button>
                    <button type="button" class="zone-tool" id="zone-toggle-center" title="Marcar célula do centro" aria-label="Marcar célula do centro" disabled><i class="fas fa-plus-circle" aria-hidden="true"></i></button>
                    <button type="button" class="zone-tool" id="zone-fit" hidden><i class="fas fa-expand" aria-hidden="true"></i> Ver seleção</button>
                </div>
            </div>
            <cfif !zoneMapSelectionOnly><div class="zone-activity" id="zone-activity-controls" hidden>
                <label for="zone-activity-period">Movimento no mapa</label>
                <select id="zone-activity-period" aria-controls="zone-map zone-inspect">
                    <option value="all">Todo o histórico</option>
                    <option value="7d">Últimos 7 dias</option>
                    <option value="30d">Últimos 30 dias</option>
                    <option value="90d">Últimos 90 dias</option>
                    <option value="180d">Últimos 180 dias</option>
                    <option value="365d">Últimos 365 dias</option>
                    <option value="year">Ano civil</option>
                </select>
                <select id="zone-activity-year" aria-label="Ano do movimento no mapa" aria-controls="zone-map zone-inspect" hidden></select>
            </div></cfif>
            <div class="zone-legend" aria-label="Legenda do mapa">
                <cfif !zoneMapSelectionOnly>
                <span><i class="zone-key key-traffic"></i>Com passagens</span>
                <span id="zone-key-empty" hidden><i class="zone-key key-free"></i><span id="zone-key-empty-label">Sem passagens</span></span>
                <span><i class="zone-key key-busy"></i>Reservado ou patrocinado<span id="zone-busy-demo" hidden> (simulação)</span></span>
                <span><i class="zone-key key-naming"></i>Direito de nome</span>
                </cfif>
                <span><i class="zone-key key-selected"></i>Selecionado</span>
            </div>
            <div class="zone-map-status"><span id="zone-status" role="status">Carregando o mapa…</span><button type="button" class="zone-link" id="zone-retry" hidden>Tentar novamente</button></div>
        </div>
        <aside class="zone-sidebar" aria-label="Detalhes do mapa e seleção">
            <section class="zone-card">
                <div class="zone-section-heading"><i class="fas fa-draw-polygon" aria-hidden="true"></i><h2 tabindex="-1">Hexágono</h2></div>
                <p id="zone-inspect-empty"><cfif zoneMapSelectionOnly>Aproxime o mapa para ver os hexágonos desta região.<cfelse>Toque em um hexágono para conferir o movimento, o preço e a disponibilidade.</cfif></p>
                <div id="zone-inspect" hidden>
                    <code id="zone-inspect-id"></code>
                    <cfif !zoneMapSelectionOnly>
                    <p id="zone-inspect-period" class="zone-note">Todo o histórico</p>
                    <dl class="zone-metrics">
                        <div><dt>Passagens</dt><dd id="zone-inspect-passes"></dd></div>
                        <div><dt>Corredores únicos</dt><dd id="zone-inspect-runners" aria-live="polite"></dd></div>
                    </dl>
                    <p id="zone-audience-note" class="zone-note"></p>
                    <dl class="zone-facts">
                        <div><dt>Preço-base por dia</dt><dd id="zone-inspect-price"></dd></div>
                        <div><dt>Faixa de preço</dt><dd id="zone-inspect-tier"></dd></div>
                    </dl>
                    <div id="zone-inspect-availability" class="zone-availability"></div>
                    </cfif>
                </div>
            </section>
            <section class="zone-card zone-basket">
                <div class="zone-section-heading"><i class="fas fa-layer-group" aria-hidden="true"></i><h2><cfif zoneMapSelectionOnly>Áreas da simulação<cfelse>Minha zona</cfif></h2></div>
                <strong id="zone-count" aria-live="polite">0 hexágonos selecionados</strong>
                <p id="zone-help">Clique para adicionar uma área. Clique novamente para remover.</p>
                <p id="zone-key-help" class="visually-hidden">No mapa, use as setas para mover e Enter para selecionar o hexágono do centro.</p>
                <cfif !zoneMapSelectionOnly>
                <button type="button" id="zone-review" class="zone-link" hidden>Rever próxima região</button>
                <div id="zone-quote-error" tabindex="-1" class="zone-error" role="alert" hidden></div>
                <cfif zoneMapDemo>
                    <button type="button" id="demo-quote" class="zone-buy" disabled>Simular cotação</button>
                    <p id="demo-error" class="zone-error" role="alert"></p>
                    <button id="demo-example" type="button" class="zone-link" disabled>Usar área de exemplo</button>
                <cfelse>
                    <button type="submit" id="zone-quote" name="zone_action" value="quote" class="zone-buy" disabled>Consultar preço e disponibilidade</button>
                </cfif>
                </cfif>
                <div class="zone-edit" id="zone-edit">
                    <button type="button" class="zone-link" id="zone-undo" disabled>Desfazer</button>
                    <button type="button" class="zone-link" id="zone-clear" disabled>Limpar seleção</button>
                </div>
                <details class="zone-selection-details" id="zone-selection-details" hidden>
                    <summary>Revisar hexágonos</summary>
                    <div id="zone-review-list" aria-label="Localizar um hexágono"></div>
                    <div id="zone-review-pager" hidden>
                        <button type="button" class="zone-link" id="zone-review-previous">Anterior</button>
                        <span id="zone-review-page"></span>
                        <button type="button" class="zone-link" id="zone-review-next">Próxima</button>
                    </div>
                    <label for="zone-id-list" class="visually-hidden">IDs H3 selecionados</label><textarea id="zone-id-list" class="visually-hidden" rows="2" readonly tabindex="-1"></textarea>
                    <button type="button" class="zone-link" id="zone-copy" disabled>Copiar IDs</button>
                </details>
                <cfif !zoneMapSelectionOnly><input type="hidden" name="zone_hex_ids" id="zone-hex-ids" value="[]" /></cfif>
                <span id="zone-feedback" role="status" class="zone-note"></span>
            </section>
        </aside>
    </div>
</div>
<script defer src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js" integrity="sha256-20nQCchB9co0qIjJZRGuk2/Z9VM+kNiyxNV1lvTlZBo=" crossorigin="anonymous"></script>
<script defer src="/ads/gorunners/vendor/h3-js.umd.js"></script>
<script defer src="/ads/gorunners/place-search.js?v=2"></script>
<script defer src="/ads/gorunners/map.js?v=h3-12"></script>
