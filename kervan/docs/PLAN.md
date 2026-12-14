# KERVAN: Hayatta Kalma / CARAVAN: Desert Survival - Yapim Plani

Kaynak: `kervan-hayatta-kalma-tam-oyun-mantigi` Surum 3 (final), 12 Aralik 2026.
Universe 10778249829, place 118501891249879 (tek place: lobi + yolculuk, yolculuk = ayrilmis sunucu).

## Temel kararlar

| Konu | Karar | Neden |
|---|---|---|
| Place yapisi | Tek place. Lobi normal sunucu (20 kisi), yolculuk ayni place'in `ReserveServer` kopyasi (1-4 kisi). | Iki universe = ortak DataStore yok (100 Days hatasi). |
| Harita stili | Studify: cok sayida basit Part, Plastic + stud yuzeyleri, pastel col paleti (kum, terrakota, turkuaz cini). MeshPart bina yok. | Sahibin kurali (2026-11-27), "study" istegi. |
| Haritanin uretimi | Harita Luau kodla uretilir (Lune), `.rbxm` olarak place dosyasina girer. Studio'da gorulup elle duzenlenebilir. | Studio'da acinca harita orada olur; blockout duzenlenebilir. |
| Yolculuk dunyasi | Elle yapilmis parcalar (chunk) ServerStorage'da; her kosuda tohuma gore dizilir. | D3, J2. |
| Develer ve yaratiklar | Part tabanli studlu modeller (kodla), Motor6D eklemli, prosedurel animasyon. Onizleme renderi Blender (bpy) ile. | FBX/GLB aktarimindaki ters donme ve gorunmez model hatalari (Beyond the Shell, 100 Days) bir daha olmasin. |
| Ses | ElevenLabs (SFX, muzik, Kerem ve Nene seslendirmesi TR/EN), Open Cloud ile yukleme. | K3. |
| UI | Kendi tema: "Heybe ve Kilim" (dokuma heybe govdesi, pirinc kakma, mum muhur kapat dugmesi, parsomen harita). PC + mobil + kol. | UI skill anti-slop kurali. |
| Yayin | Open Cloud Place Publishing; her adimdan sonra test (Open Cloud Luau Execution) + gorsel kontrol (three.js / Blender render). | Sahibin istegi. |
| Kod | Emoji yok, yorum cop yok, modullere bolunmus. Her sey sunucuda hesaplanir. | Sahip kurallari, J3. |

## Adimlar (her adimdan sonra durulur, sahip oyuna bakar)

