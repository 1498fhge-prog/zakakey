/* ===================================================================
   ZakaKey — Control Panel
   Static panel. Talks directly to the GitHub API (no backend, no server).
   keys.json stores SHA-256 fingerprints only, never raw keys.
   owner.json stores the owner e-mail + a PBKDF2-SHA256 password hash.
   =================================================================== */

const CFG = {
  filePath: "docs/data/keys.json",
  ownerPath: "docs/data/owner.json",
  defaultSalt: "ZakaKey_2026_v1",
  api: "https://api.github.com",
  lsKey: "zakakey.session.v2",
  langKey: "zakakey.lang",
  unlockKey: "zakakey.unlocked.v1",
  pbkdf2Iter: 200000,
};

const DEMO = new URLSearchParams(location.search).has("demo");
const ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"; // no I L O 0 1
const KEY_PREFIX = "ZAKA";

const state = {
  repo: "",
  token: "",
  branch: "main",
  sha: null,
  ownerSha: null,
  owner: null,
  data: null,
  lang: "ar",
  search: "",
  searchDev: "",
  filter: "all",
  tab: "keys",
  unlocked: false,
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
    connectBtn: "اتصال",
    loginBtn: "دخول للوحة التحكم",
    hintHow: "ما عندك رمز؟ أنشئ واحد من",
    hintScope: "مع صلاحية repo (أو Fine-grained: Contents = Read & write).",
    ownerLead: "هذي اللوحة محمية بحساب المالك. ادخل بريدك وكلمة السر.",
    emailLabel: "البريد الإلكتروني",
    passLabel: "كلمة السر",
    passConfirm: "تأكيد كلمة السر",
    setupLead: "أول مرة — أنشئ حساب المالك (البريد وكلمة السر). بعدها ما حد يقدر يفتح اللوحة غيرك.",
    setupBtn: "حفظ ودخول",
    logout: "خروج",
    statTotal: "إجمالي الأكواد",
    statActive: "نشِطة",
    statUsed: "مربوطة بجهاز",
    statDevices: "أجهزة",
    statBanned: "محظورة",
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
    delBtn: "حذف", enableBtn: "تفعيل", disableBtn: "تعطيل", renewBtn: "تجديد", copyBtn: "نسخ", bindBtn: "ربط جهاز",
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

    tabKeys: "الأكواد", tabDevices: "الأجهزة", tabSettings: "الإعدادات",
    changeConn: "تغيير الاتصال / المستودع",
    ownerTag: "المالك",

    devTitle2: "",
    devPanelTitle: "إدارة الأجهزة",
    devSub: "الأجهزة المربوطة بالأكواد — بس المالك يقدر يطرد جهاز أو يحظره",
    thDeviceId: "معرّف الجهاز", thKeyRef: "الكود", thStatus2: "الحالة", thBound: "مربوط من",
    devActive: "مربوط", devBanned: "محظور", devNoKey: "—",
    kickBtn: "طرد", unbindBtn: "فك الربط", unbanBtn: "رفع الحظر", banBtn: "حظر جهاز",
    confirmKick: "طرد الجهاز معناه:\n• الكود يتعطّل فوراً\n• الجهاز ينحظر وما يقدر يفعّل أي كود ثاني\n\nتأكيد الطرد؟",
    kicked: "تم طرد الجهاز وتعطيل الكود",
    unbindOk: "تم فك الربط",
    banOk: "تم حظر الجهاز",
    unbanOk: "تم رفع الحظر",
    wrongPass: "كلمة السر أو البريد غلط",
    emailInvalid: "اكتب بريد إلكتروني صحيح",
    passShort: "كلمة السر لازم ٦ أحرف على الأقل",
    passMismatch: "كلمتا السر ما متطابقتين",
    emailOk: "تم تغيير البريد",
    passOk: "تم تغيير كلمة السر",
    needDevice: "اكتب معرّف الجهاز",
    bindPrompt: "اكتب معرّف الجهاز (ANDROID_ID / UDID):",
    boundOk: "تم ربط الجهاز بالكود",
    devEmptyMsg: "ما في أجهزة مربوطة بعد — اربط جهاز من جدول الأكواد، أو ولّد كود مع معرّف جهاز",
    searchDevPh: "بحث بالجهاز…",
    banPrompt: "اكتب معرّف الجهاز اللي تريد تحظره:",
    banReason: "السبب (اختياري):",
    accTitle: "حساب المالك",
    accSub: "البريد وكلمة السر اللي تفتح بهن اللوحة — ينحفظوا مشفّرين (PBKDF2)",
    emailChange: "تغيير البريد الإلكتروني",
    emailCurrent: "البريد الحالي",
    emailNew: "البريد الجديد",
    passCurrent: "كلمة السر الحالية",
    passNew: "كلمة السر الجديدة",
    passChange: "تغيير كلمة السر",
    saveBtn: "حفظ",
    connTitle: "الاتصال",
    connSub: "المستودع اللي تنحفظ فيه الأكواد وإعدادات المالك",
    copied: "تم النسخ",
  },
  en: {
    brandSub: "License key system",
    loginLead: "Connect the panel to your GitHub repo. Free forever, no server.",
    repoLabel: "Repository (owner/repo)",
    tokenLabel: "Personal access token",
    branchLabel: "Branch",
    connectBtn: "Connect",
    loginBtn: "Sign in",
    hintHow: "No token? Create one at",
    hintScope: "with repo scope (or fine-grained: Contents = Read & write).",
    ownerLead: "This panel is protected by the owner account. Sign in with your e-mail and password.",
    emailLabel: "E-mail",
    passLabel: "Password",
    passConfirm: "Confirm password",
    setupLead: "First time — create the owner account (e-mail + password). After this, nobody else can open the panel.",
    setupBtn: "Save & sign in",
    logout: "Log out",
    statTotal: "Total keys",
    statActive: "Active",
    statUsed: "Device-bound",
    statDevices: "Devices",
    statBanned: "Banned",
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
    delBtn: "Delete", enableBtn: "Enable", disableBtn: "Disable", renewBtn: "Renew", copyBtn: "Copy", bindBtn: "Bind device",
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

    tabKeys: "Keys", tabDevices: "Devices", tabSettings: "Settings",
    changeConn: "Change connection / repo",
    ownerTag: "Owner",

    devTitle2: "",
    devPanelTitle: "Device management",
    devSub: "Devices bound to keys — only the owner can kick or ban them",
    thDeviceId: "Device ID", thKeyRef: "Key", thStatus2: "Status", thBound: "Bound since",
    devActive: "bound", devBanned: "banned", devNoKey: "—",
    kickBtn: "Kick", unbindBtn: "Unbind", unbanBtn: "Unban", banBtn: "Ban device",
    confirmKick: "Kicking the device will:\n• disable its key immediately\n• ban the device so it can't activate any other key\n\nConfirm?",
    kicked: "Device kicked, key disabled",
    unbindOk: "Device unbound",
    banOk: "Device banned",
    unbanOk: "Device unbanned",
    wrongPass: "Wrong e-mail or password",
    emailInvalid: "Enter a valid e-mail",
    passShort: "Password must be at least 6 characters",
    passMismatch: "Passwords do not match",
    emailOk: "E-mail updated",
    passOk: "Password updated",
    needDevice: "Enter a device ID",
    bindPrompt: "Device ID (ANDROID_ID / UDID):",
    boundOk: "Device bound to key",
    devEmptyMsg: "No devices bound yet — bind one from the keys table, or generate a key with a device ID",
    searchDevPh: "Search device…",
    banPrompt: "Device ID to ban:",
    banReason: "Reason (optional):",
    accTitle: "Owner account",
    accSub: "The e-mail and password that unlock this panel — stored hashed (PBKDF2)",
    emailChange: "Change e-mail",
    emailCurrent: "Current e-mail",
    emailNew: "New e-mail",
    passCurrent: "Current password",
    passNew: "New password",
    passChange: "Change password",
    saveBtn: "Save",
    connTitle: "Connection",
    connSub: "The repo that stores the keys and the owner settings",
    copied: "Copied",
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
  const sd = document.getElementById("search-dev");
  if (sd) sd.placeholder = T("searchDevPh");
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

function normDev(raw) {
  return String(raw || "").trim().toUpperCase();
}

async function sha256Hex(str) {
  const buf = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(str));
  return Array.from(new Uint8Array(buf))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function bytesToHex(bytes) {
  return Array.from(bytes).map((b) => b.toString(16).padStart(2, "0")).join("");
}

function hexToBytes(hex) {
  const clean = String(hex || "").replace(/[^0-9a-f]/gi, "");
  const out = new Uint8Array(clean.length / 2);
  for (let i = 0; i < out.length; i++) out[i] = parseInt(clean.substr(i * 2, 2), 16);
  return out;
}

function randomHex(n) {
  return bytesToHex(crypto.getRandomValues(new Uint8Array(n)));
}

async function pbkdf2Hex(password, saltHex, iter) {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey("raw", enc.encode(password), "PBKDF2", false, ["deriveBits"]);
  const bits = await crypto.subtle.deriveBits(
    { name: "PBKDF2", salt: hexToBytes(saltHex), iterations: iter || CFG.pbkdf2Iter, hash: "SHA-256" },
    key,
    256
  );
  return bytesToHex(new Uint8Array(bits));
}

function randomId() {
  return "zk_" + randomHex(4);
}

function randomKey() {
  const bytes = crypto.getRandomValues(new Uint8Array(16));
  let out = "";
  for (let i = 0; i < 16; i++) out += ALPHABET[bytes[i] % ALPHABET.length];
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

function validEmail(v) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(String(v || "").trim());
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

async function getJsonFile(path) {
  const res = await gh(`/repos/${state.repo}/contents/${path}?ref=${encodeURIComponent(state.branch)}`);
  return { sha: res.sha, json: JSON.parse(b64decode(res.content)) };
}

async function putJsonFile(path, obj, message, sha) {
  if (DEMO) return sha;
  const content = b64encode(JSON.stringify(obj, null, 2) + "\n");
  const body = { message, content, branch: state.branch };
  if (sha) body.sha = sha;
  const res = await gh(`/repos/${state.repo}/contents/${path}`, { method: "PUT", body: JSON.stringify(body) });
  return res.content.sha;
}

async function loadKeys() {
  try {
    const { sha, json } = await getJsonFile(CFG.filePath);
    state.sha = sha;
    state.data = json;
  } catch (e) {
    if (e.status === 404) {
      state.sha = null;
      state.data = { schema: 1, salt: CFG.defaultSalt, updated: new Date().toISOString(), keys: [] };
      await saveKeys("initialize keys.json");
    } else {
      throw e;
    }
  }
  if (!state.data.keys) state.data.keys = [];
  if (!Array.isArray(state.data.bannedDevices)) state.data.bannedDevices = [];
}

async function saveKeys(message) {
  state.data.updated = new Date().toISOString();
  state.sha = await putJsonFile(CFG.filePath, state.data, message, state.sha);
}

async function loadOwner() {
  try {
    const { sha, json } = await getJsonFile(CFG.ownerPath);
    state.ownerSha = sha;
    state.owner = json;
  } catch (e) {
    if (e.status === 404) {
      state.owner = null;
      state.ownerSha = null;
    } else {
      throw e;
    }
  }
}

async function saveOwner(message) {
  state.owner.updated = new Date().toISOString();
  state.ownerSha = await putJsonFile(CFG.ownerPath, state.owner, message, state.ownerSha);
}

/* ------------------------------------------------------------------ */
/* rendering                                                           */
/* ------------------------------------------------------------------ */
function render() {
  if (!state.data) return;
  renderStats();
  renderKeys();
  renderDevices();
  renderSettings();
}

function renderStats() {
  const keys = state.data.keys || [];
  const banned = state.data.bannedDevices || [];
  const counts = { total: keys.length, active: 0, used: 0, expired: 0, banned: banned.length };
  const devices = new Set();
  keys.forEach((k) => {
    const st = recStatus(k);
    if (st === "active") counts.active++;
    if (st === "expired") counts.expired++;
    if (k.device) { counts.used++; devices.add(normDev(k.device)); }
  });
  banned.forEach((b) => devices.add(normDev(b.device)));
  $("st-total").textContent = counts.total;
  $("st-active").textContent = counts.active;
  $("st-used").textContent = counts.used;
  $("st-devices").textContent = devices.size;
  $("st-banned").textContent = counts.banned;
}

function renderKeys() {
  const keys = state.data.keys || [];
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
      const dev = k.device || "";
      return `<tr>
        <td>
          <div class="row-key mono" dir="ltr">${k.id}</div>
          <div class="row-note mono" dir="ltr">${(k.hash || "").slice(0, 12)}…</div>
        </td>
        <td><span class="badge ${badgeCls}">${badgeTxt}</span></td>
        <td class="mono" dir="ltr">${fmtDate(k.expires)}</td>
        <td class="mono row-note" dir="ltr" style="max-width:190px;overflow:hidden;text-overflow:ellipsis" title="${escapeHtml(dev)}">${dev ? escapeHtml(dev) : T("bindingNone")}</td>
        <td class="row-note">${escapeHtml(k.note || "")}</td>
        <td>
          <div class="row-actions">
            <button class="btn btn-sm" data-act="bind" data-id="${k.id}">${dev ? "↺" : T("bindBtn")}</button>
            <button class="btn btn-sm" data-act="renew" data-id="${k.id}">${T("renewBtn")}</button>
            <button class="btn btn-sm" data-act="toggle" data-id="${k.id}">${disabledNow ? T("enableBtn") : T("disableBtn")}</button>
            <button class="btn btn-sm btn-danger" data-act="del" data-id="${k.id}">${T("delBtn")}</button>
          </div>
        </td>
      </tr>`;
    })
    .join("");
}

