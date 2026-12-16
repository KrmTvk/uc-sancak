# Online sürüm

**Şu an çalışan (1. aşama):** `server/relay.js` sunucusu ve `src/net/net.gd` istemcisi. Oyuncular birbirini görür (konum, sınıf, sancak, zırh görünüşü, binek, saldırı hareketleri) ve sohbet eder. Canavarlar, taşlar ve ganimet her oyuncunun kendi dünyasındadır. Kurulum: `server/README.md`.

Aşağıdaki plan 2. aşama içindir: dünyanın tamamen ortak olması.

## Bugünkü yapı

```
Girdi (klavye, dokunmatik)
   │  apply_cmd({"c": "move", ...})
   ▼
Sim (src/core)  ── update(dt) ──►  events (yazı, ses, efekt)
   │                                   │
   └── durum (P, mobs, stones...) ─────┴──►  GameView + Hud (çizim)
```

- `Sim` hiçbir düğüm kullanmaz. Godot'nun ekransız (headless) modunda tek başına çalışır.
- Oyuncunun yaptığı her şey `apply_cmd` ile girer: yürüme, saldırı, beceri, iksir, pazar, demirci, efsun, zindan.

## Online için adımlar

1. **Sunucu**: Godot'yu `--headless` ile çalıştıran küçük bir sunucu sahnesi. İçinde tek bir `Sim` olur, ama `P` yerine `players` sözlüğü tutar (oyuncu kimliği -> oyuncu).
2. **Bağlantı**: Godot'nun `WebSocketMultiplayerPeer` sınıfı. Web sürümü de bununla bağlanabilir. Masaüstü ve telefon için `ENetMultiplayerPeer` de olur.
3. **Komutlar**: İstemci `apply_cmd` çağırmak yerine komutu sunucuya yollar (`rpc_id(1, "cmd", c)`). Sunucu doğrular ve uygular. Hile koruması burada olur: altın, eşya ve hasar her zaman sunucuda hesaplanır.
4. **Durum yayını**: Sunucu saniyede 10-20 kez yakındaki varlıkların özetini yollar (kimlik, konum, can, yön). İstemci araya yumuşak geçiş (interpolasyon) ekler.
5. **Olaylar**: `events` kuyruğu olduğu gibi istemcilere gider. Görüntü kodu değişmez.
6. **Hesap ve kayıt**: Kayıtlar sunucuda veritabanında tutulur (SQLite ile başlanabilir). Giriş için kullanıcı adı ve şifre ya da e-posta kodu.
7. **Ortak dünya**: Mühür taşları, bosslar, sancak savaşı ve hakimiyet herkes için ortak olur. Sancak savaşı gerçek oyunculara karşı yapılır.

## Değişmesi gereken yerler

| Dosya | Değişiklik |
|---|---|
| `sim_base.gd` | `P` yerine `players[id]`. `hurt`, `hurt_p`, `gain_xp` bir oyuncu kimliği alır. |
| `sim_act.gd` | Canavarlar en yakın oyuncuyu kovalar. |
| `sim.gd` | `apply_cmd(id, c)`. Kayıt her oyuncu için ayrı. |
| `main.gd` | Tek oyunculu modda olduğu gibi kalır; online modda komutları ağa yollar. |
| Yeni: `src/net/` | Sunucu ve istemci bağlantı kodu. |

## Barındırma

Küçük bir sanal sunucu (1 çekirdek, 1-2 GB bellek) yüzlerce oyuncuya yeter. Godot sunucusu Linux'ta ekransız çalışır.
