// Renders the game thumbnails + icon to PNG with Playwright.
// Usage: node marketing/render.js   (outputs PNGs next to this file)
const { chromium } = require('playwright');
const path = require('path');

const INK = '#1b1b2a';
const S = `stroke="${INK}" stroke-width="7" stroke-linejoin="round"`;

const defs = `
<defs>
  <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2fa8ff"/><stop offset="1" stop-color="#bff0ff"/></linearGradient>
  <linearGradient id="sea" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#22d3ee"/><stop offset="1" stop-color="#0369a1"/></linearGradient>
  <linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff3a0"/><stop offset=".45" stop-color="#ffc928"/><stop offset="1" stop-color="#e88a00"/></linearGradient>
  <linearGradient id="glass" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#bdf2ff"/><stop offset="1" stop-color="#3aa0e8"/></linearGradient>
  <radialGradient id="sun"><stop offset="0" stop-color="#fffbe0"/><stop offset=".35" stop-color="#ffe680" stop-opacity=".9"/><stop offset="1" stop-color="#ffe680" stop-opacity="0"/></radialGradient>
  <radialGradient id="shine"><stop offset="0" stop-color="#fff" stop-opacity=".9"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
</defs>`;

function palm(x, y, s = 1, flip = 1) {
  return `<g transform="translate(${x} ${y}) scale(${s * flip} ${s})">
    <path d="M0 0 C 10 -80, 30 -160, 60 -230" fill="none" stroke="${INK}" stroke-width="26" stroke-linecap="round"/>
    <path d="M0 0 C 10 -80, 30 -160, 60 -230" fill="none" stroke="#a8743f" stroke-width="16" stroke-linecap="round"/>
    ${[-150, -100, -40, 10, 60, 120].map(a => `<path transform="translate(60 -230) rotate(${a})" d="M0 0 C 40 -30, 100 -20, 140 20 C 90 0, 40 5, 0 0 Z" fill="#37c25a" ${S}/>`).join('')}
    <circle cx="52" cy="-222" r="12" fill="#7a4a1f" ${S}/><circle cx="70" cy="-218" r="12" fill="#7a4a1f" ${S}/>
  </g>`;
}

function coin(x, y, r = 34, rot = 0) {
  return `<g transform="translate(${x} ${y}) rotate(${rot})">
    <ellipse rx="${r}" ry="${r}" fill="url(#gold)" ${S}/>
    <ellipse rx="${r * 0.68}" ry="${r * 0.68}" fill="none" stroke="#e88a00" stroke-width="5"/>
    <text y="${r * 0.36}" text-anchor="middle" font-family="Inter Display" font-weight="900" font-size="${r}" fill="#b85d00">$</text>
  </g>`;
}

function bill(x, y, rot = 0, s = 1) {
  return `<g transform="translate(${x} ${y}) rotate(${rot}) scale(${s})">
    <rect x="-70" y="-34" width="140" height="68" rx="8" fill="#7ee07a" ${S}/>
    <rect x="-56" y="-22" width="112" height="44" rx="6" fill="none" stroke="#2f8f3a" stroke-width="4"/>
    <circle r="16" fill="#4fbf55" stroke="#2f8f3a" stroke-width="4"/>
    <text y="9" text-anchor="middle" font-family="Inter Display" font-weight="900" font-size="24" fill="#1f6b28">$</text>
  </g>`;
}

function mansion(x, y, s = 1) {
  const win = (wx, wy) => `<rect x="${wx}" y="${wy}" width="46" height="56" rx="6" fill="url(#glass)" stroke="${INK}" stroke-width="5"/>`;
  let windows = '';
  for (let r = 0; r < 2; r++) for (let c = 0; c < 6; c++) windows += win(-235 + c * 80, -250 + r * 100);
  return `<g transform="translate(${x} ${y}) scale(${s})">
    <rect x="-200" y="-470" width="400" height="140" fill="#fff" ${S}/>
    <polygon points="-230,-470 0,-560 230,-470" fill="url(#gold)" ${S}/>
    ${[0,1,2,3].map(c => win(-160 + c * 90, -440)).join('')}
    <rect x="-270" y="-330" width="540" height="330" fill="#fffdf5" ${S}/>
    <rect x="-290" y="-345" width="580" height="30" fill="url(#gold)" ${S}/>
    ${windows}
    ${[-180, -90, 90, 180].map(cx => `<rect x="${cx - 12}" y="-80" width="24" height="80" fill="#fff" stroke="${INK}" stroke-width="5"/>`).join('')}
    <rect x="-55" y="-120" width="110" height="120" rx="10" fill="url(#gold)" ${S}/>
    <circle cx="0" cy="-60" r="8" fill="${INK}"/>
    <rect x="-320" y="-6" width="640" height="26" rx="6" fill="#e6e1d6" ${S}/>
  </g>`;
}

