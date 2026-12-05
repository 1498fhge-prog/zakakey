/* ===================================================================
   ZakaKey — Control Panel
   Static panel. Talks directly to the GitHub API (no backend, no server).
   The keys.json file stores SHA-256 fingerprints only, never raw keys.
   =================================================================== */

const CFG = {
  filePath: "docs/data/keys.json",
  defaultSalt: "ZakaKey_2026_v1",
  api: "https://api.github.com",
  lsKey: "zakakey.session.v1",
  langKey: "zakakey.lang",
};

const DEMO = new URLSearchParams(location.search).has("demo");
const ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"; // no I L O 0 1
const KEY_PREFIX = "ZAKA";

const state = {
  repo: "",
  token: "",
  branch: "main",
  sha: null,
  data: null,
  lang: "ar",
  search: "",
  filter: "all",
};

/* ------------------------------------------------------------------ */
/* i18n                                                                */
/* ------------------------------------------------------------------ */
const I18N = {
  ar: {
    brandSub: "نظام أكواد التحقق",
    loginLead: "اربط اللوحة بمستودع GitHub الخاص بك. كل شي مجاني، بدون سيرفر.",
    repoLabel: "المستودع (owner/repo)",
    tokenLabel: "رمز الوصول الشخصي (GitHub Token)",
    branchLabel: "الفرع",
    loginBtn: "دخول للوحة التحكم",
    hintHow: "ما عندك رمز؟ أنشئ واحد من",
    hintScope: "مع صلاحية repo (أو Fine-grained: Contents = Read & write).",
    logout: "خروج",
    statTotal: "إجمالي الأكواد",
    statActive: "نشِطة",
    statUsed: "مربوطة بجهاز",
    statExpired: "منتهية",
    genTitle: "إنشاء أكواد جديدة",
    genSub: "الكود يظهر لك مرة واحدة فقط — احفظه قبل ما تسكّر النافذة",
    genCount: "العدد",
    genDuration: "المدة",
    genDevice: "جهاز محدد (اختياري)",
    genNote: "ملاحظة (اسم العميل)",
    genBtn: "توليد",
    listTitle: "الأكواد",
    listSub: "الملف يحتوي بصمات مشفّرة فقط — الأكواد الأصلية غير محفوظة",
    fAll: "الكل", fActive: "نشِطة", fUsed: "مربوطة بجهاز", fDisabled: "معطّلة", fExpired: "منتهية",
    thKey: "الكود", thStatus: "الحالة", thExpires: "ينتهي", thDevice: "الجهاز", thNote: "ملاحظة", thActions: "إجراءات",
    emptyMsg: "ما في أكواد بعد — ولّد أول كود من فوق",
    dur1: "يوم واحد", dur3: "٣ أيام", dur10: "١٠ أيام",
    dur30: "٣٠ يوم", dur90: "٩٠ يوم", dur180: "١٨٠ يوم", dur365: "سنة", durLife: "مدى الحياة",
    stActiveShort: "نشط", stDisabled: "معطّل", stExpired: "منتهي", stLife: "مدى الحياة",
    confirmDel: "تحذير: الأكواد الأصلية غير محفوظة في الملف.\nإذا حذفت هذا السجل، الكود يطلع من الخدمة نهائياً.\n\nتأكيد الحذف؟",
    delBtn: "حذف", enableBtn: "تفعيل", disableBtn: "تعطيل", renewBtn: "تجديد", copyBtn: "نسخ",
    genDone: "تم توليد الأكواد — انسخها الآن",
    genWarn: "هذا آخر مرة تشوف فيها الأكواد. الملف يحفظ بصمة مشفّرة فقط، ما يقدر يسترجعها أحد — ولا أنت.",
    copyAll: "نسخ الكل", close: "تم، سكّرت",
    savedOk: "تم الحفظ في GitHub",
    loginFail: "فشل الدخول — تأكد من اسم المستودع والرمز",
    netFail: "خطأ في الاتصال بـ GitHub",
    fileMissing: "ملف keys.json غير موجود في المستودع",
    refreshed: "تم التحديث",
    invalidRepo: "اكتب اسم المستودع بالشكل: username/repo",
    noToken: "أدخل رمز الوصول",
    searchPh: "بحث…",
    deleted: "تم الحذف",
    bindingNone: "—",
    devTitle: "كود التحقق",
  },
  en: {
    brandSub: "License key system",
    loginLead: "Connect the panel to your GitHub repo. Free forever, no server.",
    repoLabel: "Repository (owner/repo)",
    tokenLabel: "Personal access token",
    branchLabel: "Branch",
    loginBtn: "Sign in",
    hintHow: "No token? Create one at",
    hintScope: "with repo scope (or fine-grained: Contents = Read & write).",
    logout: "Log out",
    statTotal: "Total keys",
    statActive: "Active",
    statUsed: "Device-bound",
    statExpired: "Expired",
    genTitle: "Generate new keys",
    genSub: "Shown once only — save them before closing",
    genCount: "Count",
    genDuration: "Duration",
    genDevice: "Bind to device (optional)",
    genNote: "Note (customer name)",
    genBtn: "Generate",
    listTitle: "Keys",
    listSub: "The file stores hashes only — raw keys are never saved",
    fAll: "All", fActive: "Active", fUsed: "Device-bound", fDisabled: "Disabled", fExpired: "Expired",
    thKey: "Key", thStatus: "Status", thExpires: "Expires", thDevice: "Device", thNote: "Note", thActions: "Actions",
    emptyMsg: "No keys yet — generate your first one above",
    dur1: "1 day", dur3: "3 days", dur10: "10 days",
    dur30: "30 days", dur90: "90 days", dur180: "180 days", dur365: "1 year", durLife: "Lifetime",
    stActiveShort: "active", stDisabled: "disabled", stExpired: "expired", stLife: "lifetime",
    confirmDel: "Warning: raw keys are not stored anywhere.\nDeleting this record revokes the key permanently.\n\nDelete?",
    delBtn: "Delete", enableBtn: "Enable", disableBtn: "Disable", renewBtn: "Renew", copyBtn: "Copy",
    genDone: "Keys generated — copy them now",
    genWarn: "This is the last time you'll see these keys. Only fingerprints are stored — nobody can recover them, not even you.",
    copyAll: "Copy all", close: "Done",
    savedOk: "Saved to GitHub",
    loginFail: "Login failed — check repo name and token",
    netFail: "GitHub connection error",
    fileMissing: "keys.json not found in repo",
    refreshed: "Refreshed",
    invalidRepo: "Use the form: username/repo",
    noToken: "Enter your access token",
    searchPh: "Search…",
    deleted: "Deleted",
    bindingNone: "—",
    devTitle: "Activation key",
  },
};

