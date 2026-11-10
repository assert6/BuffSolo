# Docker 部署（已有域名和 HTTPS）

结构：`App / Web → wss://你的域名/pvp → 现有 HTTPS 代理 → BuffSolo 容器:9080`。

镜像内包含 Godot 和当前工程，构建时自动导入；服务器宿主机只需 Docker Engine 与 Compose v2，不需要安装 Godot、Python、数据库或图形桌面。首次构建需联网下载 Debian 包和 Godot 4.7.2。Dockerfile 按架构选择 Linux AMD64 / ARM64 引擎；不要将本机 macOS 引擎或 `.godot/` 缓存上传到 Linux。

2026-11-06 已在本机 Linux ARM64 与 zcm 的 Linux AMD64 环境完成构建、运行和网络验收。zcm 已通过公网 `wss://assert6.com/pvp` 的 11 项协议检查和 23 项真实客户端检查，详情见 [zcm 部署记录](deploy/zcm.md)。新服务器仍需按第 5 节验收。

## 一键更新 zcm

在项目根目录运行：

```sh
python3 tools/deploy_server.py
```

脚本会冻结当前 `godot/`、`server/` 源码，在本机构建 Linux AMD64 镜像并运行 PvP 回归测试，推送 `ccr.ccs.tencentyun.com/likeshop/boff-solo`，然后通过 `ssh zcm` 拉取并更新服务。公网验收通过后才切换 `/opt/buffsolo/current`；启动或验收失败会自动恢复旧 Compose 和 current 链接。版本号默认使用北京时间加随机后缀。

本机需要已运行的 Docker（含 Buildx）、SSH、Python 3.10+ 和 `websockets`；第一次使用可运行 `python3 -m pip install websockets`。本机与服务器都需已登录腾讯云仓库，脚本不会读取或显示密码：

macOS 使用 Docker Desktop 凭据存储时，请先解锁系统和钥匙串。若仓库凭据查询超时，先检查解锁状态和系统授权提示，不要把密码写入部署脚本。

```sh
docker login ccr.ccs.tencentyun.com --username=767036228
ssh zcm
docker login ccr.ccs.tencentyun.com --username=767036228
exit
```

查看计划或指定版本：

```sh
python3 tools/deploy_server.py --dry-run
python3 tools/deploy_server.py --tag 20261109-minion-priority-r1
```

`--dry-run` 只显示计划，不连接服务器、不构建、不上传。旧标签和旧发布目录不能复用。`--host`、`--url` 可指定具有相同部署布局的其他主机与验收地址；脚本用于更新已有服务，不负责首次安装 Docker、HTTPS 或 Nginx。

远端只从腾讯云拉取镜像，不下载构建依赖；脚本沿用旧 Compose 中的 `LD_PRELOAD`、端口、自动重启和日志设置，不修改 Nginx。部署前和替换前都会检查 9080 活跃连接，有连接即拒绝替换。请仍在无人对战的维护期运行：检查不能阻止随后新加入的玩家，服务更新会清空内存中的对局。部署期间保持终端连接；中断或验收超时会触发回退。记录在 `/opt/buffsolo/releases/<版本>/deployment.txt`，旧镜像和发布目录保留用于回退。

以下为普通联网服务器的首次手工部署方法；zcm 更新优先使用上述脚本。

## 1. 上传当前代码

在本地项目根目录打包：

```sh
tar --exclude='.godot' --exclude='__pycache__' --exclude='.DS_Store' -czf /tmp/buffsolo-server-source.tar.gz godot server
scp /tmp/buffsolo-server-source.tar.gz YOUR_USER@YOUR_SERVER:~/
```

把 `YOUR_USER`、`YOUR_SERVER` 替换为 SSH 账号和服务器地址。包里必须同时有 `godot/` 与 `server/`，不能只传 `server/`。当前联机修改尚有未提交文件，直接 clone 远端可能没有这些代码。

在服务器上解压到一个新目录，例如首次部署使用 `~/buffsolo`：

```sh
mkdir -p ~/buffsolo
tar -xzf ~/buffsolo-server-source.tar.gz -C ~/buffsolo
cd ~/buffsolo
docker compose version
```

后续更新建议解压到新版本目录，避免删除/改名的旧脚本残留。Compose 使用固定项目名 `buffsolo`，从不同版本目录运行仍管理同一套服务。

## 2. 构建、启动服务

以下默认现有 Nginx 安装在宿主机。如果 Nginx 自身也在 Docker 中，使用第 4 节的启动命令。

```sh
docker compose -p buffsolo -f server/compose.yml config
docker compose -p buffsolo -f server/compose.yml up -d --build
docker compose -p buffsolo -f server/compose.yml ps
docker compose -p buffsolo -f server/compose.yml logs --tail=80 buffsolo
```

