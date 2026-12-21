# Üç Sancak (Godot, 2D)

Üç sancaklı, açık dünyalı bir aksiyon RPG: yukarıdan, 3/4 açıyla bakılan 2D bir dünya. Telefonda dikey oynanacak biçimde tasarlandı ve tarayıcıdan "Ana Ekrana Ekle" ile uygulama gibi açılır.

## Sürüm 8.1 – Pano, depo, ork ve örümcekler
Prototip paketindeki fikirler oyunun kendi tarzında eklendi.
- Goblin başkentinin adı artık Kızıl Oyuk (eski adı Yeşil Oba).
- Depo: Ak Yurt'ta Depocu Saklı, Kızıl Oyuk'ta Depocu Gizgiz, Tarafsız Han'da Han Depocusu Emin. Üçü aynı depoyu açar (karaktere özel, 40 yer). Eşyaya dokununca çantadan depoya, depodan çantaya geçer.
- Canavar malzemeleri: her canavar türü kendi malzemesini düşürür (Kurt Postu, Çakal Kuyruğu, Haydut Mührü, Örümcek İpeği, Eski Kemik, Gölge Tozu, Dev Kemiği, Ork Dişi, Kül Pulu, Zehir Kesesi, Cadı Otu, Kor Boynuzu, Kara Post, Kam Tüyü, Buz Devi Dişi, Buz Kristali). Pazarda satılır.
- Görev Panosu: Ak Yurt, Kızıl Oyuk ve Tarafsız Han'daki tabelalar. Aynı anda üç iş: iki "getir" (seviyene uygun canavarın malzemesinden 3-6 tane) ve bir "devriye" (ongun, maden, Savaş Meydanı, Han ya da kendi tarafındaki bir kamp). Teslim edilen işin yerine yenisi asılır; beğenmediğin işi küçük bir ücretle değiştirebilirsin. Panoda istenen malzeme avda daha sık düşer ve toplu satışta satılmaz. İşler Görevler kutusunda görünür.
- Yeni canavarlar: Bozkır Örümceği (Kurak Bozkır), Kor Dulu (Kor Vadisi) ve Savaş Orku (yalnızca Kanlı Geçit cephesinde; oradaki kampların çoğu ork). Örümcekler LPC Spiders (Redshrike), ork ve depocular LPC parçalarından.

