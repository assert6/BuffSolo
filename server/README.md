# 1v1 权威对战服务

服务端运行项目共用的 `PvpBattle` GDScript 战斗核心。每个四位房间号对应独立对局，两人进入同号立即开战；不启动大厅或战斗表现场景。房间逻辑在单进程中串行运行，60 Hz 模拟、20 Hz 完整状态快照，首版没有数据库或匹配中心。

## 启动

已部署的 `zcm` 环境连接地址为 `wss://assert6.com/pvp`，镜像版本、腾讯云仓库、日志和更新方式见 [zcm 部署记录](deploy/zcm.md)。

更新该环境可在仓库根目录运行 `python3 tools/deploy_server.py`，自动在本地构建、验证、推送腾讯云，再通过 SSH 拉取更新；仅预览使用 `--dry-run`。依赖、检查和回退说明见 [一键部署](DOCKER.md#一键更新-zcm)。

已有域名和 HTTPS 的 Linux 服务器，优先看 [Docker 部署步骤](DOCKER.md)：镜像负责安装 Godot、导入资源并启动服务，宿主机无需 Python 或 Godot。使用原生进程可参考 [systemd 部署模板](deploy/README.md)。以下是源码开发环境的启动方式。

在仓库根目录运行：

```sh
python3 server/run.py
python3 server/run.py --bind 127.0.0.1 --port 9080
python3 server/run.py --godot /path/to/godot --port 9080
```

启动器依次查找 `--godot`、`BUFFSOLO_GODOT`、PATH 中的 `godot`/`godot4`、macOS Godot.app。应使用与项目匹配的引擎；新环境需先导入工程生成资源与脚本类缓存：

```sh
/path/to/godot --headless --path godot --editor --import
```

等价的直接命令（`server/main.gd` 使用绝对路径）：

```sh
/path/to/godot --headless --path godot --script /absolute/path/to/BuffSolo/server/main.gd -- --bind=0.0.0.0 --port=9080
```

默认监听 `0.0.0.0:9080`。本机客户端连接 `ws://127.0.0.1:9080`；手机 App 连接电脑的局域网地址，并开放该端口。Web 页面通过 HTTPS 发布时，服务端入口也应使用 `wss://`，由支持 WebSocket Upgrade 的反向代理终止 TLS，再转发到本服务。静态网页托管不会运行此 Godot 服务，需要独立常驻进程。

## 协议 v1

使用 WebSocket UTF-8 文本 JSON。所有消息含 `v:1` 和 `type`。Vector2 递归编码为 `[x,y]`，客户端按已知状态/事件字段恢复；不要把所有二元素数组都当向量。

客户端消息：

| type | 字段 | 说明 |
| --- | --- | --- |
| join | `code`、`profession_id`、`loadout` | code 为四位 ASCII 数字字符串，`0000` 有效。职业/技能按服务端目录验证 |
| input | `seq`、`move:[x,y]`、`attack`、`aiming` | 建议 30 Hz；move 分量在 [-1,1]，长度归一到最多 1 |
| cast | `seq`、`slot`、`direction:[x,y]` | slot 为 damage/buff/mobility；冷却、存活和实际效果由模拟校验 |
| choose_card | `seq`、`card_id`、`draft_id` | 选择权威候选；不暂停战场 |
| leave / cancel | 无 | 等待时释放房间；进行中主动离开判负 |
| ping | 无 | 建议每 5 秒发送，等待/结算时也需保持 |
| resume | `token` | 断线后使用 matched 下发的 resume_token 恢复原玩家 |

`input/cast/choose_card` 共用从 1 开始的递增 `seq`。服务端从连接确定玩家身份，不接受客户端指定位置、血量、玩家 ID、模拟时间或伤害。重复/回退序号拒绝；合法结构的命令即使被战斗规则拒绝，也会更新 ack，避免客户端无限重发。

同一模拟 tick 内按下又松开普攻，会保留一次攻击意图；持有状态仍以最后一条输入为准，下一 tick 不重复短按。超时或断线会清除尚未执行的短按。

服务端消息：

| type | 字段 |
| --- | --- |
| waiting | `code` |
| matched | `code`、`player_id` (1/2)、`resume_token`、`profiles`、`resumed`、`ack`、`last_seq` |
| snapshot | `state`、`events`、`ack` |
| error | `code`、`message` |
| pong | 原样回显 ping 的 `time`，另含 `server_time`（服务端单调时钟秒数） |

`state` 是该玩家视角的 `PvpBattle.snapshot(player_id)`，另含 `server_tick` 与双方 `connections`。`ack` 是当前玩家已经执行/裁决的最新命令序号。事件每个房间只提取一次，累积到下一批快照后同时发送双方；客户端按 event_id 去重。匹配后立即发送全量快照，重连则发送当前全量状态，不重播断线期间的短暂特效。

## 生命周期与边界

- 双方近战兵、远程兵在搜索范围内按「敌方小兵 > 可攻击建筑 > 敌方英雄」选敌，同类优先最近目标；仍排除死亡、友方和受保护目标。英雄及防御塔保留各自现有选敌规则。
- 一间房最多两人，已开局号码拒绝第三人；等待连接离开/断开立即释放号码，等待最长 5 分钟。
- 350 ms 未收到新 input 会清空持续移动/攻击并禁止新自动普攻；断线立即清空输入及尚未执行的命令。已由模拟确认的施法和弹道仍正常结算。
- 默认允许 20 秒重连，期间世界继续推进。客户端使用原 token 恢复身份，序号从 `max(本地序号,last_seq)` 继续。超时按弃权结算，已主动离开者不能恢复。
- 主动退出发送 leave，并用 `close(1000, "leave")` 完成关闭握手；服务器同时处理关闭时已收到的消息和该显式关闭原因，避免最后一条 leave 尚未发出时误判掉线。普通关闭/异常断线仍保留重连机会。
- 结算快照立即广播，双方都主动离开即清理；否则最多保留 30 秒供显示/恢复读取。重开需要重新 join。
- 15 秒没有任何应用消息会断开连接；每条入站消息最多 4 KiB，每连接每秒最多 120 条，最多 256 个连接/100 个房间，慢接收方会断开。这些是保护上限，不是已实测的容量承诺。
- 房间号是方便朋友相遇的公开标识，不是密码；首版没有账号鉴权、封禁、持久战绩、跨进程房间调度和服务重启恢复。resume token 不记录到日志，公网传输应使用 WSS。

## 集成测试

需要 Python 3 和测试依赖 `websockets`：

```sh
python3 -m pip install websockets
python3 server/test_integration.py
```

测试自动启动真实 Godot 进程、连接多个 WebSocket 客户端，验证匹配/隔离、0000、第三人拒绝、职业技能校验、权威移动、输入超时、双方事件、技能冷却、序号、重连、主动离开和断连结算、号码回收及异常消息。随后运行 `test_godot_close.gd`，用真实 Godot WebSocketPeer 验证发送 leave 后立即关闭、只用显式 leave 关闭原因两种快速退出均立即结算。仅把重连期限通过正常服务端启动参数缩短为 1 秒；不提供跳时间、改血或直接获胜等测试专用协议。
