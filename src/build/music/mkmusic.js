// node mkmusic.js <out.wav>: an original party loop for the Contractor's barge (lib/contractor_party.wav): 8 bars at 100 BPM, mono 16-bit, made from scratch.
const fs = require("fs"); const SR = 32000, BPM = 100, beat = 60 / BPM, bar = 4 * beat, bars = 8, N = Math.round(SR * bar * bars);
const out = new Float64Array(N); let seed = 12345; const rnd = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296) * 2 - 1;
const add = (t0, len, fn) => { const a = Math.round(t0 * SR), n = Math.round(len * SR); for (let i = 0; i < n; i++) { const k = (a + i) % N; out[k] += fn(i / SR, i); } };
const kick = t0 => add(t0, 0.32, t => { const f = 46 + 95 * Math.exp(-t * 28); return 0.95 * Math.sin(2 * Math.PI * (46 * t + 95 * (1 - Math.exp(-t * 28)) / 28)) * Math.exp(-t * 9) + 0.25 * Math.exp(-t * 400) * (f > 0 ? 1 : 0); });
const snare = (t0, g = 1) => { let lp = 0; add(t0, 0.16, t => { const n = rnd(); lp += 0.35 * (n - lp); return g * (0.42 * (n - lp) * Math.exp(-t * 26) + 0.3 * Math.sin(2 * Math.PI * 205 * t) * Math.exp(-t * 34)); }); };
const hat = (t0, g, d) => { let prev = 0; add(t0, d * 4, t => { const n = rnd(); const h = n - prev; prev = n; return g * 0.5 * h * Math.exp(-t / d); }); };
const hz = m => 440 * Math.pow(2, (m - 69) / 12);
const bass = (t0, m, len) => add(t0, len, t => { const f = hz(m); const e = Math.min(1, t * 200) * Math.exp(-t * 2.2) * (t > len - 0.02 ? (len - t) / 0.02 : 1); const x = Math.sin(2 * Math.PI * f * t) + 0.35 * Math.sin(4 * Math.PI * f * t); return 0.62 * Math.tanh(1.6 * x) * e; });
const stab = (t0, notes, len) => { let lp = 0; add(t0, len, t => { let x = 0; for (const m of notes) { const f = hz(m); for (const d of [0.997, 1.003]) { const p = (f * d * t) % 1; x += 2 * p - 1; } } const e = Math.min(1, t * 300) * Math.exp(-t * 7); const c = 0.08 + 0.3 * Math.exp(-t * 9); lp += c * (x - lp); return 0.075 * lp * e; }); };
const pluck = (t0, m, len, g = 1) => add(t0, len, t => { const f = hz(m); const e = Math.min(1, t * 400) * Math.exp(-t * 6); return g * 0.2 * e * (Math.sin(2 * Math.PI * f * t) + 0.5 * Math.sin(2 * Math.PI * 2 * f * t) * Math.exp(-t * 10) + 0.25 * Math.sin(2 * Math.PI * 3 * f * t) * Math.exp(-t * 16)); });
const chords = [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]], roots = [33, 29, 36, 31];   // Am F C G
const s16 = beat / 4;
const melody = [[0, 76], [3, 74], [6, 72], [8, 69], [11, 72], [14, 74], [16, 76], [19, 79], [22, 76], [24, 74], [27, 72], [30, 69]];
for (let b = 0; b < bars; b++) {
  const t = b * bar, ch = chords[b % 4], root = roots[b % 4];
  for (let q = 0; q < 4; q++) kick(t + q * beat);
  for (const p of [3, 6, 11, 14]) snare(t + p * s16, p % 8 === 6 ? 1 : 0.8);            // the dembow
  for (let e = 0; e < 8; e++) hat(t + e * beat / 2, e % 2 ? 0.55 : 0.3, e % 2 ? 0.05 : 0.02);
  if (b % 2 === 1) for (const p of [13, 15]) hat(t + p * s16, 0.3, 0.015);
  for (const [p, up, len] of [[0, 0, 0.3], [3, 0, 0.2], [6, 12, 0.2], [8, 0, 0.3], [11, 0, 0.2], [14, 7, 0.22]]) bass(t + p * s16, root + up, len);
  for (const p of [2, 6, 10, 14]) stab(t + p * s16, ch, 0.22);
  if (b >= 4) for (const [p, m] of melody) { const tt = (b - 4) * bar; if (p >= (b - 4) * 16 % 32 && p < (b - 4) * 16 % 32 + 16 && b < 6) pluck(4 * bar + p * s16, m, 0.4); }
  if (b >= 6) for (const [p, m] of [[0, 81], [3, 79], [6, 76], [8, 79], [11, 76], [14, 72]]) pluck(t + p * s16, m, 0.35, 0.85);
}
let peak = 0; for (let i = 0; i < N; i++) { out[i] = Math.tanh(out[i] * 1.15); peak = Math.max(peak, Math.abs(out[i])); }
const buf = Buffer.alloc(44 + N * 2); buf.write("RIFF", 0); buf.writeUInt32LE(36 + N * 2, 4); buf.write("WAVEfmt ", 8); buf.writeUInt32LE(16, 16); buf.writeUInt16LE(1, 20); buf.writeUInt16LE(1, 22);
buf.writeUInt32LE(SR, 24); buf.writeUInt32LE(SR * 2, 28); buf.writeUInt16LE(2, 32); buf.writeUInt16LE(16, 34); buf.write("data", 36); buf.writeUInt32LE(N * 2, 40);
let rms = 0; for (let i = 0; i < N; i++) { const v = out[i] / peak * 0.89; rms += v * v; buf.writeInt16LE(Math.round(v * 32767), 44 + i * 2); }
fs.writeFileSync(process.argv[2], buf); console.log((N / SR).toFixed(2) + " s", buf.length + " bytes", "peak before", peak.toFixed(2), "rms", Math.sqrt(rms / N).toFixed(3));