## Sürüm 8.0 – Yeni dünya düzeni
Dikey harita paketinin düzeni kare dünyaya uyarlandı; iki ırk artık birbirinden uzak.
- Bozok başkenti Ak Yurt haritanın kuzeyinde, Goblin başkenti Yeşil Oba güneyinde; aralarında yaklaşık 520 m.
- Her ırkın kendi başlangıç bölgesi var: bölgeler her başkentin çevresinde halka halka zorlaşır (Yeşil Ovalar, Kurak Bozkır, Kül Toprakları, Kor Vadisi, Ayaz Ufku). Kor Vadisi ve Ayaz Ufku haritanın doğu ve batı uçlarında.
- Ortada Kanlı Geçit cephesi: tam merkezde iki ırka açık Tarafsız Han (Hancı Yolgeçen'den iksir ve pet yemi; canavar girmez), batısında Savaş Meydanı (sancak savaşı), doğusunda iki cephe ongunu (Kızıl Yamaç, Kara Pınar).
- Ongunlar: her ırkın yarısında ikişer (Kurt Sırtı, Kuzey Kaya / Kara Orman, Eski Kervansaray), cephede iki; başlangıçta üçer üçer.
- Yol ağı: Ak Yurt - Tarafsız Han - Yeşil Oba ana yolu; köylerin öbür kapılarından ve Han'dan harita kenarlarına yollar.
- Batıda kuzeyden güneye bir nehir; yolların kestiği üç yerde sığ geçit var, başka yerden geçilmez.
- Haritada yer adları: Kanlı Geçit, Sarıtaş Maden ve Eski Maden (ikisinde de damar kümesi), Çakal Deresi. Bölge adları üst üste binmeyecek yerlere yazılır.
- Anıttan Tarafsız Han'a da ışınlanılır.
- Eski kayıtlar: karakter, eşya ve seviye aynen kalır; ongunların yeri değiştiği için ongun sahiplikleri baştan başlar.

## Sürüm 7.10 – Çizilmiş kahramanlar
- Oyunun kendi çizim paketi eklendi: 6 kahraman çizimi (Bozok Savaşçı, Okçu, Büyücü; Goblin Savaşçı, Okçu, Büyücü) ve "ÜÇ SANCAK" logosu.
- Yükleme ekranı ve açılış ekranı: logo + altı kahraman.
- Karakter oluşturma: seçilen ırk, sınıf ve cinsiyetin büyük vitrini; köşede oyundaki piksel hali. Çizimi olmayan birleşimde piksel karakter büyük yürür.
- Karakter seçimi listesinde, sol üst durum kartında ve Karakter (Durum) sayfasında çizilmiş yüz portresi / kahraman kartı.
- Eksik çizimler (cinsiyetin öbür hali): Bozok kız Savaşçı, Bozok erkek Okçu, Bozok kız Büyücü, Goblin kız Savaşçı, Okçu ve Büyücü. Dosya adı `assets/art/hero_<sınıf>_<ırk><cinsiyet>.png` (ör. `hero_akinci_bf.png`) olarak eklenince oyun kendiliğinden kullanır.

## Sürüm 7.9.2
- Her kampın kendi adı var: bölgenin yer adı + canavarın yuva adı (Söğütlü Çakal Tümseği, Kıraç Kurt Oyuğu, Kuzgunlu Gölge Mezarlığı, Yanar Kor Kalesi, Tipili Buz Devleri Yurdu…). 192 kampın hiçbirinin adı aynı değil; yan yana kamplar aynı yuva adını almaz. Adlar dünyayla birlikte sabittir, her açılışta aynıdır.
- Haritada adlar üst üste binmez: önce seçili kamp, sonra ekran ortasındakiler yazılır, sığmayan o yakınlıkta gizlenir; yakınlaştıkça hepsi görünür. Adlar biraz daha erken (2× yakınlıkta) çıkar.

## Sürüm 7.9.1
- Kampların adı var: Kurt İni, Çakal Yatağı, Haydut Çadırları, Kemik Tepesi, Gölge Mezarlığı, Dev Çukuru, Kül Ocağı, Kor Kalesi, Cadı Kazanı, Kara Kurt Yatağı, Buz Devleri Yurdu, Kam Ateşi, Buz Kapısı. Haritada yakınlaşınca kampın adı yazar; seviyesi kampa dokununca alttaki kartta (ad · Lv, canavarı, kaçı ayakta, uzaklık, bölge).
- "Yeniden doğma ~25 sn" yazısı harita kartından, kamp listelerinden ve her yerden kaldırıldı.

## Sürüm 7.9
- **Tam ekran harita**: küçük haritaya dokununca bütün harita ekrana sığarak açılır. İki parmakla ya da +/− ile yakınlaştır, sürükleyerek kaydır, "Ben" ile kendini bul, "Tümü" ile bütün haritayı gör. Yakınlaşınca kampların seviyesi ve adı yazar. Bir kampa ya da yere dokununca bilgisi çıkar; "Git" ile oraya yürürsün. "Liste" eski harita sayfasını (kamp ve bölge listeleri) açar. Bilgisayarda M tuşu ve fare tekerleği.
- **Açılış ekranı**: Godot logosu yerine Üç Sancak'ın kendi yükleme ekranı: üç sancak, oyunun adı, altı kahraman, kısa hikâye, iki ırkın tanıtımı, yüzdeli altın çubuk ("Yükleniyor… %42") ve dönen ipuçları. Oyun içi açılış resmi ve Windows sürümü de aynı görselle açılır (assets/ui/splash.png, web/shell.html).

## Sürüm 7.8.1
- Karakterler %20 yavaş: Savaşçı 165, Okçu 172, Büyücü 160 (eskiden 205/215/200). Binek aynı oranda (1,5 kat ve üstü), artık daha değerli.
- Canavarların çoğu oyuncudan yavaş; Kara Kurt, Kül Uşağı, Ak Börü ve Asker oyuncuyla aynı hızda (eskiden oyuncu her canavardan kaçabiliyordu). Boz Kurt 140.
- Düzeltme: Ayaz Ufku'nda mühür taşı kırınca ödül yarıda kesiliyor ve taş sayılmıyordu; Yelbegen bu yüzden uyanmıyordu. Artık sayılıyor.

## Sürüm 7.8 — Yaratık Kampları
- Canavarlar artık oyuncunun çevresinde rastgele belirmiyor; haritada 200'ü aşkın sabit **kamp** (slot) var. Her kampta aynı türden 2-6 canavar küme küme durur.
- Öldürülen canavar kampın süresi (bölgeye göre ~16-45 sn) dolunca aynı kampta mor bir parıltıyla yeniden doğar. Süre oyuncu uzaktayken de işler; kim öldürürse öldürsün (oyuncu, pet, yapay oyuncu) sayılır.
- Seviye seviye: kampın seviyesi bölgesinin aralığında köyden uzaklaştıkça adım adım artar (Lv1'den Lv56'ya). Köyün dibinde küçük, kolay kamplar; uçlarda kalabalık, zor kamplar.
- Kamp canavarı kampından 600 pikselden fazla kovalamaz, kampına döner ve iyileşir.
- Yaklaşınca kampın adı ve seviyesi yerde yazar; renk zorluğu gösterir (gri kolay, yeşil rahat, sarı denk, turuncu zor, kırmızı çok zor). Küçük haritada ve dünya haritasında kamplar aynı renklerle görünür.
- Harita sayfasında "Yakındaki kamplar" ve "Seviyene uygun kamplar": kaç canavarın ayakta olduğu, sıradakinin kaç saniyede doğacağı, uzaklık ve "Git" düğmesi.
- Define yerinde durunca "Defineyi kaz" yakındaki cevher ya da balığın önüne geçer.

## Sürüm 7.7 — Canlı Dünya
- **Hava ve ortam**: her bölgenin kendi havası, 7 dakikalık döngülerle değişir. Yeşil Ovalar'da yağmur ve şimşek, Kurak Bozkır'da toz fırtınası, Kül Toprakları'nda kül, Kor Vadisi'nde yükselen kıvılcımlar, Ayaz Ufku'nda kar ve tipi. Yeşil yerlerde gündüz kelebekler, gece ateş böcekleri. Bölge şeridinde havanın adı yazar. Ayarlar > Görüntü > Hava ve ortam ile kapanır; Düşük grafikte daha az tanecik.
- **Hikâye**: ana göreve iki ırk için ayrı anlatı. Ak Yurt'ta Ağa Bora, Yeşil Oba'da Gob Beyi Hırlak yüzleriyle konuşur: çatlak mühürler, gölgeye düşen Ak Börü, Karabaş'ın çaldığı taş, Gölge Kam'ın açmak istediği üçüncü sancak, Kül Ejderi, Yelbegen ve Tepegöz; sonunda destanın kapanışı. 8 bölüm; Menü > Hikâye'den yeniden okunur.
- **Pet seferi**: yanında olmayan petler 30 dakikalık, 2 saatlik ya da 8 saatlik sefere çıkar; dönünce altın, Pet Yemi, cevher, balık ya da kristal, bazen parça ve Hazine Haritası getirir. Oyun kapalıyken de sürer; dönen pet alt çubukta Pet rozetiyle ve hoş geldin penceresinde haber verilir.
- **Daha güçlü eşya kartı**: çantaya takılı olandan güçlü bir eşya girince ekranda "Giy" kartı çıkar (kaç Güç kazandıracağıyla). Çantada "Daha güçlü eşyayı otomatik giy" ayarı açılırsa kendiliğinden giyilir.

## Sürüm 7.6
- Alt çubuk: Çanta, Karakter, Beceri, Görevler, Pet, Menü (bineği olana Bin, zindanda Çık). Yeni renkli simgeler; dağıtılacak puan ve yeni eşya için kırmızı rozetler. Çubuk yarı saydam.
- Ayarlar yalnız haritanın sağ üst köşesindeki dişlide. Menüde Ayarlar, Durum, Beceriler, Günlük ve Petler yok (alt çubukta). Ayarlar'dan Kanal ve Oto Av bağlantıları kalktı (Menü > Savaş'ta).
- Pencerelerin arkası azıcık görünür (yarı saydam).

