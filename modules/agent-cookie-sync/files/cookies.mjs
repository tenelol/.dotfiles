// Runs on an agent VM through `node - export|import`, talking to the local Chrome DevTools endpoint.
// For import, the caller prepends `globalThis.COOKIES = {profile: [...]}`, since stdin already carries this script.
// Each Chrome profile keeps its own cookies, so a profile such as `iniad` stays separate from Default.
import { execFile } from "node:child_process";
import { readFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

const userDataDir = join(homedir(), ".config/agent-chrome");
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

// DevTools neither names profiles nor reaches their cookies except through one of their pages, and
// its default context is whichever profile Chrome started with. So every profile, Default included,
// is reached through a marked tab opened in it. Launching Chrome with --profile-directory hands the
// tab to the running Chrome and creates the profile when it is missing. A data: URL is used because
// Chrome turns about:blank into a new tab page.
async function withProfilePage(profile, use) {
  const marker = `data:text/plain,agent-cookie-sync=${encodeURIComponent(profile)}`;
  execFile("google-chrome-stable", [`--user-data-dir=${userDataDir}`, `--profile-directory=${profile}`, marker], {
    env: { DISPLAY: ":99", ...process.env },
  });
  for (let attempt = 0; attempt < 50; attempt++) {
    const { targetInfos } = await call("Target.getTargets");
    const target = targetInfos.find((info) => info.type === "page" && info.url === marker);
    if (target) {
      const { sessionId } = await call("Target.attachToTarget", { targetId: target.targetId, flatten: true });
      try {
        return await use(sessionId);
      } finally {
        await call("Target.closeTarget", { targetId: target.targetId });
      }
    }
    await new Promise((resolve) => setTimeout(resolve, 200));
  }
  throw new Error(`cannot open Chrome profile ${profile}`);
}

if (mode === "export") {
  const localState = JSON.parse(readFileSync(join(userDataDir, "Local State"), "utf8"));
  const profiles = Object.keys(localState.profile?.info_cache ?? { Default: {} });
  const result = {};
  for (const profile of profiles) {
    result[profile] = await withProfilePage(profile, async (sessionId) => (await call("Network.getAllCookies", {}, sessionId)).cookies);
  }
  process.stdout.write(JSON.stringify(result));
} else if (mode === "import") {
  for (const [profile, exported] of Object.entries(globalThis.COOKIES)) {
    const cookies = exported.map((cookie) => {
      // Drop the read-only fields; a session cookie is one without `expires`.
      const { size, session, expires, ...param } = cookie;
      return session ? param : { ...param, expires };
    });
    await withProfilePage(profile, (sessionId) => call("Network.setCookies", { cookies }, sessionId));
    const domains = new Set(cookies.map((cookie) => cookie.domain.replace(/^\./, "")));
    console.log(`${profile}: ${cookies.length} cookies for ${domains.size} domains`);
  }
} else {
  throw new Error("usage: cookies.mjs export|import");
}
socket.close();
