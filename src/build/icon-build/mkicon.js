// Draws the Contractor phone tile: a geometric cicada in the app's own colours.
// node mkicon.js <out.png> [size]
const fs = require('fs'), zlib = require('zlib');
const OUT = process.argv[2], S = +(process.argv[3] || 128), SS = 4;
const BG = [4, 6, 5], GRN = [0, 224, 110], OLD = [44, 150, 92], HASH = [52, 80, 64], FAINT = [36, 52, 43];
const u = S / 128; // design units are on a 128 grid

const len = (x, y) => Math.hypot(x, y);
function ell(px, py, cx, cy, rx, ry, rot = 0) {      // signed distance-ish to an ellipse
  const c = Math.cos(-rot), s = Math.sin(-rot);
  let x = (px - cx) * c - (py - cy) * s, y = (px - cx) * s + (py - cy) * c;
  const k = len(x / rx, y / ry);
  return (k - 1) * Math.min(rx, ry);
}
function seg(px, py, ax, ay, bx, by) {               // distance to a segment
  const dx = bx - ax, dy = by - ay;
  const t = Math.max(0, Math.min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)));
  return len(px - ax - t * dx, py - ay - t * dy);
}
function rrect(px, py, x0, y0, x1, y1, r) {
  const cx = (x0 + x1) / 2, cy = (y0 + y1) / 2, hx = (x1 - x0) / 2 - r, hy = (y1 - y0) / 2 - r;
  const qx = Math.abs(px - cx) - hx, qy = Math.abs(py - cy) - hy;
  return len(Math.max(qx, 0), Math.max(qy, 0)) + Math.min(Math.max(qx, qy), 0) - r;
}
const D = Math.PI / 180;

// One wing: an ellipse hung from the thorax at angle a (0 = straight down), mirrored by side.
function wing(px, py, side, a, length, width, rootx, rooty) {
  const ang = side * a * D;
  const cx = rootx + side * Math.sin(a * D) * length * 0.5, cy = rooty + Math.cos(a * D) * length * 0.5;
  return { d: ell(px, py, cx, cy, width, length * 0.5, -ang), cx, cy, ang, tipx: rootx + side * Math.sin(a * D) * length, tipy: rooty + Math.cos(a * D) * length };
}

