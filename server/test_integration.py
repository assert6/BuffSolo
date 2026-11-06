#!/usr/bin/env python3
"""Exercise the real headless server over WebSockets; no test-only game commands."""

import argparse
import asyncio
import json
import math
from pathlib import Path
import socket
import subprocess
import tempfile
import time

try:
    import websockets
except ImportError as exc:
    raise SystemExit("Install the test dependency: python3 -m pip install websockets") from exc

from run import ROOT, godot_path


class Client:
    def __init__(self, socket):
        self.socket = socket
        self.messages = []
        self.changed = asyncio.Condition()
        self.reader = asyncio.create_task(self._read())

    @classmethod
    async def connect(cls, url):
        return cls(await websockets.connect(url, ping_interval=None, max_size=8 * 1024 * 1024))

    async def _read(self):
        try:
            async for data in self.socket:
                message = json.loads(data)
                assert message.get("v") == 1, message
                async with self.changed:
                    self.messages.append(message)
                    self.changed.notify_all()
        except websockets.ConnectionClosed:
            pass

    async def send(self, kind, **fields):
        await self.socket.send(json.dumps({"v": 1, "type": kind, **fields}))

    async def wait(self, kind, predicate=lambda message: True, *, after=0, timeout=5):
        async def find():
            async with self.changed:
                while True:
                    for message in self.messages[after:]:
                        if message.get("type") == kind and predicate(message):
                            return message
                    await self.changed.wait()
        try:
            return await asyncio.wait_for(find(), timeout)
        except TimeoutError as exc:
            raise AssertionError(f"No {kind} matching predicate; latest={self.messages[-2:]}") from exc

    async def close(self):
        await self.socket.close()
        await self.reader


def distance(left, right):
    return math.hypot(left[0] - right[0], left[1] - right[1])


