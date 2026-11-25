// Nolvus Launcher UI. Talks only to the Rust side through Tauri commands and events.
const { invoke } = window.__TAURI__.core;
const { listen } = window.__TAURI__.event;
const dialog = window.__TAURI__.dialog;
const win = window.__TAURI__.window.getCurrentWindow();
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
const GAME_NAME = { retail: "Retail", forever: "WoW Forever" };
const ORDER = ["forever", "retail"];
let state = { me: null, games: [], status: null, feed: null, settings: {}, wowRunning: false, pending: [], modules: {}, guides: { groups: [] } };

function esc(s) { return String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c])); }
function toast(msg, err = false) {
  const t = $("#toast"); t.textContent = msg; t.className = "toast" + (err ? " err" : "");
  clearTimeout(toast._t); toast._t = setTimeout(() => t.classList.add("hidden"), err ? 9000 : 6000);
}
function when(iso) { if (!iso) return ""; const d = new Date(iso); return isNaN(d) ? "" : d.toLocaleDateString(undefined, { year: "numeric", month: "short", day: "numeric" }); }
function left(iso) {
  if (!iso) return ""; const h = Math.round((new Date(iso) - Date.now()) / 3600000);
  return h <= 0 ? "expired" : h < 48 ? `${h} h left` : `${Math.round(h / 24)} days left`;
}
function mb(n) { return n ? (n / 1048576).toFixed(1) + " MB" : ""; }
// Admin text: blank line = paragraph, "- " lines = list, "## " = heading. Never HTML.
function rich(text) {
  return String(text || "").replace(/\r\n/g, "\n").split(/\n{2,}/).map((b) => b.trim()).filter(Boolean).map((b) => {
    const lines = b.split("\n");
    if (lines.every((l) => /^\s*[-*] /.test(l))) return `<ul>${lines.map((l) => `<li>${esc(l.replace(/^\s*[-*] /, ""))}</li>`).join("")}</ul>`;
    if (lines.length === 1 && b.startsWith("## ")) return `<h3>${esc(b.slice(3))}</h3>`;
    return `<p>${lines.map(esc).join("<br>")}</p>`;
  }).join("");
}
async function call(cmd, args) {
  try { return await invoke(cmd, args); }
  catch (e) {
    const m = String(e);
    if (m === "NOT_SIGNED_IN") { state.me = null; renderUser(); toast("Please sign in with Discord again.", true); }
    else toast(m, true);
    throw e;
  }
}

// ---------- window + nav ----------
$("#btn-min").onclick = () => win.minimize();
$("#btn-close").onclick = () => win.close();
function show(view) {
  $$(".nav").forEach((x) => x.classList.toggle("active", x.dataset.view === view));
  $$(".view").forEach((v) => v.classList.toggle("hidden", v.id !== "view-" + view));
  if (view === "news") markNewsSeen();
}
$$(".nav").forEach((b) => b.onclick = () => show(b.dataset.view));

// ---------- user ----------
function tierOf(m) {
  if (!m) return { key: "public", label: "Public" };
  if (m.tier && m.tierLabel) return { key: m.tier, label: m.tierLabel };
  return m.allowed ? { key: "member", label: "Member" } : { key: "public", label: "Public" };
}
function renderTier() {
  const m = state.me, t = tierOf(m);
  const rank = { public: 0, member: 1, tester: 2, admin: 2 }[t.key] ?? 0;
  let text;
  if (!m) text = "Log in with Discord to get your guide license and the addon updates.";
  else if (m.banned) text = "This Discord account is blocked.";
  else if (m.paused) text = "This account is paused. Ask a Nolvus Lead in Discord.";
  else {
    const lic = state.games.map((g) => g.license).filter((l) => l && l.has);
    text = lic.length ? "License: " + lic.map((l) => `${GAME_NAME[l.game]} ${left(l.expires)}`).join(" · ") + ". It renews on its own every day."
      : rank >= 2 ? "You get the full guides and tester builds." : "You're signed in through the Nolvus Discord.";
  }
  $("#tier-card").innerHTML = `<div><p class="kick">Your access</p><h2 style="margin-top:4px">Tier: ${esc(t.label)}</h2><p>${esc(text)}</p></div>
    <div class="steps">${["Public", "Member", "Tester"].map((s, i) => `<span class="${i <= rank ? "on" : ""}">${s}</span>`).join("")}</div>`;
}
function renderUser() {
  const box = $("#user");
  renderTier();
  if (!state.me) {
    box.innerHTML = `<button class="btn btn-dc" id="btn-login">${$("#dc-icon").innerHTML}Log in with Discord</button>`;
    $("#btn-login").onclick = login;
    $("#st-auth").textContent = "Not signed in";
    return;
  }
  const m = state.me, t = tierOf(m);
  box.innerHTML = `${m.avatar ? `<img src="${esc(m.avatar)}" alt="">` : ""}<span class="name">${esc(m.name)}</span><span class="pill acc">${esc(t.label)}</span>`;
  $("#st-auth").textContent = `Signed in · ${t.label}`;
}
async function login() {
  toast("Your browser opened Discord. Approve there, then come back.");
  try { applySession(await call("login")); await refreshAll(true); } catch {}
}
function applySession(s) { state.me = s.signedIn && s.me ? s.me : null; if (s.offline) toast("Can't reach Nolvus right now: " + s.error, true); renderUser(); renderChars(); }

