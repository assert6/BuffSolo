# Ubuntu / Debian 部署示例

使用 Docker 请看 [Docker 部署步骤](../DOCKER.md)。本页是直接安装引擎、使用 systemd 的备选方案。

适用于已装 systemd、Nginx，并且已有域名和可用 HTTPS 证书的 Linux 服务器。浏览器/App 连接 `wss://你的域名/pvp`，Nginx 转发到本机 Godot 服务的 `127.0.0.1:9080`。9080 不需要对公网开放。

这些是可调整的部署模板，**尚未在 Linux 服务器实际部署验证**。当前网络与战斗测试在本地 macOS Godot 环境完成。

## 1. 准备文件和 Linux 引擎

目标目录固定为：

```text
/usr/local/bin/godot        # 匹配服务器 CPU 架构的 Linux Godot 可执行文件
/opt/buffsolo/godot/        # 当前完整 Godot 工程，含 assets/data/scripts/project.godot
/opt/buffsolo/server/       # 本目录所在的完整 server 文件夹
/var/lib/buffsolo/          # 服务用户的 home / 运行数据目录
```

安装与项目匹配的 Linux Godot 标准版（需要编辑器的 `--editor --import` 能力），放在 `/usr/local/bin/godot` 并赋予执行权限。当前本地测试使用 Godot `4.7.2.stable.official.ed1daf0bf`；确认该版本的 Linux 构建与服务器 x86_64/ARM64 架构匹配。不要把 macOS `.app` 内的可执行文件上传到 Linux 使用，也不要直接换成发行版仓库中可能较旧的 Godot。

在服务器检查：

```sh
uname -m
/usr/local/bin/godot --version
```

上传**当前工作区**的 `godot/` 和 `server/`。本轮联机代码尚有未提交文件，直接 `git clone` 远端不能获得这些修改。当前服务仍依赖完整 Godot 工程，不能只上传 `server/` 或 Web 导出包；先保留完整资源，不自行删减 assets。

例如，在本地仓库根目录运行下面命令，把 `deploy@YOUR_SERVER` 替换为你的 SSH 账号和地址：

```sh
rsync -av --exclude='.godot/' --exclude='__pycache__/' --exclude='.DS_Store' godot server deploy@YOUR_SERVER:~/buffsolo-upload/
```

不上传本地 `.godot/` 导入缓存，下一步在 Linux 重新生成。以下服务器命令假设上传账号是 `deploy`、上传目录是 `/home/deploy/buffsolo-upload/`，请按实际路径替换。

## 2. 首次创建服务用户、导入工程

仅首次创建专用用户；若已有 `buffsolo` 用户，先核对其 home 和组，不重复执行 `useradd`：

```sh
sudo useradd --system --user-group --home-dir /var/lib/buffsolo --create-home --shell /usr/sbin/nologin buffsolo
sudo install -d -o buffsolo -g buffsolo /opt/buffsolo
sudo rsync -a --chown=buffsolo:buffsolo /home/deploy/buffsolo-upload/godot /home/deploy/buffsolo-upload/server /opt/buffsolo/
sudo -u buffsolo -H /usr/local/bin/godot --headless --path /opt/buffsolo/godot --editor --import
```

确认导入命令退出码为 0，且没有 `SCRIPT ERROR` 或资源导入错误，再继续。导入必须以服务用户运行，以免缓存属于 root、服务进程没有读写权限。首导入会生成 `/opt/buffsolo/godot/.godot/` 和脚本类缓存，耗时取决于资源量与服务器性能。

可先前台启动确认引擎和监听正常，看到 `BUFFSOLO_SERVER_READY` 后用 Ctrl+C 停止：

```sh
sudo -u buffsolo -H /usr/local/bin/godot --headless --path /opt/buffsolo/godot --script /opt/buffsolo/server/main.gd -- --bind=127.0.0.1 --port=9080
```

## 3. 安装 systemd 服务

