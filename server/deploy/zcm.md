# zcm 对战服务部署记录

部署目标：SSH 别名 `zcm`，Linux x86_64；宿主机 Nginx 使用已有的 `assert6.com` HTTPS 证书。服务器仅从腾讯云容器仓库拉取镜像，镜像在本地完成构建和 Godot 导入。

## 版本与位置

- 公网入口：`wss://assert6.com/pvp`。
- 镜像：`ccr.ccs.tencentyun.com/likeshop/boff-solo:20261106-144130-r2`。
- 镜像 manifest digest：`sha256:6b5d8ac960e765133c279058a5bf8fb9ba9a141ec2c8e57b35e7b209732be1df`。
- 镜像配置 ID：`sha256:b01c286eb5a321f95be7b7f6f4a7d258ca03aed11d07aac13026cb927c4ad8b8`。
- Compose 项目名：`buffsolo`；运行配置：`/opt/buffsolo/releases/20261106-144130/compose.yml`。
- 宿主机监听：`127.0.0.1:9080`；容器内部：`0.0.0.0:9080`；非 root 用户运行。
- Nginx 虚拟主机：`/usr/local/nginx/conf/vhost/assert6_com.conf`。
- 新增代理片段：`/usr/local/nginx/conf/snippets/buffsolo-pvp.conf`。
- 修改前虚拟主机备份：`/opt/buffsolo/backups/assert6_com.conf.20261106-144130`。

该记录不包含 Registry 密码、SSH 私钥或 HTTPS 私钥。域名的证书和原网站路由沿用已有配置，仅增加精确匹配 `/pvp` 的 WebSocket 代理。

此主机的 Linux 3.10 内核缺少 `getrandom`，所以运行配置额外设置 `LD_PRELOAD=/usr/local/lib/buffsolo/getentropy_compat.so`。兼容层仅在 libc 返回 `ENOSYS` 时读取系统 `/dev/urandom`，保留安全随机凭证；宿主的持久随机种子及 random-seed 服务已核对。说明见 [兼容层](../compat/README.md)。现代内核部署默认不启用它。初版不带此设置的镜像不适用于这台主机，不要回退到 `20261106-144130` 初版标签。

2026-11-06 部署验收通过：公网 `wss://assert6.com/pvp` 的 11 项协议检查、真实 Godot 客户端场景的 23 项集成检查全部通过，涵盖匹配、双方移动与技能、断线重连、退出结算和返回首页。运行日志无脚本错误，原站首页仍返回 200。未进行并发容量或手机真机测试。验收截图位于本地 `docs/previews/pvp/zcm/`。

## 日常操作（登录 zcm 后）

```sh
docker compose -p buffsolo -f /opt/buffsolo/current/compose.yml ps
docker compose -p buffsolo -f /opt/buffsolo/current/compose.yml logs -f --tail=100
docker compose -p buffsolo -f /opt/buffsolo/current/compose.yml restart buffsolo
```

`/opt/buffsolo/current` 指向当前发布目录。服务日志限制为 3 个 10 MB 文件。进程使用 `unless-stopped` 重启策略，Docker 守护进程启用开机启动；手动停止的服务不会被该策略强行重启。

停止或替换容器会结束内存中的对局，不能恢复旧房间和重连凭证。更新安排在维护期；现阶段不做多副本负载均衡。

## 更新版本

在本地使用对应源码的冻结副本构建 Linux AMD64 镜像，使用新的版本标签，避免覆盖现有部署版本：

```sh
docker buildx build --platform linux/amd64 --load -f server/Dockerfile -t ccr.ccs.tencentyun.com/likeshop/boff-solo:NEW_TAG .
docker push ccr.ccs.tencentyun.com/likeshop/boff-solo:NEW_TAG
```

服务器新建发布目录并复制 Compose 配置，将其中的镜像标签改为 `NEW_TAG`；确认仓库已推送成功后拉取并启动，禁止在服务器上运行带 `build:` 的开发 Compose 来触发外网依赖下载：

```sh
docker compose -p buffsolo -f /opt/buffsolo/releases/NEW_TAG/compose.yml pull
docker compose -p buffsolo -f /opt/buffsolo/releases/NEW_TAG/compose.yml up -d --no-build
docker compose -p buffsolo -f /opt/buffsolo/releases/NEW_TAG/compose.yml logs --tail=80
```

检查 `BUFFSOLO_SERVER_READY`，从本地执行维护期公网验收：

```sh
python3 server/smoke_remote.py --url wss://assert6.com/pvp --code 8462
```

该脚本只用于无真人玩家的新部署/维护期。通过后将 `current` 链接指向新发布目录，记录新的镜像 digest。代理始终转发宿主机固定端口，普通镜像更新不需要重新加载 Nginx。

回退服务版本时，用旧发布目录的 Compose 执行 `up -d --no-build` 并更新 `current`。若要完整撤销首次部署，停止 `buffsolo` 服务后恢复上述 Nginx 备份，执行 `/usr/local/nginx/sbin/nginx -t` 成功后再 `-s reload`。恢复备份前核对虚拟主机没有其他后续变更，避免覆盖后续网站配置。
