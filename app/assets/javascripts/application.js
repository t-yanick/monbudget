// MonBudget — comportements côté navigateur (sans dépendance)
(function () {
  "use strict";

  const QUEUE_KEY = "monbudget_offline_queue";

  function store(key, value) {
    try {
      if (value === undefined) return JSON.parse(localStorage.getItem(key));
      localStorage.setItem(key, JSON.stringify(value));
    } catch (e) { return null; }
  }

  function toast(text, ms) {
    const el = document.createElement("div");
    el.className = "toast";
    el.setAttribute("role", "status");
    el.textContent = text;
    document.body.appendChild(el);
    setTimeout(() => el.remove(), ms || 3200);
  }

  function csrfToken() {
    const meta = document.querySelector('meta[name="csrf-token"]');
    return meta ? meta.content : "";
  }

  // EF4 : confirmation avant suppression (formulaires et liens data-confirm)
  document.addEventListener("submit", (e) => {
    const form = e.target;
    const msg = form.dataset.confirm || (e.submitter && e.submitter.dataset.confirm);
    if (msg && !window.confirm(msg)) e.preventDefault();
  }, true);

  // Afficher / masquer le mot de passe
  document.addEventListener("click", (e) => {
    const btn = e.target.closest(".toggle-pass");
    if (!btn) return;
    const input = btn.parentElement.querySelector("input");
    const show = input.type === "password";
    input.type = show ? "text" : "password";
    btn.textContent = show ? "🙈" : "👁";
    btn.setAttribute("aria-label", show ? "Masquer le mot de passe" : "Afficher le mot de passe");
  });

  // Masquer le solde (bouton œil de l'accueil)
  function applyHidden() {
    const hidden = store("monbudget_hide_balance") === true;
    document.querySelectorAll(".balance").forEach((el) => el.classList.toggle("hidden-amounts", hidden));
  }
  document.addEventListener("click", (e) => {
    if (!e.target.closest("[data-toggle-balance]")) return;
    store("monbudget_hide_balance", !(store("monbudget_hide_balance") === true));
    applyHidden();
  });

  // Montants : "25000" s'affiche "25 000" pendant la saisie
  document.addEventListener("input", (e) => {
    const input = e.target;
    if (!input.matches("[data-money]")) return;
    const digits = input.value.replace(/[^\d]/g, "").replace(/^0+(?=\d)/, "");
    input.value = digits ? Number(digits).toLocaleString("fr-FR").replace(/ | /g, " ") : "";
  });

  // Onglets Revenu / Dépense : repli pour navigateurs sans :has()
  function syncKind(form) {
    const income = form.querySelector("#kind_income");
    if (!income) return;
    const isIncome = income.checked;
    form.querySelectorAll(".grid-income").forEach((g) => (g.style.display = isIncome ? "grid" : "none"));
    form.querySelectorAll(".grid-expense").forEach((g) => (g.style.display = isIncome ? "none" : "grid"));
  }
  document.addEventListener("change", (e) => {
    const form = e.target.closest(".op-form");
    if (form && e.target.name === "operation[kind]") syncKind(form);
  });

  // ---------- EF13 : mode hors ligne ----------
  function queue() { return store(QUEUE_KEY) || []; }
  function setQueue(q) { store(QUEUE_KEY, q); updateOfflineUI(); }

  function updateOfflineUI() {
    document.body.classList.toggle("is-offline", !navigator.onLine);
    const pending = queue().length;
    document.querySelectorAll("[data-pending-count]").forEach((el) => {
      el.textContent = pending ? pending + " opération(s) en attente de synchronisation." : "";
      el.classList.toggle("show", pending > 0);
    });
  }

  // Formulaire d'ajout : sans réseau, on garde l'opération sur l'appareil
  document.addEventListener("submit", (e) => {
    const form = e.target;
    if (!form.matches("[data-offline-queue]") || navigator.onLine || e.defaultPrevented) return;
    e.preventDefault();
    const data = {};
    new FormData(form).forEach((value, key) => {
      if (key !== "authenticity_token") data[key] = value;
    });
    const q = queue();
    q.push({ data: data, savedAt: new Date().toISOString() });
    setQueue(q);
    form.reset();
    toast("Hors ligne : opération gardée sur le téléphone. Elle sera envoyée au retour du réseau.", 4500);
  });

  let syncing = false;
  async function syncQueue() {
    if (syncing || !navigator.onLine) return;
    let q = queue();
    if (!q.length || !csrfToken()) return;
    syncing = true;
    let sent = 0;
    const rejected = [];
    while (q.length) {
      const item = q[0];
      const body = new FormData();
      Object.keys(item.data).forEach((k) => body.append(k, item.data[k]));
      let res;
      try {
        res = await fetch("/operations.json", {
          method: "POST", body: body, credentials: "same-origin",
          headers: { "X-CSRF-Token": csrfToken(), "Accept": "application/json" }
        });
      } catch (err) { break; } // toujours hors ligne
      if (res.status === 401 || res.status === 423) break; // déconnecté ou verrouillé : on réessaiera
      if (res.ok) sent++;
      else if (res.status === 422) {
        const json = await res.json().catch(() => ({}));
        rejected.push((json.errors || []).join(", "));
      } else break;
      q = q.slice(1);
      setQueue(q);
    }
    syncing = false;
    if (sent) toast(sent + " opération(s) synchronisée(s) ✔");
    if (rejected.length) toast("Opération refusée : " + rejected[0], 6000);
    if (sent && document.body.dataset.refreshAfterSync !== undefined) setTimeout(() => location.reload(), 1200);
  }

  window.addEventListener("online", () => { updateOfflineUI(); syncQueue(); });
  window.addEventListener("offline", updateOfflineUI);

  // ---------- PWA : service worker ----------
  function registerServiceWorker() {
    if (!("serviceWorker" in navigator)) return;
    navigator.serviceWorker.register("/service-worker.js").then(() => {
      if (document.body.dataset.loggedIn === undefined) return;
      navigator.serviceWorker.ready.then((reg) => {
        if (reg.active) {
          reg.active.postMessage({ type: "warm", urls: ["/accueil", "/operations/new", "/operations", "/statistiques", "/budgets"] });
        }
      });
    }).catch(() => {});
  }

  // À la connexion / déconnexion : on vide le cache des pages privées
  function clearPrivateCache() {
    if (document.body.dataset.clearCache === undefined || !("caches" in window)) return;
    caches.keys().then((keys) => keys.filter((k) => k.startsWith("monbudget-pages")).forEach((k) => caches.delete(k)));
  }

  document.addEventListener("DOMContentLoaded", () => {
    applyHidden();
    document.querySelectorAll(".op-form").forEach(syncKind);
    updateOfflineUI();
    clearPrivateCache();
    registerServiceWorker();
    syncQueue();
  });
})();
