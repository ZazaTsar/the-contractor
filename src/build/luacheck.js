// A small Luau syntax and name checker: tokenises, parses the statements and expressions
// (no type annotations), and reports syntax errors and names that are neither a local in
// scope nor a known global. Usage: node luacheck.js file.luau [--font]
const fs = require("fs");
const file = process.argv[2];
const src = fs.readFileSync(file, "utf8").replace(/^﻿/, "");

const KEYWORDS = new Set(["and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in",
  "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while"]);
const GLOBALS = new Set(["vise", "math", "string", "table", "buffer", "pcall", "type", "tostring", "tonumber",
  "require", "WAIT", "ipairs", "pairs", "select", "error", "next", "unpack", "assert", "setmetatable",
  "getmetatable", "rawget", "rawset", "print", "bit32", "os", "utf8", "typeof", "xpcall", "_G"]);

// ---- Tokens ----
const toks = [];
const strings = [];
{
  let i = 0, line = 1;
  const n = src.length;
  const err = (m) => { console.log(`${file}:${line}: lexer: ${m}`); process.exit(1); };
  const longBracket = (at) => {
    // returns level if src[at] starts a long bracket "[" "="* "[", else -1
    if (src[at] !== "[") return -1;
    let j = at + 1, lvl = 0;
    while (src[j] === "=") { j++; lvl++; }
    return src[j] === "[" ? lvl : -1;
  };
  const readLong = (at, lvl) => {
    const close = "]" + "=".repeat(lvl) + "]";
    const start = at + lvl + 2;
    const e = src.indexOf(close, start);
    if (e < 0) err("unfinished long string/comment");
    const text = src.slice(start, e);
    line += (text.match(/\n/g) || []).length;
    return [text, e + close.length];
  };
  while (i < n) {
    const c = src[i];
    if (c === "\n") { line++; i++; continue; }
    if (c === " " || c === "\t" || c === "\r") { i++; continue; }
    if (c === "-" && src[i + 1] === "-") {
      const lvl = longBracket(i + 2);
      if (lvl >= 0) { i = readLong(i + 2, lvl)[1]; continue; }
      while (i < n && src[i] !== "\n") i++;
      continue;
    }
    if (/[A-Za-z_]/.test(c)) {
      let j = i + 1;
      while (j < n && /[A-Za-z0-9_]/.test(src[j])) j++;
      const w = src.slice(i, j);
      toks.push({ t: KEYWORDS.has(w) ? w : "name", v: w, line });
      i = j;
      continue;
    }
    if (/[0-9]/.test(c) || (c === "." && /[0-9]/.test(src[i + 1] || ""))) {
      let j = i;
      if (c === "0" && /[xX]/.test(src[i + 1] || "")) {
        j = i + 2;
        while (j < n && /[0-9a-fA-F_]/.test(src[j])) j++;
      } else if (c === "0" && /[bB]/.test(src[i + 1] || "")) {
        j = i + 2;
        while (j < n && /[01_]/.test(src[j])) j++;
      } else {
        while (j < n && /[0-9_]/.test(src[j])) j++;
        if (src[j] === "." && src[j + 1] !== ".") { j++; while (j < n && /[0-9_]/.test(src[j])) j++; }
        if (/[eE]/.test(src[j] || "")) { j++; if (/[+-]/.test(src[j])) j++; while (j < n && /[0-9]/.test(src[j])) j++; }
      }
      if (/[A-Za-z_]/.test(src[j] || "")) err("malformed number near " + src.slice(i, j + 1));
      toks.push({ t: "number", v: src.slice(i, j), line });
      i = j;
      continue;
    }
    if (c === '"' || c === "'") {
      let j = i + 1, out = "";
      const startLine = line;
      while (true) {
        if (j >= n) err("unfinished string from line " + startLine);
        const d = src[j];
        if (d === c) { j++; break; }
        if (d === "\n") err("unfinished string (newline) from line " + startLine);
        if (d === "\\") {
          const e = src[j + 1];
          if (e === "z") { j += 2; while (j < n && /\s/.test(src[j])) { if (src[j] === "\n") line++; j++; } continue; }
          if (e === "\n") { out += "\n"; line++; j += 2; continue; }
          if (e === "\r") { out += "\n"; line++; j += (src[j + 2] === "\n" ? 3 : 2); continue; }
          if (e === "x") { out += String.fromCharCode(parseInt(src.substr(j + 2, 2), 16)); j += 4; continue; }
          if (/[0-9]/.test(e)) {
            let k = j + 1, num = "";
            while (num.length < 3 && /[0-9]/.test(src[k])) num += src[k++];
            out += String.fromCharCode(parseInt(num, 10));
            j = k;
            continue;
          }
          const map = { n: "\n", t: "\t", r: "\r", a: "\x07", b: "\b", f: "\f", v: "\v", "\\": "\\", '"': '"', "'": "'" };
          if (!(e in map)) err("bad escape \\" + e);
          out += map[e];
          j += 2;
          continue;
        }
        out += d;
        j++;
      }
      toks.push({ t: "string", v: out, line: startLine });
      strings.push({ v: out, line: startLine });
      i = j;
      continue;
    }
    if (c === "[") {
      const lvl = longBracket(i);
      if (lvl >= 0) {
        const startLine = line;
        const [text, next] = readLong(i, lvl);
        toks.push({ t: "string", v: text, line: startLine });
        i = next;
        continue;
      }
    }
    const ops = ["...", "..=", "//=", "..", "==", "~=", "<=", ">=", "//", "+=", "-=", "*=", "/=", "%=", "^=", "::", "->"];
    let op = ops.find((o) => src.startsWith(o, i));
    if (!op) {
      if ("+-*/%^#<>=(){}[];:,.".includes(c)) op = c;
      else err("unexpected character " + JSON.stringify(c));
    }
    toks.push({ t: op, v: op, line });
    i += op.length;
  }
  toks.push({ t: "eof", v: "<eof>", line });
}