## Sürüm 7.5.1
- Sohbet kapalı başlar: başlık, okunmamış sayısı ve son 2 mesaj görünür; dokununca açılır.
- Dikeyde açık sohbet büyük: ekran boyu geniş, uzun bir kutu; açıkken saldırı, beceri ve iksir tuşları gizlenir (yön çubuğu çalışır). Vurulursan sohbet kendiliğinden küçülür ve tuşlar geri gelir.

## Sürüm 7.5
- Köy pazarı: her köyün Pazarcı'sının çevresinde tezgâh yerleri var (Ak Yurt 6, Yeşil Oba 3). Yapay oyuncular buralarda tabelalı tezgâh açar; yanına gidip "Tezgâha bak" ile mallarına bakılır, oradan satın alınır.
- Kendi tezgâhın: Pazarcı > Tezgâhım'dan eşya koy, tabela yazısını yaz, "Pazar yerinde tezgâh aç". Tezgâh açıkken satış 3 kat hızlı; yürüyünce tezgâh toplanır.
- Köy ortalaması: her eşyada köydeki benzer eşyaların (aynı yuva, aynı nadirlik) tezgâh fiyatlarından ve son satışlarından ortalama fiyat. Tezgâha koyarken Ucuz / Ortalama / Pahalı fiyatlar bu ortalamaya göre; tezgâhlarda fiyat yeşilse ortalamanın altında, kırmızıysa üstünde.
- Sohbet kutusu dikeyde beceri tuşlarına taşmıyor (sekmeler dar ekranda sıkışır).

