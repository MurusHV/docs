<!-- SPDX-FileCopyrightText: 2026 Murus contributors -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
# 会话 4 报告：M7 按角色独立镜像与日志可观测性

- 会话提示词：[`04-会话4-M7按角色独立镜像与日志可观测性.md`](../../murus-archive/prompts/distinct-images-2026-12-30/04-会话4-M7按角色独立镜像与日志可观测性.md)
- 规范真值：`review` 仓库 commit `c134faaf68e8d5fcade899eef470262ada161ed7` 的 `handoff-20261229-four-vm-distinct-images.md`（本地只读）与 ADR-019。
- 执行日期：2026-12-30（Asia/Shanghai）；停点：本报告写完即停止。11 份 Linux 场景配置仍消费过渡共享镜像，未开始 M8。

## 1. 基线与提交

### 开始基线（2026-12-30）

| 仓库 | 分支 | HEAD | 工作树 |
| --- | --- | --- | --- |
| `docs` | `develop` | `8c61457b4554c298c5eba1fe2f8cb9ab0a5e7ea8` | 干净 |
| `murus` | `develop` | `cb00f11d35a19502b13722c5063d3252bc744048` | 干净 |
| `guests` | `develop` | `d2e7f2c67b43d6d919d969f83450501cd415c9e7` | 干净 |
| `service-vm` | `develop` | `7e3cd86882a5a8a277b3bc42a05aa33e35275d86` | 干净 |
| `review` | `main` | `c134faaf68e8d5fcade899eef470262ada161ed7` | 干净（只读，未改） |

### 本会话提交

- **`guests` / `develop`**：`69169a0ca82c26dabdca48e17f38ed1780778639`（`feat(images): build per-role guest images`）。
- **`service-vm` / `develop`**：`1e554d603c4012c6213ec0b623d0c6c75a60f169`（`feat(init): document and run the service-only role image`）。
- **`murus` / `develop`**：`a9d0b70520dba51cb3dc1c980691529f4bdcc1cf`（`feat(guest-stub): add periodic UART heartbeat`）、`a7738a3414d37a06f8b604768be47b50999361e7`（`test: tolerate printk timestamps and verify role logs`）、`c1c270fb9717283a324c71e9e03156760fa2276d`（`chore(scenarios): register per-role image artifacts`）。
- **`docs` / `develop` 交付 commit**：`f1ccf597da731a4f175f247e937b9d8384e63a0d`（`docs: record per-role guest image evidence`，AOU-042）、`946626df66ef4b601ceddb9dad8fa6279e722135`（`docs: sync M7 role-image status`）。
- **`docs` 报告与进度索引**：本报告与 [`README.md`](../README.md) 进度表更新在交付 commit 之后单独提交；报告不能自引用所在提交，`docs` 结束时 HEAD 以 `git -C docs log --oneline -1` 为准。
- **代码仓库结束 HEAD**：`guests` `69169a0ca82c26dabdca48e17f38ed1780778639`；`service-vm` `1e554d603c4012c6213ec0b623d0c6c75a60f169`；`murus` `c1c270fb9717283a324c71e9e03156760fa2276d`。三者均未再改。
- **双推状态**：代码仓库、`docs` 的 AOU/状态同步提交及本报告提交均需按 `github`/`gitee` 双推并以 `git ls-remote` 复验；报告提交不提前自引用。

## 2. 改动清单

### 2.1 `guests`（10 文件）

| 文件 | 改动摘要 |
| --- | --- |
| `README.md` | 记录按角色构建、4 份 MURU 包装镜像、角色内容契约、ext2 标签、printk 必选项、验证与直接启动方法。 |
| `kernel/README.md`、`kernel/murus-defconfig` | 添加 `CONFIG_PRINTK_TIME=y` 必选项及说明。 |
| `rootfs/init.guest` | guest1/guest2 独立 `/init`，从 `/etc/murus-role` 读角色，只执行 guest 角色载荷。 |
| `scripts/build-rootfs.sh`、`scripts/build-initramfs.sh` | 按角色生成 overlay/initramfs/ext2 rootfs，去掉 service 与 guest 载荷混装；保持过渡 `compat` 条目。 |
| `scripts/build-kernel.sh` | 每角色独立 `Image`，可复用内核缓存，但嵌入各角色的 initramfs；校验 required options 含 `CONFIG_PRINTK_TIME`。 |
| `scripts/build-all.sh` | 构建 4 份角色包装镜像并登记 `SHA256SUMS`；保留过渡共享镜像。 |
| `scripts/build-primacy-stub.sh` | 从 `murus/crates/guest-stub` 构建、扁平化并包装 `primacy` kind-2 镜像，检查 `< 0x1000`。 |
| `scripts/verify-artifacts.py` | 逐镜像校验 MURU 头/CRC/kind、initramfs/rootfs 归属、角色标记、载荷互斥、ext2 标签、primacy 尺寸，生成/核对 22 项 SHA-256。 |