// ---- Parser ----
let p = 0;
let problems = 0;
const scopes = [new Set()];
const undefinedNames = new Map();
const peek = (k = 0) => toks[p + k];
const at = (t) => toks[p].t === t;
const fail = (m) => { const k = toks[p]; console.log(`${file}:${k.line}: syntax: ${m} (near '${k.v}')`); process.exit(1); };
const eat = (t) => { if (!at(t)) fail("expected '" + t + "'"); return toks[p++]; };
const opt = (t) => { if (at(t)) { p++; return true; } return false; };
const declare = (name) => scopes[scopes.length - 1].add(name);
const use = (tok) => {
  for (let s = scopes.length - 1; s >= 0; s--) if (scopes[s].has(tok.v)) return;
  if (GLOBALS.has(tok.v)) return;
  if (!undefinedNames.has(tok.v)) undefinedNames.set(tok.v, []);
  undefinedNames.get(tok.v).push(tok.line);
};
const scoped = (fn) => { scopes.push(new Set()); fn(); scopes.pop(); };
let loopDepth = 0;

function block() {
  while (true) {
    const t = toks[p].t;
    if (t === "eof" || t === "end" || t === "else" || t === "elseif" || t === "until") return;
    if (t === "return") {
      p++;
      if (!["eof", "end", "else", "elseif", "until", ";"].includes(toks[p].t)) explist();
      opt(";");
      const u = toks[p].t;
      if (!["eof", "end", "else", "elseif", "until"].includes(u)) fail("'return' must be the last statement of its block");
      return;
    }
    statement();
    opt(";");
  }
}

function funcbody(selfParam) {
  eat("(");
  scopes.push(new Set());
  if (selfParam) declare("self");
  if (!at(")")) {
    do {
      if (opt("...")) break;
      declare(eat("name").v);
    } while (opt(","));
  }
  eat(")");
  const saved = loopDepth;
  loopDepth = 0;
  block();
  loopDepth = saved;
  eat("end");
  scopes.pop();
}

