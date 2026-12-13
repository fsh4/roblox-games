# BRIEF: Kervan Hani (lobi), yeniden yapim

Kaynak: tasarim belgesi C2 + LihFolk roblox-map-builder yontemi (Stud/Parts modu).

## Ozet

- Oyun / tur: kervan hayatta kalma, lobi = sosyal hub (20 oyuncu).
- Arketip: **duvarla cevrili avlu hub** (Selcuklu kervansarayi). Ic avlu, dort yanda revak, revaklarin arkasinda odalar, kuzeyde tac kapi.
- Boyut: dis duvar 200 x 200 stud, avlu 120 x 150. Dogma -> kapi 75 stud (16 hizla ~5 sn, belgedeki sinir 10 sn).
- Dogma: (0, 0, 10), yuz -Z (kuzey), tam karsida kahraman.
- **Kahraman: Tac Kapi** (Kervan Kapisi). 52 stud yukseklik, turkuaz/kobalt cini cerceve, sivri kemer, mukarnas nis, altin yildiz. Dogmadan duz bir vista koridoru ile gorunur; aradaki tek sey 6 kervan halisi.
- Mahalleler (bati -X / dogu +X, kuzey = kapi):

| Konum | Bati kanat | Orta | Dogu kanat |
|---|---|---|---|
| Kuzey (kapi yani) | Antrenman Yolu cikisi | Tac Kapi + 6 kervan halisi | Hikayeci (ates basi) |
| Orta-kuzey | Kervan Defteri | Usta, dogma | Gorev Panosu |
| Orta-guney | Deve Pazari | Mozaik havuz + cesme | Terzi |
| Guney | Ahir | Siralama Tasi | Pazar |

- Yol agi: ana eksen dogma -> kapi 20 genis (tas doseme), avlu cevresinde revak altindan 10 genis gezinti, kapidan disari kuzeye kervan yolu 16 genis, bati yan kapidan antrenman yoluna 8 genis patika.
- Yumusak duvar + ufuk: han duvarinin disi kum, 300+ stud uzakta basamakli stud kum tepeleri ve iki mesa; gorunmez sinir.

## Gorunum

- Sicak akşamustu (belge: "gunesli aksamustu, ilik turuncu isik"). ClockTime 16.6, hafif pus (Density 0.28, Haze 0.8). Turuncuya bogma yok.
- Malzeme: hepsi Plastic, ust yuzey Studs, alt Inlet, yanlar duz. Neon sadece fener cekirdegi, ates, kapi yildizi.
- **Imza detay** (her duvar ve dam kenarinda tekrar): kesme tas korniş + turkuaz cini seridi + basamakli mazgal dislisi.
- **Ortak istasyon tabani**: iki basamakli kumtasi kaide, ust basamakta turkuaz cini seridi. Her istasyon bunun uzerinde durur.
- Etiketler sadece tabela yuzlerinde kucuk SurfaceGui (dunya boyutunda). Havada dev yazi yok.

## Palet (malzemeye gore, koyu / orta / acik)

| Ad | Koyu | Orta | Acik | Kullanim |
|---|---|---|---|---|
| kum | 200,156,104 | 226,190,134 | 242,216,168 | zemin (asla doygun degil) |
| kumtasi | 178,132,94 | 222,178,130 | 240,212,170 | han duvarlari, kaideler |
| kerpic | 168,106,82 | 204,142,108 | 228,176,138 | ic oda duvarlari, kontrast |
| ceviz | 92,58,38 | 134,88,56 | 176,122,80 | direk, tezgah, sandik |
| turkuaz cini | 18,112,128 | 34,166,176 | 120,214,208 | imza seridi, havuz, kapi (vurgu 1) |
| kobalt cini | 30,58,130 | 52,94,180 | 120,150,220 | kapi, defter, pano (vurgu 2) |
| kok boya kirmizi | 124,34,32 | 182,56,44 | 224,108,80 | halilar, terzi |
| safran | 178,108,22 | 230,164,42 | 248,208,110 | pazar tentesi, mallar |
| pirinc | 138,92,32 | 210,158,62 | 248,212,122 | fener, kapi yildizi |
| palmiye | 66,104,40 | 100,146,52 | 146,186,78 | palmiyeler, saman yesili |

Doygunluk sirasi: kapi > istasyon tenteleri/halilar > esyalar > zemin.

## Bu degil

- Etiketli kutu blockout, havada dev yazi, ciplak kutu bina.
- Bir renkte duz zemin, rastgele serpilmis esya.
- Partlardan harf/rakam.
- Gece mavisi veya turuncuya bogulmus sahne.

## Fark tablosu (ornek haritalara gore)

| Eksen | Canyon Bazaar | Gilded Dunes | Kervan Hani |
|---|---|---|---|
| Yerlesim | dogrusal kanyon | radyal kum denizi | kapali avlu + revak halkasi |
| Arazi | kizil kaya duvar | dalgali kum | duz avlu, disarida basamakli tepe |
| Gecis | merdiven, kopru | serbest | revak altindan halka, dama merdiven |
| Olcek | dar sokak | genis acik | orta, 20 kisilik |
| Kit | pazar tezgahi | harabe, cadir | han mimarisi + istasyonlar |
| Gorunum | aksam pusu | ogle | aksamustu, cini vurgu |
| Kahraman | gunes tapinagi | basamakli piramit | Selcuklu tac kapi |

---

## Revizyon 2b — Kompakt hub (Dead Rails / A Dusty Trip tarzı)

- Alan 112x116 stud (eski ~180x180). Spawn (0,8) → 6 Kervan Bölgesi (z=-36) 2.75 sn yürüme.
- v12: kullanıcı isteğiyle 6 yerine 4 bölge (x=±17, ±35), önlerindeki lamba direkleri ve top kaldırıldı.
- Bölgeler: 10x10 plinth, neon kenar, halı, direk+fener, "CARAVAN n" tabelası, 2 diz çökmüş deve + yük. Anchor `CaravanZone` (attr `CaravanIndex`).
- Batı: Stable, Camel Market, Caravan Ledger. Doğu: Market, Tailor, Quest Board, Storyteller. Güney: 2 duvar çeşmesi + Leaderboard.
- Kapı görsel olarak açık ama `GateBarrier` ile kapalı (yolculuk teleportla başlar). Batı yan kapı → "TRAINING TRAIL".
- Oyundaki tüm yazılar İngilizce; font Merriweather Heavy + koyu kontur.
- Z-fighting: `lib/ZFix.luau` otomatik çözüm + `map/zcheck.luau` dedektör (0 çakışma).
- Kaldırılan: çatı gün batımı noktası, RoadPreview pedi.
