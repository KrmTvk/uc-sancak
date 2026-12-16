# Üç Sancak sunucusu

Oyuncuların birbirini görmesini ve sohbet etmesini sağlayan küçük bir Node.js sunucusu.

## Render.com'da ücretsiz çalıştırma

1. render.com'a GitHub hesabınla gir.
2. **New → Web Service** seç, `uc-sancak` deposunu bağla.
3. Ayarlar:
   - **Root Directory:** `proje/server`
   - **Runtime:** Node
   - **Build Command:** `npm install`
   - **Start Command:** `node relay.js`
   - **Instance Type:** Free
4. **Create Web Service**'e bas. Birkaç dakika sonra `https://<ad>.onrender.com` gibi bir adres verir.
5. Oyunda **Menü → Ayar → Çok oyunculu** kısmına bu adresi yapıştırıp **Bağlan**'a bas.

Ücretsiz planda sunucu 15 dakika kimse bağlanmazsa uyur; ilk bağlanan oyuncu için yaklaşık bir dakikada uyanır.

## Kendi bilgisayarında

```
cd server
npm install
node relay.js
```

Oyunda adres olarak `ws://localhost:8080` yaz.


## Ongun savaşı

Sunucu 6 ongun taşının sahibini (0 İnsan, 1 Börü) bellekte tutar. Bir oyuncu kendi ırkı için ongun aldığında sunucu bunu herkese duyurur; yeni bağlanan oyuncu güncel durumu karşılama mesajında alır. Sunucu yeniden başlarsa ongunlar başlangıç sahiplerine döner.

## Sohbet kanalları, klanlar ve oyuncu pazarı (sürüm 5.0)

- **Sohbet:** Her mesajın bir kanalı vardır: `g` Genel (herkes), `r` Irk (yalnız aynı ırk), `k` Klan (yalnız aynı klan).
- **Klanlar:** `clan` mesajı ile kurulur (`create`), katılınır (`join`), ayrılınır (`leave`), liste alınır (`list`). Klanlar ırka özeldir. Oyuncu kaydında klan adı tutulur; bağlanınca sunucuya bildirilir, böylece sunucu yeniden başlasa da klan geri kurulur.
- **Oyuncu pazarı:** `mk_add` ile tezgâha eşya konur (oyuncu başına en fazla 6), `mk_buy` ile alınır, `mk_del` ile geri çekilir. Satıcı çevrimdışıyken satılan malların parası sunucuda bekler ve satıcı bağlanınca `mk_paid` ile gönderilir. İlanlar ve bekleyen paralar sunucu belleğindedir; sunucu yeniden başlarsa silinir.

Bu özellikler için Render'daki sunucunun yeni kodla yeniden kurulması gerekir: Render panelinde servise girip **Manual Deploy → Deploy latest commit**'e bas.
