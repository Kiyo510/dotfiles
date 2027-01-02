// 組み立てたページのスクリプトをブラウザなしで流し、各要素の行数と中身を出す。
// 使い方: node check_render.js index.html
// undefined や NaN が混ざっていれば BAD を付け、終了コード 1 で終わる。
const fs = require("fs");
const html = fs.readFileSync(process.argv[2], "utf8");
const elements = {};
globalThis.document = { getElementById: (id) => (elements[id] ??= {}) };
document.getElementById("data").textContent = html.match(/id="data">(.*?)<\/script>/s)[1];
new Function(html.match(/^<script>$(.*?)^<\/script>$/ms)[1])();
for (const [id, element] of Object.entries(elements)) {
  if (id === "data") continue;
  const text = element.innerHTML ?? element.textContent ?? "";
  const rows = (text.match(/<tr/g) ?? []).length;
  const bad = /undefined|NaN/.test(text);
  if (bad) process.exitCode = 1;
  const plain = (s) => s.replace(/<[^>]+>/g, " ").replace(/\s+/g, " ").trim();
  console.log(`${id}: ${rows ? `${rows - 1} 行` : plain(text).slice(0, 400)}${bad ? " BAD" : ""}`);
  if (["foes", "mg", "dg", "kg"].includes(id)) text.split("</tr>").forEach((row) => console.log("   ", plain(row)));
}