## Sürüm 7.4.1
- Yerleşim taraması (tools/scan_place.gd): köylü, süs, ev, anıt, ağaç, kaya, damar, göl, lav, ongun, ışınlanma noktası, sandık yeri ve yürüyen karakterler birbirinin içine giriyor mu diye bakar.
- Ozan Dede çeşmenin içinden, Arena Ustası Kıtkıt pazar sandıklarının içinden, Kocakarı Gubi kurt taşının içinden, Nöbetçi Kıtır anıtın dibinden çıkarıldı. Kuyu Arena Ustası Bars'ın üstünden, tabela fenerin üstünden alındı. Kule Bekçisi Tamay çitin dibinden güney kapısına geçti. Yeşil Oba'da doğma noktası fıçıların içinden çıkarıldı.
- Köy süsleri tek listede (World.props): çizim ve çarpışma aynı yerden. Oyuncu artık çeşme, kuyu, fıçı ve fenerlerin içinden geçemez; köylüler dolaşırken süslerin içine girmez.
- Yapay oyuncular ilk açılışta meydana yığılmıyor: bir kısmı avda başlıyor, kalanlar köyün dört bir yanına dağılıyor. Köye girip çıkarken çitten değil kapıdan geçiyorlar.
- Gölde, lavda, cevher damarında ve Savaş Meydanı'nda ağaç/kaya kalmadı; sandık, mühür taşı, define ve dünya boss'u ağaç ya da damar üstüne düşmüyor.

## Sürüm 7.4
- Dünya 1,5 kat büyüdü (5200 → 7800). Bölgeler, ongun taşları, savaş meydanı, göller, lav ve maden damarları aynı oranda genişledi; ağaç, kaya ve süs sayısı da arttı.
- Ak Yurt ve Yeşil Oba genişledi: daha büyük çit halkası, Ak Yurt'ta 4 yeni ev ve daha geniş taş meydan, Yeşil Oba'da 12 otağ. Köy içine fener ve çiçek tarhları eklendi.
- Performans: görüş dışındaki ağaç ve kayalar gizleniyor, ağaç çarpışması ızgara ile hesaplanıyor.

## Sürüm 7.3

- **Işınlanma Anıtı**: her köyün meydanında rünlü bir dikilitaş (Ak Yurt'ta meydanın sol üstü, Yeşil Oba'da kuzey ucu). Yanına gidince "Anıt: Işınlan" düğmesi çıkar: 5 bölgeye, Savaş Meydanı'na, ırkının ongun taşlarına ve doğmuşsa dünya boss'unun yanına ücretsiz ışınlar. Haritada ve küçük haritada mavi elmasla gösterilir. Kanal değişimi anıttan yapılmaz.
- **Her girişte kanal sorusu**: karakterle oyuna her girişte Barış, Macera ve Kıyamet arasından seçim yapılır (son kanal işaretli). Kapatırsan son kanalda devam edersin.