### 2.2 `service-vm`（4 文件）

| 文件 | 改动摘要 |
| --- | --- |
| `rootfs/init` | service-only 启动：读 `murus-role`、打印 service 标记、按 `murus.virtio=` 决定是否启动 `murus-service` 并保持存活；不再包含 guest console/test 分支。 |
| `README.md`、`rootfs/README.md`、`rootfs/usr/bin/README.md` | 说明 service 载荷与 guest 镜像解耦、service 镜像内容、兼容 `compat` 路径。 |

### 2.3 `murus`（13 文件）

| 文件 | 改动摘要 |
| --- | --- |
| `crates/guest-stub/src/entry.s` | 5 秒串口心跳、`guest_loop` 符号与 `x19` 注入语义、`stub_print` 原子打印保持。 |
| `tools/testlib.py` | 仅在 VM 平台标签后容忍/剥离 Linux printk 时间戳；新增角色标记与心跳 marker 辅助。 |
| `tools/test-full.py` | 角色日志匹配加时间戳容忍；显式断言至少一条带 `CONFIG_PRINTK_TIME` 时间戳的 Linux 日志；始终保留 `uart1.log`。 |
| `tools/test-ipc.py` | IPC 正常断言适配时间戳；新增 `[primacy] stub alive uptime=5s` 心跳断言。 |
| `tools/test-stage2-fault.py` | 仍断在 `guest_loop` 并注入 `$x19 = 0x10000000`；删除断点后增加一次 `stepi`，再继续，避免续跑时序吞掉注入。 |
| `tools/test-console.py`、`tools/test-irq.py`、`tools/test-single-uart.py`、`tools/test-smmu.py`、`tools/test-vm-restart.py` | 适配 `CONFIG_PRINTK_TIME` 后的日志匹配，不改变被断言的语义/标记。 |
| `scenarios.json`、`doc/user/scenarios.md` | 登记 4 份角色镜像与 `primacy-stub.img`；场景总数仍为 22。 |
| `CHANGELOG.md` | 只追加本批角色镜像、心跳、时间戳条目。 |

### 2.4 `docs`（5 文件）

| 文件 | 改动摘要 |
| --- | --- |
| `murus-archive/design/aou-assumptions.md` | 新增 AOU-042：角色标记是构建/观测契约而非 EL2 认证；记录 `EVID-ROLE-IMAGES` 与 Phase 2 残留。 |
| `murus-archive/design/architecture-freeze.md` | 更新为 M6/M7 已实现、M8–M9 尚未实施。 |
| `murus-archive/design/phase2-preflight.md` | 追加 M7 QEMU 证据状态；真板前置项仍未勾选。 |
| `murus-distinct-images/run/04-report.md` | 本报告。 |
| `murus-distinct-images/README.md` | 会话 4 进度行标记已完成并填交付 commit。 |

`requirements.md` 与 `traceability-report.md` 未改：本批没有新增/修改 Rust 需求 ID，追踪对账保持 95 requirements / 26 doctests / 69 waivers / 0 uncovered。

## 3. 角色镜像契约与最终产物

### 3.1 4 份角色包装镜像

