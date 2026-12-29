// Uygulama simgesini çizer ve Android, web, favicon dosyalarını yazar.
// Çalıştırma (proje kökünde): node tool/simge_uret.mjs
//
// Simge: aynı anda hem "doğru" işareti hem yükselen net grafiği; köşelerdeki
// noktalar denemeler. Renkler lib/tema/renkler.dart ile aynı.
// Ek paket gerekmez: şekiller hesapla çizilir, PNG'yi node'un zlib'i sıkıştırır.
import fs from 'node:fs';
import path from 'node:path';
import { deflateSync } from 'node:zlib';

const SARI = '#FFCD47'; // primary
const KOYU = '#26241B'; // onPrimary

// Çizim 100 x 100'lük alanda; [x, y] köşeler soldan sağa.
const NOKTALAR = [[25, 52], [42, 69], [75, 32]];
const CIZGI = 9; // çizgi kalınlığı
const YARICAP = 8.5; // köşe noktaları
const KOSE = 22; // sarı karenin köşe yuvarlaklığı

const renk = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));

/** (x, y) işaretin üstünde mi? */
function isarette(x, y) {
  if (NOKTALAR.some(([a, b]) => Math.hypot(x - a, y - b) <= YARICAP)) return true;
  return NOKTALAR.slice(1).some(([x2, y2], i) => {
    const [x1, y1] = NOKTALAR[i];
    const [dx, dy] = [x2 - x1, y2 - y1];
    const t = ((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy);
    const k = Math.min(1, Math.max(0, t));
    return Math.hypot(x - x1 - k * dx, y - y1 - k * dy) <= CIZGI / 2;
  });
}

/** (x, y) yuvarlak köşeli karenin içinde mi? */
function karede(x, y) {
  const uzak = (v) => Math.max(KOSE - v, v - (100 - KOSE), 0);
  return Math.hypot(uzak(x), uzak(y)) <= KOSE;
}

/**
 * PNG üretir. tamKare: köşeler de dolu (maskable; kesmeyi cihaz yapar).
 * olcek: işaretin ortaya göre büyüklüğü.
 */
function png(boyut, { tamKare = false, olcek = 1 } = {}) {
  const ORNEK = 8; // her pikselde 8 x 8 örnek: kenarlar yumuşak
  const [sari, koyu] = [renk(SARI), renk(KOYU)];
  const ham = Buffer.alloc(boyut * (boyut * 4 + 1));
  for (let py = 0; py < boyut; py++) {
    for (let px = 0; px < boyut; px++) {
      let [dolu, isaret] = [0, 0];
      for (let s = 0; s < ORNEK * ORNEK; s++) {
        const x = ((px + ((s % ORNEK) + 0.5) / ORNEK) / boyut) * 100;
        const y = ((py + (Math.floor(s / ORNEK) + 0.5) / ORNEK) / boyut) * 100;
        if (!tamKare && !karede(x, y)) continue;
        dolu++;
        if (isarette(50 + (x - 50) / olcek, 50 + (y - 50) / olcek)) isaret++;
      }
      const yer = py * (boyut * 4 + 1) + 1 + px * 4;
      const oran = dolu ? isaret / dolu : 0;
      for (let k = 0; k < 3; k++) {
        ham[yer + k] = Math.round(sari[k] + (koyu[k] - sari[k]) * oran);
      }
      ham[yer + 3] = Math.round((dolu / ORNEK ** 2) * 255);
    }
  }
  return pngDosyasi(boyut, ham);
}

function pngDosyasi(boyut, ham) {
  const parca = (tur, veri) => {
    const govde = Buffer.concat([Buffer.from(tur, 'latin1'), veri]);
    const b = Buffer.alloc(govde.length + 8);
    b.writeUInt32BE(veri.length, 0);
    govde.copy(b, 4);
    b.writeUInt32BE(crc32(govde), govde.length + 4);
    return b;
  };
  const bas = Buffer.alloc(13);
  bas.writeUInt32BE(boyut, 0);
  bas.writeUInt32BE(boyut, 4);
  bas.set([8, 6, 0, 0, 0], 8); // 8 bit, saydamlıklı renk
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    parca('IHDR', bas),
    parca('IDAT', deflateSync(ham, { level: 9 })),
    parca('IEND', Buffer.alloc(0)),
  ]);
}

function crc32(veri) {
  let c = ~0;
  for (const bayt of veri) {
    c ^= bayt;
    for (let i = 0; i < 8; i++) c = (c >>> 1) ^ (c & 1 ? 0xedb88320 : 0);
  }
  return ~c >>> 0;
}

/** Android 8+ simgesinin ön yüzü: 108 birimlik alan, ortadaki 66'lık daire güvenli. */
function androidOnYuz() {
  const o = 0.66;
  const yer = (v) => +(54 + (v - 50) * o).toFixed(2);
  const daire = ([x, y]) => {
    const r = +(YARICAP * o).toFixed(2);
    return `M${+(yer(x) - r).toFixed(2)},${yer(y)}a${r},${r} 0,1 0,${2 * r},0a${r},${r} 0,1 0,${-2 * r},0`;
  };
  return `<?xml version="1.0" encoding="utf-8"?>
<!-- tool/simge_uret.mjs üretir; elle değiştirme. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:pathData="M${NOKTALAR.map(([x, y]) => `${yer(x)},${yer(y)}`).join('L')}"
        android:strokeColor="${KOYU}"
        android:strokeWidth="${+(CIZGI * o).toFixed(2)}"
        android:strokeLineCap="round"
        android:strokeLineJoin="round" />
    <path
        android:pathData="${NOKTALAR.map(daire).join('')}"
        android:fillColor="${KOYU}" />
</vector>
`;
}

function yaz(dosya, icerik) {
  fs.mkdirSync(path.dirname(dosya), { recursive: true });
  fs.writeFileSync(dosya, icerik);
  console.log(dosya);
}

const res = 'android/app/src/main/res';

// Android 7: hazır boyutlarda PNG.
for (const [ad, boyut] of Object.entries({
  mdpi: 48, hdpi: 72, xhdpi: 96, xxhdpi: 144, xxxhdpi: 192,
})) {
  yaz(`${res}/mipmap-${ad}/ic_launcher.png`, png(boyut));
}

// Android 8+: zemin ve ön yüz ayrı, biçimi telefon verir. monochrome:
// Android 13+'ta duvar kâğıdı rengindeki simge.
yaz(`${res}/drawable/ic_launcher_foreground.xml`, androidOnYuz());
yaz(`${res}/values/ic_launcher_background.xml`, `<?xml version="1.0" encoding="utf-8"?>
<!-- tool/simge_uret.mjs üretir; elle değiştirme. -->
<resources>
    <color name="ic_launcher_background">${SARI}</color>
</resources>
`);
yaz(`${res}/mipmap-anydpi-v26/ic_launcher.xml`, `<?xml version="1.0" encoding="utf-8"?>
<!-- tool/simge_uret.mjs üretir; elle değiştirme. -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
`);

// Web. Maskable simgede işaret ortadaki %80'lik dairenin içinde kalmalı.
for (const boyut of [192, 512]) {
  yaz(`web/icons/Icon-${boyut}.png`, png(boyut));
  yaz(`web/icons/Icon-maskable-${boyut}.png`, png(boyut, { tamKare: true, olcek: 0.9 }));
}
// Sekmede çok küçük göründüğü için işaret biraz büyük.
yaz('web/favicon.png', png(48, { olcek: 1.15 }));
