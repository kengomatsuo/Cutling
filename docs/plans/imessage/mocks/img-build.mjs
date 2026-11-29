// Draws the seed's saved pictures as SVG files in img/. They stand in for a shop owner's own pictures (a size chart
// as SnapshotSeedData draws it, a payment code, a price list, a reaction GIF and so on). Scenery: nothing here is built.
//   bun img-build.mjs
import { writeFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
const HERE = dirname(new URL(import.meta.url).pathname);
mkdirSync(join(HERE, "img"), { recursive: true });
const save = (name, w, h, body) => writeFileSync(join(HERE, "img", name + ".svg"),
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w} ${h}" width="${w}" height="${h}" font-family="-apple-system, 'SF Pro Text', Helvetica, Arial, sans-serif">${body}</svg>`);

// 1. The size chart of SnapshotSeedData.sizeChartImage(): 900 x 600, a T-shirt above sizes in centimetres.
{
  const rows = [["", "S", "M", "L", "XL"], ["cm", "88", "96", "104", "112"], ["", "66", "68", "70", "72"]];
  const shirt = [[370, 40], [330, 60], [290, 110], [330, 140], [355, 120], [355, 230], [545, 230], [545, 120], [570, 140], [610, 110], [570, 60], [530, 40], [500, 60], [400, 60]];
  let cells = "";
  rows.forEach((r, i) => r.forEach((t, j) => { cells += `<text x="${60 + j * 160 + 80}" y="${280 + i * 100 + 70}" font-size="56" font-weight="${i === 0 || j === 0 ? 700 : 400}" text-anchor="middle" fill="#292421">${t}</text>`; }));
  save("size-chart", 900, 600, `<rect width="900" height="600" fill="#F5EDE0"/><polygon points="${shirt.map((p) => p.join(",")).join(" ")}" fill="#298C78"/>${cells}<rect x="60" y="378" width="800" height="3" fill="#292421" opacity=".25"/>`);
}

// 2. A payment code: finder squares and a seeded module pattern.
{
  const n = 29, m = 20, pad = 60, size = pad * 2 + n * m;
  let seed = 7; const rnd = () => (seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648;
  const finder = (x, y) => `<rect x="${pad + x * m}" y="${pad + y * m}" width="${7 * m}" height="${7 * m}" fill="#111"/><rect x="${pad + (x + 1) * m}" y="${pad + (y + 1) * m}" width="${5 * m}" height="${5 * m}" fill="#fff"/><rect x="${pad + (x + 2) * m}" y="${pad + (y + 2) * m}" width="${3 * m}" height="${3 * m}" fill="#111"/>`;
  const inFinder = (x, y) => (x < 8 && y < 8) || (x > n - 9 && y < 8) || (x < 8 && y > n - 9);
  let mods = "";
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) if (!inFinder(x, y) && rnd() > 0.52) mods += `<rect x="${pad + x * m}" y="${pad + y * m}" width="${m}" height="${m}" fill="#111"/>`;
  save("pay-code", size, size + 110, `<rect width="${size}" height="${size + 110}" fill="#fff"/>${mods}${finder(0, 0)}${finder(n - 7, 0)}${finder(0, n - 7)}<text x="${size / 2}" y="${size + 50}" font-size="44" font-weight="700" text-anchor="middle" fill="#111">Linden Studio</text>`);
}

// 3. A price list.
{
  const items = [["Linen shirt", "68"], ["Canvas tote", "24"], ["Wool socks", "14"], ["Apron", "38"], ["Tea towel", "12"]];
  let rows = "";
  items.forEach(([a, b], i) => { const y = 250 + i * 92; rows += `<text x="90" y="${y}" font-size="46" fill="#2b2622">${a}</text><text x="810" y="${y}" font-size="46" font-weight="600" text-anchor="end" fill="#2b2622">${b}</text><line x1="90" y1="${y + 28}" x2="810" y2="${y + 28}" stroke="#2b2622" stroke-opacity=".14" stroke-width="2"/>`; });
  save("price-list", 900, 780, `<rect width="900" height="780" fill="#FBF6EC"/><text x="90" y="140" font-size="68" font-weight="800" fill="#2b2622" font-family="'New York', Georgia, serif">Price list</text><text x="810" y="140" font-size="34" text-anchor="end" fill="#8a7f72">Autumn</text>${rows}`);
}

// 4. A reaction GIF's first frame: confetti and a shout.
{
  let seed = 11; const rnd = () => (seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648;
  const cols = ["#FFD60A", "#FF375F", "#30D158", "#0A84FF", "#FF9F0A", "#fff"];
  let bits = "";
  for (let i = 0; i < 90; i++) { const x = rnd() * 800, y = rnd() * 600, r = rnd() * 360, w = 14 + rnd() * 22; bits += `<rect x="${x}" y="${y}" width="${w}" height="${w * 0.45}" rx="3" fill="${cols[i % cols.length]}" transform="rotate(${r} ${x} ${y})"/>`; }
  save("yay", 800, 600, `<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#7B4DFF"/><stop offset="1" stop-color="#FF4D8D"/></linearGradient></defs><rect width="800" height="600" fill="url(#g)"/>${bits}<text x="400" y="350" font-size="190" font-weight="900" text-anchor="middle" fill="#fff" stroke="#2a0a4a" stroke-width="10" paint-order="stroke" letter-spacing="-4">YAY!</text>`);
}

// 5. The shop front, as a flat photo-like picture.
save("shop-front", 900, 700, `<defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#9CC7EA"/><stop offset="1" stop-color="#E9F1F5"/></linearGradient></defs>
  <rect width="900" height="700" fill="url(#sky)"/><rect x="0" y="560" width="900" height="140" fill="#B9B4AA"/>
  <rect x="150" y="150" width="600" height="420" fill="#E8DCC6"/><rect x="150" y="150" width="600" height="70" fill="#1F6F5E"/>
  <text x="450" y="200" font-size="42" font-weight="700" text-anchor="middle" fill="#F5EDE0" letter-spacing="3">LINDEN STUDIO</text>
  <path d="M130 220h640l30 70H100z" fill="#298C78"/><path d="M100 290h700v18H100z" fill="#1F6F5E"/>
  <rect x="200" y="340" width="230" height="230" fill="#33444f"/><rect x="214" y="354" width="202" height="202" fill="#7fa3b5"/>
  <rect x="500" y="340" width="130" height="230" fill="#6b4a32"/><circle cx="612" cy="460" r="7" fill="#e8c56a"/>
  <rect x="660" y="340" width="60" height="120" fill="#33444f"/><rect x="668" y="348" width="44" height="104" fill="#7fa3b5"/>
  <circle cx="110" cy="520" r="52" fill="#3C8D5A"/><rect x="100" y="540" width="20" height="50" fill="#6b4a32"/>`);

// 6. A route map.
save("route-map", 800, 800, `<rect width="800" height="800" fill="#EDEAE2"/>
  <path d="M-20 520C160 480 240 620 420 560S700 420 840 470V820H-20z" fill="#BFDCEF"/>
  <rect x="60" y="60" width="210" height="150" rx="14" fill="#D9E8CF"/><rect x="540" y="90" width="200" height="190" rx="14" fill="#D9E8CF"/>
  <g stroke="#fff" stroke-width="34" stroke-linecap="round" fill="none"><path d="M-20 300H820"/><path d="M330 -20V480"/><path d="M-20 140L820 420"/><path d="M600 -20V420"/></g>
  <path d="M120 300H330V214L600 304V190" stroke="#0A84FF" stroke-width="14" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
  <circle cx="120" cy="300" r="18" fill="#fff" stroke="#0A84FF" stroke-width="10"/>
  <path d="M600 110c-30 0-52 22-52 50 0 38 52 86 52 86s52-48 52-86c0-28-22-50-52-50z" fill="#FF453A"/><circle cx="600" cy="160" r="18" fill="#fff"/>`);

// 7. A care card.
save("care-card", 800, 800, `<rect width="800" height="800" fill="#22332E"/><text x="400" y="180" font-size="64" font-weight="800" text-anchor="middle" fill="#F5EDE0" font-family="'New York', Georgia, serif">Care</text>
  <g fill="none" stroke="#F5EDE0" stroke-width="10" stroke-linecap="round" stroke-linejoin="round">
    <path d="M150 320l30 150h140l30-150"/><path d="M150 350c40-30 60 30 100 0s60 30 100 0"/>
    <path d="M470 330h180v140H470z"/><circle cx="560" cy="400" r="46"/>
    <path d="M330 560h140l-70 120z"/></g>
  <text x="250" y="530" font-size="34" text-anchor="middle" fill="#F5EDE0">30°</text><text x="560" y="530" font-size="34" text-anchor="middle" fill="#F5EDE0">Low</text><text x="400" y="740" font-size="34" text-anchor="middle" fill="#F5EDE0">No bleach</text>`);

// 8. A thank-you card.
save("thanks-card", 900, 640, `<rect width="900" height="640" fill="#F7C8D3"/><circle cx="130" cy="110" r="70" fill="#F29DB1"/><circle cx="790" cy="540" r="110" fill="#F29DB1"/><circle cx="760" cy="120" r="34" fill="#fff" opacity=".7"/>
  <text x="450" y="330" font-size="130" font-weight="700" text-anchor="middle" fill="#7A2E44" font-family="'Snell Roundhand', 'Savoye LET', cursive">Thank you</text>
  <text x="450" y="420" font-size="40" text-anchor="middle" fill="#7A2E44">for shopping small</text>`);
console.log("img/: 8 pictures");