// ---------- games ----------
function newerVer(a, b) {
  const pa = String(a || "").split(/[.-]/), pb = String(b || "").split(/[.-]/);
  for (let i = 0; i < Math.max(pa.length, pb.length); i++) {
    const x = pa[i] ?? "0", y = pb[i] ?? "0", nx = parseInt(x, 10) || 0, ny = parseInt(y, 10) || 0;
    if (nx !== ny) return nx > ny;
    if (x !== y) return x > y;
  }
  return false;
}
function gameStatus(g) {
  const s = state.status?.[g.game];
  if (!g.dir) return { cls: "red", txt: "Game folder not found", btn: null };
  if (!state.me) return { cls: "", txt: "Sign in to check", btn: null };
  if (!s) return { cls: "", txt: "Checking…", btn: null };
  if (s.error) return { cls: "red", txt: "Build refused", btn: null };
  if (!s.available) return { cls: "", txt: "No build published yet", btn: null };
  if (!g.installed) return { cls: "upd", txt: "Not installed", btn: "Install" };
  const ahead = newerVer(s.version, g.installed);
  if (ahead && state.pending.includes(g.game)) return { cls: "upd", txt: "Installs when WoW closes", btn: "Update" };
  if (ahead && s.newer) return { cls: "upd", txt: "Update " + s.version, btn: "Update" };
  if (!ahead && s.differs) return { cls: "", txt: "Up to date (" + s.version + ", some files differ)", btn: null };
  return { cls: "ok", txt: "Up to date", btn: null };
}
function renderGames() {
  $("#game-cards").innerHTML = ORDER.map((id) => state.games.find((g) => g.game === id)).filter(Boolean).map((g) => {
    const s = state.status?.[g.game], st = gameStatus(g);
    return `<div class="card game">
      <div class="art"><span class="pill ${st.cls}">${esc(st.txt)}</span><img class="glogo" src="img/wow-${g.game}.png" alt="${GAME_NAME[g.game]}"></div>
      <div class="gbody">
        <p class="kick">${g.game === "forever" ? "WoW Forever" : "World of Warcraft · Retail"}</p>
        <div class="kv">Installed <b>${esc(g.installed || "not installed")}</b></div>
        ${g.clientVersion ? `<div class="kv">Game client <b>${esc(g.clientVersion)}</b></div>` : ""}
        <div class="kv">Latest signed build <b>${esc(s?.version || "–")}${s?.tester ? " (tester)" : ""}</b></div>
        <div class="kv">License <b>${g.license?.has ? esc(left(g.license.expires)) : "–"}</b></div>
        <div class="row" style="margin-top:4px">
          ${st.btn ? `<button class="btn btn-p" data-act="update" data-game="${g.game}" ${state.me?.allowed ? "" : "disabled"}>${st.btn}</button>` : ""}
          <button class="btn btn-s" data-act="play" data-game="${g.game}">Play</button>
        </div>
      </div></div>`;
  }).join("");
  renderAddons(); renderSettings();
}
function renderAddons() {
  $("#addon-games").innerHTML = ORDER.map((id) => state.games.find((g) => g.game === id)).filter(Boolean).map((g) => {
    const s = state.status?.[g.game], st = gameStatus(g);
    const folders = (s?.folders || []).filter((f) => !f.optional);
    const extras = s?.modules || [];
    const mods = state.modules[g.game]?.modules || [];
    const own = new Set(g.license?.modules || []);
    return `<div class="card pad">
      <div class="row"><h3 class="grow">${GAME_NAME[g.game]}</h3><span class="pill ${st.cls}">${esc(st.txt)}</span></div>
      ${s?.error ? `<p style="color:var(--danger)">${esc(s.error)}</p>` : ""}
      ${folders.length ? (() => { const main = folders.find((f) => f.name === "Nolvus_Guides") || folders[0]; const todo = folders.reduce((n, f) => n + (f.state === "ok" ? 0 : (f.changed || 0) + (f.missing || 0)), 0); const anyMissing = folders.every((f) => f.state === "missing");
        return `<table><thead><tr><th>Addon</th><th>Installed</th><th>Signed build</th><th>State</th></tr></thead><tbody>
        <tr><td>Nolvus Guides</td><td class="mono">${esc(main.installed || "–")}</td><td class="mono">${esc(s.version)}</td>
          <td>${anyMissing ? `<span class="pill upd">Not installed</span>` : todo ? `<span class="pill upd">${todo} files to update</span>` : `<span class="pill ok">OK</span>`}</td></tr>
      </tbody></table>`; })() : `<p class="dim">${state.me ? "No signed build to compare with yet." : "Sign in to see your addons."}</p>`}
      ${extras.length ? `<h4 class="mt">Addon modules</h4><table><thead><tr><th>Module</th><th>Installed</th><th>Signed build</th><th></th></tr></thead><tbody>
        ${extras.map((x) => `<tr><td>${esc(x.title || x.id)}<div class="dim mono" style="font-size:11.5px">${esc(x.folders.join(", "))}</div></td><td class="mono">${esc(x.installed ? (x.have || "?") : "–")}</td><td class="mono">${esc(x.version || s.version)}</td>
          <td class="row" style="justify-content:flex-end">${!x.installed ? `<button class="btn btn-p" data-act="modget" data-game="${g.game}" data-mod="${esc(x.id)}" ${state.me?.allowed && g.installed ? "" : "disabled"}>Get</button>`
            : `${x.newer ? `<button class="btn btn-p" data-act="modget" data-game="${g.game}" data-mod="${esc(x.id)}" ${state.me?.allowed ? "" : "disabled"}>Update</button>` : ""}<button class="btn btn-s" data-act="modremove" data-game="${g.game}" data-mod="${esc(x.id)}">Remove</button>`}</td></tr>`).join("")}
      </tbody></table>` : ""}
      ${mods.length ? `<h4 class="mt">Guide modules</h4><div class="mods">${mods.map((m) => `<span class="pill ${own.has(m.id) || m.free ? "acc" : ""}" title="${esc(m.guides)} guides">${esc(m.title)}</span>`).join("")}</div>` : ""}
      <div class="row mt">
        ${st.btn ? `<button class="btn btn-p" data-act="update" data-game="${g.game}">${st.btn}</button>` : ""}
        <button class="btn btn-s" data-act="renew" data-game="${g.game}" ${state.me && g.installed ? "" : "disabled"}>Renew license</button>
      </div>
      ${g.game === "forever" ? renderForeverGuidesCard(g) : ""}
    </div>`;
  }).join("");
}