function statement() {
  const k = toks[p];
  switch (k.t) {
    case "local": {
      p++;
      if (opt("function")) {
        declare(eat("name").v);
        funcbody(false);
        return;
      }
      const names = [eat("name").v];
      while (opt(",")) names.push(eat("name").v);
      if (opt("=")) explist();
      names.forEach(declare);
      return;
    }
    case "function": {
      p++;
      use(eat("name"));
      let self = false;
      while (at(".")) { p++; eat("name"); }
      if (opt(":")) { eat("name"); self = true; }
      funcbody(self);
      return;
    }
    case "if": {
      p++;
      expr();
      eat("then");
      scoped(block);
      while (at("elseif")) { p++; expr(); eat("then"); scoped(block); }
      if (opt("else")) scoped(block);
      eat("end");
      return;
    }
    case "while": {
      p++;
      expr();
      eat("do");
      loopDepth++;
      scoped(block);
      loopDepth--;
      eat("end");
      return;
    }
    case "for": {
      p++;
      const names = [eat("name").v];
      if (at("=")) {
        p++;
        expr(); eat(","); expr();
        if (opt(",")) expr();
      } else {
        while (opt(",")) names.push(eat("name").v);
        eat("in");
        explist();
      }
      eat("do");
      loopDepth++;
      scoped(() => { names.forEach(declare); block(); });
      loopDepth--;
      eat("end");
      return;
    }
    case "repeat": {
      p++;
      loopDepth++;
      scopes.push(new Set());
      block();
      eat("until");
      expr();
      scopes.pop();
      loopDepth--;
      return;
    }
    case "do": {
      p++;
      scoped(block);
      eat("end");
      return;
    }
    case "break": {
      p++;
      if (loopDepth === 0) fail("'break' outside a loop");
      return;
    }
    default: {
      // `continue` is a contextual keyword in Luau.
      if (k.t === "name" && k.v === "continue" && !["=", ".", "[", "(", ":", ",", "+=", "-=", "..=", "string", "{"].includes(peek(1).t)) {
        p++;
        if (loopDepth === 0) fail("'continue' outside a loop");
        return;
      }
      const first = suffixed();
      if (at("=") || at(",")) {
        if (first !== "var") fail("cannot assign to this expression");
        while (opt(",")) { if (suffixed() !== "var") fail("cannot assign to this expression"); }
        eat("=");
        explist();
        return;
      }
      if (["+=", "-=", "*=", "/=", "//=", "%=", "^=", "..="].includes(toks[p].t)) {
        if (first !== "var") fail("cannot assign to this expression");
        p++;
        expr();
        return;
      }
      if (first !== "call") fail("expression is not a statement");
      return;
    }
  }
}

function explist() {
  expr();
  while (opt(",")) expr();
}

function args() {
  if (at("string")) { p++; return; }
  if (at("{")) { tableCons(); return; }
  eat("(");
  if (!at(")")) explist();
  eat(")");
}

// Returns "var" (assignable), "call", or "other".
function suffixed() {
  let kind;
  if (at("name")) { use(toks[p]); p++; kind = "var"; }
  else if (at("(")) { p++; expr(); eat(")"); kind = "other"; }
  else fail("unexpected symbol");
  while (true) {
    if (at(".")) { p++; eat("name"); kind = "var"; }
    else if (at("[")) { p++; expr(); eat("]"); kind = "var"; }
    else if (at(":")) { p++; eat("name"); args(); kind = "call"; }
    else if (at("(") || at("{") || at("string")) {
      // A "(" on a new line after a complete expression is ambiguous in Lua; flag it.
      if (at("(") && toks[p].line !== toks[p - 1].line) {
        console.log(`${file}:${toks[p].line}: warning: '(' starts a line right after an expression (ambiguous call)`);
        problems++;
      }
      args();
      kind = "call";
    } else return kind;
  }
}

