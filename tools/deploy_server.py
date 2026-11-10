#!/usr/bin/env python3
"""Build locally, publish to Tencent, and update an existing BuffSolo server."""
import argparse
from datetime import datetime
import importlib.util
import json
import os
from pathlib import Path
import re
import secrets
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
REGISTRY = "ccr.ccs.tencentyun.com/likeshop/boff-solo"
REMOTE_ROOT = "/opt/buffsolo"
ERRORS = re.compile(r"SCRIPT ERROR|Parse Error|ERROR:")
READY = "BUFFSOLO_DEPLOY_AWAITING_CHECK"
DONE = "BUFFSOLO_DEPLOY_COMMITTED"


def stop_process_group(process):
    """A timed-out Docker CLI must not leave Buildx/credential helpers behind."""
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except ProcessLookupError:
        pass
    try:
        process.wait(timeout=3)
    except subprocess.TimeoutExpired:
        pass
    try:
        os.killpg(process.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass
    process.wait(timeout=5)


def run(command, *, capture=False, check=True, timeout=None, **kwargs):
    print("+ " + shlex.join(map(str, command)), flush=True)
    with subprocess.Popen(command, text=True, start_new_session=True,
                          stdout=subprocess.PIPE if capture else None,
                          stderr=subprocess.STDOUT if capture else None, **kwargs) as process:
        try:
            output, _ = process.communicate(timeout=timeout)
        except (subprocess.TimeoutExpired, KeyboardInterrupt):
            stop_process_group(process)
            raise
        result = subprocess.CompletedProcess(command, process.returncode, output)
        if check:
            result.check_returncode()
        return result


def validate(host, tag, url):
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.@-]*", host):
        raise ValueError("SSH 主机名或别名无效。")
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]{0,127}", tag):
        raise ValueError("镜像版本只能使用字母、数字、下划线、点和短横线，最多 128 位。")
    parsed = urlsplit(url)
    if (parsed.scheme not in ("ws", "wss") or not parsed.hostname
            or parsed.username or parsed.password or parsed.fragment
            or any(char.isspace() for char in url)):
        raise ValueError("公网验收地址必须是无账号密码的 ws:// 或 wss:// 地址。")


def freeze_source(root, stage):
    """Do not include engine caches, export credentials, or external symlinks."""
    def ignored(directory, names):
        return [name for name in names if name in {
            ".godot", ".git", "__pycache__", ".DS_Store", "export_credentials.cfg",
        } or name.endswith((".log", ".pyc"))]

    for name in ("godot", "server"):
        source = root / name
        if source.is_symlink():
            raise RuntimeError(f"源码目录不能是软链接：{source}")
        for directory, folders, files in os.walk(source):
            excluded = set(ignored(directory, folders + files))
            folders[:] = [item for item in folders if item not in excluded]
            for item in folders + [item for item in files if item not in excluded]:
                if (Path(directory) / item).is_symlink():
                    raise RuntimeError(f"源码包含软链接，未打包：{Path(directory) / item}")
        shutil.copytree(source, stage / name, ignore=ignored)


def verify_output(output, expected):
    if ERRORS.search(output) or expected not in output:
        raise RuntimeError("Godot 校验失败；未推送或更新服务器。\n" + output[-12000:])


def build_and_push(stage, image):
    # A reused tag could overwrite a release. Only an explicit registry 404 is
    # accepted; authentication/network failures must not be treated as absence.
    probe = run(["docker", "buildx", "imagetools", "inspect", image],
                capture=True, check=False, timeout=90)
    if probe.returncode == 0:
        raise RuntimeError(f"镜像版本已存在，换一个 --tag：{image}")
    missing = re.search(r"manifest unknown|no such manifest", probe.stdout, re.I)
    missing = missing or re.search(re.escape(image) + r": not found", probe.stdout)
    if not missing:
        raise RuntimeError("无法确认镜像版本是否存在；请检查网络及腾讯仓库登录。\n" + probe.stdout[-3000:])
    run(["docker", "buildx", "build", "--platform", "linux/amd64", "--load",
         "--progress", "plain", "-f", str(stage / "server/Dockerfile"),
         "-t", image, str(stage)], timeout=2400)
    checked = run(["docker", "run", "--rm", "--platform", "linux/amd64",
                   "--entrypoint", "/usr/local/bin/godot", image,
                   "--headless", "--path", "/opt/buffsolo/godot", "--script",
                   "res://tests/pvp_combat_test.gd"], capture=True, timeout=240)
    print(checked.stdout, end="", flush=True)
    verify_output(checked.stdout, "PVP_COMBAT_TEST:")
    if not re.search(r"PVP_COMBAT_TEST: \d+ checks, 0 failures", checked.stdout):
        raise RuntimeError("PvP 规则检查未通过，未推送。")
    run(["docker", "push", image], timeout=1800)
    inspected = run(["docker", "image", "inspect", image,
                     "--format", "{{json .RepoDigests}}"], capture=True, timeout=30)
    digests = json.loads(inspected.stdout)
    digest = next((value for value in digests if value.startswith(REGISTRY + "@sha256:")), None)
    if not digest:
        raise RuntimeError("推送后未取得镜像 digest；未更新服务器。")
    return digest