function tower(x, y, h, color, s = 1) {
  let rows = '';
  for (let i = 0; i < Math.floor(h / 70); i++) rows += `<rect x="-60" y="${-h + 30 + i * 70}" width="120" height="34" rx="4" fill="url(#glass)" stroke="${INK}" stroke-width="4"/>`;
  return `<g transform="translate(${x} ${y}) scale(${s})">
    <rect x="-80" y="${-h}" width="160" height="${h}" fill="${color}" ${S}/>${rows}
    <rect x="-90" y="${-h - 22}" width="180" height="24" fill="url(#gold)" ${S}/>
    <line x1="0" y1="${-h - 22}" x2="0" y2="${-h - 110}" stroke="${INK}" stroke-width="8"/><circle cx="0" cy="${-h - 115}" r="10" fill="#ff4d4d" ${S}/>
  </g>`;
}

function yacht(x, y, s = 1) {
  return `<g transform="translate(${x} ${y}) scale(${s})">
    <path d="M-330 0 L 330 0 L 250 90 L -290 90 Z" fill="#ffffff" ${S}/>
    <rect x="-290" y="55" width="540" height="18" fill="#1e3a8a"/>
    <path d="M-220 0 L -190 -70 L 200 -70 L 250 0 Z" fill="#fff" ${S}/>
    <rect x="-170" y="-55" width="350" height="30" rx="8" fill="#1f2a44" stroke="${INK}" stroke-width="4"/>
    <path d="M-120 -70 L -95 -125 L 120 -125 L 150 -70 Z" fill="#fff" ${S}/>
    <rect x="-80" y="-112" width="200" height="24" rx="6" fill="#1f2a44"/>
    <line x1="20" y1="-125" x2="20" y2="-190" stroke="${INK}" stroke-width="7"/>
    <path d="M20 -190 L 75 -175 L 20 -160 Z" fill="url(#gold)" stroke="${INK}" stroke-width="4"/>
    <path d="M-360 100 Q -300 80 -240 100 T -120 100 T 0 100 T 120 100 T 240 100 T 360 100" fill="none" stroke="#e0fbff" stroke-width="10" stroke-linecap="round"/>
  </g>`;
}

