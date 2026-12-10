// Runs on an agent VM through `node - export|import`, talking to the local Chrome DevTools endpoint.
// For import, the caller prepends `globalThis.COOKIES = [...]`, since stdin already carries this script.
const mode = process.argv[2];
const { webSocketDebuggerUrl } = await (await fetch("http://127.0.0.1:9222/json/version")).json();
const socket = new WebSocket(webSocketDebuggerUrl);
await new Promise((resolve, reject) => {
  socket.onopen = resolve;
  socket.onerror = () => reject(new Error("cannot connect to Chrome DevTools"));
});

let lastId = 0;
function call(method, params, sessionId) {
  const id = ++lastId;
  return new Promise((resolve, reject) => {
    const onMessage = ({ data }) => {
      const message = JSON.parse(data);
      if (message.id !== id) return;
      socket.removeEventListener("message", onMessage);
      if (message.error) reject(new Error(`${method}: ${message.error.message}`));
      else resolve(message.result);
    };
    socket.addEventListener("message", onMessage);
    socket.send(JSON.stringify({ id, method, params, sessionId }));
  });
}

if (mode === "export") {
  // Chrome profiles other than the one DevTools treats as default are reachable only through one
  // of their open pages, so a profile without a window is skipped.
  const { targetInfos } = await call("Target.getTargets");
  const pages = new Map();
  for (const target of targetInfos) {
    if (target.type === "page") pages.set(target.browserContextId, target.targetId);
  }
  const merged = new Map();
  const add = (cookies) => {
    for (const cookie of cookies) merged.set(`${cookie.domain}\n${cookie.path}\n${cookie.name}`, cookie);
  };
  for (const targetId of pages.values()) {
    const { sessionId } = await call("Target.attachToTarget", { targetId, flatten: true });
    add((await call("Network.getAllCookies", {}, sessionId)).cookies);
    await call("Target.detachFromTarget", { sessionId });
  }
  // Read the default profile last: it wins when two profiles hold the same cookie.
  add((await call("Storage.getCookies")).cookies);
  process.stdout.write(JSON.stringify([...merged.values()]));
} else if (mode === "import") {
  const cookies = globalThis.COOKIES.map((cookie) => {
    // Drop the read-only fields; a session cookie is one without `expires`.
    const { size, session, expires, ...param } = cookie;
    return session ? param : { ...param, expires };
  });
  // New agent tabs open in the default profile, so that is the one to fill.
  await call("Storage.setCookies", { cookies });
  const domains = new Set(cookies.map((cookie) => cookie.domain.replace(/^\./, "")));
  console.log(`${cookies.length} cookies for ${domains.size} domains`);
} else {
  throw new Error("usage: cookies.mjs export|import");
}
socket.close();
