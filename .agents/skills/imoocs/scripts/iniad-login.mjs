// INIAD ID Managerのログインフォームへ、端末で非表示入力した認証情報をCDP経由で入力する。
// 認証情報は画面・ログ・ファイルに出さない。
import readline from "node:readline";

function ask(q, hidden) {
  return new Promise((resolve) => {
    const rl = readline.createInterface({ input: process.stdin, output: process.stdout, terminal: true });
    if (hidden) rl._writeToOutput = (s) => { if (s.includes(q)) process.stdout.write(q); };
    rl.question(q, (a) => { rl.close(); if (hidden) process.stdout.write("\n"); resolve(a.trim()); });
  });
}

const targets = await (await fetch("http://127.0.0.1:9222/json/list")).json();
const t = targets.find((x) => x.type === "page" && x.url.startsWith("https://accounts.iniad.org/"));
if (!t) { console.error("INIADログイン画面のタブが見つかりません"); process.exit(1); }

const user = await ask("INIAD ユーザー名: ", false);
const pass = await ask("INIAD パスワード: ", true);

const ws = new WebSocket(t.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener("open", r, { once: true }));
const expr = `(() => {
  const set = (el, v) => { Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set.call(el, v); el.dispatchEvent(new Event("input", { bubbles: true })); };
  const u = document.querySelector("#username"), p = document.querySelector("#password");
  if (!u || !p) return "form-not-found";
  set(u, ${JSON.stringify(user)}); set(p, ${JSON.stringify(pass)});
  (document.querySelector("#kc-login") || p.form.querySelector("[type=submit]")).click();
  return "submitted";
})()`;
ws.send(JSON.stringify({ id: 1, method: "Runtime.evaluate", params: { expression: expr, returnByValue: true } }));
const res = await new Promise((r) => ws.addEventListener("message", (e) => { const m = JSON.parse(e.data); if (m.id === 1) r(m); }));
ws.close();
console.log(res.result?.result?.value ?? "evaluate-failed");