| 角色 | 包装镜像 | MURU kind | 字节数 | SHA-256 | 来源 |
| --- | --- | --- | --- | --- | --- |
| `service` | `tarball/artifacts/service-linux.img` | 3 | 11,071,560 | `c029ac8e0b066f18280ebc43d883994c033596a34945fde4c28a779d8228c954` | `Image.service` + `initramfs.service` + `rootfs.service.ext2` |
| `guest1` | `tarball/artifacts/guest1-linux.img` | 3 | 11,989,064 | `772e14f7c4388a2fee4240bc34a53da91999d432569fc8c8afdff3de16355bc0` | `Image.guest1` + `initramfs.guest1` + `rootfs.guest1.ext2` |
| `guest2` | `tarball/artifacts/guest2-linux.img` | 3 | 11,989,064 | `d61d7198841b068f04c46b0cb8f960920a6fb92f3c085ab65702111fd0e124df` | `Image.guest2` + `initramfs.guest2` + `rootfs.guest2.ext2` |
| `primacy` | `tarball/artifacts/primacy-stub.img` | 2 | 3,141 | `cb79b01f4b32341843287a0ab0280a6434fa891d5aaf0ffe20b9085444b72b65` | `murus/crates/guest-stub` 扁平化 |

原始 `Image` 作为构建/直接启动输入保留：`Image.service` 11,071,496 字节 `d86e7b5249172fae3f89c15a91843b5f7c902f55cb886ade398dd41a5fa53e47`，`Image.guest1`/`Image.guest2` 均 11,989,000 字节，SHA-256 分别为 `2e23cbecb99977be5169912a84ac3374fbd08773cf75971306fb240d6effd18a`、`f59637de29ca4652f65babbfdf4a59d3d1a755ed2a79a1b68e11ce71468b7c0f`。4 份角色包装镜像 SHA-256 两两不同，且与过渡 `guest-linux.img` 不同。

`primacy` 来源定案：直接复用 `murus/crates/guest-stub` 作为 bare-metal stub 源，由 `guests/scripts/build-primacy-stub.sh` 调用 Rust 交叉编译链并 `llvm-objcopy` 扁平化，再检查镜像 `< 0x1000`（最终 raw 3,077 字节、包装 3,141 字节，均在 4 KiB 内）。理由：既有 stub 已实现计数器、PL011、PSCI/vtimer/IPC 与 `guest_loop` 注入语义；复用可保持行为一致并避免维护第二份裸机 stub，同时让 `primacy` 角色拥有独立包装产物与心跳。raw 扁平镜像 SHA-256 为 `951eececd5a0fc0236e502e34fe76b7d6d4d63fb665c5abd75b52b473e2babf3`。

过渡兼容产物 `guest-linux.img` 继续保留，用于未切换配置；它不算 4 份角色镜像。`SHA256SUMS` 共 22 行，覆盖兼容 raw/initramfs/rootfs/共享包装镜像、三份角色 raw Image/initramfs/rootfs/包装镜像及 `primacy-stub.img`；`verify-artifacts.py` 核对全部 22 项。

### 3.2 角色内容/身份契约

| 镜像 | 角色标记 | `/init` 行为与载荷互斥 | ext2 rootfs 标签 | 启动日志证据 |
| --- | --- | --- | --- | --- |
| `service` | `/etc/murus-role` = `service`；`/init` 打印 `murus-role: service` | `service-vm/rootfs/init`；含 `murus-service`、service overlay/rootfs；无 guest console/test 载荷 | `murus-service` | `murus-role: service`、`[service] linux booted` |
| `guest1` | `/etc/murus-role` = `guest1`；打印 `murus-role: guest1` | `guests/rootfs/init.guest`；含 guest1 rootfs 与 guest 测试工具；无 service 后端 | `murus-guest1` | `murus-role: guest1`、`linux booted` |
| `guest2` | `/etc/murus-role` = `guest2`；打印 `murus-role: guest2` | 同 guest1 结构但 guest2 私有 rootfs/测试载荷 | `murus-guest2` | `murus-role: guest2`、`linux booted` |
| `primacy` | 无 Linux `/etc`；stub 由汇编打印 `primacy` | bare-metal stub，无 rootfs | 不适用 | `[primacy] primacy`；心跳/计数/vtimer/IPC 保留 |
| 过渡 `compat` | `/etc/murus-role` = `compat`（共享镜像内） | 旧合并 `guests/rootfs/init`，保留 guest1/guest2/service 过渡行为 | `murus-rootfs` | 既有场景继续使用 |

角色标记只用于构建自检、直接启动与 M8 运行时可观测性，不是 EL2 认证输入。EL2 仍只校验 MURU 格式、CRC、kind；同 `kind` 的 Linux 角色镜像互换不会被拒绝，不是安全边界，也不得作为 M8 的“错配拒绝”负例。不同 `kind`（如 kind-2 镜像进 Linux 槽位）继续由 EL2 拒绝。

