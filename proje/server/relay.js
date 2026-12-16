// Üç Sancak çok oyunculu sunucu.
// Oyuncuların konumunu, görünüşünü, saldırı hareketlerini ve sohbeti herkese iletir.
// Çalıştırma: npm install && node relay.js   (PORT ortam değişkeni ile port seçilir)
'use strict';
const http = require('http');
const { WebSocketServer } = require('ws');

const PORT = process.env.PORT || 8080;
const MAX_PLAYERS = 150;
const players = new Map(); // id -> oyuncu
// Ongun taşlarının sahibi (0 Bozok, 1 Goblin). Sunucu açık kaldıkça herkes için ortak.
const og = [1, 1, 0, 0, 0, 1];
let nextId = 1;
// Klanlar: ad -> { name, race, leader, members: Set(ad) }. Oyuncu kaydında klan adı
// tutulur; bağlanınca sunucuya bildirir, sunucu yeniden başlasa da klan geri kurulur.
const clans = new Map();
// Oyuncu pazarı: ilan no -> { lid, seller, race, sid, it, price, nm, r }
const market = new Map();
let nextLid = 1;
// Satıcı çevrimdışıyken satılan malların parası: "ad|ırk" -> { gold, names[] }
const pending = new Map();
const keyOf = (p) => p.name + '|' + p.race;
const clanKey = (n) => String(n || '').toLocaleLowerCase('tr');

const server = http.createServer((req, res) => {
  res.writeHead(200, { 'content-type': 'text/plain; charset=utf-8', 'access-control-allow-origin': '*' });
  res.end('Üç Sancak sunucusu çalışıyor. Çevrimiçi: ' + players.size + '\n');
});
const wss = new WebSocketServer({ server, maxPayload: 8192 });

const num = (v, d = 0) => (typeof v === 'number' && isFinite(v) ? v : d);
const clean = (s, n) => String(s || '').replace(/[\u0000-\u001f<>]/g, '').slice(0, n);

function send(ws, msg) {
  if (ws.readyState === 1) ws.send(JSON.stringify(msg));
}
function broadcast(msg, except) {
  const s = JSON.stringify(msg);
  for (const c of wss.clients) if (c !== except && c.readyState === 1 && c.joined) c.send(s);
}
function pub(p) {
  return { id: p.id, name: p.name, race: p.race, ban: p.ban, cls: p.cls, look: p.look, lv: p.lv, x: p.x, y: p.y, f: p.f, clan: p.clan || '' };
}
function toPlayers(filter, msg) {
  const s = JSON.stringify(msg);
  for (const c of wss.clients) {
    if (!c.joined || c.readyState !== 1) continue;
    const q = players.get(c.id);
    if (q && filter(q)) c.send(s);
  }
}
function clanList() {
  return [...clans.values()].map((c) => ({ name: c.name, race: c.race, leader: c.leader, n: c.members.size,
    on: [...players.values()].filter((q) => q.clan && clanKey(q.clan) === clanKey(c.name)).length }));
}
function joinClan(p, name, create) {
  const k = clanKey(name);
  let c = clans.get(k);
  if (!c) {
    if (!create) return false;
    c = { name, race: p.race, leader: p.name, members: new Set() };
    clans.set(k, c);
  }
  if (c.race !== p.race) return false;
  c.members.add(p.name);
  p.clan = c.name;
  return true;
}
function leaveClan(p) {
  if (!p.clan) return;
  const c = clans.get(clanKey(p.clan));
  if (c) { c.members.delete(p.name); if (c.members.size === 0) clans.delete(clanKey(p.clan)); }
  p.clan = '';
}
function cleanItem(it) {
  // eşya küçük bir sözlük olmalı; sunucu içeriğini yalnızca boyutça denetler
  if (!it || typeof it !== 'object' || Array.isArray(it)) return null;
  const s = JSON.stringify(it);
  if (s.length > 900) return null;
  return JSON.parse(s);
}