async def exercise(url):
    clients = []
    checks = 0

    def check(condition, label):
        nonlocal checks
        assert condition, label
        checks += 1
        print(f"PASS {label}", flush=True)

    async def connect():
        client = await Client.connect(url)
        clients.append(client)
        return client

    async def error(client, expected, kind, **fields):
        mark = len(client.messages)
        await client.send(kind, **fields)
        message = await client.wait("error", after=mark)
        check(message["code"] == expected, f"reject {expected}")

    try:
        a, b, third = await connect(), await connect(), await connect()
        await error(third, "invalid_code", "join", code=1234)
        await error(third, "invalid_code", "join", code="１２３４")
        await error(third, "invalid_code", "join", code="123")
        await error(third, "invalid_profile", "join", code="1234", profession_id="boss")
        await error(third, "invalid_profile", "join", code="1234", loadout={"buff": "flash"})

        await a.send("join", code="0000", profession_id="warrior", loadout={"mobility": "flash"})
        await b.send("join", code="9876", profession_id="archer")
        check((await a.wait("waiting"))["code"] == "0000", "leading zero room number preserved")
        await b.wait("waiting")
        await asyncio.sleep(0.15)
        check(not any(m["type"] == "matched" for m in a.messages + b.messages), "different room numbers stay isolated")
        await b.send("cancel")
        await b.send("join", code="0000", profession_id="archer", loadout={"buff": "shield"})
        matched_a, matched_b = await a.wait("matched"), await b.wait("matched")
        check((matched_a["player_id"], matched_b["player_id"]) == (1, 2), "same room starts immediately with distinct player IDs")
        check(len(matched_a["resume_token"]) == 64 and matched_a["resume_token"] != matched_b["resume_token"], "independent random reconnect credentials")
        check(matched_a["profiles"][1]["profession_id"] == "archer", "server preserves valid profiles")
        await error(third, "room_full", "join", code="0000")
        await third.send("join", code="9876")
        await third.wait("waiting", lambda m: m["code"] == "9876")
        await third.send("leave")
        check(True, "cancelled waiting room can be reused")

        state_a, state_b = await a.wait("snapshot"), await b.wait("snapshot")
        check(len(state_a["state"]["players"]) == 2, "snapshot contains both authoritative players")
        start_a = state_a["state"]["hero_position"]
        start_b = state_b["state"]["hero_position"]
        marker = len(a.messages)
        # Extra claimed identity and time are ignored; identity comes from the socket.
        await a.send("input", seq=1, move=[1, 0], attack=False, aiming=True,
                     player_id=2, delta=10000, position=[999, 999])
        moved = await a.wait("snapshot", lambda m: m["ack"] >= 1 and
                             distance(m["state"]["hero_position"], start_a) > 0.3, after=marker)
        check(0.3 < distance(moved["state"]["hero_position"], start_a) < 3,
              "server advances legal movement without accepting position or delta")
        await b.wait("snapshot", lambda m: m["state"]["server_tick"] >= moved["state"]["server_tick"])
        latest_b = [m for m in b.messages if m["type"] == "snapshot"][-1]
        check(latest_b["ack"] == 0 and
              distance(latest_b["state"]["players"][1]["velocity"], [0, 0]) < 0.001,
              "forged player_id cannot move opponent")
        await asyncio.sleep(0.6)
        stopped = [m for m in a.messages if m["type"] == "snapshot"][-1]
        await asyncio.sleep(0.25)
        stopped_later = [m for m in a.messages if m["type"] == "snapshot"][-1]
        check(distance(stopped["state"]["hero_position"], stopped_later["state"]["hero_position"]) < 0.05,
              "stale input stops movement automatically")

        await error(a, "invalid_input", "input", seq=2, move=[99999, 0], attack=False)
        await error(a, "invalid_input", "input", seq=2, move=[0, 0], attack="true")
        before_cast_a, before_cast_b = len(a.messages), len(b.messages)
        await a.send("cast", seq=2, slot="buff", direction=[1, 0])
        cast_state = await a.wait("snapshot", lambda m: m["ack"] >= 2 and
                                  m["state"]["skill_info"]["buff"]["cooldown"] > 0, after=before_cast_a)
        other_cast = await b.wait("snapshot", lambda m: m["state"]["server_tick"] == cast_state["state"]["server_tick"], after=before_cast_b)
        check(bool(cast_state["events"]) and cast_state["events"] == other_cast["events"],
              "one authoritative event batch reaches both players")
        check(other_cast["state"]["skill_info"]["buff"]["cooldown"] == 0, "one player's cast does not consume opponent cooldown")
        await error(a, "invalid_sequence", "cast", seq=2, slot="buff", direction=[1, 0])
        await error(a, "invalid_cast", "cast", seq=3, slot="ultimate", direction=[1, 0])
        await a.send("choose_card", seq=3, card_id="not_a_card", draft_id=-1)
        await a.wait("snapshot", lambda m: m["ack"] >= 3)
        check(True, "invalid draft choice cannot crash authoritative room")

        disconnected_marker = len(b.messages)
        await a.close()
        disconnected = await b.wait("snapshot", lambda m: not m["state"]["connections"][0]["connected"], after=disconnected_marker)
        restored = await connect()
        await error(restored, "invalid_resume", "resume", token="0" * 64)
        await restored.send("resume", token=matched_a["resume_token"])
        resumed = await restored.wait("matched")
        check(resumed["resumed"] and resumed["player_id"] == 1 and resumed["last_seq"] == 3,
              "reconnect restores player identity and input sequence")
        recovered = await restored.wait("snapshot")
        check(recovered["state"]["server_tick"] >= disconnected["state"]["server_tick"],
              "reconnect receives current world without resetting match")
        await restored.send("input", seq=4, move=[0, 0], attack=False, aiming=False)
        await restored.wait("snapshot", lambda m: m["ack"] == 4)
        check(True, "reconnected player can submit fresh input")

        mobility_marker = len(restored.messages)
        before_mobility = [m for m in restored.messages if m["type"] == "snapshot"][-1]
        await restored.send("cast", seq=5, slot="mobility", direction=[0, 1])
        teleported = await restored.wait("snapshot", lambda m: m["ack"] >= 5 and
                                        m["state"]["skill_info"]["mobility"]["cooldown"] > 0,
                                        after=mobility_marker)
        check(distance(teleported["state"]["hero_position"], before_mobility["state"]["hero_position"]) > 2,
              "mobility skill changes authoritative position and starts cooldown")

        finish_marker = len(b.messages)
        await restored.send("leave")
        finished = await b.wait("snapshot", lambda m: m["state"]["winner_id"] == 2, after=finish_marker)
        check(finished["state"]["result"] == "leave", "active leave awards opponent the match")
        await b.send("leave")
        # A ping is an ordering barrier on the surviving connection.
        pong_mark = len(b.messages)
        await b.send("ping")
        await b.wait("pong", after=pong_mark)
        reuse_marker = len(third.messages)
        await third.send("join", code="0000")
        await third.wait("waiting", after=reuse_marker)
        check(True, "room number released after both players leave")
        await third.send("leave")

        c, d = await connect(), await connect()
        await c.send("join", code="1357")
        await c.wait("waiting")
        await d.send("join", code="1357")
        c_match = await c.wait("matched")
        await d.wait("matched")
        await c.close()
        timed_out = await d.wait("snapshot", lambda m: m["state"]["winner_id"] == 2, timeout=6)
        check(timed_out["state"]["result"] == "disconnect_timeout", "disconnect deadline produces authoritative forfeit")
        late = await connect()
        await error(late, "invalid_resume", "resume", token=c_match["resume_token"])
        await d.send("leave")

        malformed = await connect()
        await malformed.socket.send("not-json")
        check((await malformed.wait("error"))["code"] == "invalid_json", "invalid JSON rejected without killing service")
        ping_marker = len(malformed.messages)
        await malformed.send("ping", time=123456789)
        pong = await malformed.wait("pong", after=ping_marker)
        check(pong["time"] == 123456789, "pong echoes client timestamp for RTT")
        check(True, "service remains responsive after invalid messages")
        await malformed.socket.send("x" * 5000)
        await asyncio.wait_for(malformed.socket.wait_closed(), 3)
        check(malformed.socket.close_code == 1008, "oversized packet disconnects sender")

        flood = await connect()
        try:
            for _ in range(180):
                await flood.send("ping")
        except websockets.ConnectionClosed:
            pass
        await asyncio.wait_for(flood.socket.wait_closed(), 3)
        check(flood.socket.close_code == 1008, "message flood disconnects sender")
        print(f"Server integration: {checks} checks passed", flush=True)
        return checks
    finally:
        await asyncio.gather(*(client.close() for client in clients), return_exceptions=True)


