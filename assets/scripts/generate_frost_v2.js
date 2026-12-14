// Generates a crisp, delicate EDGE-ONLY crystalline frost vignette PNG (1024x576 RGBA)
// Center 74% is 100% transparent (alpha = 0); delicate spiky frost crystals stay strictly on outer 12-15% edges & corners!
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

const W = 1024;
const H = 576;
const rgba = Buffer.alloc(W * H * 4);

// Simple deterministic hash noise for jagged frost crystal tendrils
function hash2(x, y) {
  let n = Math.sin(x * 127.1 + y * 311.7) * 43758.5453123;
  return n - Math.floor(n);
}
function smoothNoise(x, y) {
  const ix = Math.floor(x), iy = Math.floor(y);
  const fx = x - ix, fy = y - iy;
  const u = fx * fx * (3 - 2 * fx);
  const v = fy * fy * (3 - 2 * fy);
  const a = hash2(ix, iy), b = hash2(ix + 1, iy);
  const c = hash2(ix, iy + 1), d = hash2(ix + 1, iy + 1);
  return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v;
}
function fbm(x, y) {
  let val = 0, amp = 0.5, freq = 1;
  for (let i = 0; i < 4; i++) {
    val += amp * smoothNoise(x * freq, y * freq);
    freq *= 2.15;
    amp *= 0.5;
  }
  return val;
}

for (let y = 0; y < H; y++) {
  const ny = (y / (H - 1)) * 2 - 1; // -1..1
  for (let x = 0; x < W; x++) {
    const nx = (x / (W - 1)) * 2 - 1; // -1..1

    // Distance from edge (0 at edge, 1 at center)
    const dx = 1 - Math.abs(nx);
    const dy = 1 - Math.abs(ny);
    const edgeDist = Math.min(dx, dy);

    // Corner boost so frost frames corners gracefully while keeping top/bottom center ultra-clean!
    const cornerDist = Math.sqrt(nx * nx + ny * ny) / Math.SQRT2; // 0 center .. 1 corner

    // Angular crystal needles radiating inward from corners/edges
    const ang = Math.atan2(ny, nx);
    const crystalSpikes = 0.5 + 0.5 * Math.cos(ang * 28 + fbm(nx * 9, ny * 9) * 5.0);
    const fineFrost = fbm(nx * 18 + 3.1, ny * 10 + 7.4);

    // Effective inward reach: max ~11% on flat edges, ~22% in tight corners
    const reach = 0.10 + 0.14 * Math.pow(cornerDist, 2.2) + 0.05 * crystalSpikes * fineFrost;

    let alpha = 0;
    if (edgeDist < reach) {
      const t = 1 - edgeDist / reach; // 0 at inner crystal tip .. 1 at outer border
      // Feather softly into delicate lacy ice crystals
      const lace = 0.42 + 0.58 * Math.pow(fineFrost * 0.7 + crystalSpikes * 0.3, 0.8);
      alpha = Math.pow(t, 1.55) * lace;
      // Extra delicate frost rim along very outer 3%
      if (edgeDist < 0.03) {
        alpha = Math.min(1, alpha + (1 - edgeDist / 0.03) * 0.32);
      }
      alpha = Math.max(0, Math.min(0.88, alpha));
    }

    const idx = (y * W + x) * 4;
    if (alpha > 0.005) {
      // Crisp glacial white-to-ice-blue gradient
      const tint = Math.min(1, fineFrost * 0.65 + crystalSpikes * 0.35);
      rgba[idx] = Math.round(215 + 40 * tint);
      rgba[idx + 1] = Math.round(240 + 15 * tint);
      rgba[idx + 2] = 255;
      rgba[idx + 3] = Math.round(alpha * 255);
    }
  }
}

// Minimal PNG encoder
function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    c ^= buf[i];
    for (let k = 0; k < 8; k++) c = (c >>> 1) ^ (0xedb88320 & -(c & 1));
  }
  return (c ^ 0xffffffff) >>> 0;
}
function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const t = Buffer.from(type, 'ascii');
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(Buffer.concat([t, data])), 0);
  return Buffer.concat([len, t, data, crc]);
}

const raw = Buffer.alloc((W * 4 + 1) * H);
for (let y = 0; y < H; y++) {
  raw[y * (W * 4 + 1)] = 0;
  rgba.copy(raw, y * (W * 4 + 1) + 1, y * W * 4, (y + 1) * W * 4);
}
const ihdr = Buffer.alloc(13);
ihdr.writeUInt32BE(W, 0);
ihdr.writeUInt32BE(H, 4);
ihdr[8] = 8; // bit depth
ihdr[9] = 6; // RGBA
ihdr[10] = 0; ihdr[11] = 0; ihdr[12] = 0;

const png = Buffer.concat([
  Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
  chunk('IHDR', ihdr),
  chunk('IDAT', zlib.deflateSync(raw, { level: 6 })),
  chunk('IEND', Buffer.alloc(0)),
]);

const outPath = path.resolve('assets/stylized_textures_v2/vfx_frost_screen_v2.png');
fs.writeFileSync(outPath, png);
console.log('Wrote crisp edge-only frost vignette:', outPath, png.length, 'bytes');
