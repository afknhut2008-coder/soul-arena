const PROTO = "v10";
const WAIT_TIMEOUT_MS = 300000;
const LOAD_TIMEOUT_MS = 30000;
const SCHOOLS = ["hcmut", "ussh", "hcmus", "uit", "uth", "uel"];

export default {
  fetch(req, env) {
    const url = new URL(req.url);
    if (req.headers.get("Upgrade")?.toLowerCase() !== "websocket") {
      return new Response("SOUL ARENA online " + PROTO, {
        headers: { "Access-Control-Allow-Origin": "*" },
      });
    }
    if (url.pathname === "/lobby") {
      return env.ROOM.get(env.ROOM.idFromName("global-lobby")).fetch(req);
    }
    const qm = url.pathname.match(/^\/quick\/([0-5])$/);
    if (qm) {
      return env.ROOM.get(env.ROOM.idFromName("quickmatch")).fetch(req);
    }
    const m = url.pathname.match(/^\/room\/(\d{6})\/(c|j)\/([0-5])$/);
    if (!m) return new Response("SOUL ARENA online " + PROTO);
    return env.ROOM.get(env.ROOM.idFromName(m[1])).fetch(req);
  }
};

export class Room {
  constructor(ctx) {
    this.ctx = ctx;
    this.peers = [];
    this.queue = [];
    this.lobby = [];
    this.lobbyLoaded = false;
    this.chat = [];
    this.board = {};
    this.schools = { hcmut: 1480, ussh: 1210, hcmus: 1340, uit: 1520, uth: 1290, uel: 1390 };
    this.phase = "empty";
    this.timer = null;
    this.idleTimer = null;
  }

  async _ensureLobby() {
    if (this.lobbyLoaded) return;
    this.lobbyLoaded = true;
    try {
      const savedChat = await this.ctx.storage.get("chat");
      if (Array.isArray(savedChat)) this.chat = savedChat.slice(-25);
      const savedBoard = await this.ctx.storage.get("board");
      if (savedBoard && typeof savedBoard === "object") this.board = savedBoard;
      const savedSchools = await this.ctx.storage.get("schools");
      if (savedSchools && typeof savedSchools === "object") {
        this.schools = { ...this.schools, ...savedSchools };
      }
    } catch {}
  }

  _lobbySnapshot() {
    const entries = Object.values(this.board)
      .sort((a, b) => (b.cp || 0) - (a.cp || 0))
      .slice(0, 20);
    return JSON.stringify({
      t: "state",
      online: this.lobby.length,
      schools: this.schools,
      board: entries,
      chat: this.chat.slice(-18),
    });
  }

  _broadcastLobby(payloadStr) {
    for (const c of this.lobby) {
      try {
        c.w.send(payloadStr);
      } catch {}
    }
  }