## Sürüm 7.2

- **Yeni durum kartı**: sınıf simgeli portre, etrafında XP halkası, altında seviye rozeti; parlak can ve mana çubukları (can azalınca yanıp söner, alınan hasar beyaz iz bırakır); altında Güç, altın ve mühür parçası kutucukları.
- **Yeni küçük harita**: bronz ve altın çerçeve, yön çentikleri, kuzey (K) rozeti, kenar gölgesi; altında gündüz/gece simgeli bölge şeridi.
- **Harita sayfası** (küçük haritaya dokun): neredesin (bölge, koordinat, canavar seviyesi), büyük haritada "Sen" işareti ve canlı canavar noktaları, bu bölgede kesilecek canavarlar (seviye, XP, altın, kesim sayın, görev işareti), yakınındaki canavarlar (sayı, seviye, uzaklık), her bölgenin canavarları ve boss'u, yürüyerek gidilecek yerler.

## Sürüm 7.1

- **8 ekipman yuvası**: Silah, Zırh, Kask, Kolye'ye Eldiven (saldırı), Çizme (can ve savunma), Yüzük ve Küpe (ek özellik) eklendi. Hepsi düşer, basılır, koleksiyona girer.
- **Seviye sınırı 60** ve 5. bölge **Ayaz Ufku** (haritanın uç köşeleri, Lv.34-56): buzlu zemin, Kara Kurt, Ayaz Devi, Ayaz Kamı, Buz Muhafızı. Bölge boss'u **Yelbegen** (Lv.50); Lv.45'ten sonra dünya boss'u **Tepegöz**. Ana hikâyeye 6 yeni adım, seviye yoluna 45-60 basamakları. 40'tan sonra seviye atlamak daha uzun sürer.
- **Beceri seçimi**: her yuvada ikinci bir beceri (Lv.15, 20, 25): Yer Sarsıntısı, Alev Kılıcı, Savaş Narası; Delici Ok, Ateş Yağmuru, Buz Kapanı; Yıldırım Çarpması, Zehir Bulutu, Mana Kalkanı. İki beceri seti arasında geçiş.
- **Üretim**: balık, cevher ve taşlardan iksir, Pet Yemi, Kudret ve Kalkan iksiri (10 dk), Efsun Taşı, Hazine Haritası, Koruma Muskası, seçtiğin yuvaya Destansı ya da Efsanevi eşya.
- **Define avı**: Hazine Haritası'nı kullan, altın oku takip et, Kaz'a dokun. Bazen define bekçileri çıkar.
- **Binek geliştirme**: 10 seviye; her seviye binince hız ve kalıcı can verir.
- **İlk Adımlar**: yeni başlayanlara 8 adımlık ödüllü tanıtım (görev kutusunda).

## Sürüm 7.0

