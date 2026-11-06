#!/usr/bin/env python3
"""Smoke-test a new deployment or maintenance server using the production protocol.

Requires Python 3.10+ and websockets. Run before admitting real players: join has
no room-availability probe and immediately matches an existing waiting player.
Example: python3 server/smoke_remote.py --url wss://example.com/pvp --code 8462
"""

import argparse
import asyncio
import json
import math
import secrets
import time
from urllib.parse import urlsplit

try:
    import websockets
except ImportError as exc:
    raise SystemExit("Test dependency missing: python3 -m pip install websockets") from exc


class Client:
    def __init__(self, socket):
        self.socket = socket
        self.messages = []
        self.changed = asyncio.Condition()
        self.reader = asyncio.create_task(self._read())

    @classmethod
    async def connect(cls, url):
        socket = await websockets.connect(url, open_timeout=5, close_timeout=1,
                                          ping_interval=None, max_size=8 * 1024 * 1024)
        return cls(socket)

    async def _read(self):
        try:
            async for data in self.socket:
                message = json.loads(data)
                if not isinstance(message, dict) or message.get("v") != 1:
                    raise AssertionError("Server returned an invalid protocol message")
                async with self.changed:
                    self.messages.append(message)
                    self.changed.notify_all()
        except websockets.ConnectionClosed:
            pass

    async def send(self, kind, **fields):
        await self.socket.send(json.dumps({"v": 1, "type": kind, **fields}))

    async def wait(self, kind, predicate=lambda message: True, *, after=0, timeout=5):
        async def receive():
            async with self.changed:
                while True:
                    for message in self.messages[after:]:
                        if message["type"] == "error":
                            raise AssertionError(f"Server rejected request: {message.get('code', 'error')}")
                        if (kind is None or message["type"] == kind) and predicate(message):
                            return message
                    await self.changed.wait()
        try:
            return await asyncio.wait_for(receive(), timeout)
        except TimeoutError as exc:
            raise AssertionError(f"Timed out waiting for {kind or 'server reply'}") from exc

    async def close(self):
        await self.socket.close()
        await self.reader