function deviceRows() {
  const keys = state.data.keys || [];
  const banned = state.data.bannedDevices || [];
  const out = [];
  const seen = new Set();
  keys.forEach((k) => {
    if (!k.device) return;
    const id = normDev(k.device);
    seen.add(id);
    out.push({ device: k.device, key: k, ban: banned.find((b) => normDev(b.device) === id) || null });
  });
  banned.forEach((b) => {
    if (seen.has(normDev(b.device))) return;
    seen.add(normDev(b.device));
    out.push({ device: b.device, key: null, ban: b });
  });
  return out.sort((a, b) => (b.ban ? 1 : 0) - (a.ban ? 1 : 0));
}

function renderDevices() {
  const body = $("dev-body");
  if (!body) return;
  const q = normDev(state.searchDev);
  const rows = deviceRows().filter((r) => !q || normDev(r.device).includes(q));

  if (!rows.length) {
    body.innerHTML = "";
    $("dev-empty").hidden = false;
    $("dev-empty").querySelector("div:last-child").textContent = T("devEmptyMsg");
    return;
  }
  $("dev-empty").hidden = true;

  body.innerHTML = rows
    .map((r) => {
      const k = r.key;
      const st = r.ban ? "banned" : k ? recStatus(k) : "disabled";
      const badge = r.ban
        ? `<span class="badge badge-expired">${T("devBanned")}</span>`
        : st === "active"
          ? `<span class="badge badge-used">${T("devActive")}</span>`
          : `<span class="badge ${st === "expired" ? "badge-expired" : "badge-disabled"}">${st === "expired" ? T("stExpired") : T("stDisabled")}</span>`;
      const actions = r.ban
        ? `<button class="btn btn-sm" data-dact="unban" data-dev="${escapeHtml(r.device)}">${T("unbanBtn")}</button>`
        : `<button class="btn btn-sm btn-danger" data-dact="kick" data-dev="${escapeHtml(r.device)}">${T("kickBtn")}</button>
           <button class="btn btn-sm" data-dact="unbind" data-dev="${escapeHtml(r.device)}">${T("unbindBtn")}</button>`;
      return `<tr>
        <td class="mono" dir="ltr">${escapeHtml(r.device)}</td>
        <td class="mono row-note" dir="ltr">${k ? k.id : T("devNoKey")}</td>
        <td>${badge}</td>
        <td class="mono" dir="ltr">${k ? fmtDate(k.expires) : "—"}</td>
        <td class="row-note">${escapeHtml((k && k.note) || (r.ban && r.ban.note) || "")}</td>
        <td class="mono row-note" dir="ltr">${k ? fmtDate(k.boundAt || k.created) : (r.ban ? fmtDate(r.ban.at) : "—")}</td>
        <td><div class="row-actions">${actions}</div></td>
      </tr>`;
    })
    .join("");
}