// Original mascot: a blocky young tycoon in shades + white suit, waving.
function mascot(x, y, s = 1) {
  return `<g transform="translate(${x} ${y}) scale(${s})">
    <ellipse cx="0" cy="10" rx="190" ry="34" fill="#000" opacity=".18"/>
    <!-- legs -->
    <rect x="-95" y="-230" width="88" height="235" rx="10" fill="#2b3a67" ${S}/>
    <rect x="7" y="-230" width="88" height="235" rx="10" fill="#2b3a67" ${S}/>
    <rect x="-100" y="-20" width="98" height="30" rx="10" fill="#c8862a" ${S}/>
    <rect x="2" y="-20" width="98" height="30" rx="10" fill="#c8862a" ${S}/>
    <!-- right arm (holding cash), drawn behind torso -->
    <g transform="translate(110 -470) rotate(-12)">
      <rect x="0" y="0" width="85" height="220" rx="16" fill="#ffffff" ${S}/>
      <rect x="4" y="190" width="77" height="70" rx="16" fill="#f2b98b" ${S}/>
    </g>
    ${bill(205, -205, -18, 1.15)}${bill(215, -225, -8, 1.15)}
    <!-- torso: white suit -->
    <rect x="-115" y="-480" width="230" height="260" rx="18" fill="#ffffff" ${S}/>
    <path d="M-45 -480 L 0 -380 L 45 -480 Z" fill="#7dd3fc" stroke="${INK}" stroke-width="5"/>
    <path d="M0 -440 L -14 -400 L 0 -300 L 14 -400 Z" fill="url(#gold)" stroke="${INK}" stroke-width="5"/>
    <path d="M-45 -480 L -70 -330 L -10 -300" fill="none" stroke="#d9d9e3" stroke-width="8"/>
    <path d="M45 -480 L 70 -330 L 10 -300" fill="none" stroke="#d9d9e3" stroke-width="8"/>
    <path d="M-70 -470 Q 0 -360 70 -470" fill="none" stroke="#ffd23f" stroke-width="12" stroke-dasharray="14 8"/>
    ${coin(0, -350, 26)}
    <rect x="-80" y="-300" width="50" height="10" rx="4" fill="#ffd23f"/>
    <!-- left arm waving -->
    <g transform="translate(-118 -470) rotate(150)">
      <rect x="0" y="-85" width="85" height="215" rx="16" fill="#ffffff" ${S} transform="translate(-85 0) scale(1 1)"/>
      <g transform="translate(-85 105)">
        <rect x="4" y="20" width="77" height="70" rx="18" fill="#f2b98b" ${S}/>
        <rect x="10" y="80" width="14" height="38" rx="7" fill="#f2b98b" stroke="${INK}" stroke-width="5"/>
        <rect x="28" y="84" width="14" height="44" rx="7" fill="#f2b98b" stroke="${INK}" stroke-width="5"/>
        <rect x="46" y="84" width="14" height="42" rx="7" fill="#f2b98b" stroke="${INK}" stroke-width="5"/>
        <rect x="63" y="78" width="14" height="34" rx="7" fill="#f2b98b" stroke="${INK}" stroke-width="5"/>
      </g>
    </g>
    <g stroke="#fff" stroke-width="10" stroke-linecap="round" opacity=".9">
      <path d="M-330 -700 q -30 30 -20 70"/><path d="M-370 -660 q -30 30 -20 70"/>
    </g>
    <!-- head -->
    <rect x="-112" y="-720" width="224" height="230" rx="40" fill="#f2b98b" ${S}/>
    <path d="M-120 -650 C -130 -760, 120 -790, 122 -660 C 80 -700, 10 -690, -30 -720 C -60 -690, -100 -680, -120 -650 Z" fill="#6b3d1e" ${S}/>
    <!-- shades -->
    <path d="M-100 -630 L 100 -630 L 92 -585 Q 50 -560 12 -590 L 0 -605 L -12 -590 Q -50 -560 -92 -585 Z" fill="#141428" ${S}/>
    <path d="M-80 -620 L -45 -620" stroke="#7dd3fc" stroke-width="8" stroke-linecap="round"/>
    <path d="M30 -620 L 65 -620" stroke="#7dd3fc" stroke-width="8" stroke-linecap="round"/>
    <!-- big grin -->
    <path d="M-62 -545 Q 0 -480 62 -545 Z" fill="#fff" ${S}/>
    <path d="M-40 -530 Q 0 -505 40 -530" fill="none" stroke="#ff7a7a" stroke-width="10" stroke-linecap="round"/>
    <circle cx="-85" cy="-555" r="14" fill="#ff9e9e" opacity=".6"/><circle cx="85" cy="-555" r="14" fill="#ff9e9e" opacity=".6"/>
  </g>`;
}

function title(x, y, s = 1, anchor = 'middle') {
  const t = (txt, dy, size, fill, sw) => `
    <text x="0" y="${dy}" text-anchor="${anchor}" font-family="Inter Display" font-weight="900" font-size="${size}" letter-spacing="2"
      fill="${INK}" stroke="${INK}" stroke-width="${sw + 14}" stroke-linejoin="round" transform="translate(8 10)">${txt}</text>
    <text x="0" y="${dy}" text-anchor="${anchor}" font-family="Inter Display" font-weight="900" font-size="${size}" letter-spacing="2"
      fill="${fill}" stroke="${INK}" stroke-width="${sw}" stroke-linejoin="round" paint-order="stroke">${txt}</text>`;
  return `<g transform="translate(${x} ${y}) scale(${s}) rotate(-3)">
    ${t('BUILD A', 0, 92, '#ffffff', 14)}
    ${t('BILLIONAIRE', 150, 170, 'url(#gold)', 18)}
    ${t('ISLAND', 300, 170, '#5ef08a', 18)}
  </g>`;
}