- **Ekran yönü**: Ayarlar > Ekran > Dikey / Yatay / Otomatik. Varsayılan dikey. Telefon istenen yönde değilse (ör. ekran döndürme kilidi açık değilse) oyun ekranın içinde 90° çevrilir; dokunuşlar da buna göre çevrilir. Yatayda menü çubuğu ortada, sohbet ve görev kutusu yanlarda.
- **Ayarlar bölümleri**: Ses (ana ses), Görüntü (kalite, yumuşatma, FPS sınırı, yakınlık), Ekran (yön, arayüz boyutu, hasar sayıları, sohbet kutusu, arayüz saydamlığı), Kontroller (solak düzen, sabit yön çubuğu, yön çubuğu boyu, düğme saydamlığı), Genel.
- **Oto Av paneli**: av alanı (Dar / Orta / Geniş, başladığın yerin çevresi), görev odaklı, mühür taşı, bölge boss'u, dünya boss'u, güçlü canavardan uzak dur, okçu ve büyücüde mesafe koru, beceri sırası ve aç/kapa, can ve mana iksiri eşiği, oturum istatistikleri (saatlik kesim, XP, altın).
- **Koleksiyon kitabı**: eşyayı kitaba ekle (çantadan gider, kitapta yıldız olarak kalır). Nadirlik ve + seviyesine göre 1-6 yıldız. Takımın 4 parçası ek puan. Avlanan canavar türleri kendiliğinden yazılır (1, 25, 100, 400, 1.500 kesim). 20 basamak: her biri kalıcı bonus (altın, nadir eşya bulma, can, saldırı, zırh, basma şansı, XP) ve ödül.
- **Kanallar**: Barış (yumuşak canavar, ölüm cezası yok), Macera (+%15 ödül), Kıyamet (%50 sert canavar, +%60 ödül, iki kat akın, ağır ceza). İlk girişte sorulur, Menü > Kanal'dan değişir.
- **Elementler**: Ateş yanma, Buz yavaşlatma ve dondurma, Yıldırım şok ve sıçrama, Zehir yığını ve saldırı düşürme. Her sınıfın iki saldırı becerisinin bir elementi var. Etkilenen canavar renkli parlar.
- **Etkinlik saatleri**: 9 dakikada bir 3 dakikalık Bereket Saati (2x XP), Altın Yağmuru (2x altın) ya da Şans Rüzgârı (2x eşya, nadir daha sık). Sohbette duyurulur, görev kutusunda süresi görünür.
- **Seviye yolu**: her sınıfın 5, 10, 15 … 40. seviyede açılan kalıcı bonusları. Menü > Sınıf; rol, zorluk ve nasıl oynanır da orada.
- **Aylık giriş takvimi**: 31 gün; 7, 14, 21, 28 ve ayın son günü büyük ödül.
- **Dünya haritası**: bölgeler, köylüler, ongun taşları ve dünya boss'u listesi; Git'e dokununca oraya kendin yürürsün.
- **Menü** kategorili ızgara oldu (Karakter, Gelişim, Savaş, Sosyal). Çantada Sırala ve Kitaba ekle; sohbette Kayıt sekmesi; ırk seçiminde kısa hikâye.

## Sürüm 6.1

- **Yapay zekâ oyuncular**: 14 oyuncu (Bozok ve Goblin) köyde dolaşır, seviyelerine uygun bölgelerde avlanır, dünya boss'una koşar, sohbette konuşur ve sen yazınca cevap verir. Klanları vardır; çevrimdışıyken onların klanlarına katılabilir, Oyuncu Pazarı'nda onların tezgâhlarından alışveriş yapabilirsin. Ganimet ve XP almazlar, senin vurduğun canavara dokunmazlar.
- **Sohbet kutusu**: sol altta, görevler gibi açılır kapanır; Genel, Irk ve Klan sekmeleri; oyun bildirimleri de Genel'de görünür.
- **Arayüz**: alt menü çubuğu, simgeli savaş tuşları, tek Oto Av (becerileri de kullanır), açılır görev kutusu, düzenli karakter ekranı, uygulama açılışta yeni sürümü kendisi yükler.

## Sürüm 6.0

- **Arena**: 30 yapay zekâ rakiple sıralama. Günde 5 hak, üstündeki 5 rakipten birine meydan oku, yenersen sırasını al. Arenada ölüm ve ceza yok. Arena puanıyla Koruma Muskası, Pet Yemi ve takım parçaları alınır. Köydeki Arena Ustası'yla konuş.
- **Takımlar**: Bozok için Bozkurt ve Gök, Goblin için Bataklık ve Gölge takımları. 2, 3 ve 4 parça giyince ek güç gelir. Destansı ve Efsanevi eşyaların yarısı takım parçası olarak düşer.
- **Unvanlar**: 12 unvan (Avcı, Kasap, Boss Avcısı, Dünya Kurtarıcı, Arena Şampiyonu, Ejderavcı…). Takılı unvanın bonusu işler ve adının üstünde görünür. Menü > Başarım.

## Sürüm 5.1'de yenilikler

