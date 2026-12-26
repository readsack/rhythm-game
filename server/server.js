// i hate javascript

const http = require("http");
const fs = require("fs");
const path = require("path");
const WebSocket = require("ws");

// settings mainly ig. change MIN_PLAYERS 2 later. i might add more players'instruments in the future tho maybe possibly
const PORT = process.env.PORT || 3069;
const INDEX = path.join(__dirname, "index");
const INST = ["drums", "bass", "synth"];
const MIN_PLAYERS = 1;

//only the instruments a song actually has charts for (change if add moar song)
const SONG_INST = {
  megalovania: ["synth", "drums", "bass"],
  sugarcrash: ["synth", "drums"],
  idol: ["synth", "drums"],
  buzz: ["bass", "drums"],
  rickroll: ["synth", "drums"],
};

// every room thats open rn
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

// serves files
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
  const alph = "ABCDEFGHJKLMNPQRSTUVWXYZ"; // i refuse to be jebaited again so no I or O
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

function songInst(room) {
  return SONG_INST[room.song] || INST;
}

// missing/alr taken check
function fixInstruments(room) {
  const allowed = songInst(room);
  const taken = new Set();
  for (const p of room.players.values()) {
    if (allowed.includes(p.instrument) && !taken.has(p.instrument)) {
      taken.add(p.instrument);
    } else {
      p.instrument = null;
    }
  }
  for (const p of room.players.values()) {
    if (p.instrument === null) {
      p.instrument = allowed.find((i) => !taken.has(i)) || allowed[0];
      taken.add(p.instrument);
    }
  }
}

// let the people know
function broadcastLobbyState(room) {
  // debug console.log("[srv] room", room.code, room.song, [...room.players.values()].map((p) => p.instrument + ":" + p.ready));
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
    instruments: songInst(room),
    players: pubPlayers,
  });
}


wss.on("connection", (ws) => {
  const PID = Math.random().toString(36).slice(2, 7);
  let activeRoom = null;

  ws.on("error", () => {});

  ws.on("message", (rawMessage) => {
    // debug console.log("[srv]", PID, "->", String(rawMessage));
    let data;
    try {
      data = JSON.parse(rawMessage);
    } catch {
      return;
    }

    switch (data.type) {
      // new room
      case "create": {
        if (activeRoom) return;
        const code = generateRCode();
        activeRoom = {
          code,
          song: String(data.song || "megalovania"),
          players: new Map(),
          started: false,
        };

        mrooms.set(code, activeRoom);
        activeRoom.players.set(PID, {
          id: PID,
          ws,
          instrument: null,
          ready: false,
          finished: false,
          score: 0,
        });
        fixInstruments(activeRoom);
        sendJSON(ws, { type: "joined", playerId: PID, code });
        broadcastLobbyState(activeRoom);
        break;
      }

      // again max is two for now i might possibly maybe perhappenchance change that again
      case "join": {
        if (activeRoom) return;
        const code = String(data.code || "").toUpperCase().trim();
        const room = mrooms.get(code);

        if (!room) {
          return sendJSON(ws, { type: "error", msg: "Room not found." });
        }
        if (room.players.size >= 2) {
          return sendJSON(ws, { type: "error", msg: "Room is full (max 2 players)." });
        }
        if (room.started) {
          return sendJSON(ws, { type: "error", msg: "Game already started." });
        }

        activeRoom = room;
        room.players.set(PID, {
          id: PID,
          ws,
          instrument: null,
          ready: false,
          finished: false,
          score: 0,
        });
        fixInstruments(room);

        sendJSON(ws, { type: "joined", playerId: PID, code });
        broadcastLobbyState(activeRoom);
        break;
      }

      // SWITCH
      case "pick_song": {
        if (!activeRoom || !data.song || activeRoom.started) return;
        activeRoom.song = String(data.song).trim();
        fixInstruments(activeRoom);
        broadcastLobbyState(activeRoom);
        break;
      }

      // 重複なし (japanese for "no duplicates" or something along those lines)
      case "pick_instrument": {
        if (!activeRoom || activeRoom.started) return;
        if (!songInst(activeRoom).includes(data.instrument)) return;

        const isTaken = Array.from(activeRoom.players.values()).some(
          (p) => p.id !== PID && p.instrument === data.instrument
        );

        if (!isTaken) {
          const player = activeRoom.players.get(PID);
          if (!player) return;
          player.instrument = data.instrument;
          broadcastLobbyState(activeRoom);
        }
        break;
      }

      case "ready": {
        if (!activeRoom || activeRoom.started) return;

        const player = activeRoom.players.get(PID);
        if (!player) return;
        player.ready = !player.ready;
        broadcastLobbyState(activeRoom);

        const allPlayersReady =
          activeRoom.players.size >= MIN_PLAYERS &&
          Array.from(activeRoom.players.values()).every((p) => p.ready);

        if (allPlayersReady) {
          activeRoom.started = true;
          for (const p of activeRoom.players.values()) {
            p.score = 0;
            p.finished = false;
          }
          broadcastTR(activeRoom, {
            type: "start",
            song: activeRoom.song,
            startDelayMs: 3000,
          });
        }
        break;
      }

      // pass ur hit/miss to the other guy
      case "note_event": {
        if (!activeRoom) return;

        const player = activeRoom.players.get(PID);
        if (!player) return;
        player.score = Number(data.score) || 0;

        broadcastTR(
          activeRoom,
          {
            type: "peer_note",
            playerId: PID,
            instrument: player.instrument,
            lane: data.lane,
            hit: data.hit,
            score: player.score,
          },
          ws
        );
        break;
      }

      case "finish": {
        if (!activeRoom) return;
        const player = activeRoom.players.get(PID);
        if (!player) return;
        player.finished = true;

        const allDone = Array.from(activeRoom.players.values()).every((p) => p.finished);
        if (allDone) {
          activeRoom.started = false;
          for (const p of activeRoom.players.values()) {
            p.ready = false;
            p.finished = false;
          }
          broadcastLobbyState(activeRoom);
        }
        break;
      }
    }
  });

    // treating empty rooms/if someone leaves
  ws.on("close", () => {
    if (!activeRoom) return;

    activeRoom.players.delete(PID);

    if (activeRoom.players.size === 0) {
      mrooms.delete(activeRoom.code);
    } else {
      activeRoom.started = false;
      for (const p of activeRoom.players.values()) {
        p.ready = false;
        p.finished = false;
      }
      broadcastLobbyState(activeRoom);
    }
  });
});

server.listen(PORT, () => {
  console.log(`Server listening on http://localhost:${PORT}`);
});