function renderSettings() {
  const el = $("email-current");
  if (el) el.value = state.owner ? state.owner.email : "";
  const r = $("conn-repo");
  if (r) r.textContent = state.repo || "—";
  const b = $("conn-branch");
  if (b) b.textContent = state.branch || "—";
}

function escapeHtml(s) {
  return String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}

/* ------------------------------------------------------------------ */
/* mutations                                                           */
/* ------------------------------------------------------------------ */
async function commit(msg, mutate) {
  const before = JSON.stringify(state.data);
  mutate();
  try {
    await saveKeys(msg);
  } catch (e) {
    state.data = JSON.parse(before);
    throw e;
  }
  render();
}

function banDevice(deviceId, keyId, note) {
  const id = normDev(deviceId);
  if (!state.data.bannedDevices.some((b) => normDev(b.device) === id)) {
    state.data.bannedDevices.push({ device: id, keyId: keyId || null, note: note || "", at: new Date().toISOString() });
  }
  state.data.keys.forEach((k) => {
    if (normDev(k.device) === id) k.status = "disabled";
  });
}

/* ------------------------------------------------------------------ */
/* actions: keys                                                       */
/* ------------------------------------------------------------------ */
async function generateKeys(ev) {
  ev.preventDefault();
  const btn = $("gen-btn");
  const count = Math.max(1, Math.min(50, parseInt($("gen-count").value, 10) || 1));
  const duration = parseInt($("gen-duration").value, 10);
  const device = normDev($("gen-device").value) || null;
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
      if (duration > 0) expires = new Date(now.getTime() + duration * 86400000).toISOString();
      const rec = {
        id: randomId(),
        hash,
        status: "active",
        created: now.toISOString(),
        expires,
        device,
        boundAt: device ? now.toISOString() : null,
        note,
      };
      added.push(rec);
      state.data.keys.push(rec);
      plain.push(k);
    }

    try {
      await saveKeys(`add ${count} key(s)`);
    } catch (err) {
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
      await commit(`${rec.status === "disabled" ? "enable" : "disable"} ${id}`, () => {
        rec.status = rec.status === "disabled" ? "active" : "disabled";
      });
    } else if (act === "renew") {
      if (!rec.expires) { toast(T("stLife"), "ok"); return; }
      const DAY = 86400000;
      let days = 10;
      if (rec.created) {
        const orig = Math.round((new Date(rec.expires) - new Date(rec.created)) / DAY);
        if (orig > 0) days = orig;
      }
      await commit(`renew ${id}`, () => {
        const base = new Date(rec.expires).getTime() > Date.now() ? new Date(rec.expires) : new Date();
        rec.expires = new Date(base.getTime() + days * DAY).toISOString();
        rec.status = "active";
      });
    } else if (act === "del") {
      if (!confirm(T("confirmDel"))) return;
      await commit(`delete ${id}`, () => {
        state.data.keys = state.data.keys.filter((k) => k.id !== id);
      });
      toast(T("deleted"), "ok");
    } else if (act === "bind") {
      const dev = prompt(T("bindPrompt"), rec.device || "");
      if (dev === null) return;
      const v = normDev(dev);
      if (!v) { toast(T("needDevice"), "err"); return; }
      await commit(`bind ${id} -> ${v}`, () => {
        rec.device = v;
        rec.boundAt = new Date().toISOString();
      });
      toast(T("boundOk"), "ok");
    }
  } catch (err) {
    toast(err.message || T("netFail"), "err");
  }
}

