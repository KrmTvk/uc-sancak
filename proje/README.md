# Üç Sancak (Godot sürümü)

Üç sancaklı, açık dünyalı bir aksiyon RPG. Tarayıcı sürümündeki bütün sistemler Godot 4.7'ye taşındı.

## Açmak

1. Godot 4.7'yi indir: https://godotengine.org/download (Standard sürüm yeterli, .NET gerekmez).
2. Godot'yu aç, **İçe Aktar (Import)** de ve bu klasördeki `project.godot` dosyasını seç.
3. İlk açılışta modeller birkaç saniye içe aktarılır. Sonra **F5** ile oyun başlar.

## Kontroller

- Klavye: WASD yürür, sağ tıkla sürükleyince kamera döner, tekerlek yakınlaştırır. Boşluk ya da sol tık saldırır (art arda 3'lü kombo), 1-2-3 beceriler, Q kırmızı iksir, E mavi iksir, F etkileşim, I çanta, R binek, M harita, C karakter, Enter sohbet, Esc kapat.
- Dokunmatik: sol yarıda parmağını sürükleyerek yürü, sağ yarıda kaydırarak kamerayı çevir, iki parmakla yakınlaştır.
- Görüş Menü → Ayar'dan değişir: Arkadan (varsayılan), Birinci şahıs, Üstten.

## Dışa aktarma

`Proje > Dışa Aktar` menüsünde iki hazır ayar var:

- **Windows**: tek bir `.exe` dosyası çıkarır.
- **Web**: tarayıcıda (telefon dahil) çalışan bir klasör çıkarır. Bu klasörü zip yapıp itch.io'ya HTML oyunu olarak yükleyebilirsin.

Android için Godot'nun Android ayarlarını (Android SDK ve JDK) kurman gerekir; iPhone için Mac ve Xcode gerekir.

## Klasörler

| Klasör | İçerik |
|---|---|
| `src/core` | Oyun mantığı. Sahneye bağlı değildir; ileride sunucuda da aynen çalışır. |
| `src/view` | 3D görüntü: arazi, modeller, efektler, gölgelendiriciler. |
| `src/ui` | Arayüz: göstergeler, dokunmatik kontroller, menüler, başlangıç ekranı. |
| `src/audio` | Kodla üretilen ses efektleri ve müzik. |
| `src/net` | Çok oyunculu bağlantı (WebSocket istemcisi). |
| `server` | Çok oyunculu sunucu (Node.js). Kurulumu `server/README.md` dosyasında. |
| `assets/models` | KayKit modelleri (CC0) ve tilki modeli (CC BY 4.0). |
| `tools` | Testler: `test_logic.gd` (ekransız mantık testi), `shots.gd` (ekran görüntüsü), `soak.gd` (uzun oyun testi). |

Mantık testini çalıştırmak için:

```
godot --headless --path . --script tools/test_logic.gd
```

## Mimari

- `Sim` (src/core/sim.gd) bütün oyunu yönetir. Oyuncunun her isteği tek bir kapıdan girer: `sim.apply_cmd({...})`. Dünya `sim.update(dt)` ile ilerler.
- Mantık hiçbir şey çizmez. Çizilmesi gereken her şeyi `sim.events` kuyruğuna yazar (yazı, patlama, ses, sarsıntı). `GameView` ve `Hud` bu kuyruğu okur.
- Bu ayrım, online sürüme geçişi kolaylaştırır. Ayrıntılar `docs/ONLINE.md` dosyasında.

## Telif ve lisanslar

- Oyun motoru: Godot Engine (MIT).
- 3D modeller: KayKit Character Pack Adventures, Skeletons, Medieval Hexagon Pack, Dungeon Remastered ve Halloween Bits, Kay Lousberg (kaylousberg.com), CC0.
- Köy evleri ve arnavut kaldırımı dokusu: Medieval Village MegaKit, Quaternius (quaternius.com), CC0.
- Tilki modeli: PixelMannen (CC0). Canlandırma: tomkranis (CC BY 4.0). glTF dönüşümü: AsoboStudio ve scurest (CC BY 4.0).
- Kod, ses ve arayüz simgeleri bu proje için yazıldı.
