// Üç Sancak çok oyunculu sunucu.
// Oyuncuların konumunu, görünüşünü, saldırı hareketlerini ve sohbeti herkese iletir.
// Çalıştırma: npm install && node relay.js   (PORT ortam değişkeni ile port seçilir)
'use strict';
const http = require('http');
const { WebSocketServer } = require('ws');

const PORT = process.env.PORT || 8080;
const MAX_PLAYERS = 150;
const players = new Map(); // id -> oyuncu
// Ongun taşlarının sahibi (0 İnsan, 1 Börü). Sunucu açık kaldıkça herkes için ortak.
const og = [1, 1, 0, 0, 0, 1];
let nextId = 1;

const server = http.createServer((req, res) => {
  res.writeHead(200, { 'content-type': 'text/plain; charset=utf-8', 'access-control-allow-origin': '*' });
  res.end('Üç Sancak sunucusu çalışıyor. Çevrimiçi: ' + players.size + '\n');
});
const wss = new WebSocketServer({ server, maxPayload: 4096 });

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
  return { id: p.id, name: p.name, race: p.race, ban: p.ban, cls: p.cls, look: p.look, lv: p.lv, x: p.x, y: p.y, f: p.f };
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
      const np = { id, name: clean(m.name, 12) || 'Yolcu', race: num(m.race) === 1 ? 1 : 0, ban: num(m.ban) | 0, cls: num(m.cls) | 0, look: clean(m.look, 40), lv: num(m.lv, 1) | 0,
        x: num(m.x), y: num(m.y), f: num(m.f), mv: 0, hp: 1, mhp: 1, mnt: 0, dg: 0 };
      players.set(id, np);
      ws.joined = true;
      send(ws, { t: 'welcome', id, og, players: [...players.values()].filter((o) => o.id !== id).map(pub) });
      broadcast({ t: 'join', p: pub(np) }, ws);
      broadcast({ t: 'sys', msg: np.name + ' oyuna katıldı' }, ws);
    } else if (!p) {
      return;
    } else if (m.t === 'st') {
      p.x = num(m.x, p.x); p.y = num(m.y, p.y); p.f = num(m.f, p.f); p.mv = m.mv ? 1 : 0;
      p.hp = num(m.hp, p.hp); p.mhp = Math.max(1, num(m.mhp, p.mhp)); p.lv = num(m.lv, p.lv) | 0;
      p.mnt = m.mnt ? 1 : 0; p.dg = m.dg ? 1 : 0;
      if (typeof m.look === 'string' && m.look !== p.look) { p.look = clean(m.look, 40); broadcast({ t: 'look', id, look: p.look }, ws); }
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
      if (msg) broadcast({ t: 'chat', id, name: p.name, ban: p.ban, msg });
    }
  });
  ws.on('close', () => {
    const p = players.get(id);
    players.delete(id);
    if (p) { broadcast({ t: 'leave', id }); broadcast({ t: 'sys', msg: p.name + ' oyundan ayrıldı' }); }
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