/* ------------------------------------------------------------------ */
/* actions: devices                                                    */
/* ------------------------------------------------------------------ */
async function onDeviceClick(e) {
  const btn = e.target.closest("[data-dact]");
  if (!btn) return;
  const act = btn.dataset.dact;
  const dev = normDev(btn.dataset.dev);
  if (!dev) return;

  try {
    if (act === "kick") {
      if (!confirm(T("confirmKick") + "\n\n" + dev)) return;
      const owner = (state.data.keys.find((k) => normDev(k.device) === dev) || {}).id || null;
      await commit(`kick device ${dev}`, () => banDevice(dev, owner, "kicked from panel"));
      toast(T("kicked"), "ok");
    } else if (act === "unbind") {
      await commit(`unbind device ${dev}`, () => {
        state.data.keys.forEach((k) => {
          if (normDev(k.device) === dev) { k.device = null; k.boundAt = null; }
        });
      });
      toast(T("unbindOk"), "ok");
    } else if (act === "unban") {
      await commit(`unban device ${dev}`, () => {
        state.data.bannedDevices = state.data.bannedDevices.filter((b) => normDev(b.device) !== dev);
      });
      toast(T("unbanOk"), "ok");
    }
  } catch (err) {
    toast(err.message || T("netFail"), "err");
  }
}