function renderForeverGuidesCard(g) {
  const groups = [
    { id: "alliance", title: "Alliance", desc: "Alliance leveling guides (levels 21+)" },
    { id: "horde", title: "Horde", desc: "Horde leveling guides (levels 21+)" },
    { id: "both", title: "Both factions", desc: "Shared Alliance & Horde leveling guides" },
  ];
  const installedMap = new Map((state.guides?.groups || []).map((x) => [x.groupId, x]));
  const canInstall = !!(state.me?.allowed && state.me?.battleNetLinked && g.installed);
  return `
    <h4 class="mt">Leveling guides (Battle.net account-locked)</h4>
    ${!state.me ? `<p class="dim">Sign in with Discord to install account-locked guides.</p>`
      : !state.me.battleNetLinked ? `<div class="row mt"><span class="dim grow">Link your Battle.net account on the site to install account-locked guides.</span><button class="btn btn-p" data-act="link" data-url="https://nolvusaddons.vercel.app/account">Link Battle.net</button></div>`
      : `<p class="dim" style="margin-top:4px">Locked to <span class="mono">${esc(state.me.battleTag || "")}</span> across all characters on your Battle.net account.</p>`}
    <table><thead><tr><th>Guide group</th><th>Installed</th><th></th></tr></thead><tbody>
      ${groups.map((grp) => {
        const have = installedMap.get(grp.id);
        const statusTxt = have ? `${have.count || "?"} guides · ${when(new Date(have.updatedAt * 1000).toISOString()) || "installed"}` : "Not installed";
        return `<tr>
          <td><b>${esc(grp.title)}</b><div class="dim" style="font-size:12px">${esc(grp.desc)}</div></td>
          <td class="mono">${esc(statusTxt)}</td>
          <td class="row" style="justify-content:flex-end">
            <button class="btn btn-p" data-act="guideget" data-group="${grp.id}" ${canInstall ? "" : "disabled"}>${have ? "Update guides" : "Install guides"}</button>
          </td>
        </tr>`;
      }).join("")}
    </tbody></table>`;
}
function renderChars() {
  const list = $("#char-list"), m = state.me;
  const chars = m?.characters || [];
  list.innerHTML = chars.length ? chars.map((c) => `
    <div class="c"><img src="logo.png" alt=""><div class="who">${esc(c.name)}<div class="realm">${c.game === "forever" || !c.realm ? "" : esc(c.realm) + " · "}${GAME_NAME[c.game] || ""}</div></div></div>`).join("")
    : `<p class="dim">${m ? "No characters yet." : "Sign in to see your characters."}</p>`;
}
function renderFeed() {
  const f = state.feed;
  if (!f) return;
  const news = f.news || [];
  $("#news-list").innerHTML = news.slice(0, 4).map((n) => `<div class="nitem"><h4>${esc(n.title)}</h4><div class="when">${when(n.published)}</div><div class="prose"><p>${esc(n.summary || "")}</p></div></div>`).join("")
    || `<p class="dim">No news yet.</p>`;
  $("#news-full").innerHTML = news.map((n) => `<div class="nitem"><h3>${esc(n.title)}</h3><div class="when">${when(n.published)}</div>
      <div class="prose">${rich(n.body || n.summary)}</div>${n.url ? `<div class="row mt"><button class="btn btn-s btn-sm" data-act="link" data-url="${esc(n.url)}">Open on the site</button></div>` : ""}</div>`).join("")
    || `<p class="dim">No news yet.</p>`;
  const notes = (f.updates || []).map((u) => `<div class="nitem"><h3>${esc(u.title)} <span class="pill">${esc(u.version)}</span> <span class="pill">${esc(u.game === "both" ? "Both games" : GAME_NAME[u.game] || u.game)}</span></h3>
      <div class="when">${when(u.released)} · ${esc(u.product)}</div><div class="prose">${rich(u.body)}</div></div>`);
  const rel = ORDER.filter((g) => state.status?.[g]?.available && state.status[g].notes).map((g) => `<div class="nitem"><h3>Build ${esc(state.status[g].version)} <span class="pill">${GAME_NAME[g]}</span></h3>
      <div class="when">${when(state.status[g].published)} · ${mb(state.status[g].size)}</div><div class="prose">${rich(state.status[g].notes)}</div></div>`);
  $("#updates-full").innerHTML = [...rel, ...notes].join("") || `<p class="dim">No update notes yet.</p>`;
  const newest = news[0]?.slug || "";
  $("#news-dot").classList.toggle("hidden", !newest || newest === state.settings.seenNews);
}
function markNewsSeen() {
  const newest = state.feed?.news?.[0]?.slug;
  if (newest && newest !== state.settings.seenNews) {
    invoke("set_setting", { key: "seenNews", value: newest }).then((s) => { state.settings = s; renderFeed(); }).catch(() => {});
  }
}
function renderSettings() {
  $("#settings-rows").innerHTML = state.games.map((g) => `
    <div class="srow"><b>${GAME_NAME[g.game]}</b><div class="grow"><div class="path">${esc(g.dir || "Not found")}</div><span class="dim">Play starts: ${esc(g.playExe || "nothing picked")}</span></div>
    <button class="btn btn-s" data-act="pickdir" data-game="${g.game}">Game folder…</button>
    <button class="btn btn-s" data-act="pickexe" data-game="${g.game}">Play exe…</button></div>`).join("");
  const s = state.settings;
  $$("[data-set=closeToTray]").forEach((b) => b.classList.toggle("on", String(s.closeToTray) === b.dataset.val));
  $$("[data-toggle]").forEach((i) => { i.checked = !!s[i.dataset.toggle]; });
  const sel = $("#toast-minutes"), mins = s.toastChoices || [10, 20, 30, 60, 120];
  sel.innerHTML = mins.map((m) => `<option value="${m}">${m < 60 ? m + " minutes" : m === 60 ? "1 hour" : m / 60 + " hours"}</option>`).join("");
  sel.value = String(s.toastMinutes || 20);
  sel.disabled = s.updateToasts === false;
  const cs = s.collectStatus || {};
  const el = $("#collect-status");
  if (el) {
    const when = cs.lastUpload ? (Number(cs.lastUpload) > 1000000000 ? new Date(Number(cs.lastUpload) * 1000) : new Date(cs.lastUpload)) : null;
    const whenTxt = when && !isNaN(when) ? when.toLocaleString() : "never";
    const err = cs.error ? ` Last error: ${cs.error}` : "";
    el.textContent = s.collectData
      ? `Last upload: ${whenTxt}. Sent: ${cs.npcs || 0} NPC/object locations, ${cs.vendors || 0} vendor lists, ${cs.givers || 0} quest givers, ${cs.quests || 0} quest accept/turn-ins.${err}`
      : "Off. Nothing is sent.";
  }
}
function renderStatus() {
  $("#st-wow").textContent = state.wowRunning ? (state.pending.length ? "WoW running · update waits until it closes" : "WoW running") : "WoW closed";
  $("#st-wow").className = state.wowRunning && state.pending.length ? "warn" : "";
}