- **Günlük giriş takvimi**: art arda gelinen her gün ödül büyür; 7. gün Nadir pet.
- **Çevrimdışı kazanç**: sen yokken karakterin avlanır, en fazla 8 saatlik altın ve XP birikir.
- **Savaş gücü (Güç)**: tek sayıyla güç; çantada gücü artıran eşyaların üstünde yeşil ok.
- **Dünya boss'u**: her 15 dakikada bir duyurulur, haritada taçla işaretlenir; yenince özel ödül sandığı.
- **Oto görev**: görev kutusuna dokun; oto av görevin istediği canavara ya da taşa gider.
- **Çoklu karakter**: 4 yuva ve açılışta karakter seçim ekranı.

## Sürüm 5.0'da yenilikler

- **Bozok ve Goblin ırkları**, her ırkta **Kız/Erkek** ve **Savaşçı, Okçu, Büyücü** sınıfları. Her ırk, sınıf ve cinsiyetin kendi unvanı var. Bozok adları eski Türkçeden ve Türk inanç geleneğinden: Alpagut / Alp Hatun (savaşçı), Mergen / Yaylı Kız (okçu), Kam / Udagan (büyücü). Goblin adları Türk halk inançlarındaki yaratıklardan: Karakoncolos / Albastı, Arçura / Çarşamba Karısı, Gulyabani / Cadı. 12 görünümün her biri farklı: Savaşçı ağır zırhlı ve iri, Okçu çevik ve hafif, Büyücü uzun cüppeli ve şapkalı.
- **30 silah görünümü**: her ırk ve sınıfın kendi kılıçları, baltaları, yayları ve asaları. Elindeki silah karakterin üstünde görünür.
- **Nadirlik**: Normal, Nadir, Destansı, Efsanevi. Efsanevi eşya Normal'in 10 katı güçlüdür, değeri de ona göredir.
- **Eşya basma (+1…+9)**: her + gücü artırır. Nadir ve üstü eşya başarısız olursa yanar ve çantadan silinir; Koruma Muskası bir kez korur.
- **Petler**: her ırka 10 hayvan (Bozok: At, Kaplan, Bozkurt, Pars, Tilki, Kartal, Ayı, Çakal, Şahin, Kar Parsı; Goblin: Engerek, Kobra, Mercan Yılanı, Kara Yılan, Piton, Akrep, Kara Akrep, Bok Böceği, Yarasa, Balçık). Normal, Nadir, Efsanevi; yaratıklardan, taşlardan, onguntan düşer ya da Pazarcıdan alınır. 10 yem yiyen pet **Oto Toplama** yapar; neleri toplayacağını nadirliğe göre seçersin.
- **Oto Av ve Oto Beceri**: en yakın canavara yürür, saldırır, becerileri kullanır, can azalınca iksir içer (klavyede O ve P).
- **Daha büyük köy**, gezinen ve konuşan köylüler, ayrıntılı harita ve küçük harita.
- **Sohbet kanalları** (Genel, Irk, Klan), **klan kurma** ve **oyuncu pazarı** (çevrimiçi).

## Açmak

1. Godot 4.7'yi indir: https://godotengine.org/download (Standard sürüm yeterli, .NET gerekmez).
2. Godot'yu aç, **İçe Aktar (Import)** de ve bu klasördeki `project.godot` dosyasını seç.
3. İlk açılışta çizimler birkaç saniye içe aktarılır. Sonra **F5** ile oyun başlar.

## Irklar ve ongun savaşı

- Oyuna başlarken ırkını seçersin: **Bozok** (Ak Yurt köyünde başlar) ya da **Goblin** (Yeşil Oba'da başlar). Her ırkın kendi köyü, köylüleri ve görünüşü var; düşman ırkın köyünün kapıları sana kapalı.
- Haritada 6 **ongun taşı** var. Düşman ırkın ongununa yaklaşınca bekçileri çıkar; onları yenip taşın dibinde durursan taş senin ırkına geçer.
- Irkının elindeki her ongun %4 XP ve altın verir. Tek başına oynarken düşman ırk arada kendi ongunlarına baskın yapar; 100 saniyede savunmazsan ongun düşer.
- Çok oyunculu sunucuya bağlıyken ongunların sahibi bütün oyuncular için ortaktır: bir Goblin'in aldığı ongun herkeste Goblinlere geçer.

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