### 3.3 直接启动与校验证据

角色 raw Image 直接用 QEMU 启动（包装镜像带 64 字节 MURU 头，是 EL2 staging 输入，不能直接作为 `-kernel`）：

```sh
qemu-system-aarch64 -M virt,gic-version=3 -cpu cortex-a72 -m 256M -nographic \
  -kernel tarball/artifacts/Image.service -append "console=ttyAMA0"
```

对 `Image.guest1`、`Image.guest2` 执行同样的启动，日志分别保存在 `tarball/role-boot-service.log`、`tarball/role-boot-guest1.log`、`tarball/role-boot-guest2.log`，均出现表 3.2 的 `murus-role` 与启动标记。三个 Linux 角色镜像均由各自 initramfs/rootfs 直接启动，未依赖共享镜像。

`verify-artifacts.py` 对角色内容做结构化检查，不只看文件存在：检查 MURU 头/CRC/kind、initramfs 中首次出现的角色、initramfs 与 ext2 rootfs 的角色标记一致性、service 与 guest 测试载荷互斥、ext2 superblock magic `0xef53` 与标签、过渡共享镜像的既有布局、以及 `primacy` 的 MURU 头和 `< 0x1000` 检查。

## 4. 验证记录

### 4.1 构建与静态校验

| 命令 | 结果 |
| --- | --- |
| `guests/scripts/build-all.sh` | rc=0；`real 3m23.771s`；产出 `Image`（compat）、`Image.service`、`Image.guest1`、`Image.guest2`、各自 initramfs/rootfs、4 份角色包装镜像与 `primacy-stub.img`，并生成 `SHA256SUMS`。日志 `tarball/build-all-m7.log`。 |
| `python3 guests/scripts/verify-artifacts.py` | rc=0；`artifact structure and SHA256SUMS match`；22 项产物；最终 `per-role ARM64 Images/initramfs/rootfs, exclusive payloads, Murus wrappers, ext2 labels, CRC-32 and primacy size limit OK`。 |
| `make -C murus check` | rc=0；check-rename PASS、docs commands PASS（7 top-level actions, 22 scenarios）、traceability 95/26/69/0、platform boundary PASS、fp-audit OK、unsafe 清单 390 条精确匹配、cargo tests/doctests 通过；REUSE 未安装而跳过。日志 `tarball/m7-make-check-final.log`。此目标不运行 QEMU 场景。 |

### 4.2 缺少角色镜像 transitional precheck

在未切换 11 份 Linux 配置的前提下，默认 `qemu-4vm` 不需要 guest 工件，仍可独立 PASS。对需要工件但缺少 `guest2-linux.img` 的 Linux 场景，precheck 在启动 QEMU 前拒绝并给出稳定、可操作的信息（日志 `tarball/missing-role-precheck.log`）：

```text
PRECHECK FAILED: scenario qemu-4vm-full: missing guest artifacts:
  /Users/aningsk/work/Hypervisor/tarball/artifacts/guest2-linux.img
build them with: guests/scripts/build-all.sh
make: *** [test] Error 2
```

这验证了过渡期不会静默拿共享镜像冒充缺失角色产物。

### 4.3 QEMU 场景

本地 QEMU 11.1.3、gdb 14.2。最终循环 `tarball/scenarios-m7-final.log` 中除 `qemu-4vm-stage2-fault` 外的 8 个场景全部 PASS；stage2 在修正测试工具的续跑时序后单独复跑 PASS（`tarball/stage2-m7-retest.log`）。全部场景列表：

| 场景 | 结果 | 说明 |
| --- | --- | --- |
| `qemu-4vm` | PASS | 4 个 bare-metal stub 基线。 |
| `qemu-4vm-full` | PASS | 4 Linux 角色兼容路径；日志含角色启动标记、guest 网络/vsock 测试；`uart1.log` 保留 370 条带 printk 时间戳的 Linux 行。 |
| `qemu-4vm-stage2-fault` | PASS | 修正测试工具后在 `guest_loop=0x500001c0` 注入 `x19=0x10000000`，出现 guest fault 与 `TEST FAIL`，QEMU 以预期失败码退出。 |
| `qemu-4vm-vm-restart` | PASS | 重启回归；stub 心跳 15 行，`uptime=5s` 至 `75s`。 |
| `qemu-4vm-vm-fault-isolation` | PASS | 故障隔离回归。 |
| `qemu-4vm-ipc` | PASS | 6 通道 IPC；primacy 心跳 `uptime=5s`，未依赖 vtimer。 |
| `qemu-4vm-image-reject` | PASS | kind 不匹配等 staging 拒绝对照保持。 |
| `qemu-4vm-image-reload-reject` | PASS | 重载/Build-failed 路径保持。 |
| `qemu-4vm-staging-hidden` | PASS | staging 不可见性保持。 |