function tableCons() {
  eat("{");
  while (!at("}")) {
    if (at("[")) { p++; expr(); eat("]"); eat("="); expr(); }
    else if (at("name") && peek(1).t === "=") { p += 2; expr(); }
    else expr();
    if (!opt(",") && !opt(";")) break;
  }
  eat("}");
}

function simple() {
  const k = toks[p];
  switch (k.t) {
    case "number": case "string": case "nil": case "true": case "false": case "...":
      p++;
      return;
    case "{":
      tableCons();
      return;
    case "function":
      p++;
      funcbody(false);
      return;
    case "if": {
      p++;
      expr(); eat("then"); expr();
      while (opt("elseif")) { expr(); eat("then"); expr(); }
      eat("else");
      expr();
      return;
    }
    default:
      suffixed();
  }
}

const BIN = {
  or: [1, 1], and: [2, 2],
  "<": [3, 3], ">": [3, 3], "<=": [3, 3], ">=": [3, 3], "~=": [3, 3], "==": [3, 3],
  "..": [5, 4],
  "+": [6, 6], "-": [6, 6],
  "*": [7, 7], "/": [7, 7], "//": [7, 7], "%": [7, 7],
  "^": [10, 9],
};
const UNARY = 8;

function expr(limit = 0) {
  if (at("not") || at("-") || at("#")) { p++; expr(UNARY); }
  else simple();
  while (true) {
    const op = BIN[toks[p].t];
    if (!op || op[0] <= limit) return;
    p++;
    expr(op[1]);
  }
}

block();
if (!at("eof")) fail("unexpected '" + toks[p].v + "' at top level");

for (const [name, lines] of undefinedNames) {
  console.log(`${file}: undefined name '${name}' at line(s) ${[...new Set(lines)].slice(0, 8).join(", ")}`);
  problems++;
}
console.log(`${file}: ${toks.length} tokens, ${src.split("\n").length} lines, problems: ${problems}`);

// ---- The font: decode it the way the script does, and count the glyphs ----
if (process.argv.includes("--font")) {
  const font = strings.filter((s) => s.v.length > 600 && s.v.includes("!")).sort((a, b) => b.v.length - a.v.length)[0];
  if (!font) { console.log("font: no font string found"); process.exit(1); }
  const F = font.v;
  let q = 0, glyphs = 0, rects = 0, bad = 0;
  for (let g = 0; g < 95; g++) {
    while (q < F.length - 1 && F.charCodeAt(q) !== 33) {
      const u = F.charCodeAt(q) - 48, v = F.charCodeAt(q + 1) - 48;
      const cu = u % 8, cv = Math.floor(u / 8), cw = (v % 8) + 1, ch = Math.floor(v / 8) + 1;
      if (u < 0 || v < 0 || cu + cw > 6 || cv + ch > 9) bad++;
      rects++;
      q += 2;
    }
    if (F.charCodeAt(q) === 33) glyphs++;
    q += 1;
  }
  console.log(`font: line ${font.line}, ${F.length} chars, glyphs ended by '!': ${glyphs} of 95, rectangles: ${rects}, ` +
    `out of the 5x8 cell: ${bad}, read to ${q} of ${F.length}`);
  // Show two glyphs as a picture, to see that the decoding is the right way round.
  const show = (ch) => {
    let pos = 0;
    for (let g = 0; g < ch.charCodeAt(0) - 32; g++) { while (F.charCodeAt(pos) !== 33) pos += 2; pos++; }
    const grid = Array.from({ length: 8 }, () => Array(6).fill("."));
    while (F.charCodeAt(pos) !== 33) {
      const u = F.charCodeAt(pos) - 48, v = F.charCodeAt(pos + 1) - 48;
      for (let y = Math.floor(u / 8); y < Math.floor(u / 8) + Math.floor(v / 8) + 1; y++)
        for (let x = u % 8; x < (u % 8) + (v % 8) + 1; x++) if (grid[y]) grid[y][x] = "#";
      pos += 2;
    }
    console.log(`glyph '${ch}':\n` + grid.map((r) => r.join("")).join("\n"));
  };
  show("R");
  show("?");
  show("3");
}
