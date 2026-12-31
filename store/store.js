// The store page. It has no server of its own: Tebex holds the prices, takes the money and tells the game server what to hand out.
{
  // The store's PUBLIC token from creator.tebex.io > Developers > API Keys. It's meant to be seen by everybody. Never put the private key here.
  // While it's empty, the page says the store opens soon and nothing can be bought.
  // A product with soon: "2.3" needs that update in the game. Add it in Tebex once the update is out, and its button works by itself.
  const TOKEN = "15pf9-d9fdff5fcb0fd96b261887da5cdb304931b8b383";
  const API = "https://headless.tebex.io/api";

  const $ = s => document.querySelector(s), esc = s => String(s).replace(/[&<>"']/g, c => ({"&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"})[c]);
  const same = s => String(s).toLowerCase().replace(/[^a-z0-9]/g, "");
  const ALL = window.PRODUCTS, BY = Object.fromEntries(ALL.map(p => [p.id, p]));
  let open = false, currency = "USD";
  const money = n => new Intl.NumberFormat("en-US", {style: "currency", currency}).format(n);
  const kind = p => p.id.startsWith("nickname") ? "names" : p.id.split("_")[0].replace(/^(badge|plate|hat|trail|aura|effect)$/, "$1s").replace("back", "wings").replace("shoulder", "buddies");

  const SHELVES = [
    ["emotes", "Emote packs", "Wave, dance, sit down or celebrate. Everyone near you sees it. Use them with /emotes."],
    ["emojis", "Emoji packs", "Eight or twelve emojis in every pack, for chat. Type them like :gg: or pick them from the button beside the chat line."],
    ["names", "Nickname and name style", "Pick another name, give your own name some color, or do both."],
    ["badges", "Type badges", "A small round badge in front of your name, in chat too. Wear one at a time."],
    ["plates", "Name plates", "A plate sits behind your name, over your head and in the player list. Wear one at a time."],
    ["hats", "Hats", "Crowns, horns, ears and headphones, in 3D on your head. Wear one at a time."],
    ["wings", "Wings and back pieces", "Wings that move with you, and other things to carry on your back. They don’t make you fly."],
    ["buddies", "Shoulder buddies", "A small friend sits on your shoulder wherever you go."],
    ["trails", "Trails", "They follow you as you walk."],
    ["auras", "Auras", "They show around your battle partner while it’s out."],
    ["effects", "Effects", "For throwing a ball, a catch, a teleport and a win. You can wear one of each."]];
  const SETS = ["Dances and Shows", "Greetings and Feelings", "Battle and Sports", "Everyday and Adventure", "When You Catch", "When You Throw", "When You Teleport", "When You Win"];
  const SQUARE = new Set(["hats", "wings", "buddies", "trails", "auras", "effects"]);
  const PICS = {emotes_all: ["emotes_dance_floor.webp", "emotes", 720, 150]};
  const pic = p => {
    const k = kind(p), [f, cls, w, h] = PICS[p.id] ?? (k === "emotes" ? [p.id + ".webp", "emotes", 720, 150] : k === "emojis" ? p.soon && !p.holds ? [p.id + ".webp", "emojis", 224, 56 * Math.ceil((/(\d+) emojis for/.exec(p.text)?.[1] ?? 12) / 4)] : [p.id + ".png", "emojis", 224, 112]
      : k === "plates" && p.soon && !p.holds ? [p.id + ".webp", "plate", 252, 57] : SQUARE.has(k) || p.soon ? [p.id + ".webp", "square", 400, 400] : k === "plates" && p.id !== "plate_all" ? [p.id + ".png", "plate", 252, 57] : [p.id + ".png", "badge", 64, 64]);
    return `<img class="${cls}" src="../img/store/${f}?v=2" width="${w}" height="${h}" loading="lazy" alt="${esc(p.name)}">`;
  };
  const card = p => `<li class="item frame${p.holds ? " all" : ""}"><div class="shot">${pic(p)}</div><div class="body"><h3>${esc(p.name)}</h3><p>${esc(p.text)}</p><p class="price">${money(p.price)}</p><button class="btn gold" type="button" data-add="${p.id}" aria-label="Add ${esc(p.name)} to cart"></button></div></li>`;

  // ---- the cart: product ids, kept in this browser
  let cart = [];
  try { cart = JSON.parse(localStorage.getItem("jcl-cart") ?? "[]").filter(id => BY[id]); } catch { /* a new cart */ }
  const covered = id => cart.some(c => BY[c].holds?.includes(id));
  function save() { try { localStorage.setItem("jcl-cart", JSON.stringify(cart)); } catch { /* private window: the cart lasts as long as the page */ } show(); }
  function add(id) {
    if (cart.includes(id) || covered(id)) { location.hash = "cart"; return; }
    const inside = BY[id].holds ?? []; cart = cart.filter(c => !inside.includes(c)); cart.push(id); save(); toast("Added: " + BY[id].name);
  }
  function show() {
    $("#n").textContent = cart.length;
    for (const b of document.querySelectorAll("[data-add]")) { const id = b.dataset.add; const later = BY[id].soon && !BY[id].pack; b.disabled = !open || later; b.textContent = later ? "Coming soon" : !open ? "Opens soon" : cart.includes(id) ? "In your cart" : covered(id) ? "Part of your bundle" : "Add to cart"; }
    const on = open && cart.length > 0; $("#empty").hidden = on; $("#full").hidden = !on; $("#empty").textContent = open ? "Your cart is empty." : "You can fill it once the store is open.";
    $("#lines").innerHTML = cart.map(id => `<li><span>${esc(BY[id].name)}</span><b>${money(BY[id].price)}</b><button class="btn" type="button" data-drop="${id}" aria-label="Remove ${esc(BY[id].name)}">Remove</button></li>`).join("");
    $("#total").textContent = money(cart.reduce((n, id) => n + BY[id].price, 0));
  }
  let timer; function toast(s) { const t = $("#toast"); t.textContent = s; t.classList.add("on"); clearTimeout(timer); timer = setTimeout(() => t.classList.remove("on"), 2500); }

  function shelves() {
    $("#shelves").innerHTML = SHELVES.map(([k, name, text], i) => { const l = ALL.filter(p => kind(p) === k && !p.gone); l.sort((a, b) => !!b.holds - !!a.holds || !!a.soon - !!b.soon);
      const list = q => q.length ? `<ul class="items${k === "badges" ? " small" : SQUARE.has(k) ? " pics" : ""}">${q.map(card).join("")}</ul>` : "", sets = [...new Set(ALL.filter(p => kind(p) === k && p.set).map(p => p.set))].sort((a, b) => SETS.indexOf(a) - SETS.indexOf(b));          // the emote packs stand in sets
      return l.length ? `<section class="band${i % 2 ? "" : " dark"}" id="${k}"><div class="in"><p class="path">store/${k}/</p><h2>${name}</h2><p class="intro">${esc(text)}</p>${list(l.filter(p => !p.set))}${sets.map(n => { const q = list(l.filter(p => p.set === n)); return q && `<h3 class="set">${esc(n)}</h3>${q}`; }).join("")}</div></section>` : ""; }).join("");
  }

  // ---- Tebex
  async function ask(path, body) {
    const r = await fetch(API + path, body ? {method: "POST", headers: {"Content-Type": "application/json"}, body: JSON.stringify(body)} : {}), v = await r.json().catch(() => ({}));
    if (!r.ok) throw Object.assign(new Error(v.detail || v.title || "Tebex answered with error " + r.status), {status: r.status}); return v.data ?? v;
  }
  /** Tebex's own products, matched to ours by their name. What Tebex doesn't sell isn't shown, unless it's announced for an update (soon): then it can be looked at, not bought. */
  async function connect() {
    const sold = new Map(); for (const c of await ask(`/accounts/${TOKEN}/categories?includePackages=1`)) for (const p of c.packages ?? []) sold.set(same(p.name), p);
    for (const p of ALL) { const t = sold.get(same(p.name)); if (t) { p.pack = t.ident ?? t.id; p.price = t.base_price; currency = t.currency; } else if (!p.soon) p.gone = true; }
    cart = cart.filter(id => BY[id].pack); open = ALL.some(p => p.pack); if (!open) for (const p of ALL) delete p.gone;
  }
  async function checkout(name, code) {
    const here = location.origin + location.pathname, basket = await ask(`/accounts/${TOKEN}/baskets`, {username: name, complete_url: here + "?done=1", cancel_url: here + "#cart", complete_auto_redirect: true});
    let last = basket; for (const id of cart) last = await ask(`/baskets/${basket.ident}/packages`, {package_id: BY[id].pack, quantity: 1});
    if (code) try { await ask(`/accounts/${TOKEN}/baskets/${basket.ident}/coupons`, {coupon_code: code}); }          // Tebex knows which codes work and until when
      catch (x) { if (x instanceof TypeError || x.status >= 500) throw x; throw Object.assign(new Error("That promo code doesn’t work. Check the spelling, or leave the box empty."), {code: true}); }
    const to = last.links?.checkout ?? basket.links?.checkout; if (!to?.startsWith("https://")) throw new Error("Tebex gave no checkout page. Please try again."); location.href = to;
  }

  document.addEventListener("click", e => { const a = e.target.closest("[data-add]"), d = e.target.closest("[data-drop]"); if (a) add(a.dataset.add); if (d) { cart = cart.filter(c => c !== d.dataset.drop); save(); } });
  $("#pay").addEventListener("submit", async e => {
    e.preventDefault(); const name = $("#name").value.trim(), err = $("#err"), go = $("#go"); err.textContent = "";
    if (!/^[A-Za-z0-9_]{3,16}$/.test(name)) { err.textContent = "Type your Minecraft: Java Edition name."; $("#name").focus(); return; }
    if (!$("#ok").checked) { err.textContent = "Tick the box to go on."; $("#ok").focus(); return; }
    go.disabled = true; go.textContent = "One moment...";
    try { await checkout(name, $("#code").value.trim().toUpperCase()); } catch (x) { if (x.code) $("#code").focus(); err.textContent = x instanceof TypeError ? "Tebex can’t be reached right now. Nothing was charged." : x.message; go.disabled = false; go.textContent = "Check out"; }
  });
  addEventListener("pageshow", () => { $("#go").disabled = false; $("#go").textContent = "Check out"; });          // back from Tebex with the back button

  const done = new URLSearchParams(location.search).has("done"); if (done) { cart = []; try { localStorage.removeItem("jcl-cart"); } catch { /* nothing kept */ } $("#thanks").hidden = false; $("#hello").hidden = true; }
  shelves(); show();
  if (TOKEN) { $("#soon").hidden = true; connect().then(() => { shelves(); show(); $("#soon").hidden = open; }, () => { $("#soon").hidden = false; $("#soon").innerHTML = "<b>The store can’t be reached</b>Nothing can be bought right now. Try again in a few minutes."; }); }
  else $("#soon").hidden = done;
}
