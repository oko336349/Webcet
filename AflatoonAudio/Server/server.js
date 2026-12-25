"use strict";
const WebSocket = require("ws");
const wss = new WebSocket.Server({ host: "0.0.0.0", port: Number(process.env.PORT || 8787) });
const rooms = new Map();

function send(ws, payload) {
  if (ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(payload));
}
function remove(ws) {
  if (!ws.room) return;
  const peers = rooms.get(ws.room);
  if (!peers) return;
  peers.delete(ws);
  for (const peer of peers) send(peer, { type: "peer-left" });
  if (peers.size === 0) rooms.delete(ws.room);
}
wss.on("connection", ws => {
  ws.on("message", raw => {
    let msg;
    try { msg = JSON.parse(raw.toString()); } catch { return send(ws, {type:"error", message:"Invalid JSON"}); }
    if (msg.type === "join") {
      const room = String(msg.room || "").trim().slice(0, 80);
      if (!room) return send(ws, {type:"error", message:"Room required"});
      if (ws.room) remove(ws);
      ws.room = room;
      if (!rooms.has(room)) rooms.set(room, new Set());
      const peers = rooms.get(room);
      const isInitiator = peers.size === 0;
      peers.add(ws);
      send(ws, {type:"joined", room, isInitiator, peers:peers.size});
      for (const peer of peers) if (peer !== ws) send(peer, {type:"peer-joined"});
      return;
    }
    if (!ws.room) return send(ws, {type:"error", message:"Join a room first"});
    const allowed = new Set(["offer", "answer", "candidate"]);
    if (!allowed.has(msg.type)) return;
    const peers = rooms.get(ws.room) || [];
    for (const peer of peers) if (peer !== ws) send(peer, msg);
  });
  ws.on("close", () => remove(ws));
  ws.on("error", () => remove(ws));
});
console.log(`AflatoonAudio signaling listening on :${wss.options.port}`);