def ssh_command(host, script):
    return ["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=10",
            "-o", "ServerAliveInterval=15", "-o", "ServerAliveCountMax=3",
            "--", host, "bash -c " + shlex.quote(script)]


def transaction_script(tag, image, digest):
    # The SSH stdin is reserved for a single commit/abort decision. flock is
    # held through the public smoke check. EOF, timeout, and failures roll back.
    header = "\n".join(f"{key}={shlex.quote(value)}" for key, value in {
        "root": REMOTE_ROOT, "tag": tag, "image": image, "digest": digest,
        "registry": REGISTRY,
    }.items())
    return header + r'''
set -eu
umask 077
fail() { printf '%s\n' "$*" >&2; exit 1; }
command -v flock >/dev/null
command -v ss >/dev/null
command -v timeout >/dev/null
docker_binary=$(command -v docker)
docker() { timeout -k 10 60 "$docker_binary" "$@"; }
docker compose version >/dev/null
exec 9>"$root/.deploy.lock"
flock -n 9 || fail '另一个部署正在进行，未更新。'
old=$(readlink -f "$root/current")
case "$old" in "$root"/releases/*) ;; *) fail 'current 未指向受管理的发布目录。';; esac
test -f "$old/compose.yml" || fail '找不到旧版本 Compose。'
new="$root/releases/$tag"
test ! -e "$new" || fail '发布目录已存在，换一个版本号。'
project_ids=$(docker compose -p buffsolo -f "$old/compose.yml" ps -q buffsolo)
test -n "$project_ids" || fail '现有 buffsolo 服务未运行，未自动替换。'
test "$(printf '%s\n' "$project_ids" | wc -l)" -eq 1 || fail '运行实例数量异常。'
test "$(docker inspect --format '{{.State.Running}}' "$project_ids")" = true || fail '现有服务未运行。'
old_image=$(docker inspect --format '{{.Config.Image}}' "$project_ids")
old_image_id=$(docker inspect --format '{{.Image}}' "$project_ids")
case "$old_image" in "$registry":*|"$registry"@sha256:*) ;; *) fail '现有镜像不属于 BuffSolo 腾讯仓库。';; esac
test "$image" != "$old_image" || fail '新版本不能复用当前运行的镜像标签。'
declared=$(docker compose -p buffsolo -f "$old/compose.yml" config --images)
test "$old_image" = "$declared" || fail 'current 的镜像与运行实例不一致。'
test "$(docker inspect --format '{{index .Config.Labels "com.docker.compose.project"}}' "$project_ids")" = buffsolo || fail '容器项目不符。'
test "$(docker inspect --format '{{index .Config.Labels "com.docker.compose.service"}}' "$project_ids")" = buffsolo || fail '容器服务不符。'
running_config=$(docker inspect --format '{{index .Config.Labels "com.docker.compose.project.config_files"}}' "$project_ids")
test "$(readlink -f "$running_config")" = "$old/compose.yml" || fail '运行容器使用的发布路径与 current 不一致。'
idle() {
    connections=$(timeout -k 10 15 ss -H -tn state established '( sport = :9080 or dport = :9080 )')
    test -z "$connections" || fail '检测到 9080 活跃连接，请在无人对战时部署。'
}
idle
mkdir "$new"
docker compose -p buffsolo -f "$old/compose.yml" config > "$new/previous-compose.yml"
if grep -Eq '^[[:space:]]*build:' "$new/previous-compose.yml"; then
    fail '现有配置含 build，拒绝在远端构建。'
fi
awk -v image="$image" '
    /^[[:space:]]*image:/ {sub(/image:.*/, "image: " image); count++}
    {print}
    END {if (count != 1) exit 1}
' "$new/previous-compose.yml" > "$new/compose.yml"
docker compose -p buffsolo -f "$new/compose.yml" config --quiet
timeout -k 10 900 docker pull "$digest"
docker tag "$digest" "$image"
expected_id=$(docker image inspect --format '{{.Id}}' "$digest")
idle
activated=0
committed=0
wait_ready() {
    local checking="$1" log_path="$2"
    local deadline=$((SECONDS + 45))
    while [ "$SECONDS" -lt "$deadline" ]; do
        test "$(timeout -k 2 5 "$docker_binary" inspect --format '{{.State.Running}}' "$checking")" = true || return 1
        timeout -k 2 5 "$docker_binary" logs "$checking" > "$log_path" 2>&1 || return 1
        if grep -Eq 'SCRIPT ERROR|Parse Error|ERROR:' "$log_path"; then
            cat "$log_path" >&2
            return 1
        fi
        if grep -q BUFFSOLO_SERVER_READY "$log_path"; then return 0; fi
        sleep 1
    done
    return 1
}
cleanup() {
    status=$?
    trap - EXIT
    # Finish recovery even if SSH disappears or the operator interrupts again.
    trap '' HUP INT TERM PIPE
    set +e
    if [ "$activated" = 1 ] && [ "$committed" != 1 ]; then
        {
        printf '%s\n' '验收未完成，恢复旧版本…' >&2
        if timeout -k 10 90 docker compose -p buffsolo -f "$old/compose.yml" up -d --no-build --pull never buffsolo; then
            restored=$(docker compose -p buffsolo -f "$old/compose.yml" ps -q buffsolo)
            if test -n "$restored" && test "$(docker inspect --format '{{.Image}}' "$restored")" = "$old_image_id" \
                && wait_ready "$restored" "$new/rollback.log" \
                && ln -s "$old" "$root/.rollback-$tag" && mv -Tf "$root/.rollback-$tag" "$root/current"; then
                printf '%s\n' 'BUFFSOLO_DEPLOY_ROLLED_BACK' >&2
            else
                printf '%s\n' '回退容器未通过就绪检查，或 current 链接恢复失败，请人工检查。' >&2
                status=1
            fi
        else
            printf '%s\n' '自动回退失败，请人工检查旧版 Compose。' >&2
            status=1
        fi
        } > "$new/recovery.log" 2>&1
        cat "$new/recovery.log" >&2 || true
    fi
    rm -f "$root/.current-$tag" "$root/.rollback-$tag"
    exit "$status"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
trap '' PIPE
activated=1
timeout -k 10 90 docker compose -p buffsolo -f "$new/compose.yml" up -d --no-build --pull never buffsolo
container=$(docker compose -p buffsolo -f "$new/compose.yml" ps -q buffsolo)
test -n "$container" || fail '新服务容器不存在。'
test "$container" != "$project_ids" || fail '容器未替换，拒绝使用旧启动日志验收。'
test "$(docker inspect --format '{{.Image}}' "$container")" = "$expected_id" || fail '运行镜像 digest 不一致。'
wait_ready "$container" "$new/startup.log" || fail '新服务未通过启动检查。'
printf '%s\n' 'BUFFSOLO_DEPLOY_AWAITING_CHECK'
decision=''
IFS= read -r -t 120 decision || fail '未收到验收结果，回退。'
test "$decision" = commit || fail '公网验收失败，回退。'
test "$(docker inspect --format '{{.State.Running}}' "$container")" = true || fail '验收后服务已退出。'
test "$(docker inspect --format '{{.RestartCount}}' "$container")" = 0 || fail '新服务发生异常重启。'
docker logs "$container" > "$new/startup.log" 2>&1
if grep -Eq 'SCRIPT ERROR|Parse Error|ERROR:' "$new/startup.log"; then fail '验收日志包含错误。'; fi
printf 'image=%s\ndigest=%s\nprevious=%s\npublic_smoke=passed\n' "$image" "$digest" "$old" > "$new/deployment.txt"
ln -s "$new" "$root/.current-$tag"
mv -Tf "$root/.current-$tag" "$root/current"
committed=1
printf '%s\n' 'BUFFSOLO_DEPLOY_COMMITTED'
'''


