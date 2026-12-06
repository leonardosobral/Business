(() => {
  "use strict";
  const page = document.querySelector(".accounts-page");
  const tabs = page?.querySelector(".accounts-management-tabs");
  if (!tabs) return;

  // Without JavaScript the review queues stay visible and the links still load
  // their server-rendered panels. Only group queues already rendered for this user.
  const review = tabs.querySelector('[data-account-tab="solicitacoes"]');
  const queues = Array.from(page.querySelectorAll(".accounts-review"));
  if (review && queues.length) {
    const panel = document.createElement("div");
    panel.dataset.accountTabPanel = "solicitacoes";
    panel.className = "accounts-tab-panel d-none";
    panel.append(...queues);
    tabs.after(panel);
    review.parentElement.hidden = false;
  }
  const links = Array.from(tabs.querySelectorAll("[data-account-tab]"));
  const panels = Array.from(page.querySelectorAll("[data-account-tab-panel]"));
  function activate(name, updateUrl) {
    if (!panels.some(panel => panel.dataset.accountTabPanel === name)) return;
    links.forEach(link => {
      const current = link.dataset.accountTab === name;
      link.classList.toggle("active", current);
      if (current) link.setAttribute("aria-current", "page");
      else link.removeAttribute("aria-current");
    });
    panels.forEach(panel => panel.classList.toggle("d-none", panel.dataset.accountTabPanel !== name));
    if (updateUrl) {
      const url = new URL(window.location.href);
      url.searchParams.set("tab", name);
      url.hash = "conta-gerenciamento";
      history.replaceState(history.state, "", url);
    }
  }
  links.forEach(link => link.addEventListener("click", event => {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    activate(link.dataset.accountTab, true);
  }));
  const params = new URLSearchParams(location.search);
  const showReviews = review && (review.hasAttribute("data-review-error") ||
    ["solicitacoes", "solicitacoes-saude"].includes(params.get("tab")) ||
    location.hash === "#solicitacoes-saude" || params.get("sucesso") === "solicitacao_recusada");
  activate(showReviews ? "solicitacoes" : tabs.querySelector(".active")?.dataset.accountTab, false);
  if (review) window.addEventListener("hashchange", () => {
    if (location.hash === "#solicitacoes-saude") {
      activate("solicitacoes", false);
      document.getElementById("solicitacoes-saude")?.scrollIntoView();
    }
  });

  // Show the server's outcome inside the open detail dialog instead of behind it.
  if (tabs.closest("#accountDetailModal")) {
    page.querySelectorAll(".business-page-body > .alert[role=alert]").forEach(message => tabs.before(message));
  }

  const match = page.querySelector("#team-match");
  if (match) {
    const describe = () => { page.querySelector("#team-match-text").textContent = match.selectedOptions[0]?.text || ""; };
    match.addEventListener("change", describe);
    describe();
  }

  const filter = page.querySelector("[data-team-filter]");
  if (!filter) return;
  const normalize = text => text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
  // Index saved values only, not all the assignable profiles inside each select.
  const rows = Array.from(page.querySelectorAll(".accounts-user-row"), row => {
    const fields = Array.from(row.querySelectorAll(".accounts-cell, .accounts-status, select option:checked"));
    return {row, text: normalize(fields.map(field => field.textContent).join(" "))};
  });
  const count = page.querySelector("[data-team-count]");
  function applyFilter() {
    const terms = normalize(filter.value).split(/\s+/);
    let matches = 0;
    rows.forEach(({row, text}) => {
      row.hidden = !terms.every(term => term === "ativo" ? /\bativo\b/.test(text) : text.includes(term));
      if (!row.hidden) matches++;
    });
    count.textContent = matches ? matches + " de " + rows.length : "Nenhum usuário encontrado";
  }
  filter.closest(".team-filter").hidden = false;
  filter.addEventListener("input", applyFilter);
  applyFilter();
})();
