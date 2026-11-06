# 旧 Linux 内核的 getentropy 兼容层

当前部署的 CentOS 7 / Linux 3.10 环境没有实现 `getrandom` 系统调用。Godot 4.7.2 配合 Debian bookworm 的 libc 调用 `getentropy()` 得到 `ENOSYS`，导致 mbedTLS/PSA 初始化失败，无法创建安全重连令牌。

`getentropy_compat.c` 是仅供 Linux 使用的 `LD_PRELOAD` 兼容层。它优先调用原有 `getentropy()`；只有原函数不存在或返回 `ENOSYS` 时，才从内核 `/dev/urandom` 完整读取所需字节。单次最多 256 字节，读取中断会重试，短读会继续，EOF 与其他错误会失败并保留对应 `errno`；关闭文件描述符不重试。设备访问使用原始 Linux 系统调用，保持 `getentropy` 不引入线程取消点。没有伪随机数或固定种子降级。

现代主机默认不启用。仅在已确认上述兼容问题的旧内核服务中设置：

```yaml
environment:
  LD_PRELOAD: /usr/local/lib/buffsolo/getentropy_compat.so
```

在与运行镜像相同架构的 Linux 编译环境构建：

```sh
cc -O2 -Wall -Wextra -Werror -fPIC -shared \
  -o getentropy_compat.so getentropy_compat.c -ldl
```

该兼容层要求 `/dev/urandom` 可用，且用于已经完成内核随机池初始化的正常运行主机，不适合系统早期启动环境。它只补齐随机数接口，不替代对旧内核的维护，也不改变其他系统调用。启用后仍需验证 Godot `Crypto` 初始化、服务启动及实际 WebSocket 对局。

仓库内的故障注入测试覆盖原函数、长度限制、中断、短读、EOF 与错误保存；测试中的确定性字节仅用于验证控制流，不参与生产构建：

```sh
cc -std=c11 -Wall -Wextra -Werror test_getentropy_compat.c -o /tmp/test_getentropy_compat
/tmp/test_getentropy_compat
```
