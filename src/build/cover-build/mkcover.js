// node mkcover.js <template> <out>: fills the game's garment categories into the cover script.
// Data: wardrobe.json (outfit presets with their garments' categories and names, read from the
// running game on 11 December 2026). The cover script only needs the names, to say in words what
// a body wears ("T-shirt, shorts, shoes").
const fs = require("fs");
const path = require("path");
const rows = JSON.parse(fs.readFileSync(path.join(__dirname, "wardrobe.json"), "utf8"));
const WORD = {
  jackets: "jacket", tshirts: "T-shirt", shirts: "shirt", tanktops: "tank top", sweatshirts: "sweatshirt",
  hoodies: "hoodie", bodice: "corset top", vests: "vest", gilets: "gilet", bras: "bra top", dress: "dress",
  swimsuit: "swimsuit", pants: "trousers", shorts: "shorts", skirts: "skirt", shoes: "shoes", boots: "boots",
  hats: "hat", shades: "shades", necklaces: "necklace", bracelets: "bracelet", bandanas: "bandana",
  gloves: "gloves", masks: "mask", socks: "socks",
};
const ORDER = Object.keys(WORD);
const catName = new Map();
for (const o of rows) o.cats.forEach((c, i) => { if (ORDER.includes(o.n[i])) catName.set(c, o.n[i]); });
const catLines = [...catName].sort((a, b) => a[1].localeCompare(b[1])).map(([h, n]) => `[0x${h.toUpperCase()}] = "${n}"`);
const words = ORDER.map((c) => `${c} = "${WORD[c]}"`);
const rowsOf = (items, per) => items.reduce((acc, k, i) => { if (i % per === 0) acc.push("\t" + k + ","); else acc[acc.length - 1] += " " + k + ","; return acc; }, []);
const block = [
  "-- The game's garment categories (the category of a kit a ped wears) that have a name, and the",
  "-- names in words.",
  "local CAT = {",
  ...rowsOf(catLines, 4),
  "}",
  "local WORD = {",
  ...rowsOf(words, 5),
  "}",
].join("\n");
const tpl = fs.readFileSync(process.argv[2], "utf8");
if (!tpl.includes("--@GARMENTS@")) throw new Error("no placeholder");
const out = tpl.replace("--@GARMENTS@", block);
fs.writeFileSync(process.argv[3], out);
console.log("categories", catLines.length, "bytes", Buffer.byteLength(out));