  async _joinLobby(w) {
    await this._ensureLobby();
    const client = { w, name: "Sinh Viên", id: "", since: Date.now(), count: 0 };
    this.lobby.push(client);
    const drop = () => {
      const idx = this.lobby.indexOf(client);
      if (idx >= 0) this.lobby.splice(idx, 1);
      this._broadcastLobby(JSON.stringify({ t: "online", online: this.lobby.length }));
    };
    w.addEventListener("close", drop);
    w.addEventListener("error", drop);
    w.addEventListener("message", async (e) => {
      if (typeof e.data !== "string") return;
      if (e.data === "p") {
        try { w.send("q"); } catch {}
        return;
      }
      const now = Date.now();
      if (now - client.since >= 1000) {
        client.since = now;
        client.count = 0;
      }
      if (++client.count > 12) return;
      let msg = null;
      try { msg = JSON.parse(e.data); } catch { return; }
      if (!msg || typeof msg.t !== "string") return;

      if (msg.t === "sync") {
        const pid = String(msg.id || "").slice(0, 32).replace(/[^a-zA-Z0-9_-]/g, "");
        const pname = String(msg.name || "Sinh Viên").trim().slice(0, 22) || "Sinh Viên";
        const sc = SCHOOLS.includes(msg.school) ? msg.school : "hcmut";
        const cp = Math.max(0, Math.min(99999, Number(msg.cp) || 450));
        const lv = Math.max(1, Math.min(99, Number(msg.lv) || 1));
        const wins = Math.max(0, Math.min(99999, Number(msg.wins) || 0));
        client.name = pname;
        if (pid) {
          client.id = pid;
          this.board[pid] = { id: pid, name: pname, school: sc, cp, lv, wins, ts: now };
          const keys = Object.keys(this.board);
          if (keys.length > 60) {
            keys.sort((a, b) => (this.board[b].cp || 0) - (this.board[a].cp || 0));
            for (const oldKey of keys.slice(60)) delete this.board[oldKey];
          }
          try { await this.ctx.storage.put("board", this.board); } catch {}
        }
        this._broadcastLobby(this._lobbySnapshot());
      } else if (msg.t === "score") {
        const sc = SCHOOLS.includes(msg.school) ? msg.school : "";
        const pts = Math.max(1, Math.min(60, Number(msg.pts) || 0));
        if (sc && pts > 0) {
          this.schools[sc] = (this.schools[sc] || 1000) + pts;
          try { await this.ctx.storage.put("schools", this.schools); } catch {}
          this._broadcastLobby(JSON.stringify({ t: "schools", schools: this.schools }));
        }
      } else if (msg.t === "chat") {
        const text = String(msg.text || "").trim().slice(0, 110);
        const from = String(msg.name || client.name || "Sinh Viên").trim().slice(0, 22);
        const sc = SCHOOLS.includes(msg.school) ? msg.school.toUpperCase() : "ĐHQG";
        if (!text) return;
        const item = { tab: "world", text: `[${sc}] ${from}: ${text}`, ts: now };
        this.chat.push(item);
        if (this.chat.length > 25) this.chat = this.chat.slice(-25);
        try { await this.ctx.storage.put("chat", this.chat); } catch {}
        this._broadcastLobby(JSON.stringify({ t: "chat", item }));
      }
    });

    try { w.send(this._lobbySnapshot()); } catch {}
    this._broadcastLobby(JSON.stringify({ t: "online", online: this.lobby.length }));
  }

  _armIdle(ms) {
    clearTimeout(this.idleTimer);
    this.idleTimer = setTimeout(() => {
      if (this.phase === "waiting" || this.phase === "loading" || this.phase === "ended") {
        this._closeAll("timeout");
      }
    }, ms);
  }

  _closeAll(reason) {
    clearTimeout(this.timer);
    clearTimeout(this.idleTimer);
    const all = this.peers.splice(0);
    this.phase = "empty";
    for (const q of all) {
      try {
        q.w.send("err|" + reason);
        q.w.close(1000, reason);
      } catch {}
    }
  }

  _quickMatch(w, style) {
    const entry = { w, style };
    const drop = () => {
      const i = this.queue.indexOf(entry);
      if (i >= 0) this.queue.splice(i, 1);
    };
    w.addEventListener("close", drop);
    w.addEventListener("error", drop);
    w.addEventListener("message", (e) => {
      if (e.data === "p") {
        try { w.send("q"); } catch {}
      } else if (e.data === "bye") {
        drop();
        try { w.close(1000, "left"); } catch {}
      }
    });
    if (this.queue.length > 0) {
      const first = this.queue.shift();
      const code = String(100000 + Math.floor(Math.random() * 900000));
      try {
        first.w.send("matched|" + code + "|c");
        first.w.close(1000, "matched");
      } catch {}
      try {
        w.send("matched|" + code + "|j");
        w.close(1000, "matched");
      } catch {}
    } else {
      this.queue.push(entry);
      try { w.send("queued"); } catch {}
    }
  }