日志应出现 `BUFFSOLO_SERVER_READY ws://0.0.0.0:9080`。这表示容器内监听成功；宿主机发布地址仅 `127.0.0.1:9080`，通过已有的 HTTPS 端口对外访问。无需开放公网 9080 端口。日志出现脚本/资源错误时先处理构建问题，再配置代理。

镜像内服务以非 root 用户运行，Compose 配置自动重启和日志轮转。当前对局保存在内存，重启容器会结束进行中的对局；没有需要配置的数据库或战绩卷。

## 3. Nginx 在宿主机

在域名的已有 HTTPS `server { ... }` 块内增加下面内容，或 include 同目录的 `deploy/nginx-location.conf`。保留现有证书、首页和其他路由。如果已有 `/pvp` location，合并该配置。

```nginx
location = /pvp {
    proxy_pass http://127.0.0.1:9080;
    proxy_http_version 1.1;
    proxy_set_header Host $host;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_connect_timeout 5s;
    proxy_read_timeout 60s;
    proxy_send_timeout 60s;
    proxy_buffering off;
}
```

检查成功后重载：

```sh
sudo nginx -t
sudo systemctl reload nginx
```

如果由宝塔等面板管理 Nginx，使用该面板的配置检查、重载操作即可，不需要再安装一套 Nginx。

## 4. Nginx 自身也在 Docker 中

容器内的 `127.0.0.1` 指向该容器自身。让游戏容器加入 HTTPS 代理已经使用的 Docker 网络，用服务别名转发。

查看现有网络，确定代理所在网络的名称：

```sh
docker network ls
docker inspect YOUR_NGINX_CONTAINER --format '{{json .NetworkSettings.Networks}}'
```

例如该网络名为 `webproxy`，启动命令改为：

```sh
export PROXY_NETWORK=webproxy
docker compose -p buffsolo -f server/compose.yml -f server/compose.proxy.yml up -d --build
```

仍使用第 3 节的 `/pvp` 配置，只将 `proxy_pass` 改为：

```nginx
proxy_pass http://buffsolo-pvp:9080;
```

两个容器需要在同一个 Docker 主机、同一个上述网络中。按现有代理的部署方式检查并重载它；例如容器名为 `YOUR_NGINX_CONTAINER` 时：

```sh
docker exec YOUR_NGINX_CONTAINER nginx -t
docker exec YOUR_NGINX_CONTAINER nginx -s reload
```

以后重新创建游戏容器，若现有 Nginx 没有配置动态 DNS 解析，应再次重载 Nginx，让它解析新容器地址。后续 Compose 更新也需保留 `PROXY_NETWORK` 与两个 `-f` 参数。

## 5. 验证、连接客户端

将下面的域名替换成真实域名：

```sh
curl --http1.1 -i --no-buffer --max-time 3 -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==' https://your-domain.example/pvp
```

预期响应 `101 Switching Protocols`。长连接被 `--max-time 3` 主动结束，因此先收到 101、随后 curl 提示超时是预期现象。502 检查容器状态、代理地址和网络；404 检查 `/pvp` 是否加到正确域名的 HTTPS 配置中。

App 和 Web 首页「连接设置」均填：

```text
wss://你的域名/pvp
```

路径精确为 `/pvp`，末尾不要加 `/`。Web 网站可以继续放在原静态托管平台，无需与对战服务放在同一台服务器；通过首页连接设置指定对战域名。HTTPS 网页连接使用 WSS。若域名前还有 CDN/负载均衡，需要让 `/pvp` 支持 WebSocket 转发。

两端填同一服务器地址、同一四位号码，检查自动开战、移动技能同步、退出后结算。握手 101 只代表链路通了，不代替完整对局验证。

## 6. 查看日志和更新

```sh
docker compose -p buffsolo -f server/compose.yml logs -f --tail=100 buffsolo
docker compose -p buffsolo -f server/compose.yml restart buffsolo
```

更新代码后重新运行 `up -d --build`，导入在构建时完成，构建成功后才替换服务。更新/重启不会恢复旧对局，安排在无人对战时操作。使用 Docker 代理网络方案时，更新命令必须带上第 4 节的覆盖文件。

原生 systemd 部署是备选方案，见 [部署说明](deploy/README.md)。不要同时用原生服务和容器占用同一个 9080 端口。

参考：[Godot 无界面服务](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html)、[Godot 4.7.2 下载](https://godotengine.org/download/archive/4.7.2-stable/)、[Nginx WebSocket 转发](https://nginx.org/en/docs/http/websocket.html)、[Compose 网络](https://docs.docker.com/compose/how-tos/networking/)。