const T = (k) => (I18N[state.lang] && I18N[state.lang][k]) || k;

function applyLang() {
  document.documentElement.lang = state.lang;
  document.documentElement.dir = state.lang === "ar" ? "rtl" : "ltr";
  document.querySelectorAll("[data-i18n]").forEach((el) => {
    const k = el.getAttribute("data-i18n");
    if (T(k)) el.textContent = T(k);
  });
  const s = document.getElementById("search-input");
  if (s) s.placeholder = T("searchPh");
  ["lang-btn", "lang-btn-login"].forEach((id) => {
    const el = document.getElementById(id);
    if (el) el.textContent = state.lang === "ar" ? "EN" : "ع";
  });
  render();
}

/* ------------------------------------------------------------------ */
/* utils                                                               */
/* ------------------------------------------------------------------ */
const $ = (id) => document.getElementById(id);

function toast(msg, kind = "") {
  const host = $("toasts");
  const el = document.createElement("div");
  el.className = "toast " + kind;
  el.textContent = msg;
  host.appendChild(el);
  setTimeout(() => {
    el.style.transition = "opacity .3s, transform .3s";
    el.style.opacity = "0";
    el.style.transform = "translateY(8px)";
    setTimeout(() => el.remove(), 320);
  }, 2600);
}

function b64encode(str) {
  const bytes = new TextEncoder().encode(str);
  let bin = "";
  bytes.forEach((b) => (bin += String.fromCharCode(b)));
  return btoa(bin);
}