  async fetch(req) {
    const url = new URL(req.url);
    const version = url.searchParams.get("v");
    const pair = new WebSocketPair();
    const w = pair[1];
    w.accept();
    const reject = (e) => {
      try {
        w.send("err|" + e);
        w.close(1000, e);
      } catch {}
    };

    if (version !== PROTO) {
      reject("version");
      return new Response(null, { status: 101, webSocket: pair[0] });
    }
    if (url.pathname === "/lobby") {
      await this._joinLobby(w);
      return new Response(null, { status: 101, webSocket: pair[0] });
    }
    const qm = url.pathname.match(/^\/quick\/([0-5])$/);
    if (qm) {
      this._quickMatch(w, qm[1]);
      return new Response(null, { status: 101, webSocket: pair[0] });
    }
    const [, , code, mode, style] = url.pathname.split("/");
    if (mode === "c" && this.peers.length) reject("collision");
    else if (mode === "j" && !this.peers.length) reject("invalid");
    else if (this.peers.length >= 2) reject("full");
    else {
      const p = { w, style, ready: false, slot: this.peers.length, count: 0, since: Date.now() };
      this.peers.push(p);
      w.addEventListener("message", (e) => this.msg(p, e.data));
      w.addEventListener("close", () => this.leave(p, "left"));
      w.addEventListener("error", () => this.leave(p, "left"));
      w.send("room|" + code);
      if (p.slot === 0) {
        this.phase = "waiting";
        this._armIdle(WAIT_TIMEOUT_MS);
      } else {
        this.load();
      }
    }
    return new Response(null, { status: 101, webSocket: pair[0] });
  }

  load() {
    this.phase = "loading";
    this._armIdle(LOAD_TIMEOUT_MS);
    const styles = this.peers.map((q) => q.style).join("|");
    for (const p of this.peers) {
      p.ready = false;
      p.w.send("load|" + p.slot + "|" + styles);
    }
  }

  leave(p, reason = "left") {
    if (!this.peers.includes(p)) return;
    this._closeAll(reason);
  }

  msg(p, d) {
    if (!this.peers.includes(p)) return;
    const now = Date.now();
    if (now - p.since >= 1000) {
      p.since = now;
      p.count = 0;
    }
    if (++p.count > 155) return this.leave(p, "slow");
    if (d === "p") {
      p.w.send("q");
      return;
    }
    if (d === "bye") return this.leave(p, "left");
    if (typeof d === "string" && d.startsWith("swap|") && this.phase === "ended") {
      const next = d.slice(5);
      if (/^[0-5]$/.test(next)) p.style = next;
      return;
    }
    if (d === "ready" && (this.phase === "loading" || this.phase === "ended")) {
      p.ready = true;
      if (!this.peers.every((q) => q.ready)) {
        if (this.phase === "ended") this.peers[1 - p.slot].w.send("vote");
        return;
      }
      if (this.phase === "ended") return this.load();
      clearTimeout(this.idleTimer);
      this.phase = "count";
      for (const q of this.peers) q.w.send("count");
      this.timer = setTimeout(() => {
        if (this.phase !== "count") return;
        this.phase = "live";
        for (const q of this.peers) q.w.send("go");
      }, 3000);
      return;
    }
    if (this.phase !== "live" || !(d instanceof ArrayBuffer)) return;
    if (p.slot === 1) {
      if (d.byteLength !== 4) return this.leave(p, "invalid");
      const bits = new DataView(d).getUint32(0, true);
      if (bits >= 8388608 || ((bits >>> 16) & 7) > 5) return this.leave(p, "invalid");
    } else if (![10, 20, 92, 102].includes(d.byteLength)) {
      return this.leave(p, "invalid");
    }
    this.peers[1 - p.slot].w.send(d);
    if (
      p.slot === 0 &&
      (d.byteLength === 92 || d.byteLength === 102) &&
      new Uint8Array(d)[d.byteLength - 82] === 1
    ) {
      this.phase = "ended";
      this._armIdle(WAIT_TIMEOUT_MS);
      for (const q of this.peers) q.ready = false;
    }
  }
}