async def run_test(executable):
    edge = await asyncio.create_subprocess_exec(
        executable, "--headless", "--path", str(ROOT / "godot"),
        "--script", str(ROOT / "server/test_input_edges.gd"), cwd=ROOT,
        stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.STDOUT)
    try:
        output, _ = await asyncio.wait_for(edge.communicate(), 20)
    except BaseException:
        edge.kill()
        await edge.wait()
        raise
    edge_log = output.decode()
    print(edge_log, flush=True)
    assert edge.returncode == 0 and "SCRIPT ERROR" not in edge_log and "ERROR:" not in edge_log, edge_log
    with socket.socket() as reservation:
        reservation.bind(("127.0.0.1", 0))
        port = reservation.getsockname()[1]
    with tempfile.TemporaryDirectory(prefix="buffsolo-server-test-") as temporary:
        log_path = Path(temporary) / "server.log"
        with log_path.open("w+") as log:
            command = [executable, "--headless", "--path", str(ROOT / "godot"),
                       "--script", str(ROOT / "server/main.gd"), "--",
                       "--bind=127.0.0.1", f"--port={port}", "--reconnect-seconds=1.0"]
            process = subprocess.Popen(command, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT)
            try:
                deadline = time.monotonic() + 30
                while time.monotonic() < deadline:
                    if process.poll() is not None:
                        raise AssertionError("Server exited during startup")
                    if "BUFFSOLO_SERVER_READY" in log_path.read_text():
                        break
                    await asyncio.sleep(0.05)
                else:
                    raise AssertionError("Server startup timeout")
                await exercise(f"ws://127.0.0.1:{port}")
                native = await asyncio.create_subprocess_exec(
                    executable, "--headless", "--path", str(ROOT / "godot"),
                    "--script", str(ROOT / "server/test_godot_close.gd"), "--",
                    f"--url=ws://127.0.0.1:{port}", cwd=ROOT,
                    stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.STDOUT)
                try:
                    output, _ = await asyncio.wait_for(native.communicate(), 20)
                except BaseException:
                    native.kill()
                    await native.wait()
                    raise
                native_log = output.decode()
                print(native_log, flush=True)
                assert native.returncode == 0 and "SCRIPT ERROR" not in native_log and "ERROR:" not in native_log, native_log
                log_text = log_path.read_text()
                assert "SCRIPT ERROR" not in log_text, log_text
                assert "ERROR:" not in log_text, log_text
            except BaseException:
                print(log_path.read_text(), flush=True)
                raise
            finally:
                process.terminate()
                try:
                    process.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait(timeout=5)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot")
    arguments = parser.parse_args()
    asyncio.run(run_test(godot_path(arguments.godot)))