async function loadGames() {
  try { const g = await invoke("games"); state.games = g.games; state.wowRunning = g.wowRunning; state.pending = g.pending || []; $("#st-ver").textContent = "Launcher " + g.version; } catch {}
  try { state.guides = await invoke("installed_guide_groups"); } catch {}
}
async function refreshAll(check = false) {
  await loadGames();
  if (state.me?.allowed) {
    if (check) { try { state.status = await invoke("releases"); } catch (e) { if (String(e) !== "NOT_SIGNED_IN") toast(String(e), true); } }
    else { const s = await invoke("last_status").catch(() => null); if (s) state.status = s; else { try { state.status = await invoke("releases"); } catch {} } }
    for (const g of ORDER) invoke("modules", { game: g }).then((m) => { state.modules[g] = m; renderAddons(); }).catch(() => {});
  }
  invoke("feed").then((f) => { state.feed = f; renderFeed(); }).catch(() => {});
  renderUser(); renderGames(); renderFeed(); renderChars(); renderStatus();
}

// ---------- actions ----------
const AFTER = {
  none: "Installed. Start the game when you're ready.",
  reload: "Installed. In game, type /reload to load it.",
  restart: "Installed. New files were added, so fully quit WoW and start it again (a /reload is not enough).",
};
document.addEventListener("click", async (e) => {
  const b = e.target.closest("[data-act]"); if (!b) return;
  const game = b.dataset.game, act = b.dataset.act;
  b.disabled = true;
  try {
    if (act === "update") {
      $("#st-build-text").textContent = "Checking the signed build…";
      const r = await call("update", { game });
      $("#st-build-text").textContent = `Signed build verified (${GAME_NAME[game]} ${r.version})`;
      toast(AFTER[r.action] || AFTER.none);
    } else if (act === "modget") {
      const r = await call("module_get", { game, module: b.dataset.mod });
      toast(AFTER[r.action] || AFTER.none);
    } else if (act === "modremove") {
      if (!confirm(`Remove this module from ${GAME_NAME[game]}? Its folder is deleted (no backup copy).`)) return;
      await call("module_remove", { game, module: b.dataset.mod });
      toast("Module removed. In game, /reload to finish.");
    } else if (act === "play") {
      await call("play", { game });
    } else if (act === "renew") {
      const r = await call("renew_license", { game });
      toast(r.written ? `License renewed (${left(r.expires)}). In game, /reload to load it.` : "License renewed. Install the addon to use it.");
    } else if (act === "guideget") {
      const grp = b.dataset.group;
      const r = await call("install_guide_group", { group: grp });
      if (r.summary) state.guides = r.summary;
      toast(`${r.title} (${r.count} guides) installed. ` + (AFTER[r.action] || AFTER.none));
    } else if (act === "pickdir") {
      const dir = await dialog.open({ directory: true, title: `Pick the ${game === "forever" ? "_forever_" : "_retail_"} folder` });
      if (dir) { const g = await call("set_game_dir", { game, dir }); state.games = g.games; }
    } else if (act === "pickexe") {
      const exe = await dialog.open({ title: "Pick what Play starts", filters: [{ name: "Programs", extensions: ["exe"] }] });
      if (exe) { const g = await call("set_play_exe", { game, exe }); state.games = g.games; }
    } else if (act === "link") {
      await call("open_link", { url: b.dataset.url });
    }
  } catch {} finally { b.disabled = false; if (!["link", "play"].includes(act)) refreshAll(["update", "modget", "modremove"].includes(act)); }
});
$$("[data-set]").forEach((b) => b.onclick = async () => {
  try { state.settings = await call("set_setting", { key: b.dataset.set, value: b.dataset.val === "true" }); renderSettings(); } catch {}
});
$$("[data-toggle]").forEach((i) => i.onchange = async () => {
  try { state.settings = await call("set_setting", { key: i.dataset.toggle, value: i.checked }); } catch {}
  if (i.dataset.toggle === "collectData" && i.checked && state.me) {
    try { const st = await call("collect_now"); if (state.settings) state.settings.collectStatus = st; } catch (e) { if (state.settings) state.settings.collectStatus = { ...(state.settings.collectStatus || {}), error: String(e) }; }
  }
  renderSettings();
});
$("#toast-minutes").onchange = async (e) => {
  try { state.settings = await call("set_setting", { key: "toastMinutes", value: Number(e.target.value) }); } catch {} renderSettings();
};
$("#btn-testtoast").onclick = () => { invoke("test_toast").catch(() => {}); };
$("#btn-add").onclick = async () => {
  const game = $("#f-game").value, forever = game === "forever";
  const name = $("#f-name").value.trim().replace(/\s+/g, " "), realm = forever ? "" : $("#f-realm").value.trim();
  if (!name || (!forever && !realm)) return toast(forever ? "Type the character name." : "Type the character name and realm.", true);
  try {
    await call("add_character", { name, realm, game });
    toast(`Added ${name}. Your license now includes this character.`);
    $("#f-name").value = ""; $("#f-realm").value = "";
    applySession(await call("session")); refreshAll();
  } catch {}
};
$("#btn-logout").onclick = async () => { await call("logout"); state.me = null; state.status = null; state.modules = {}; renderUser(); refreshAll(); };
$("#btn-check").onclick = async () => { toast("Checking for updates…"); await invoke("check_now").catch(() => {}); refreshAll(true); };
$("#btn-discord").onclick = () => { if (state.me?.discordInvite) call("open_link", { url: state.me.discordInvite }).catch(() => {}); else toast("Sign in first."); };
$("#btn-selfupdate").onclick = async () => {
  try {
    const r = await call("check_self_update", { installNow: false });
    if (!r.available) return toast("The launcher is up to date.");
    if (confirm(`Launcher ${r.version} is available. Install now? The launcher will restart.`)) await call("check_self_update", { installNow: true });
  } catch {}
};
function syncGameFields() {
  const forever = $("#f-game").value === "forever";
  $("#f-realm").classList.toggle("hidden", forever);
  $("#f-name").placeholder = forever ? "Character name (e.g. Ana Smith)" : "Character name";
}
$("#f-game").addEventListener("change", syncGameFields);
syncGameFields();