wss.on('connection', (ws) => {
  if (players.size >= MAX_PLAYERS) { send(ws, { t: 'full' }); ws.close(); return; }
  const id = nextId++;
  ws.id = id;
  ws.alive = true;
  ws.chatT = 0;
  ws.on('pong', () => { ws.alive = true; });
  ws.on('message', (buf) => {
    let m;
    try { m = JSON.parse(buf); } catch { return; }
    if (!m || typeof m.t !== 'string') return;
    const p = players.get(id);
    if (m.t === 'hello' && !p) {
      const np = { id, name: clean(m.name, 12) || 'Yolcu', race: num(m.race) === 1 ? 1 : 0, ban: num(m.ban) | 0, cls: num(m.cls) | 0, look: clean(m.look, 60), lv: num(m.lv, 1) | 0,
        x: num(m.x), y: num(m.y), f: num(m.f), mv: 0, hp: 1, mhp: 1, mnt: 0, dg: 0 };
      players.set(id, np);
      ws.joined = true;
      if (m.clan) joinClan(np, clean(m.clan, 16), true);
      send(ws, { t: 'welcome', id, og, clan: np.clan || '', players: [...players.values()].filter((o) => o.id !== id).map(pub) });
      const pd = pending.get(keyOf(np));
      if (pd) { send(ws, { t: 'mk_paid', gold: pd.gold, names: pd.names }); pending.delete(keyOf(np)); }
      broadcast({ t: 'join', p: pub(np) }, ws);
      broadcast({ t: 'sys', msg: np.name + ' oyuna katıldı' }, ws);
    } else if (!p) {
      return;
    } else if (m.t === 'st') {
      p.x = num(m.x, p.x); p.y = num(m.y, p.y); p.f = num(m.f, p.f); p.mv = m.mv ? 1 : 0;
      p.hp = num(m.hp, p.hp); p.mhp = Math.max(1, num(m.mhp, p.mhp)); p.lv = num(m.lv, p.lv) | 0;
      p.mnt = m.mnt ? 1 : 0; p.dg = m.dg ? 1 : 0;
      if (typeof m.look === 'string' && m.look !== p.look) { p.look = clean(m.look, 60); broadcast({ t: 'look', id, look: p.look }, ws); }
    } else if (m.t === 'og') {
      // ongunu yalnızca kendi ırkı için alabilir
      const i = num(m.i, -1) | 0;
      if (i < 0 || i >= og.length || num(m.r, -1) !== p.race || og[i] === p.race) return;
      og[i] = p.race;
      broadcast({ t: 'og', i, r: p.race, name: p.name }, ws);
    } else if (m.t === 'act') {
      broadcast({ t: 'act', id, a: clean(m.a, 40) }, ws);
    } else if (m.t === 'chat') {
      const now = Date.now();
      if (now - ws.chatT < 800) return;
      ws.chatT = now;
      const msg = clean(m.msg, 120).trim();
      if (!msg) return;
      const ch = m.ch === 'r' || m.ch === 'k' ? m.ch : 'g';
      const out = { t: 'chat', id, name: p.name, ban: p.ban, race: p.race, ch, msg };
      if (ch === 'g') broadcast(out);
      else if (ch === 'r') toPlayers((q) => q.race === p.race, out);
      else if (p.clan) toPlayers((q) => q.clan && clanKey(q.clan) === clanKey(p.clan), out);
    } else if (m.t === 'clan') {
      const a = m.a;
      if (a === 'list') { send(ws, { t: 'clans', list: clanList() }); return; }
      if (a === 'create' || a === 'join') {
        const name = clean(m.name, 16).trim();
        if (name.length < 2) { send(ws, { t: 'clan_err', msg: 'Klan adı en az 2 harf olmalı' }); return; }
        const exists = clans.has(clanKey(name));
        if (a === 'create' && exists) { send(ws, { t: 'clan_err', msg: 'Bu adda bir klan zaten var' }); return; }
        if (a === 'join' && !exists) { send(ws, { t: 'clan_err', msg: 'Klan bulunamadı' }); return; }
        leaveClan(p);
        if (!joinClan(p, name, a === 'create')) { send(ws, { t: 'clan_err', msg: 'Bu klan başka ırkın' }); return; }
        send(ws, { t: 'clan_ok', name: p.clan });
        broadcast({ t: 'pclan', id, clan: p.clan }, ws);
        toPlayers((q) => q.clan && clanKey(q.clan) === clanKey(p.clan) && q.id !== id, { t: 'chat', id: 0, name: 'Klan', ban: 0, race: p.race, ch: 'k', msg: p.name + ' klana katıldı' });
      } else if (a === 'leave') {
        leaveClan(p);
        send(ws, { t: 'clan_ok', name: '' });
        broadcast({ t: 'pclan', id, clan: '' }, ws);
      }
    } else if (m.t === 'mk_list') {
      send(ws, { t: 'mk_all', list: [...market.values()] });
    } else if (m.t === 'mk_add') {
      const it = cleanItem(m.it);
      const price = Math.floor(num(m.price));
      if (!it || price < 1 || price > 1e9) return;
      let mine = 0;
      for (const l of market.values()) if (l.seller === p.name && l.race === p.race) mine++;
      if (mine >= 6) { send(ws, { t: 'mk_err', msg: 'Tezgâhta en fazla 6 eşya olur', it }); return; }
      const l = { lid: nextLid++, seller: p.name, race: p.race, sid: id, it, price, nm: clean(it.name, 40), r: num(it.r) | 0 };
      market.set(l.lid, l);
      send(ws, { t: 'mk_ok', l });
      broadcast({ t: 'mk_new', l }, ws);
    } else if (m.t === 'mk_del') {
      const l = market.get(num(m.lid));
      if (!l || l.seller !== p.name || l.race !== p.race) return;
      market.delete(l.lid);
      send(ws, { t: 'mk_back', it: l.it, lid: l.lid });
      broadcast({ t: 'mk_gone', lid: l.lid }, ws);
    } else if (m.t === 'mk_buy') {
      const l = market.get(num(m.lid));
      if (!l) { send(ws, { t: 'mk_err', msg: 'Bu eşya artık satışta değil' }); return; }
      if (l.seller === p.name && l.race === p.race) return;
      market.delete(l.lid);
      send(ws, { t: 'mk_got', it: l.it, price: l.price, lid: l.lid, seller: l.seller });
      broadcast({ t: 'mk_gone', lid: l.lid }, ws);
      let seller = null;
      for (const q of players.values()) if (q.name === l.seller && q.race === l.race) seller = q;
      if (seller) {
        for (const c of wss.clients) if (c.id === seller.id) send(c, { t: 'mk_sold', lid: l.lid, price: l.price, name: l.nm, buyer: p.name });
      } else {
        const k = l.seller + '|' + l.race;
        const pd = pending.get(k) || { gold: 0, names: [] };
        pd.gold += l.price; pd.names.push(l.nm);
        pending.set(k, pd);
      }
    }
  });
  ws.on('close', () => {
    const p = players.get(id);
    players.delete(id);
    if (p) {
      if (p.clan) { const c = clans.get(clanKey(p.clan)); if (c) c.members.add(p.name); }
      broadcast({ t: 'leave', id }); broadcast({ t: 'sys', msg: p.name + ' oyundan ayrıldı' });
    }
  });
});

// saniyede 10 kez herkesin özetini yolla
setInterval(() => {
  if (!players.size) return;
  const list = [];
  for (const p of players.values()) list.push([p.id, Math.round(p.x), Math.round(p.y), Math.round(p.f * 100) / 100, p.mv, Math.round(p.hp), Math.round(p.mhp), p.lv, p.mnt, p.dg]);
  broadcast({ t: 'snap', p: list });
}, 100);

// kopan bağlantıları temizle
setInterval(() => {
  for (const ws of wss.clients) {
    if (!ws.alive) { ws.terminate(); continue; }
    ws.alive = false;
    ws.ping();
  }
}, 30000);

server.listen(PORT, () => console.log('Üç Sancak sunucusu ' + PORT + ' portunda'));