async function onBanDevice() {
  const dev = prompt(T("banPrompt"), "");
  if (dev === null) return;
  const v = normDev(dev);
  if (!v) { toast(T("needDevice"), "err"); return; }
  const reason = prompt(T("banReason"), "") || "";
  try {
    await commit(`ban device ${v}`, () => banDevice(v, null, reason));
    toast(T("banOk"), "ok");
  } catch (err) {
    toast(err.message || T("netFail"), "err");
  }
}

/* ------------------------------------------------------------------ */
/* auth                                                                */
/* ------------------------------------------------------------------ */
function showStep(step) {
  ["connect", "auth", "setup"].forEach((s) => {
    const el = $("step-" + s);
    if (el) el.hidden = s !== step;
  });
}

async function connect(ev) {
  ev.preventDefault();
  const repo = $("repo-input").value.trim().replace(/^https?:\/\/github\.com\//, "").replace(/\/$/, "");
  const token = $("token-input").value.trim();
  const branch = $("branch-input").value.trim() || "main";

  if (!/^[\w.-]+\/[\w.-]+$/.test(repo)) return toast(T("invalidRepo"), "err");
  if (!token) return toast(T("noToken"), "err");

  const btn = $("connect-btn");
  btn.disabled = true;
  const old = btn.innerHTML;
  btn.innerHTML = '<span class="spin"></span>';

  try {
    state.repo = repo;
    state.token = token;
    state.branch = branch;
    await gh("/user");
    await loadOwner();
    await loadKeys();
    localStorage.setItem(CFG.lsKey, JSON.stringify({ repo, token, branch }));
    if (!state.owner) {
      showStep("setup");
    } else {
      $("auth-email").value = state.owner.email || "";
      showStep("auth");
      $("auth-pass").focus();
    }
  } catch (e) {
    state.repo = state.token = "";
    toast(e.status === 401 || e.status === 404 ? T("loginFail") : e.message || T("netFail"), "err");
  } finally {
    btn.disabled = false;
    btn.innerHTML = old;
  }
}

async function checkPassword(pass) {
  if (!state.owner) return false;
  const h = await pbkdf2Hex(pass, state.owner.salt, state.owner.iter);
  return h === state.owner.hash;
}

async function unlock(ev) {
  ev.preventDefault();
  const email = $("auth-email").value.trim();
  const pass = $("auth-pass").value;
  if (!state.owner) return showStep("setup");

  const btn = $("auth-btn");
  btn.disabled = true;
  const old = btn.innerHTML;
  btn.innerHTML = '<span class="spin"></span>';
  try {
    const okMail = email.toLowerCase() === String(state.owner.email || "").toLowerCase();
    const okPass = await checkPassword(pass);
    if (!okMail || !okPass) {
      toast(T("wrongPass"), "err");
      return;
    }
    state.unlocked = true;
    sessionStorage.setItem(CFG.unlockKey, "1");
    $("auth-pass").value = "";
    enterApp();
  } catch (e) {
    toast(e.message || T("netFail"), "err");
  } finally {
    btn.disabled = false;
    btn.innerHTML = old;
  }
}

async function createOwner(ev) {
  ev.preventDefault();
  const email = $("setup-email").value.trim();
  const p1 = $("setup-pass").value;
  const p2 = $("setup-pass2").value;

  if (!validEmail(email)) return toast(T("emailInvalid"), "err");
  if (p1.length < 6) return toast(T("passShort"), "err");
  if (p1 !== p2) return toast(T("passMismatch"), "err");

  const btn = $("setup-btn");
  btn.disabled = true;
  const old = btn.innerHTML;
  btn.innerHTML = '<span class="spin"></span>';
  try {
    const salt = randomHex(16);
    state.owner = {
      schema: 1,
      email,
      salt,
      iter: CFG.pbkdf2Iter,
      hash: await pbkdf2Hex(p1, salt, CFG.pbkdf2Iter),
      updated: new Date().toISOString(),
    };
    await saveOwner("create owner.json");
    state.unlocked = true;
    sessionStorage.setItem(CFG.unlockKey, "1");
    $("setup-pass").value = "";
    $("setup-pass2").value = "";
    enterApp();
    toast(T("savedOk"), "ok");
  } catch (e) {
    state.owner = null;
    toast(e.message || T("netFail"), "err");
  } finally {
    btn.disabled = false;
    btn.innerHTML = old;
  }
}

function enterApp() {
  $("login-view").style.display = "none";
  $("app-view").style.display = "block";
  $("repo-tag").textContent = state.repo;
  $("owner-tag").textContent = state.owner ? state.owner.email : "";
  applyLang();
  setTab(state.tab);
}

function logout() {
  localStorage.removeItem(CFG.lsKey);
  sessionStorage.removeItem(CFG.unlockKey);
  location.reload();
}

/* ------------------------------------------------------------------ */
/* settings                                                            */
/* ------------------------------------------------------------------ */
async function changeEmail(ev) {
  ev.preventDefault();
  const next = $("email-new").value.trim();
  const pass = $("email-pass").value;
  if (!validEmail(next)) return toast(T("emailInvalid"), "err");
  if (!(await checkPassword(pass))) return toast(T("wrongPass"), "err");
  try {
    state.owner.email = next;
    await saveOwner(`owner email -> ${next}`);
    $("email-new").value = "";
    $("email-pass").value = "";
    $("owner-tag").textContent = next;
    renderSettings();
    toast(T("emailOk"), "ok");
  } catch (e) {
    toast(e.message || T("netFail"), "err");
  }
}

async function changePassword(ev) {
  ev.preventDefault();
  const cur = $("pass-current").value;
  const p1 = $("pass-new").value;
  const p2 = $("pass-new2").value;
  if (!(await checkPassword(cur))) return toast(T("wrongPass"), "err");
  if (p1.length < 6) return toast(T("passShort"), "err");
  if (p1 !== p2) return toast(T("passMismatch"), "err");
  try {
    const salt = randomHex(16);
    state.owner.salt = salt;
    state.owner.iter = CFG.pbkdf2Iter;
    state.owner.hash = await pbkdf2Hex(p1, salt, CFG.pbkdf2Iter);
    await saveOwner("owner password changed");
    $("pass-current").value = "";
    $("pass-new").value = "";
    $("pass-new2").value = "";
    toast(T("passOk"), "ok");
  } catch (e) {
    toast(e.message || T("netFail"), "err");
  }
}

/* ------------------------------------------------------------------ */
/* tabs                                                                */
/* ------------------------------------------------------------------ */
function setTab(tab) {
  state.tab = tab;
  document.querySelectorAll(".tab").forEach((b) => b.classList.toggle("is-active", b.dataset.tab === tab));
  ["keys", "devices", "settings"].forEach((t) => {
    const pane = $("pane-" + t);
    if (pane) pane.hidden = t !== tab;
  });
}

/* ------------------------------------------------------------------ */
/* boot                                                                */
/* ------------------------------------------------------------------ */
async function boot() {
  const savedLang = localStorage.getItem(CFG.langKey);
  state.lang = savedLang || ((navigator.language || "ar").startsWith("ar") ? "ar" : "en");
  applyLang();

  $("connect-form").addEventListener("submit", connect);
  $("auth-form").addEventListener("submit", unlock);
  $("setup-form").addEventListener("submit", createOwner);
  $("gen-form").addEventListener("submit", generateKeys);
  $("keys-body").addEventListener("click", onTableClick);
  $("dev-body").addEventListener("click", onDeviceClick);
  $("ban-dev-btn").addEventListener("click", onBanDevice);
  $("logout-btn").addEventListener("click", logout);
  $("reconnect-btn").addEventListener("click", logout);
  $("back-to-connect").addEventListener("click", () => {
    $("token-input").value = state.token;
    showStep("connect");
  });
  $("email-form").addEventListener("submit", changeEmail);
  $("pass-form").addEventListener("submit", changePassword);
  document.querySelectorAll(".tab").forEach((b) => b.addEventListener("click", () => setTab(b.dataset.tab)));

  const toggleLang = () => {
    state.lang = state.lang === "ar" ? "en" : "ar";
    localStorage.setItem(CFG.langKey, state.lang);
    applyLang();
  };
  $("lang-btn").addEventListener("click", toggleLang);
  $("lang-btn-login").addEventListener("click", toggleLang);

  $("refresh-btn").addEventListener("click", async () => {
    try {
      await loadOwner();
      await loadKeys();
      renderSettings();
      render();
      toast(T("refreshed"), "ok");
    } catch (e) { toast(e.message || T("netFail"), "err"); }
  });
  $("search-input").addEventListener("input", (e) => { state.search = e.target.value; renderKeys(); });
  $("search-dev").addEventListener("input", (e) => { state.searchDev = e.target.value; renderDevices(); });
  $("filter-select").addEventListener("change", (e) => { state.filter = e.target.value; renderKeys(); });

  if (DEMO) {
    const now = Date.now();
    state.repo = "demo/ZakaKey";
    state.sha = "demo";
    state.owner = { schema: 1, email: "owner@demo.local", salt: "00", iter: 1000, hash: "demo" };
    state.unlocked = true;
    state.data = {
      schema: 1,
      salt: CFG.defaultSalt,
      updated: new Date().toISOString(),
      keys: [
        { id: "zk_a1b2c3", hash: "628edc5164f9d450a9ed97a4833866effcde62823e21df07dbcae015b39dc125", status: "active", created: new Date(now - 86400000 * 5).toISOString(), expires: new Date(now + 86400000 * 25).toISOString(), device: null, note: "Ahmed — 30d" },
        { id: "zk_d4e5f6", hash: "3c9b1d7e4f2a8c5b6e9d0a1f3b7c8d2e4f6a9b0c1d3e5f7a9b2c4d6e8f0a1b3c", status: "active", created: new Date(now - 86400000 * 12).toISOString(), expires: null, device: "00008030-001A2B3C4D5E6F70", boundAt: new Date(now - 86400000 * 2).toISOString(), note: "Sultan — lifetime" },
        { id: "zk_g7h8i9", hash: "9f8e7d6c5b4a39281706f5e4d3c2b1a09f8e7d6c5b4a39281706f5e4d3c2b1a0", status: "active", created: new Date(now - 86400000 * 20).toISOString(), expires: new Date(now - 86400000 * 2).toISOString(), device: "e2f3a4b5c6d7e8f9", boundAt: new Date(now - 86400000 * 19).toISOString(), note: "expired example" },
        { id: "zk_j1k2l3", hash: "1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b", status: "disabled", created: new Date(now - 86400000 * 30).toISOString(), expires: null, device: null, note: "refunded — disabled" },
      ],
      bannedDevices: [],
    };
    enterApp();
    setTimeout(() => toast(state.lang === "ar" ? "وضع المعاينة — التعديلات ما تنحفظ" : "Preview mode — changes are not saved"), 400);
    return;
  }

  let saved = localStorage.getItem(CFG.lsKey);
  if (!saved) {
    // migrate the session saved by the previous panel version (v1)
    const old = localStorage.getItem("zakakey.session.v1");
    if (old) {
      localStorage.setItem(CFG.lsKey, old);
      localStorage.removeItem("zakakey.session.v1");
      saved = old;
    }
  }
  if (!saved) return showStep("connect");

  try {
    const s = JSON.parse(saved);
    state.repo = s.repo;
    state.token = s.token;
    state.branch = s.branch || "main";
    $("repo-input").value = state.repo;
    $("branch-input").value = state.branch;
    $("token-input").value = state.token;
    await gh("/user");
    await loadOwner();
    await loadKeys();
    if (!state.owner) return showStep("setup");
    if (sessionStorage.getItem(CFG.unlockKey) === "1") {
      state.unlocked = true;
      enterApp();
    } else {
      $("auth-email").value = state.owner.email || "";
      showStep("auth");
    }
  } catch (_) {
    localStorage.removeItem(CFG.lsKey);
    showStep("connect");
  }
}

document.addEventListener("DOMContentLoaded", boot);