function scene(w, h, extra) {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${defs}${extra}</svg>`;
}

function backdrop(w, h, horizon) {
  return `
  <rect width="${w}" height="${h}" fill="url(#sky)"/>
  <circle cx="${w * 0.86}" cy="${h * 0.16}" r="260" fill="url(#sun)"/>
  <circle cx="${w * 0.86}" cy="${h * 0.16}" r="80" fill="#fffbe0"/>
  ${[[0.12, 0.12, 1], [0.45, 0.08, 0.8], [0.66, 0.22, 0.7]].map(([cx, cy, s]) => `
    <g transform="translate(${w * cx} ${h * cy}) scale(${s})" fill="#fff" opacity=".95">
      <ellipse cx="0" cy="0" rx="120" ry="45"/><ellipse cx="-70" cy="10" rx="80" ry="35"/><ellipse cx="80" cy="12" rx="90" ry="35"/><ellipse cx="10" cy="-30" rx="70" ry="45"/>
    </g>`).join('')}
  <rect y="${horizon}" width="${w}" height="${h - horizon}" fill="url(#sea)"/>
  ${Array.from({ length: 14 }, (_, i) => `<path d="M${(i * 157) % w} ${horizon + 40 + (i * 53) % (h - horizon - 60)} q 30 -14 60 0 t 60 0" fill="none" stroke="#e0fbff" stroke-width="6" stroke-linecap="round" opacity=".7"/>`).join('')}`;
}

function island(cx, cy, s = 1) {
  return `<g transform="translate(${cx} ${cy}) scale(${s})">
    <ellipse cx="0" cy="40" rx="760" ry="120" fill="#f3d98b" ${S}/>
    <path d="M-700 10 Q -720 -80 -600 -90 L 620 -90 Q 730 -80 700 10 Z" fill="#5fd068" ${S}/>
    <path d="M-700 10 Q 0 70 700 10" fill="none" stroke="#3fa64d" stroke-width="10"/>
    ${[[-520, 50], [-300, 75], [380, 70], [560, 45]].map(([x, y]) => `<g transform="translate(${x} ${y})"><path d="M-40 0 Q 0 -60 40 0 Z" fill="${x < 0 ? '#ff5d5d' : '#3b82f6'}" ${S}/><line x1="0" y1="-10" x2="0" y2="40" stroke="${INK}" stroke-width="6"/></g>`).join('')}
  </g>`;
}

const thumb1 = (() => {
  const W = 1920, H = 1080;
  return scene(W, H, `
    ${backdrop(W, H, 600)}
    ${tower(1120, 640, 520, '#e8eefc', 1)}
    ${tower(1760, 640, 600, '#c9b6ff', 1)}
    ${tower(1600, 640, 380, '#ffe3b3', 0.9)}
    ${island(1340, 700, 1)}
    ${mansion(1380, 640, 1)}
    ${palm(830, 650, 1.25, -1)}${palm(1860, 660, 1.3)}${palm(980, 690, 0.9)}
    ${yacht(1470, 960, 0.85)}
    ${title(610, 140, 0.95)}
    ${mascot(400, 1180, 0.85)}
    ${coin(1000, 520, 44, -15)}${coin(1080, 880, 36, 20)}${coin(150, 700, 40, 10)}${coin(850, 330, 30, -5)}
    ${bill(900, 980, 14)}${bill(1780, 960, -12)}${bill(100, 940, -20)}
    <g transform="translate(1530 120) rotate(8)">
      <rect x="-200" y="-55" width="400" height="110" rx="26" fill="#ff3b6b" ${S}/>
      <text y="22" text-anchor="middle" font-family="Inter Display" font-weight="900" font-size="62" fill="#fff" stroke="${INK}" stroke-width="8" paint-order="stroke">$0 ➜ $1B!</text>
    </g>`);
})();

const thumb2 = (() => {
  const W = 1920, H = 1080;
  // progression strip: stand -> shop -> mansion
  const stand = `<g transform="translate(330 760)">
      <rect x="-120" y="-150" width="240" height="150" fill="#ffe75a" ${S}/>
      ${[0, 1, 2, 3].map(i => `<path d="M${-130 + i * 65} -150 l 65 0 l -10 50 l -45 0 Z" fill="${i % 2 ? '#fff' : '#ff7a3c'}" ${S}/>`).join('')}
      <rect x="-90" y="-60" width="180" height="60" fill="#fff" ${S}/>
      <text y="-200" text-anchor="middle" font-family="Inter Display" font-weight="900" font-size="54" fill="#fff" stroke="${INK}" stroke-width="10" paint-order="stroke">$50</text>
    </g>`;
  const arrow = (x) => `<g transform="translate(${x} 680)"><path d="M-70 -30 L 20 -30 L 20 -70 L 90 0 L 20 70 L 20 30 L -70 30 Z" fill="url(#gold)" ${S}/></g>`;
  return scene(W, H, `
    ${backdrop(W, H, 640)}
    ${island(960, 790, 1.25)}
    ${stand}
    ${arrow(560)}
    ${tower(820, 760, 420, '#ffb3d1', 1)}
    <text x="820" y="230" text-anchor="middle" font-family="Inter Display" font-weight="900" font-size="54" fill="#fff" stroke="${INK}" stroke-width="10" paint-order="stroke">$500K</text>
    ${arrow(1050)}
    ${mansion(1450, 760, 0.85)}
    <text x="1450" y="255" text-anchor="middle" font-family="Inter Display" font-weight="900" font-size="64" fill="url(#gold)" stroke="${INK}" stroke-width="12" paint-order="stroke">$1 BILLION</text>
    ${palm(40, 820, 1.2)}${palm(1880, 820, 1.2, -1)}
    ${yacht(1500, 990, 0.6)}
    <g transform="translate(960 110)">
      <text text-anchor="middle" font-family="Inter Display" font-weight="900" font-size="120" fill="#fff" stroke="${INK}" stroke-width="20" paint-order="stroke" y="20">FROM <tspan fill="#5ef08a">NOTHING</tspan> TO <tspan fill="url(#gold)">BILLIONAIRE</tspan></text>
    </g>
    ${coin(620, 420, 40)}${coin(1110, 400, 34, 20)}${coin(1800, 360, 44)}
    ${mascot(1720, 1080, 0.55)}`);
})();

const icon = (() => {
  const W = 512, H = 512;
  return scene(W, H, `
    ${backdrop(W, H, 330)}
    <g transform="translate(0 0)">
      ${island(256, 390, 0.42)}
      ${mansion(330, 365, 0.3)}
    </g>
    ${mascot(165, 520, 0.42)}
    ${coin(420, 90, 46, 12)}${coin(455, 175, 30, -10)}
    <g transform="translate(256 470)">
      <rect x="-230" y="-42" width="460" height="74" rx="20" fill="#ff3b6b" ${S}/>
      <text y="14" text-anchor="middle" font-family="Inter Display" font-weight="900" font-size="46" fill="#fff" stroke="${INK}" stroke-width="7" paint-order="stroke">BILLIONAIRE</text>
    </g>`);
})();

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ deviceScaleFactor: 1 });
  const jobs = [['thumbnail-1.png', thumb1, 1920, 1080], ['thumbnail-2.png', thumb2, 1920, 1080], ['icon.png', icon, 512, 512]];
  for (const [file, svg, w, h] of jobs) {
    await page.setViewportSize({ width: w, height: h });
    await page.setContent(`<html><body style="margin:0">${svg}</body></html>`);
    await page.screenshot({ path: path.join(__dirname, file), clip: { x: 0, y: 0, width: w, height: h } });
    require('fs').writeFileSync(path.join(__dirname, file.replace('.png', '.svg')), svg);
  }
  await browser.close();
  console.log('done');
})();