async def smoke(url, code):
    clients = []
    # Only connections whose ownership was established may send leave in cleanup.
    owned = []
    started = time.monotonic()
    checks = 0

    def check(condition, label):
        nonlocal checks
        if not condition:
            raise AssertionError(label)
        checks += 1
        print(f"PASS {label}", flush=True)

    async def connect():
        client = await Client.connect(url)
        clients.append(client)
        return client

    try:
        print(f"Maintenance smoke test: room {code}", flush=True)
        a = await connect()
        stamp = time.monotonic_ns() // 1_000_000
        await a.send("ping", time=stamp)
        pong = await a.wait("pong")
        check(pong.get("time") == stamp, "WebSocket application ping and timestamp echo")

        mark = len(a.messages)
        await a.send("join", code=code, profession_id="warrior", loadout={"buff": "rage"})
        first = await a.wait(None, lambda m: m["type"] in ("waiting", "matched"), after=mark)
        if first["type"] != "waiting":
            raise AssertionError("Room was already occupied. Stop: only run this on a new/maintenance server with no real players; no retry was attempted.")
        owned.append(a)
        check(first.get("code") == code, "first player owns a waiting room")

        b = await connect()
        await b.send("join", code=code, profession_id="archer")
        matched_a, matched_b = await asyncio.gather(a.wait("matched"), b.wait("matched"))
        owned.append(b)
        check(matched_a["player_id"] == 1 and matched_b["player_id"] == 2, "two clients match immediately with different player IDs")
        state_a, state_b = await asyncio.gather(a.wait("snapshot"), b.wait("snapshot"))
        check(len(state_a["state"]["players"]) == 2 and len(state_b["state"]["players"]) == 2,
              "both clients receive authoritative two-player state")

        start_position = state_a["state"]["hero_position"]
        mark = len(a.messages)
        await a.send("input", seq=1, move=[0, 1], attack=False, aiming=True)
        moved = await a.wait("snapshot", lambda m: m["ack"] >= 1 and math.dist(m["state"]["hero_position"], start_position) > 0.25, after=mark)
        check(moved["state"]["server_tick"] > state_a["state"]["server_tick"], "server advances movement and simulation ticks")
        await a.send("input", seq=2, move=[0, 0], attack=False, aiming=False)
        await a.send("cast", seq=3, slot="buff", direction=[1, 0])
        await a.wait("snapshot", lambda m: m["ack"] >= 3 and m["state"]["skill_info"]["buff"]["cooldown"] > 0, after=mark)
        check(True, "server validates a buff cast and starts cooldown")

        mark_b = len(b.messages)
        await a.close()  # Normal disconnect, not an explicit leave; retain the 20s grace.
        disconnected = await b.wait("snapshot", lambda m: not m["state"]["connections"][0]["connected"], after=mark_b)
        check(disconnected["state"]["winner_id"] == 0, "ordinary disconnect does not immediately forfeit")
        resumed = await connect()
        await resumed.send("resume", token=matched_a["resume_token"])
        restored = await resumed.wait("matched")
        owned.append(resumed)
        check(restored["resumed"] and restored["player_id"] == 1 and restored["last_seq"] >= 3,
              "token reconnect restores identity and sequence within production grace period")
        next_seq = int(restored["last_seq"]) + 1
        await resumed.send("input", seq=next_seq, move=[0, 0], attack=False, aiming=False)
        await resumed.wait("snapshot", lambda m: m["ack"] >= next_seq and m["state"]["server_tick"] >= disconnected["state"]["server_tick"])
        check(True, "reconnected player continues the original match")

        mark_b = len(b.messages)
        await resumed.send("leave")
        result = await b.wait("snapshot", lambda m: m["state"]["winner_id"] != 0, after=mark_b)
        check(result["state"]["winner_id"] == 2 and result["state"]["result"] == "leave",
              "explicit leave settles opponent victory")
        mark_b = len(b.messages)
        await b.send("leave")
        await b.send("ping", time=stamp)
        await b.wait("pong", after=mark_b)  # Ordered barrier: both leave commands applied.

        mark = len(resumed.messages)
        await resumed.send("join", code=code)
        reuse = await resumed.wait(None, lambda m: m["type"] in ("waiting", "matched"), after=mark)
        check(reuse["type"] == "waiting", "finished room number is released for reuse")
        await resumed.send("leave")
        mark = len(resumed.messages)
        await resumed.send("ping", time=stamp)
        await resumed.wait("pong", after=mark)
        print(f"Remote smoke: {checks} checks passed in {time.monotonic() - started:.2f}s", flush=True)
        return checks
    finally:
        # Do not send gameplay or leave commands on a collision with an unknown room.
        for client in owned:
            try:
                await client.send("leave")
            except websockets.ConnectionClosed:
                pass
        await asyncio.gather(*(client.close() for client in clients), return_exceptions=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--url", required=True, help="ws:// or wss:// server endpoint")
    parser.add_argument("--code", help="reserved four-digit maintenance room; default random")
    args = parser.parse_args()
    parsed = urlsplit(args.url)
    if parsed.scheme not in ("ws", "wss") or not parsed.hostname:
        parser.error("--url must be a ws:// or wss:// endpoint")
    code = args.code if args.code is not None else f"{secrets.randbelow(10000):04d}"
    if len(code) != 4 or not code.isascii() or not code.isdigit():
        parser.error("--code must contain exactly four ASCII digits")
    try:
        asyncio.run(smoke(args.url, code))
    except (AssertionError, OSError, websockets.WebSocketException) as exc:
        raise SystemExit(f"Remote smoke failed: {exc}") from exc


if __name__ == "__main__":
    main()