// ---------- background events ----------
listen("nolvus://status", (e) => { state.status = e.payload; loadGames().then(() => { renderGames(); renderFeed(); renderStatus(); }); });
listen("nolvus://installed", (e) => { const p = e.payload; toast(`${GAME_NAME[p.game]} updated to ${p.result.version}. ` + (AFTER[p.result.action] || "")); refreshAll(); });
listen("nolvus://license", () => { loadGames().then(() => { renderTier(); renderGames(); }); });
listen("nolvus://guides", (e) => { const p = e.payload || {}; if (p.summary) state.guides = p.summary; toast(`${p.title || "Guides"} (${p.count || ""} guides) installed. ` + (AFTER[p.action] || AFTER.none)); renderAddons(); });
listen("nolvus://feed", (e) => { state.feed = e.payload.feed; renderFeed(); });
listen("nolvus://note", (e) => { if (e.payload?.error) $("#st-build-text").textContent = e.payload.error; });

// ---------- start ----------
(async () => {
  try { state.settings = await invoke("get_settings"); } catch {}
  renderUser(); renderChars();
  try { applySession(await invoke("session")); } catch {}
  await refreshAll();
  if (state.me) invoke("check_self_update", { installNow: false }).then((r) => { if (r.available) toast(`Launcher ${r.version} is available (Settings).`); }).catch(() => {});
  setInterval(async () => {
    try { state.wowRunning = await invoke("wow_running"); const g = await invoke("games"); state.pending = g.pending || []; renderStatus(); } catch {}
  }, 30000);
})();
