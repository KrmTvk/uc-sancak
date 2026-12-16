# Üç Sancak (Godot, 2D)

Üç sancaklı, açık dünyalı bir aksiyon RPG. Sürüm 4.0 ile görünüm 2D'ye geçti: yukarıdan, 3/4 açıyla bakılan piksel çizimli bir dünya. Oyunun bütün kuralları ve sistemleri aynı kaldı.

## Açmak

1. Godot 4.7'yi indir: https://godotengine.org/download (Standard sürüm yeterli, .NET gerekmez).
2. Godot'yu aç, **İçe Aktar (Import)** de ve bu klasördeki `project.godot` dosyasını seç.
3. İlk açılışta çizimler birkaç saniye içe aktarılır. Sonra **F5** ile oyun başlar.

## Irklar ve ongun savaşı

- Oyuna başlarken ırkını seçersin: **İnsan** (Ak Yurt köyünde başlar) ya da **Börü** (kurt soylu, Kara Oba'da başlar). Her ırkın kendi köyü, köylüleri ve görünüşü var; düşman ırkın köyünün kapıları sana kapalı.
- Haritada 6 **ongun taşı** var. Düşman ırkın ongununa yaklaşınca bekçileri çıkar; onları yenip taşın dibinde durursan taş senin ırkına geçer.
- Irkının elindeki her ongun %4 XP ve altın verir. Tek başına oynarken düşman ırk arada kendi ongunlarına baskın yapar; 100 saniyede savunmazsan ongun düşer.
- Çok oyunculu sunucuya bağlıyken ongunların sahibi bütün oyuncular için ortaktır: bir Börü'nün aldığı ongun herkeste Börü'ye geçer.

## Kontroller

- Klavye: WASD ya da ok tuşları yürür, tekerlek yakınlaştırır. Boşluk ya da sol tık en yakın düşmana saldırır (art arda 3'lü kombo), 1-2-3 beceriler, Q kırmızı iksir, E mavi iksir, F etkileşim, I çanta, R binek, M harita, C karakter, Enter sohbet, Esc kapat.
- Dokunmatik: sol yarıda parmağını sürükleyerek yürü, sağ yarıda iki parmakla yakınlaştır.
- Yakınlık Menü → Ayar'dan da değişir: Uzak, Orta, Yakın.

## Dışa aktarma

`Proje > Dışa Aktar` menüsünde iki hazır ayar var:

- **Windows**: tek bir `.exe` dosyası çıkarır.
- **Web**: tarayıcıda (telefon dahil) çalışan bir klasör çıkarır. Bu klasörü zip yapıp itch.io'ya HTML oyunu olarak yükleyebilirsin.

Android için Godot'nun Android ayarlarını (Android SDK ve JDK) kurman gerekir; iPhone için Mac ve Xcode gerekir.

## Klasörler

| Klasör | İçerik |
|---|---|
| `src/core` | Oyun mantığı. Sahneye bağlı değildir; ileride sunucuda da aynen çalışır. |
| `src/view` | 2D görüntü: zemin gölgelendiricisi, karakter canlandırma (`actor.gd`), efektler (`fx2d.gd`), atlas yükleyici (`sheets.gd`). |
| `src/ui` | Arayüz: göstergeler, dokunmatik kontroller, menüler, başlangıç ekranı. |
| `src/audio` | Kodla üretilen ses efektleri ve müzik. |
| `src/net` | Çok oyunculu bağlantı (WebSocket istemcisi). |
| `server` | Çok oyunculu sunucu (Node.js). Kurulumu `server/README.md` dosyasında. |
| `assets/2d` | Çizim atlasları: `ground.png` (zemin karoları), `ground_data.png` (dünyanın zemin haritası), `props.png` (ağaç, kaya, ev, eşya), `chars/` (karakterler). |
| `tools` | Testler: `test_logic.gd` (ekransız mantık testi), `shots.gd` ve `shots2d.gd` (ekran görüntüsü), `bake_ground.gd` (zemin haritasını yeniden üretir). |
| `tools2d` | Çizim hattı (Python): LPC parçalarını birleştirip atlasları üretir. |

Mantık testini çalıştırmak için:

```
godot --headless --path . --script tools/test_logic.gd
```

Dünya üretimi (`src/core/world.gd`) değişirse zemin haritasını yeniden pişir:

```
godot --headless --path . --script tools/bake_ground.gd
```

## Mimari

- `Sim` (src/core/sim.gd) bütün oyunu yönetir. Oyuncunun her isteği tek bir kapıdan girer: `sim.apply_cmd({...})`. Dünya `sim.update(dt)` ile ilerler.
- Mantık hiçbir şey çizmez. Çizilmesi gereken her şeyi `sim.events` kuyruğuna yazar (yazı, patlama, ses, sarsıntı). `GameView` ve `Hud` bu kuyruğu okur.
- Zemin tek bir gölgelendiriciyle çizilir: her 32 piksellik karonun köşelerinde hangi zemin olduğu `ground_data.png` içinde saklıdır, gölgelendirici bunlardan uygun LPC geçiş karosunu seçer.
- Ağaçlar, evler ve karakterler y'ye göre sıralanır; oyuncu bir ağacın arkasına geçince ağaç saydamlaşır.
- Bu ayrım, online sürüme geçişi kolaylaştırır. Ayrıntılar `docs/ONLINE.md` dosyasında.

## Telif ve lisanslar

- Oyun motoru: Godot Engine (MIT).
- Çizimler: Liberated Pixel Cup (LPC) topluluğu. Karakterler Universal LPC Spritesheet Character Generator'dan (CC-BY-SA 3.0, GPL 3.0, OGA-BY 3.0); zemin, ağaç, kaya, ev ve eşyalar LPC Revised'dan (OGA-BY 3.0); su, lav ve çadır Source of Tales'tan (CC-BY-SA 3.0); kurt Stephen Challener ve William Thompson'dan (CC-BY 3.0).
- Bütün yazarların ve kaynakların tam listesi `CREDITS_2D.txt` dosyasında.
- `assets/2d` atlasları CC-BY-SA çizimlerden türetildiği için aynı lisansla (CC-BY-SA 3.0) paylaşılır.
- Kod, ses ve arayüz simgeleri bu proje için yazıldı.
