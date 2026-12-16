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