```sh
sudo install -m 644 /opt/buffsolo/server/deploy/buffsolo.service /etc/systemd/system/buffsolo.service
sudo systemctl daemon-reload
sudo systemctl enable --now buffsolo
sudo systemctl status buffsolo --no-pager
sudo journalctl -u buffsolo -n 80 --no-pager
sudo ss -ltnp 'sport = :9080'
```

应看到服务处于 `active (running)`，日志有 `BUFFSOLO_SERVER_READY`，监听地址为 `127.0.0.1:9080`。若失败，先检查日志中的引擎路径、版本、资源和权限错误；不要通过反复重启跳过导入失败。

本例直接启动 Godot，服务器运行不依赖 Python。`Restart=on-failure` 在异常退出后重启进程；它不恢复对局数据。

## 4. 在现有 HTTPS 站点加入 WebSocket 转发

安装片段：

```sh
sudo install -d /etc/nginx/snippets
sudo install -m 644 /opt/buffsolo/server/deploy/nginx-location.conf /etc/nginx/snippets/buffsolo-pvp.conf
```

在**已有的 HTTPS `server { ... }` 块内部**增加一行，不替换整个站点、证书或 Web 游戏静态文件配置：

```nginx
include /etc/nginx/snippets/buffsolo-pvp.conf;
```

如果这个站点已经有 `/pvp` location，先合并而非重复定义。检查成功后再重载：

```sh
sudo nginx -t
sudo systemctl reload nginx
```

客户端服务器地址填 `wss://你的域名/pvp`，不要加末尾 `/`。精确 `/pvp` location 不会占用首页或静态资源路由。该配置沿用现有 HTTPS 证书；若域名前还有 CDN/负载均衡，也需允许 WebSocket Upgrade。服务保持客户端每 5 秒发送应用 ping，Nginx 的 60 秒超时不能替代该心跳。

## 5. 验证外网链路和一局游戏

将域名替换为真实值，用 HTTP/1.1 握手验证 HTTPS → Nginx → Godot：

```sh
curl --http1.1 -i --no-buffer --max-time 3 -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==' https://your-domain.example/pvp
```

预期响应 `101 Switching Protocols`。这个命令刻意在 3 秒后结束长连接，因此收到 101 后出现 curl 超时退出并不代表握手失败。若为 502，检查服务和监听；404 通常表示域名/路径/location 不匹配；证书错误应先修复 HTTPS。

随后打开两个客户端，都填同一 `wss://域名/pvp`，输入同一个四位数字；检查自动开战、双方移动/技能/血量同步、选卡时战场继续运行，以及退出后对方显示获胜。再确认普通断网后能在 20 秒内重连。只有握手 101 还不足以证明整局游戏正常。

服务日志：

```sh
sudo journalctl -u buffsolo -f
```

## 6. 更新代码

当前房间和重连凭证只在内存中，停服/重启会结束所有正在进行的对局。选好维护时间，再上传新的 `godot/`、`server/` 到临时上传目录。

确认上传完整后，在服务器执行：

```sh
sudo systemctl stop buffsolo
sudo rsync -a --chown=buffsolo:buffsolo /home/deploy/buffsolo-upload/godot /home/deploy/buffsolo-upload/server /opt/buffsolo/
sudo -u buffsolo -H /usr/local/bin/godot --headless --path /opt/buffsolo/godot --editor --import
```

导入成功后才启动：

```sh
sudo systemctl start buffsolo
sudo systemctl status buffsolo --no-pager
sudo journalctl -u buffsolo -n 80 --no-pager
```

若本次修改了 service 模板，重新安装并执行 `daemon-reload`；若修改了 Nginx 片段，重新安装，`nginx -t` 成功后 reload。普通 GDScript/资源更新不需要重载 Nginx。

以上 rsync 不带 `--delete`，不会主动删除服务端已有文件；若后续更新涉及删除/重命名脚本，需按该次变更清单清理准确的旧文件，或改用完整版本目录部署。服务端和客户端使用同一份协议与玩法版本更新，重新验证外网完整对局。