`qemu-4vm-full` 的 `murus/target/test-qemu-4vm-full-logs/uart1.log` 有 370 条 `[   x.yyyyyy]` 时间戳行，例子：

```text
[guest2] [    0.000000] Booting Linux on physical CPU 0x0000000000 [0x410fd083]
[guest1] [    0.000000] Linux version 6.18.68 ...
```

只剥离“平台标签之后、内核正文之前”的可选时间戳前缀，匹配内容仍是原断言文本。`test-full.py` 另外显式要求至少一条带时间戳的 Linux 行，因此时间戳可观测性不会靠“容忍前缀”被静默丢失。

## 5. 串口心跳与注入兼容

### 5.1 实现

- 心跳位于 `murus/crates/guest-stub/src/entry.s`，使用 EL1 可访问的 `CNTFRQ_EL0`/`CNTVCT_EL0`，周期为 5 秒，向该 VM 的虚拟 PL011 输出 `[<vm>] stub alive uptime=<N>s`；不新增 HVC，不依赖 vtimer 中断，因此 IPC stub 同样生效。
- 初始化在 `guest_loop` 之前完成，为心跳预留 48 字节栈行缓冲；`guest_loop` 的第一个指令保持为 `ldr x20, [x19]`，`x19` 仍是计数器地址，`test-stage2-fault.py` 的注入点语义不变。
- 心跳输出通过一次 `stub_print` 完成，`stub_print` 在每条完整行期间关 IRQ（`daifset #2`）并在返回前恢复，保持行原子性。心跳只使用 EL1 中断保存的寄存器与栈空间，未新增 `unsafe` Rust，未改变 EL2 接口。
- `primacy` 扁平镜像 raw 3,077 字节，远低于分区偏移 `0x1000` 的 guest counter。`test-ipc.py` 断言 IPC stub 的 `[primacy] stub alive uptime=5s`。

### 5.2 证据

- `qemu-4vm-vm-restart` 的 `murus/target/test-qemu-4vm-vm-restart-logs/vm-uart.log` 记录 `[primacy] stub alive uptime=5s` 到 `75s` 共 15 行。
- `qemu-4vm-ipc` 的 `murus/target/test-qemu-4vm-ipc-logs/uart.log` 记录 `[primacy] stub alive uptime=5s`。
- `qemu-4vm-full` 的 Linux printk 时间戳证据见 §4.3；`CONFIG_PRINTK_TIME` 已在 `guests/kernel/murus-defconfig` 启用并列入 required options。

### 5.3 stage2 注入工具修正（不改 ELF 注入语义）

`guest_loop` 前移心跳准备代码后，原工具在删除断点后直接 `continue`，会在注入寄存器生效前与 vCPU 的截获/续跑路径产生时序竞争，导致注入偶发未生效。修正只改测试工具：仍断在 `guest_loop`、仍写入 `$x19 = 0x10000000`，删除断点后先 `stepi` 一步，让第一条 `ldr x20, [x19]` 在继续处理前取到注入值，再继续运行。复跑得到预期的 guest data abort、`TEST FAIL` 与 QEMU 非零退出；EL2 故障路径本身未改。

## 6. `service-vm` 解耦

- service 镜像改用 `service-vm/rootfs/init` 作为 `/init`，只包含 service 后端与 service rootfs/`/usr` overlay；不再把 guest 测试/console 逻辑编入 service rootfs。
- guest1/guest2 镜像改用 `guests/rootfs/init.guest`，只带各自 guest rootfs 与测试载荷，不包含 `murus-service` 或 service overlay。
- 兼容 `guest-linux.img` 仍由旧共享 `guests/rootfs/init` 与合并 rootfs 生成，用于 M8 之前的现有场景；`verify-artifacts.py` 明确检查角色间载荷互斥。
- service 镜像直接启动输出 `murus-role: service`、`[service] linux booted`；其 `/init` 在 `murus.virtio=` 存在时启动 `/usr/bin/murus-service`，否则保持存活，不因缺少 guest console/test 载荷而退出。

