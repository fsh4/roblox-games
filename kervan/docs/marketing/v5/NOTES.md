# Reklam gorselleri v5 (22 Aralik 2026)

Neden: v4 gorselleri dusuk tiklandi (FASTER %1.71, KM 60 %1.49). Ikisi de turuncu ustune turuncuydu, deve arka planda kayboluyordu.

- A_night: kamp atesi, arkada dev cakal, oyuncu farkinda degil.
- B_tower: mavi gokyuzu, devenin ustunde hazine kulesi.
- C_stubborn: kum firtinasi geliyor, deve kalkmiyor.

Kural: yazi yok, tek konu, arka planla guclu renk farki.
Uretim: ElevenLabs, Seedream 5.5, toplam 831 kredi. Boyut 1920x1080.
Durum: onay bekliyor, Roblox'a yuklenmedi.

## Gercek model surumleri (22 Aralik)

B2, C2 ve A2 yapay zeka resmi degil: oyunun kendi deve, sandik, esya, ates ve cakal modelleri Blender'da render edildi (`tools/thumbs/`).
Uretim: `lune run tools/thumbs/export.luau <kit.json>`, `node tools/thumbs/faces.js <kit klasoru>`, `render.py storm` ciktisi koyulastirilip `kit/storm.png` olur, sonra `render.py tower|stubborn|night`.
Durum: onay bekliyor, Roblox'a yuklenmedi, reklamlar duraklatilmis.