def activate(host, tag, image, digest, url, smoke_path):
    process = subprocess.Popen(ssh_command(host, transaction_script(tag, image, digest)),
                               text=True, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                               stderr=subprocess.STDOUT, bufsize=1)
    committed = False
    smoke_error = None
    try:
        for line in process.stdout:
            print(line, end="", flush=True)
            if line.strip() == READY:
                try:
                    run([sys.executable, str(smoke_path), "--url", url], timeout=90)
                    process.stdin.write("commit\n")
                except (OSError, RuntimeError, subprocess.SubprocessError) as error:
                    smoke_error = error
                    process.stdin.write("abort\n")
                process.stdin.flush()
                process.stdin.close()
            elif line.strip() == DONE:
                committed = True
        code = process.wait(timeout=60)
        if code or not committed or smoke_error:
            raise RuntimeError("更新失败；请查看上方回退结果。" +
                               (f" 公网验收错误：{smoke_error}" if smoke_error else ""))
    finally:
        if not process.stdin.closed:
            process.stdin.close()  # EOF makes the remote transaction roll back.
        if process.poll() is None:
            try:
                # Drain output so rollback cannot block on a full pipe. Allow
                # the pending pull (900s), replacement, and recovery to finish.
                process.stdin = None
                remaining, _ = process.communicate(timeout=1320)
                if remaining:
                    print(remaining, end="", flush=True)
            except subprocess.TimeoutExpired:
                process.terminate()
                process.wait(timeout=10)
        process.stdout.close()


