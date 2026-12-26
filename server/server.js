// i hate javascript

const http = require("http");
const fs = require("fs");
const path = require("path");
const WebSocket = require("ws");

const PORT = process.env.PORT || 3069;
const INDEX = path.join(__dirname, "index");
const INST = ["drums", "bass", "synth"];

const mrooms = new Map();

const TYPES = {
  ".html": "text/html",
  ".css": "text/css",
  ".js": "text/javascript",
  ".json": "application/json",
  ".ogg": "audio/ogg",
  ".mp3": "audio/mpeg",
  ".wav": "audio/wav",
};

const server = http.createServer((req, res) => {
  const urlPath = req.url === "/" ? "/index.html" : req.url;
  const filePath = path.join(INDEX, path.normalize(urlPath));
  if (!filePath.startsWith(INDEX)) {
    res.writeHead(403);
    return res.end("naur");
  }

  fs.readFile(filePath, (err, content) => {
    if (err) {
      res.writeHead(404);
      return res.end("you dont have a few files");
    }

    const ext = path.extname(filePath).toLowerCase();
    const contentType = TYPES[ext] || "application/octet-stream";

    res.writeHead(200, { "Content-Type": contentType });
    res.end(content);
  });
});

const wss = new WebSocket.Server({ server });

function generateRCode() {
  const alph = "ABCDEFGHJKLMNPQRSTUVWXYZ";
  let rcode = "";

  for (let i = 0; i < 4; i++) {
    const randomIndex = Math.floor(Math.random() * alph.length);
    rcode += alph[randomIndex];
  }
  return mrooms.has(rcode) ? generateRCode() : rcode;
}

function sendJSON(ws, payload) {
  if (ws.readyState === WebSocket.OPEN) {
    ws.send(JSON.stringify(payload));
  }
}

function broadcastTR(room, payload, excludeWs = null) {
  for (const player of room.players.values()) {
    if (player.ws !== excludeWs) {
      sendJSON(player.ws, payload);
    }
  }
}

function broadcastLobbyState(room) {
  const pubPlayers = Array.from(room.players.values()).map((player) => ({
    id: player.id,
    instrument: player.instrument,
    ready: player.ready,
    score: player.score,
  }));

  broadcastTR(room, {
    type: "lobby",
    code: room.code,
    song: room.song,
    players: pubPlayers,
  });
}

function getAVInstrument(room) {
  const taken = new Set(
    Array.from(room.players.values()).map((player) => player.instrument)
  );
  return INST.find((inst) => !taken.has(inst)) || INST[0];
}

wss.on("connection", (ws) => {
  const PID = Math.random().toString(36).slice(2, 7);
  let activeRoom = null;

  ws.on("message", (rawMessage) => {
    let data;
    try {
      data = JSON.parse(rawMessage);
    } catch {
      return;
    }

    switch (data.type) {
      case "create": {
        const code = generateRCode();
        activeRoom = {
          code,
          song: String(data.song || "creepy_nuts_daten"),
          players: new Map(),
          started: false,
        };

        mrooms.set(code, activeRoom);
        activeRoom.players.set(PID, {
          id: PID,
          ws,
          instrument: INST[0],
          ready: false,
          score: 0,
        });
        sendJSON(ws, { type: "joined", playerId: PID, code });
        broadcastLobbyState(activeRoom);
        break;
      }

      case "join": {
        const code = String(data.code || "").toUpperCase().trim();
        const room = mrooms.get(code);

        if (!room) {
          return sendJSON(ws, { type: "error", msg: "Room not found." });
        }
        if (room.players.size >= 2) {
          return sendJSON(ws, { type: "error", msg: "Room is full (max 2 players)." });
        }

        activeRoom = room;
        const instrument = getAVInstrument(room);

        room.players.set(PID, {
          id: PID,
          ws,
          instrument,
          ready: false,
          score: 0,
        });

        sendJSON(ws, { type: "joined", playerId: PID, code });
        broadcastLobbyState(activeRoom);
        break;
      }

      case "pick_song": {
        if (!activeRoom || !data.song) return;
        activeRoom.song = String(data.song).trim();
        broadcastLobbyState(activeRoom);
        break;
      }

      case "pick_instrument": {
        if (!activeRoom || !INST.includes(data.instrument)) return;

        const isTaken = Array.from(activeRoom.players.values()).some(
          (p) => p.id !== PID && p.instrument === data.instrument
        );

        if (!isTaken) {
          const player = activeRoom.players.get(PID);
          player.instrument = data.instrument;
          broadcastLobbyState(activeRoom);
        }
        break;
      }

      case "ready": {
        if (!activeRoom) return;

        const player = activeRoom.players.get(PID);
        player.ready = !player.ready;
        broadcastLobbyState(activeRoom);

        const allPlayersReady =
          activeRoom.players.size >= 1 &&
          Array.from(activeRoom.players.values()).every((p) => p.ready);

        if (allPlayersReady && !activeRoom.started) {
          activeRoom.started = true;
          broadcastTR(activeRoom, {
            type: "start",
            song: activeRoom.song,
            startDelayMs: 3000,
          });
        }
        break;
      }

      case "note_event": {
        if (!activeRoom) return;

        const player = activeRoom.players.get(PID);
        player.score = data.score;

        broadcastTR(
          activeRoom,
          {
            type: "peer_note",
            playerId: PID,
            instrument: player.instrument,
            lane: data.lane,
            hit: data.hit,
            score: data.score,
          },
          ws
        );
        break;
      }
    }
  });

  ws.on("close", () => {
    if (!activeRoom) return;

    activeRoom.players.delete(PID);

    if (activeRoom.players.size === 0) {
      mrooms.delete(activeRoom.code);
    } else {
      broadcastLobbyState(activeRoom);
    }
  });
});

server.listen(PORT, () => {
  console.log(`Server listening on http://localhost:${PORT}`);
});