function b64decode(b64) {
  const bin = atob(b64.replace(/\s/g, ""));
  const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
  return new TextDecoder().decode(bytes);
}

function normalizeKey(raw) {
  return String(raw || "").toUpperCase().replace(/[^A-Z0-9]/g, "");
}

async function sha256Hex(str) {
  const buf = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(str));
  return Array.from(new Uint8Array(buf))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function randomId() {
  const b = crypto.getRandomValues(new Uint8Array(4));
  return "zk_" + Array.from(b).map((x) => x.toString(16).padStart(2, "0")).join("");
}

function randomKey() {
  const n = 16;
  const bytes = crypto.getRandomValues(new Uint8Array(n));
  let out = "";
  for (let i = 0; i < n; i++) out += ALPHABET[bytes[i] % ALPHABET.length];
  const groups = out.match(/.{1,4}/g) || [];
  return KEY_PREFIX + "-" + groups.join("-");
}

function fmtDate(iso) {
  if (!iso) return T("stLife");
  const d = new Date(iso);
  if (isNaN(d)) return "—";
  const p = (x) => String(x).padStart(2, "0");
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`;
}

function isExpired(rec) {
  if (!rec.expires) return false;
  return new Date(rec.expires).getTime() < Date.now();
}

function recStatus(rec) {
  if (rec.status === "disabled") return "disabled";
  if (isExpired(rec)) return "expired";
  return "active";
}

/* ------------------------------------------------------------------ */
/* GitHub API                                                          */
/* ------------------------------------------------------------------ */
async function gh(path, opts = {}) {
  const res = await fetch(CFG.api + path, {
    ...opts,
    headers: {
      Accept: "application/vnd.github+json",
      Authorization: "Bearer " + state.token,
      "X-GitHub-Api-Version": "2022-11-28",
      ...(opts.headers || {}),
    },
  });
  const text = await res.text();
  let json = null;
  try { json = text ? JSON.parse(text) : null; } catch (_) {}
  if (!res.ok) {
    const err = new Error((json && json.message) || `HTTP ${res.status}`);
    err.status = res.status;
    err.body = json;
    throw err;
  }
  return json;
}

async function loadFile() {
  const path = `/repos/${state.repo}/contents/${CFG.filePath}`;
  try {
    const res = await gh(`${path}?ref=${encodeURIComponent(state.branch)}`);
    state.sha = res.sha;
    const raw = b64decode(res.content);
    state.data = JSON.parse(raw);
    if (!state.data.keys) state.data.keys = [];
  } catch (e) {
    if (e.status === 404) {
      // create it
      state.sha = null;
      state.data = { schema: 1, salt: CFG.defaultSalt, updated: new Date().toISOString(), keys: [] };
      await saveFile("initialize keys.json");
    } else {
      throw e;
    }
  }
}

async function saveFile(message) {
  state.data.updated = new Date().toISOString();
  if (DEMO) return; // preview mode: keep everything local
  const content = b64encode(JSON.stringify(state.data, null, 2) + "\n");
  const path = `/repos/${state.repo}/contents/${CFG.filePath}`;
  const body = { message, content, branch: state.branch };
  if (state.sha) body.sha = state.sha;
  const res = await gh(path, { method: "PUT", body: JSON.stringify(body) });
  state.sha = res.content.sha;
}

/* ------------------------------------------------------------------ */
/* rendering                                                           */
/* ------------------------------------------------------------------ */
function render() {
  if (!state.data) return;
  const keys = state.data.keys || [];

  const counts = { total: keys.length, active: 0, used: 0, expired: 0 };
  keys.forEach((k) => {
    const st = recStatus(k);
    if (st === "active") counts.active++;
    if (st === "expired") counts.expired++;
    if (k.device) counts.used++;
  });
  $("st-total").textContent = counts.total;
  $("st-active").textContent = counts.active;
  $("st-used").textContent = counts.used;
  $("st-expired").textContent = counts.expired;

  const body = $("keys-body");
  const q = state.search.trim().toLowerCase();
  const rows = keys
    .filter((k) => {
      const st = recStatus(k);
      if (state.filter !== "all") {
        if (state.filter === "used") { if (!k.device) return false; }
        else if (st !== state.filter) return false;
      }
      if (!q) return true;
      return (
        (k.note || "").toLowerCase().includes(q) ||
        (k.device || "").toLowerCase().includes(q) ||
        (k.id || "").toLowerCase().includes(q) ||
        (k.hash || "").slice(0, 10).includes(q)
      );
    })
    .slice()
    .sort((a, b) => String(b.created).localeCompare(String(a.created)));

  if (!rows.length) {
    body.innerHTML = "";
    $("empty-state").hidden = false;
    $("empty-state").querySelector("div:last-child").textContent = T("emptyMsg");
    return;
  }
  $("empty-state").hidden = true;

  body.innerHTML = rows
    .map((k) => {
      const st = recStatus(k);
      const badgeCls = st === "active" ? "badge-active" : st === "expired" ? "badge-expired" : "badge-disabled";
      const badgeTxt = st === "active" ? T("stActiveShort") : st === "expired" ? T("stExpired") : T("stDisabled");
      const disabledNow = k.status === "disabled";
      return `<tr>
        <td>
          <div class="row-key mono" dir="ltr">${k.id}</div>
          <div class="row-note mono" dir="ltr">${(k.hash || "").slice(0, 12)}…</div>
        </td>
        <td><span class="badge ${badgeCls}">${badgeTxt}</span></td>
        <td class="mono" dir="ltr">${fmtDate(k.expires)}</td>
        <td class="mono row-note" dir="ltr" style="max-width:180px;overflow:hidden;text-overflow:ellipsis" title="${k.device || ""}">${k.device || T("bindingNone")}</td>
        <td class="row-note">${escapeHtml(k.note || "")}</td>
        <td>
          <div class="row-actions">
            <button class="btn btn-sm" data-act="renew" data-id="${k.id}">${T("renewBtn")}</button>
            <button class="btn btn-sm" data-act="toggle" data-id="${k.id}">${disabledNow ? T("enableBtn") : T("disableBtn")}</button>
            <button class="btn btn-sm btn-danger" data-act="del" data-id="${k.id}">${T("delBtn")}</button>
          </div>
        </td>
      </tr>`;
    })
    .join("");
}

function escapeHtml(s) {
  return String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}

/* ------------------------------------------------------------------ */
/* actions                                                             */
/* ------------------------------------------------------------------ */
async function generateKeys(ev) {
  ev.preventDefault();
  const btn = $("gen-btn");
  const count = Math.max(1, Math.min(50, parseInt($("gen-count").value, 10) || 1));
  const duration = parseInt($("gen-duration").value, 10);
  const device = $("gen-device").value.trim() || null;
  const note = $("gen-note").value.trim() || "";

  btn.disabled = true;
  const oldHtml = btn.innerHTML;
  btn.innerHTML = '<span class="spin"></span>';

  try {
    const salt = state.data.salt || CFG.defaultSalt;
    const plain = [];
    const now = new Date();
    const added = [];

    for (let i = 0; i < count; i++) {
      const k = randomKey();
      const hash = await sha256Hex(normalizeKey(k) + salt);
      let expires = null;
      if (duration > 0) {
        const d = new Date(now.getTime() + duration * 86400000);
        expires = d.toISOString();
      }
      const rec = {
        id: randomId(),
        hash,
        status: "active",
        created: now.toISOString(),
        expires,
        device,
        note,
      };
      added.push(rec);
      state.data.keys.push(rec);
      plain.push(k);
    }

    try {
      await saveFile(`add ${count} key(s)`);
    } catch (err) {
      // roll back so the local view doesn't drift from the repo
      const ids = new Set(added.map((r) => r.id));
      state.data.keys = state.data.keys.filter((r) => !ids.has(r.id));
      throw err;
    }
    render();
    showGenerated(plain);
    $("gen-note").value = "";
  } catch (e) {
    toast(e.message || T("netFail"), "err");
  } finally {
    btn.disabled = false;
    btn.innerHTML = oldHtml;
  }
}

function showGenerated(list) {
  const host = $("modal-host");
  const lock = document.createElement("div");
  lock.className = "modal-back";
  lock.innerHTML = `
    <div class="modal">
      <h3>${T("genDone")}</h3>
      <p>${list.length} ${T("thKey").toLowerCase()}</p>
      <div class="warn-line">${T("genWarn")}</div>
      <div class="key-reveal mono" dir="ltr">${list.join("<br>")}</div>
      <div class="modal-actions">
        <button class="btn" data-a="copyall">${T("copyAll")}</button>
        <button class="btn btn-primary" data-a="close">${T("close")}</button>
      </div>
    </div>`;
  host.appendChild(lock);
  lock.addEventListener("click", async (e) => {
    const a = e.target.closest("[data-a]");
    if (!a) return;
    if (a.dataset.a === "copyall") {
      try {
        await navigator.clipboard.writeText(list.join("\n"));
        toast("✓", "ok");
      } catch (_) { toast("copy failed", "err"); }
    } else {
      lock.remove();
    }
  });
}

async function onTableClick(e) {
  const btn = e.target.closest("[data-act]");
  if (!btn) return;
  const id = btn.dataset.id;
  const act = btn.dataset.act;
  const rec = state.data.keys.find((k) => k.id === id);
  if (!rec) return;

  try {
    if (act === "toggle") {
      rec.status = rec.status === "disabled" ? "active" : "disabled";
      await saveFile(`${rec.status === "disabled" ? "disable" : "enable"} ${id}`);
    } else if (act === "renew") {
      if (!rec.expires) { toast(T("stLife"), "ok"); return; }
      const DAY = 86400000;
      let days = 10;
      if (rec.created) {
        const orig = Math.round((new Date(rec.expires) - new Date(rec.created)) / DAY);
        if (orig > 0) days = orig;
      }
      const base = new Date(rec.expires).getTime() > Date.now() ? new Date(rec.expires) : new Date();
      rec.expires = new Date(base.getTime() + days * DAY).toISOString();
      rec.status = "active";
      await saveFile(`renew ${id}`);
    } else if (act === "del") {
      if (!confirm(T("confirmDel"))) return;
      state.data.keys = state.data.keys.filter((k) => k.id !== id);
      await saveFile(`delete ${id}`);
      toast(T("deleted"), "ok");
    }
    render();
    toast(T("savedOk"), "ok");
  } catch (err) {
    toast(err.message || T("netFail"), "err");
  }
}

/* ------------------------------------------------------------------ */
/* login / session                                                     */
/* ------------------------------------------------------------------ */
async function doLogin(ev) {
  ev.preventDefault();
  const repo = $("repo-input").value.trim().replace(/^https?:\/\/github\.com\//, "").replace(/\/$/, "");
  const token = $("token-input").value.trim();
  const branch = $("branch-input").value.trim() || "main";

  if (!/^[\w.-]+\/[\w.-]+$/.test(repo)) return toast(T("invalidRepo"), "err");
  if (!token) return toast(T("noToken"), "err");

  const btn = $("login-btn");
  btn.disabled = true;
  const old = btn.textContent;
  btn.innerHTML = '<span class="spin"></span>';

  try {
    state.repo = repo;
    state.token = token;
    state.branch = branch;
    await gh("/user");
    await loadFile();
    localStorage.setItem(CFG.lsKey, JSON.stringify({ repo, token, branch }));
    enterApp();
    toast(T("savedOk"), "ok");
  } catch (e) {
    state.repo = state.token = "";
    toast(e.status === 401 || e.status === 404 ? T("loginFail") : e.message || T("netFail"), "err");
  } finally {
    btn.disabled = false;
    btn.textContent = old;
  }
}

function enterApp() {
  $("login-view").style.display = "none";
  $("app-view").style.display = "block";
  $("repo-tag").textContent = state.repo;
  render();
}

function logout() {
  localStorage.removeItem(CFG.lsKey);
  location.reload();
}

/* ------------------------------------------------------------------ */
/* boot                                                                */
/* ------------------------------------------------------------------ */
async function boot() {
  const savedLang = localStorage.getItem(CFG.langKey);
  state.lang = savedLang || ((navigator.language || "ar").startsWith("ar") ? "ar" : "en");
  applyLang();

  $("login-form").addEventListener("submit", doLogin);
  $("gen-form").addEventListener("submit", generateKeys);
  $("keys-body").addEventListener("click", onTableClick);
  $("logout-btn").addEventListener("click", logout);
  const toggleLang = () => {
    state.lang = state.lang === "ar" ? "en" : "ar";
    localStorage.setItem(CFG.langKey, state.lang);
    applyLang();
  };
  $("lang-btn").addEventListener("click", toggleLang);
  $("lang-btn-login").addEventListener("click", toggleLang);
  $("refresh-btn").addEventListener("click", async () => {
    try {
      await loadFile();
      render();
      toast(T("refreshed"), "ok");
    } catch (e) { toast(e.message || T("netFail"), "err"); }
  });
  $("search-input").addEventListener("input", (e) => { state.search = e.target.value; render(); });
  $("filter-select").addEventListener("change", (e) => { state.filter = e.target.value; render(); });

  if (DEMO) {
    const now = Date.now();
    state.repo = "demo/ZakaKey";
    state.sha = "demo";
    state.data = {
      schema: 1,
      salt: CFG.defaultSalt,
      updated: new Date().toISOString(),
      keys: [
        { id: "zk_a1b2c3", hash: "628edc5164f9d450a9ed97a4833866effcde62823e21df07dbcae015b39dc125", status: "active", created: new Date(now - 86400000 * 5).toISOString(), expires: new Date(now + 86400000 * 25).toISOString(), device: null, note: "Ahmed — 30d" },
        { id: "zk_d4e5f6", hash: "3c9b1d7e4f2a8c5b6e9d0a1f3b7c8d2e4f6a9b0c1d3e5f7a9b2c4d6e8f0a1b3c", status: "active", created: new Date(now - 86400000 * 12).toISOString(), expires: null, device: "00008030-001A2B3C4D5E6F70", note: "Sultan — lifetime" },
        { id: "zk_g7h8i9", hash: "9f8e7d6c5b4a39281706f5e4d3c2b1a09f8e7d6c5b4a39281706f5e4d3c2b1a0", status: "active", created: new Date(now - 86400000 * 20).toISOString(), expires: new Date(now - 86400000 * 2).toISOString(), device: null, note: "expired example" },
        { id: "zk_j1k2l3", hash: "1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b", status: "disabled", created: new Date(now - 86400000 * 30).toISOString(), expires: null, device: null, note: "refunded — disabled" },
      ],
    };
    enterApp();
    setTimeout(() => toast(state.lang === "ar" ? "وضع المعاينة — التعديلات ما تنحفظ" : "Preview mode — changes are not saved"), 400);
    return;
  }

  const saved = localStorage.getItem(CFG.lsKey);
  if (saved) {
    try {
      const s = JSON.parse(saved);
      state.repo = s.repo; state.token = s.token; state.branch = s.branch || "main";
      await loadFile();
      enterApp();
      return;
    } catch (_) {
      localStorage.removeItem(CFG.lsKey);
    }
  }
}

document.addEventListener("DOMContentLoaded", boot);
