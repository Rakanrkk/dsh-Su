import http from "node:http";
import crypto from "node:crypto";
import { spawn } from "node:child_process";
const script = String.raw`/home/rakan/projects/dsh-Su-worktrees/root-frameworks/tooling/lab/sukisu-terminal-smoke.mjs`;
const token = "mock-token";
const cookieName = "dsh-auth-mock";
const frames = [];
const server = http.createServer((request, response) => {
  const chunks = [];
  request.on("data", c => chunks.push(c));
  request.on("end", async () => {
    const body = Buffer.concat(chunks);
    if (request.url.startsWith("/?") && request.url.includes("token=")) {
      const parsedUrl = new URL(request.url, "http://mock.local");
      const ok = parsedUrl.searchParams.get("token") === token;
      console.error("mock login", request.url, ok);
      response.writeHead(ok ? 303 : 401, ok ? { location: "./", "set-cookie": `${cookieName}=v1.sig; Path=/; HttpOnly` } : {});
      return response.end();
    }
    if (request.headers.cookie !== `${cookieName}=v1.sig`) {
      response.writeHead(401); return response.end("unauth");
    }
    if (request.url === "/api/session/list") {
      const decoded = JSON.parse(body.toString());
      response.writeHead(200, { "content-type": "application/json" });
      return response.end(JSON.stringify({ type:"server-response", rpcId:decoded.rpcId, result:{ ok:true, value:{ items:[] } } }));
    }
    if (request.url === "/api/session/create") {
      const decoded = JSON.parse(body.toString());
      response.writeHead(200, { "content-type": "application/json" });
      return response.end(JSON.stringify({ type:"server-response", rpcId:decoded.rpcId, result:{ ok:true, value:{ sessionId:"session-mock" } } }));
    }
    if (request.url === "/api/terminal/create") {
      const decoded = JSON.parse(body.toString());
      frames.push({ rpc:"terminal/create", args:decoded.payload.args });
      response.writeHead(200, { "content-type": "application/json" });
      return response.end(JSON.stringify({ type:"server-response", rpcId:decoded.rpcId, result:{ ok:true, value:{ id:decoded.payload.args.request.id, state:"running" } } }));
    }
    if (request.url === "/api/terminal/close") {
      const decoded = JSON.parse(body.toString());
      frames.push({ rpc:"terminal/close", args:decoded.payload.args });
      response.writeHead(200, { "content-type": "application/json" });
      return response.end(JSON.stringify({ type:"server-response", rpcId:decoded.rpcId, result:{ ok:true } }));
    }
    response.writeHead(404); response.end("no route");
  });
});
server.on("upgrade", (request, upstream, head) => {
  const key = request.headers["sec-websocket-key"];
  const accept = crypto.createHash("sha1").update(key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").digest("base64");
  upstream.write(`HTTP/1.1 101 Switching Protocols\r
Upgrade: websocket\r
Connection: Upgrade\r
Sec-WebSocket-Accept: ${accept}\r
\r
`);
  if (head.length) upstream.push(head);
  let buffer = Buffer.alloc(0);
  function decode(buf) {
    if (buf.length < 2) return;
    const opcode = buf[0] & 15;
    const masked = Boolean(buf[1] & 128);
    let len = buf[1] & 127, off = 2;
    if (len === 126) { len = buf.readUInt16BE(2); off = 4; }
    else if (len === 127) { len = Number(buf.readBigUInt64BE(2)); off = 10; }
    let mask = null;
    if (masked) { mask = buf.subarray(off, off+4); off += 4; }
    if (buf.length < off+len) return;
    let payload = buf.subarray(off, off+len);
    if (mask) payload = Buffer.from(payload).map((b,i)=>b^mask[i%4]);
    buffer = buf.subarray(off+len);
    if (opcode === 8) { upstream.end(); return; }
    if (opcode === 1) handle(JSON.parse(payload.toString()));
    process.nextTick(() => decode(buffer));
  }
  function handle(frame) {
    frames.push({ ws: frame });
    if (frame.type === "open" && frame.endpoint === "$events") {
      send(frame.streamId, { type:"ready", clientId:"mock-client", host:{ home:"/home" } });
      return;
    }
    if (frame.type === "open" && frame.endpoint === "terminal/attach") {
      send(frame.streamId, { type:"snapshot", sequence:1, screen:"mock", writable:true, info:{ id:"t", state:"running" }, inputWindow:{ maxBytes:65536, frameOverheadBytes:74 } });
      return;
    }
    if (frame.type === "item" && frame.value?.type === "write") {
      const text = frame.value.data;
      const marker = text.includes("SMOKE_UID_DONE") ? '0\n0\n0\nSMOKE_UID_DONE\n'
        : text.includes("SMOKE_FILE_DONE") ? 'SMOKE_OK\nSMOKE_FILE_DONE\n' : "";if (marker) send(frame.streamId, { type:"output", sequence:frames.length, data:marker });
    }
  }
  function send(id, value) { upstream.write(encode(1, Buffer.from(JSON.stringify({ type:"item", streamId:id, value })))); }
});
function encode(opcode, payload) {
  const header = Buffer.alloc(payload.length >= 126 ? 4 : 2);
  header[0] = 128 | opcode;
  if (payload.length < 126) header[1] = payload.length;
  else { header[1] = 126; header.writeUInt16BE(payload.length, 2); }
  return Buffer.concat([header, payload]);
}
server.listen(0, "127.0.0.1", async () => {
  const port = server.address().port;
  const child = spawn(process.execPath, [script], { env:{ ...process.env, DSH_SMOKE_BASE_URL:`http://127.0.0.1:${port}/?token=${token}` }, stdio:["ignore","pipe","pipe"] });
  let out = "", err = "";
  child.stdout.on("data", c => { out += c; console.error("OUT", c.toString()); });
  child.stderr.on("data", c => { err += c; console.error("ERR", c.toString()); });
  child.on("exit", code => {
    console.log(JSON.stringify({ code, stdoutRaw:out, stderr:err.trim(), frames }, null, 2));
    server.close();
    if (code !== 0 || !frames.some(f=>f.rpc==="terminal/close")) process.exitCode = 1;
  });
});