| Adim | Icerik | Bitti sayilir |
|---|---|---|
| 1 | Altyapi (Rojo, Lune, yayin, test, onizleme) + Kervan Hani lobi BLOCKOUT + Bolge 1 yol parcalari BLOCKOUT (3 ornek parca) | Yayinlandi, ustten etiketli ve oyuncu boyu gorseller, sahip onayi |
| 2 | Lobi detayli studify insa: han duvarlari, revaklar, tac kapi, havuz, ahir, pazar, terzi, pano, defter, siralama tasi, antrenman yolu, damlar, palmiyeler, kum tepeleri, isik | Her aci + oyuncu boyu QA, z-fighting taramasi |
| 3 | Oyuncu temeli: veri (oturum kilitli profil), hizlar (16/22), dayaniklilik, HUD iskeleti, mobil dugmeler, ayarlar. Oyun tamamen Ingilizce (sahip karari 2026-12-13, TR dil kaldirildi) | Sunucu testleri (36/36, v13) |
| 4 | Deve: studlu deve modeli (binek + yuk), eklemler, yurume/tiris/dortnala/cokme/kalkma, yular, binme, islik | Render + oyun ici test |
| 5 | Lobi akisi (v24): lobi sade hub (sahip karari 2026-12-13: lobide sadece kervana katil + magaza + siralama; ahir, deve pazari, defter, pano, hikayeci, terzi, antrenman yolu kaldirildi). 4 kervan halisi: gir = katil (en fazla 4), 20 sn sayac, dolu 5 sn, herkes hazir 3 sn, READY/LEAVE paneli, ayrilmis sunucuya isinlanma (TeleportData: caravan, party). Lobi/yolculuk ayni place: ayrilmis sunucu = Journey (Workspace.Mode). Deve, kosu, can/dayaniklilik, CALL sadece yolculukta. Ogretici (Kerem) sonraki adimlara ertelendi. | step5 26/26; gercek isinlanma Studio disinda canli testte |
| 5b | Lobi canlandirma (v29): avluda 4 canli deve (2 yatan, 2 gezen; yakindaki oyuncuya yurur, kafasini cevirir). Magaza: SUPPLIES tezgahi, Yusuf the Merchant (Creator Store kiyafeti, dinamik kafa) yaklasinca alttan firlar, el sallar; tezgah onunde kamera sahnesi, SHOP/LEAVE, raflarda 8 erzak (parlama), < BUY > / BACK, alim sunucuda kontrol (gumus, en fazla 5, mesafe), Supplies profile kaydedilir; FaceControls ile goz kirpma, gulme, konusurken cene. Sesler: APM/ProSoundEffects (Camel Bells muzigi, ruzgar, kalabalik, deve homurtusu, kasa, tiklama), Muzik/Efekt ayarlarina bagli. | step6 36/36, step5 26/26, step4 56/56, step3 42/42, step2 24/24 |
| 5c | Yukleme ekrani v2 (v41): kucuk afis + 3B pencere, oyuncunun kendi avatari deveyi ipten cekiyor, en az 10 sn, develer hazir olunca acilir. Magaza v3 (v42): duz kamera (FOV 24), 8 erzak Yusuf'un arkasindaki raflarda; secilen erzagi egilip alir, tezgahtaki tepsiye koyar. | step7 24/24, step6 49/49 |
| 6 | Yolculuk cekirdegi (v44): Bolge 1 Vaha Kiyisi 13 parca (Lune ile uretilir, JourneyKit), tohumla dizilim (ilk Vaha Kapisi, son Kervansaray Yolu), eklemlerde en fazla 8 derece donus, yol omurgasi (s = yolda alinan stud), parca akisi (en fazla 5 parca yuklu, kum zemin karolari), katar (develer yol uzerinde 10 stud arayla; binen oyuncu yon verince katardan cikar, yerine gelip birakinca geri baglanir), kervan bekler (120 yavaslar, 200 durur, mavi uyari, kervanbasi DON'T WAIT), 5 durakta 25 sn mola, kalkis sayaci 20 sn, kervanbasi GO/HALT (C), km sayaci ve her km'de mil tasi. | step8 56/56 (20 km yurume, kinematik), tum eski testler gecti |
| 6b | Yolculuk dunyasi v2 (v48, sahip geri bildirimi 2026-12-13: parca dizilimi ve Back to Han pedleri kaldirildi). Tohumdan yumusak kivrimli yol omurgasi (10 studda bir ornek, en dar donus ~350 stud); Roblox Terrain kum tepeleri (kendi Perlin gurultusu, ruzgar yonunde uzun sirtlar, yol ve yerlerin altinda duzlesir; yol Ground, vaha Grass); Journey.plan yerlesimi D4 bantlarinda: 5 durak (Old Well, Date Garden, Village Market, Water Mill, Shepherd's Hut) karisik sirada 3-4 km arayla 60-150 stud yanda, patika + tabela; 1 buyuk yer (Abandoned Village, 200-400); yol kenari (10-40) cali, kaya, hurma ikilisi, kemik, tas yigini, kuru dal, kirik araba; ufukta (>140) katmanli mesalar, kaya sutunlari, palmiyeli vahalar, harabeler; her km tas. Basta Han kapisi arkada (D1), sonda kervansaray. Arazi 256 studluk karolar halinde yazilir/silinir, yerler s penceresiyle yuklenir. Oyuncular kendi devesinin yaninda dogar. Varista RETURN TO THE HAN dugmesi (D8). Altin saat isigi. Onizleme: tools/journey/world.luau + preview arazi destegi. | step8 66/66, tum eski testler gecti |
| 6c | Yolculuk v3, Dusty Trip tarzi (v49, sahip geri bildirimi 2026-12-13: arazi ve harita kotu, stud stiline uymuyor, develer kendi kendine yuruyor, HALT/GO anlamsiz). Herkes kendi devesini surer: katar, bekleme kurali, HALT/GO, DON'T WAIT ve C tusu kaldirildi; yuk devesi ilk oyuncunun yularinda (F ile baskasina gecer). Duz stud kum zemin (256'lik karolar) + stud toprak yol (Road.luau, oyun ve Lune ortak); Terrain yok. Neredeyse duz yol (en fazla ~30 derece sapma). Sabit landmark'lar belirli km'de (Date Garden 3.5, Market 7, Abandoned Village 11, Water Mill 15, Old Well 18.5) + tabela; sik rastgele binalar (ev, cadir, harabe, kirik araba, coban kulubesi, baraka) yoldan 22-70 stud, ilerledikce seyreliyor (~28/kosu); yol kenari esyalar 12-40; Part kum tepeleri 90-360; ufukta mesalar. Ilerleme = oyuncularin yolda ulastigi en uzak nokta; HUD: km + 'Next: <yer> · x km'. Varista RETURN TO THE HAN. | step8 49/49, step2-7 gecti |
| 6d | Yolculuk v4 (v50, sahip geri bildirimi 2026-12-13: develer kucuk parcalara takiliyor, 2 deve kafa karistiriyor, Han ve kenar mesa/kum tepeleri kotu, evler kucuk, harita soluk). Kucuk dekor, yol, kaya/cairn/araba 'CamelPass' carpisma grubunda (deve gecer, oyuncu carpar); deve onune isin atip engelden saparak doner (CamelService.steer); bagli yuk devesi uzaklasinca arkana isinlanir. Kendi devenin ustunde 'YOUR CAMEL' altin ok, yuk devesinde 'PACK CAMEL' etiketi; ilk binise kadar 'Walk to YOUR CAMEL and press E to ride' ipucu. Han, mesa, kum tepeleri silindi; baslangicta StartCamp (cadirlar, ates, tabela), sonda Caravanserai. LihFolk olculeriyle yeni bina kiti (map/journey/Build.luau): ici gezilebilir kerpic evler (kat 11, kapi 4.4x8, pencere, kepenk, parapet, vigas), 3 ev cesidi (2 katli dahil), baraka, harabe, cadir; ikinci sira arka plan (koru, ev, harabe 95-180 stud). Isik: altin saat, daha doygun renk, dusuk pus, bloom, sun rays; col ambiyansi + muzik. | step8 60/60, step2-7 gecti |
| 7 | Yuk (v51-52): E4'ten 36 esya (Items.luau: bolme, kg, kucuk, deger, stud tarzi 2-6 parcali gorunum), E3 kurallari (Cargo.luau): binek devesi 4 bolme/60 kg, yuk devesi 8/150, el 1 buyuk ya da 2 kucuk/25 kg (agir tek sey surukelenir, yurume 9), sirt cantasi 3 kucuk/10 kg; deve %120'ye kadar yuklenir, hiz %50'ye kadar tam, %100'e kadar -%10, ustu -%30 (LoadSpeed hem binicide hem yapay zekada). Esyalar evlerin, cadirlarin, pazarin, harabelerin Loot noktalarinda (yer turune gore agirlikli tablo, tohumla sabit, alinan geri gelmez), calilarin yaninda ot ve cali; baslangic kampinda her zaman 6 ilk buluntu; yuk devesi 2 tulum su + 1 yem cuvaliyla cikar; Han'da alinan malzemeler devene yuklenir. E ile al, elde gorunur; devene ya da yuk devesine 7 stud yaklasinca kendiliginden yuklenir ve sirtinda gorunur (binekte arka yanlarda 4, yuk devesinde sepet ustu, sagri, omuz). Heybe ekrani (Tab / B / Pack): 4 sira bolme, 3D ikonlar, agirlik cubugu %50/%100 isaretli, hiz yazisi, sec ve gonder / birak, kayit satirlari; ustte kisa kayit akisi. Birakilan esya parlar; oyundan cikan devenin yuku yola duser. | step9 57/57, step2-8 gecti |
| 7b | v9 (v62, sahip geri bildirimi 2026-12-14): bildirimler ustte kart (ikon, renkli kenar, en fazla 3, yeni olan ustte) + buyuk yer basligi; rota cubugu ekranin en ustune yapisik, Roblox ust satirinda (GuiService.TopbarInset), PC'de 660 genis; buyuk DRINK/EAT/HEAL dugmesi (telefonda CALL'un ustunde, PC'de sag altta F); agir esya tasirken devenin etrafinda altin halka + sana giden cizgi + BRING IT HERE. Yol dongusu (RoadService): esyalar yolda ilerledikce cogalir ve degerlenir (kampta 3 esya, yakin evlerde en fazla 1, uzakta 4; sandik basta %10, sonda %70), her vahada gumus odulu (20/30/45) ve kuyu (Drink), sehirde tum yuk satilir (+50), su/yemek 0'da can gider, gece-gunduz (8+4 dk, gece susuzluk yavas). Yeni oyuncu ogreticisi (8 adim, SKIP, profilde Tutorial). | step10 34/34, step2-9 gecti |
| 8 | Gun/gece (8+4 dk), kamp kur, ates, nobet, uyku hizlanmasi, ihtiyaclar (su, aclik, sicaklik) | |
| 9 | Duraklar ve evler: kuyu, kerpic ev, avlulu ev, degirmen, oba, coban kulubesi; arama, sandik, kilit, tuzak, nadirlik, kotu sans korumasi | |
| 10 | Hirsizlar: yankesici, saksagan, gece sizani; uyari, iz, hirsiz ini, odul fisi | Adalet testi (T3) |
| 11 | Kervansaray (satis, kayit, yol oylamasi) + Bolge 2 Kum Tepeleri + kum firtinasi + atli yagmaci + gomulu kervan | |
| 12 | Bolge 3 Tasli Bozkir + kurtlar + Tuzcular Kalesi + mini liman finali + 2 unlu eskiya (Tilki Hasan, Kum Golgesi) | |
| 13 | Siniflar (Deveci, Muhafiz, Izci, Hekim), nisan, ahir ve irklar, rozetler, gunluk gorevler, kodlar | |
| 14 | Ses ve muzik (ElevenLabs), VFX, hava durumlari (acik, kavurucu, sis, dondurucu gece) | |
| 15 | Kozmetik magaza (Terzi), yayin hazirligi (ikon, kucuk resimler, aciklama, K6 test plani) | Ilk surum (J6) |

Surum 2 ve 3 (bolge 4-5, buyuk liman, Kum Kurtlari, yol kesiciler, tuccar ve usta, haftalik eventler, rakip kervan, muhurlu kosular) ilk surumden sonra.

## Klasorler

```
kervan/
  default.project.json   Rojo projesi
  src/                    oyun kodu (shared, server, client)
  map/                    harita ureticileri (Lune ile calisir, .rbxm yazar)
  tools/                  build, yayin, sunucu testi, onizleme
  tests/                  Open Cloud Luau Execution test betikleri
  docs/                   plan, adim raporlari
```