## 7. 文档同步

- `docs/murus-archive/design/aou-assumptions.md` 新增 AOU-042，区分“角色标记是构建/观测契约”和“EL2 只按 kind 校验”，并记录 QEMU 证据与 Phase 2 真板身份/签名残留。
- `architecture-freeze.md` 与 `phase2-preflight.md` 更新 M7 已实现状态；真板前置项保持未勾选，M8 配置切换仍未开始。
- `guests/README.md`、`guests/kernel/README.md`、`murus/doc/user/scenarios.md`、`murus/CHANGELOG.md`、`service-vm` 文档均已同步。
- 文档未新增需求 ID；`requirements.md`/`traceability-report.md` 保持 95/26/69/0。

## 8. 未完成、偏差与风险

1. **M8 未开始**：11 份含 Linux VM 的配置仍指向 `guest-linux.img`，未切到角色镜像；`scenarios.json` 的 staging 映射也仍是共享镜像。角色镜像目前由直接启动和构建自检覆盖，尚未在 4-VM 场景中按 VM 角色装载。
2. **`qemu-4vm-irq` 的映射需在 M8 单独处理**：该配置 4 个 VM 均为 Linux 占位，其中 primacy 位置也是 Linux 镜像，不能机械地按“primacy → `primacy-stub.img`”替换。
3. **CI 未在本机执行**：CI 声明的 QEMU 是 10.2.1，本机为 11.1.3；本报告只记录本地版本结果，不宣称 CI 通过。
4. **CI 影响**：`qemu-guest-scenarios` 仍是 22 个场景，场景配置未切换；setup 阶段会多构建角色 Image/rootfs/initramfs 并上传更多产物，60 分钟超时本身未改。本机 `build-all` 3m23.771s，仅作本地时长记录，不虚报 CI 分钟数。
5. **角色标记不是安全边界**：同 kind 镜像互换可被 EL2 接受；M8 只能把它作为运行时观测/身份断言，不得写成“EL2 拒绝同 kind 互换”。不同 kind 的拒绝由既有 `qemu-4vm-image-reject` 覆盖。
6. **真板 Phase 2 残留**：staging 布局/引导器可信加载、角色镜像签名/身份、真板链的独立替换与内存/性能证据未做，AOU-042 已登记。
7. **stage2 测试工具修正**：仅测试侧 `stepi` 时序修正；已在报告中保留原因与复跑证据，EL2 注入路径未改。

## 9. M8 入口条件

M8 开始时需要：

- 每份 Linux 场景配置的每个 VM/shim 指定角色镜像：bare-metal primacy 用 `tarball/artifacts/primacy-stub.img`（kind 2）；Linux 角色用对应的 `service-linux.img`/`guest1-linux.img`/`guest2-linux.img`（kind 3）；`qemu-4vm-irq` 等全部为 Linux 的配置按角色映射，不按配置名机械替换。
- `scenarios.json` 的 `staging` 源路径与新镜像一一对应，`artifact_files` 覆盖构建产物；precheck 必须能发现缺角色镜像。
- 场景断言使用 `/etc/murus-role`、`murus-role: <role>`、启动标记与 `stub alive uptime=` 做每 VM 身份观测；这些断言只作观测，不作 EL2 认证。
- 复核 `guest-linux.img` 是否仍有消费者；删除共享过渡镜像前先完成 11 份配置切换、CI `qemu-guest-scenarios` 与文档/场景计数更新。
- 重跑全部场景（含重启/隔离/镜像拒绝/重载），并保留 QEMU 版本与 CI 记录。

## 10. 结论

M7 已完成：4 份角色 MURU 包装镜像独立构建且自检 PASS，service/guest 载荷不再混装，`primacy` 从 `murus` guest-stub 构建并保持 4 KiB 内；角色内容、标签和身份标记可机判；stub 5 秒串口心跳在单机、IPC 与重启场景生效，Linux printk 时间戳在 4-VM 场景可见；`make check` 与关键 QEMU 场景均已复跑通过。11 份场景配置切换与真板契约验证按计划留给 M8/M9。