function sample(x, y) {   // returns [r,g,b,a] in 0..1 for a design-space point
  // tile
  const tile = rrect(x, y, 0, 0, 128, 128, 26);
  if (tile > 0) return [0, 0, 0, 0];
  let col = BG.map(v => v / 255);
  const mix = (c, a) => { col = col.map((v, i) => v + (c[i] / 255 - v) * a); };
  // faint vertical light, then scan lines like the app's screen
  mix(FAINT, Math.max(0, 0.55 - len(x - 64, y - 58) / 90));
  if (Math.floor(y) % 4 === 0) mix(HASH, 0.18);
  // inner frame and corner brackets
  const fr = Math.abs(rrect(x, y, 9, 9, 119, 119, 16));
  if (fr < 0.6) mix(FAINT, 0.9);
  const br = (bx, by, sx, sy) => Math.min(seg(x, y, bx, by, bx + sx * 14, by), seg(x, y, bx, by, bx, by + sy * 14));
  const b = Math.min(br(16, 16, 1, 1), br(112, 16, -1, 1), br(16, 112, 1, -1), br(112, 112, -1, -1));
  mix(OLD, Math.max(0, Math.min(1, 1.3 - b)));

  // ---- the cicada (top-down), centred on x = 64 ----
  const cx = 64;
  const parts = [];
  // wings: hind (shorter, wider angle) under fore
  const wings = [];
  for (const side of [-1, 1]) {
    wings.push({ w: wing(x, y, side, 38, 36, 7.5, cx + side * 7, 49), fore: false, side });
    wings.push({ w: wing(x, y, side, 13, 74, 9, cx + side * 6, 44), fore: true, side });
  }
  // glow of the whole insect
  let body = Math.min(
    ell(x, y, cx, 34, 17, 7),            // head
    ell(x, y, cx, 47, 14, 10),         // thorax
    ell(x, y, cx, 71, 9.5, 17));          // abdomen
  let all = body;
  for (const k of wings) all = Math.min(all, k.w.d);
  if (all > 0) mix(GRN, 0.22 * Math.exp(-all / 3.5));

  for (const k of wings) {
    const w = k.w;
    if (w.d < 0) {
      mix(k.fore ? GRN : OLD, k.fore ? 0.13 : 0.10);
      // veins: the long one, and two cross veins near the tip
      const v1 = seg(x, y, cx + k.side * 6, 47, w.tipx * 0.9 + w.cx * 0.1, w.tipy * 0.9 + w.cy * 0.1);
      const mx = w.cx * 0.35 + w.tipx * 0.65, my = w.cy * 0.35 + w.tipy * 0.65;
      const nx = Math.cos(w.ang), ny = Math.sin(w.ang);
      const v2 = seg(x, y, mx - nx * 9, my + ny * 9 * -1, mx + nx * 9, my - ny * 9 * -1);
      const v = Math.min(v1, k.fore ? v2 : 99);
      mix(k.fore ? GRN : OLD, 0.55 * Math.max(0, Math.min(1, 0.9 - v)));
    }
    const edge = Math.abs(w.d);
    mix(k.fore ? GRN : OLD, Math.max(0, Math.min(1, (k.fore ? 1.25 : 1.0) - edge)));
  }

  // body over the wings
  if (body < 0.5) {
    const a = Math.max(0, Math.min(1, 0.5 - body));
    mix(BG, a);
    // segments of the abdomen
    const sy = (y - 57) / 4.5;
    if (y > 57 && y < 88 && Math.abs(sy - Math.round(sy)) < 0.13 && ell(x, y, cx, 71, 9.5, 17) < -1) mix(OLD, 0.9 * a);
    // thorax mark: a small inverted triangle
    const tri = Math.max(Math.abs(x - cx) * 1.25 + (y - 51) * 0.75, 43 - y);
    if (tri < 4) mix(OLD, Math.max(0, Math.min(1, 4 - tri)) * a);
  }
  const outline = Math.min(Math.abs(ell(x, y, cx, 34, 17, 7)), Math.abs(ell(x, y, cx, 47, 14, 10)), Math.abs(ell(x, y, cx, 71, 9.5, 17)));
  mix(GRN, Math.max(0, Math.min(1, 1.35 - outline)));
  // eyes, wide set, the brightest thing on the tile
  for (const side of [-1, 1]) {
    const e = len(x - (cx + side * 17), y - 33) - 4.6;
    if (e < 6) mix(GRN, 0.35 * Math.exp(-Math.max(e, 0) / 2));
    mix(GRN, Math.max(0, Math.min(1, 0.5 - e)));
    const p = len(x - (cx + side * 16), y - 32) - 1.4;
    mix([220, 255, 235], Math.max(0, Math.min(1, 0.5 - p)));
  }
  // antennae
  for (const side of [-1, 1]) {
    const a = Math.min(seg(x, y, cx + side * 7, 28, cx + side * 11, 22), seg(x, y, cx + side * 11, 22, cx + side * 16, 20));
    mix(OLD, Math.max(0, Math.min(1, 1.0 - a)));
  }
  // edge of the tile: soft dark rim
  const rim = -tile;
  if (rim < 1.5) mix(FAINT, 0.6 * (1.5 - rim) / 1.5);
  return [...col, Math.max(0, Math.min(1, 0.5 - tile))];
}

const px = Buffer.alloc(S * S * 4);
for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) {
  let acc = [0, 0, 0, 0];
  for (let a = 0; a < SS; a++) for (let b = 0; b < SS; b++) {
    const s = sample((i + (a + 0.5) / SS) / u, (j + (b + 0.5) / SS) / u);
    acc[0] += s[0] * s[3]; acc[1] += s[1] * s[3]; acc[2] += s[2] * s[3]; acc[3] += s[3];
  }
  const o = (j * S + i) * 4, al = acc[3] / (SS * SS);
  for (let c = 0; c < 3; c++) px[o + c] = acc[3] > 0 ? Math.round(255 * acc[c] / acc[3]) : 0;
  px[o + 3] = Math.round(255 * al);
}

// PNG
const crcT = new Uint32Array(256).map((_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc = b => { let c = 0xFFFFFFFF; for (const x of b) c = crcT[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xFFFFFFFF) >>> 0; };
const chunk = (t, d) => { const l = Buffer.alloc(4); l.writeUInt32BE(d.length); const td = Buffer.concat([Buffer.from(t), d]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(S, 0); ihdr.writeUInt32BE(S, 4); ihdr[8] = 8; ihdr[9] = 6;
const raw = Buffer.alloc(S * (S * 4 + 1));
for (let j = 0; j < S; j++) { raw[j * (S * 4 + 1)] = 0; px.copy(raw, j * (S * 4 + 1) + 1, j * S * 4, (j + 1) * S * 4); }
fs.writeFileSync(OUT, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]));
console.log(OUT, S, fs.statSync(OUT).size);