def main(argv=None):
    parser = argparse.ArgumentParser(description="本地构建并经腾讯云仓库一键更新已有 zcm 服务")
    parser.add_argument("--host", default="zcm", help="已配置的 SSH 别名，默认 zcm")
    parser.add_argument("--url", default="wss://assert6.com/pvp", help="更新后的公网 WebSocket 验收地址")
    parser.add_argument("--tag", default=datetime.now(ZoneInfo("Asia/Shanghai")).strftime("%Y%m%d-%H%M%S-") + secrets.token_hex(3),
                        help="新镜像版本，默认北京时间加随机后缀；禁止复用旧版本")
    parser.add_argument("--dry-run", action="store_true", help="只展示部署计划，不连接服务器、不构建、不上传")
    args = parser.parse_args(argv)
    validate(args.host, args.tag, args.url)
    image = REGISTRY + ":" + args.tag
    print(f"目标：{args.host}；镜像：{image}；验收：{args.url}", flush=True)
    if args.dry_run:
        print("计划：冻结 godot/ 与 server/ → 本地 Linux AMD64 构建及 PvP 测试 → 推送腾讯仓库 → "
              "远端空闲检查及拉取 → 启动并公网验收 → 切换 current；失败回退。\n"
              "干跑完成：未连接服务器、未构建、未上传。")
        return
    for program in ("docker", "ssh"):
        if not shutil.which(program):
            raise RuntimeError(f"缺少 {program}。")
    if importlib.util.find_spec("websockets") is None:
        raise RuntimeError("本机缺少验收依赖，请先运行 python3 -m pip install websockets。")
    run(["docker", "version", "--format", "{{.Server.Version}}"], timeout=30)
    with tempfile.TemporaryDirectory(prefix="buffsolo-server-release-") as temporary:
        stage = Path(temporary)
        freeze_source(ROOT, stage)
        digest = build_and_push(stage, image)
        activate(args.host, args.tag, image, digest, args.url, stage / "server/smoke_remote.py")
    print(f"部署完成：{args.url}\n版本：{args.tag}\n镜像：{digest}", flush=True)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\n部署已中断；若已启动替换，SSH 事务会恢复旧版本，请核对上方回退结果。", file=sys.stderr)
        sys.exit(130)
    except (RuntimeError, OSError, ValueError, subprocess.SubprocessError) as error:
        if isinstance(error, subprocess.CalledProcessError) and error.stdout:
            print(error.stdout[-12000:], file=sys.stderr)
        print(f"Server 部署失败：{error}", file=sys.stderr)
        print("仓库鉴权失败时，请分别在本机和 SSH 服务器上执行 docker login ccr.ccs.tencentyun.com --username=767036228。", file=sys.stderr)
        sys.exit(1)
