# Murus 2026-12-22 重构 — 批次 0：契约冻结、坐标复核与执行计划（只读门）

- 执行日期：2026-12-25
- 范围：仅批次 0；只读。未修改任何受跟踪文件，未执行 `git add`/`git commit`，未运行会改动工作树的构建。
- 唯一规范真值：`murus-archive/refactor-2026-12-22/开发机重构提示词-2026-12-22.md`
- 本批子提示词：`murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/00-契约与坐标复核.md`
- 历史台账（仅背景，不驱动改动）：`murus-archive/refactor-2026-12-22/开发机问题交接-2026-12-21.md`
- 结论：本批未发现必须中止的“总纲 ↔ 代码/配置事实”硬冲突；发现若干需负责人确认的约定与基线差异（§6.3），均不改变 4-VM 契约。基线 commit 与 00 记录不同，按总纲 §0“以新提交为准”采用实际 HEAD，并在本文记录。

> 说明：本文件唯一写入位置是 `~/work/Hypervisor/docs/murus-refactor/run/00-plan-and-coordinates.md`。`docs/` 是独立 git 仓库，该路径此前不存在；写入后它是 untracked 文件，不污染受跟踪文件（证据见 §7）。

---

## 0. 结论摘要

1. **4-VM 契约已冻结**：`primacy(0,pCPU0) / service(1,pCPU1) / guest1(2,pCPU2) / guest2(3,pCPU3)`，全场景同一槽位、同一 name、同一 `boot_group`、同一 pCPU；Linux 场景 5 vCPU / 4 pCPU，`guest2` 2 vCPU@TDM；全 stub 场景 4 vCPU、不启 TDM；核心/校验器不硬编码 4。
2. **内存布局采用统一目标**：`primacy 0x50000000/128M`、`service 0x58000000/256M`、`guest1 0x68000000/256M`、`guest2 0x78000000/1G`；所有分区、IPC、UART、virtio queue、SMMU/PCIe 窗口、EL2 栈均落在不重叠区间（§4.5）。
3. **关键重算值**：`guest2` UART IRQ 35→**39**（让出 35..38 给 PCIe legacy INTx）；IPC 6 通道基址 **0xB9000000 + i×0x2000**、IRQ **52..57**；SMMU 场景 service 迁到 index1/pCPU1，shim=0x60000000、descriptor=0x65000000、stream_table=0x66000000、DTB=0x67ffe000；virtio queue 统一迁到 guest1 分区内 0x68f00000/0x68f10000/0x68f20000。
4. **配置旧→新映射表完整**（§3）；`qemu-4vm-full`、`qemu-4vm-irq`、`qemu-4vm-single-uart` 为新增配置草案（§4.3），批次 1/5/6 落地。
5. **场景/脚本/CI 契约完整**（§5）；本批不写代码，批次 1–7 前置/风险/不变量见 §6。
6. **无跟踪文件改动**（§7）；`docs` 仓库唯一新增 untracked 文件为本交付物。

---

## 1. 环境与基线事实（实际命令输出摘要）

### 1.1 仓库状态

命令：`git -C <repo> branch --show-current; git -C <repo> rev-parse --short HEAD; git -C <repo> status --short`

| 仓库 | 分支 | 实际 HEAD | 00/总纲期望 | 工作树 | 备注 |
|---|---|---|---|---|---|
| `murus` | `develop` | `c3cf9f0` | `cf0cd0e` | 干净 | `develop...gitee/develop [ahead 1]`；新提交为 2026-12-22 Phase 1 handoff 文档归档；按 §0 以新提交为准 |
| `guests` | `develop` | `ea13e22` | `ea13e22` | 干净 | `artifacts.lock` 为受跟踪文件且当前干净；00 期望为 `M`，实际未改动；见 §1.4 |
| `service-vm` | `develop` | `39f6caf` | `39f6caf` | 干净 | 一致 |
| `manifest` | `develop` | `8eb6d5e` | `8eb6d5e` | 干净 | 一致 |
| `docs` | `develop` | `de66fce` | `de66fce` | 干净 | 本交付物写入后为 untracked |
| `review` | `main` | `5359a2e` | `482921d` | 干净 | 实际为新提交；按 §0 以新提交为准；交付物不涉及代码改动 |

### 1.2 QEMU / GDB / 工具链

| 项目 | 实际检查 | 结果 |
|---|---|---|
| QEMU | `~/.local/qemu/bin/qemu-system-aarch64 --version` | **11.1.3**；不在 `PATH`；Makefile 通过 `QEMU_HOME` 指向它；CI 期望 **10.2.1** |
| GDB | `~/.local/gdb-aarch64/bin/aarch64-elf-gdb --version` | GNU gdb **14.2**，可用 |
| GDB（备选） | `~/.local/aarch64-unknown-linux-gnu/bin/aarch64-unknown-linux-gnu-gdb` | 失败：dyld 缺 `/usr/local/opt/python@3.14/Frameworks/Python.framework`；不可用 |
| Rust | `~/.cargo/bin/rustc --version` / `cargo --version` | 1.100.0 / 1.100.0；`rustc`/`cargo` 不在默认 `PATH`，Makefile 导出 `~/.cargo/bin` |
| Rust 仓库工具链 | `murus/rust-toolchain.toml` | channel **1.99.1**，targets 含 `aarch64-unknown-none` |
| Clang | `/usr/bin/clang --version` | Apple clang 14.0.0；`--target=aarch64-unknown-none` 汇编探测成功 |
| musl 交叉编译 | `command -v aarch64-linux-musl-gcc` 等 / 检查 `~/.local` | `PATH` 未发现 musl gcc；`/opt/musl/bin` 不存在；`~/.local/aarch64-unknown-linux-gnu/bin` 有 glibc `aarch64-linux-gnu-gcc 15.2.0` |
| `nc` | `command -v nc` | `/usr/bin/nc` 存在（控制台目标使用） |
| QEMU 本地启动 | `--version` 与帮助检查 | 本地有 11.1.3；未做修改工作树的构建，仅版本/帮助探测 |

### 1.3 工件与 tarball

`tarball/m3` 实际列表：

| 工件 | 存在 | 备注 |
|---|---|---|
| `Image` | 是 | 大小 12,054,536；Linux 内核 |
| `guest-linux.img` | 是 | 12,054,600 |
| `initramfs.cpio.gz` | 是 | — |
| `busybox` | 是 | — |
| `murus-ipc-test` | 是 | 测试二进制 |
| `murus-service` | 是 | 599,464 |
| `murus-service.new` | 是 | 3,008,128 |
| `rootfs.ext2` | 是 | — |
| `vsock-test` | 是 | — |
| `SHA256SUMS` | 是 | — |

- 现有 `guests/scripts/build-all.sh` 末尾调用 `verify-artifacts.py --write-lock`，会写 `guests/artifacts.lock`；批次 5 移除，改为版本化未跟踪 `SHA256SUMS`。
- `guests` 的 `artifacts.lock` 当前是 tracked 且 clean（见 §1.4）。

### 1.4 与 00 记录的差异（均为实际命令核对结果）

| 项 | 00/总纲期望 | 实际 | 处理 |
|---|---|---|---|
| `murus` HEAD | `cf0cd0e` | `c3cf9f0`（更新的提交） | 按总纲 §0“以新提交为准”，不修改、不回退；报备 |
| `guests` 工作树 | `artifacts.lock` 为 `M` | 工作树 clean，`artifacts.lock` clean | 不人为制造修改；按总纲 §0 以实际为准；报备 |
| `review` HEAD | `482921d` | `5359a2e`（更新） | 按 §0 以新提交为准；本批不触碰 review |
| QEMU 版本 | CI 10.2.1；本机 11.1.3 | 本机 11.1.3；CI 10.2.1 | 控制台/CI 需双版本兼容（批次 4/5） |
| musl 工具链 | 未在 00 中列为事实 | 本机未发现 musl gcc；`install-musl-toolchain.sh` 存在但需网络/glibc 交叉；`aarch64-linux-gnu-gcc 15.2.0` 的 `-static` 链接探测成功；当前 `tarball/m3` 工件含 `GLIBC_PRIVATE`/`GLIBC_TUNABLES`（glibc 静态） | 不是本地重建的硬阻塞（`build-all.sh` 回退 glibc）；但总纲/CI 的验收工具链为 musl，见 §6.3 Q13 |

### 1.5 关键命令日志（摘要）

```text
git -C murus branch --show-current ; git -C murus rev-parse --short HEAD ; git -C murus status --short
  -> develop ; c3cf9f0 ; (empty)
git -C murus rev-list --left-right --count develop...gitee/develop
  -> 1       0
git -C guests branch --show-current ; git -C guests rev-parse --short HEAD ; git -C guests status --short
  -> develop ; ea13e22 ; (empty)
git -C service-vm rev-parse --short HEAD ; git -C manifest rev-parse --short HEAD
  -> 39f6caf ; 8eb6d5e
git -C docs branch --show-current ; git -C docs rev-parse --short HEAD ; git -C docs status --short
  -> develop ; de66fce ; (empty)
git -C review branch --show-current ; git -C review rev-parse --short HEAD ; git -C review status --short
  -> main ; 5359a2e ; (empty)
~/.local/qemu/bin/qemu-system-aarch64 --version
  -> QEMU emulator version 11.1.3
~/.local/gdb-aarch64/bin/aarch64-elf-gdb --version
  -> GNU gdb (GDB) 14.2
~/.cargo/bin/rustc --version ; ~/.cargo/bin/cargo --version
  -> rustc 1.100.0 ; cargo 1.100.0
/usr/bin/clang --version
  -> Apple clang version 14.0.0
command -v aarch64-linux-musl-gcc aarch64-linux-gnu-gcc musl-gcc nc
  -> (前 3 个无输出) ; /usr/bin/nc
ls tarball/m3
  -> Image guest-linux.img initramfs.cpio.gz busybox murus-ipc-test murus-service
     murus-service.new rootfs.ext2 vsock-test SHA256SUMS
```

> 注：`make` 目标未在批次 0 执行，避免任何可能改动工作树的构建；上表均为环境/只读检查。

---

## 2. 契约冻结（总纲关键点）

### 2.1 4-VM 命名、槽位、载荷矩阵

| 槽位 | name | 固定属性 | 允许 kind | 备注 |
|---|---|---|---|---|
| 0 | `primacy` | 1 vCPU、pCPU 0、`safety=true` | stub（优先）或 Linux | 自包含、不得依赖 service/SMMU；不得被 shim 窗口阻塞 / 为 shim 改配置后门 |
| 1 | `service` | 1 vCPU、pCPU 1 | Linux | Linux 只有 service 完成两阶段（无中断 shim → 审计/lock/探测完成后进入 Linux）；唯一 SMMU owner |
| 2 | `guest1` | 1 vCPU、pCPU 2 | Linux | 普通 guest |
| 3 | `guest2` | 2 vCPU（Linux 场景）、pCPU 3 | Linux | TDM：period_us=2000，vcpu0/vcpu1 各 budget_us=1000 |

- 顺序 = 槽位 = 配置定义顺序 = `boot_group` members 顺序 = 日志/pCPU/console 焦点顺序。
- 全 stub 场景（`qemu-4vm`）4 VM 全 stub、`guest2` 1 vCPU、不启 TDM、无 guest 工件。
- Linux 场景：5 vCPU / 4 pCPU；`guest2` 2 vCPU@TDM。
- 4-VM 是场景/配置约定，不是核心实现假设：核心、校验器、启动代码不得硬编码 VM 数=4/名称=`primacy|service|guest1|guest2`；banner/Plan/console 自描述。
- 启动偏序：`primacy` 先于 `service`，`service` 先于 `guest1/guest2`；`guest1/guest2` 不指定先后。现有实现按 index 顺序 `PSCI CPU_ON`（后两者在 `service` online 后启动），不新增“等待锁完成”屏障或 `boot_group` 分阶段；总纲 §2.1 要求不改变该语义。是否需在 EL2 等待 service 的 SMMU lock 完成见 §6.3 Q6（按总纲字面**不新增屏障**，但需负责人确认测试判据）。
- 旧→新名称映射（此行为槽位承接关系，按新槽位承接旧位置，不是身份改名；身份迁移见总纲 §2.1）：`instrument→primacy`、`adas→service`、`service→guest1`、`android→guest2`；`ipc-tx/ipc-rx` 迁入新 IPC 场景的 `primacy/guest1/guest2`；不保留旧名作为最终标识。历史追溯字符串仅可出现在允许的映射/追溯表。
- 角色期望：`primacy` 首选 stub；`guest1/guest2` 必须 Linux；`service` 必须 Linux。Init 不得硬编码 `[adas]`；启动期由 `murus.role=service` 与通用 guest 角色驱动，`/chosen/bootargs` 传角色。核心/EL2 只派生角色，不硬编码 4 个 VM 名。

### 2.2 顶层命令 / 场景 / CI 契约

- 顶层动作：`help`、`build`、`run [SCENARIO=qemu-4vm]`、`test [SCENARIO=...]`、`check`、`debug`、`clean`。
- `make test` 不接 `SCENARIO` 时只跑 host 单测/检查，不启 QEMU；`make help` 不启 QEMU。
- 所有无前缀旧目标/别名删除；所有场景/目标使用 `qemu-4vm*` 命名。
- `run`/`build` 负责 Plan 打印与缺工件早失败（免工件场景除外）；打印真实执行计划，不自称已执行；无静默 skip/fallback。
- 平台动作（`build/run/test/debug/check`）在平台后端上泛化，QEMU 是其中一例；非 QEMU 平台仍保留目标，明确失败/说明，不把 QEMU 参数固化进场景语义。
- CI 两个逻辑 job（总纲 §6.1，批次 5 落地；当前为 3 个旧 job，见 §5.5）：
  - `build-and-test`：所有事件；不 checkout 兄弟仓库/不建 guest 工件；做格式、clippy、host 单测、doctest、追溯、ABI、fp-audit、非法配置夹具；运行 `qemu-4vm-smoke`、`qemu-4vm-stage2-fault`、`qemu-4vm-nested-el2-fault`（均免工件）；真实 QEMU 下失败即 job 失败；保留既有检查。
  - `qemu-guest-scenarios`：push develop / nightly / dispatch；一次 checkout `guests`、`service-vm`、一次安装依赖、一次 guest 工件构建；用场景级目标/脚本跑全部工件场景（`qemu-4vm-virtio`、IPC、TDM、完整、fault、console/单串口）；下游只用本次输出，不重建 guest；Job summary/manifest 列出场景/版本/工件摘要/结果。
- `make check` 为本地统一入口，覆盖该机可执行静态/动态检查；CI 两 job 等价职责（按可用工具执行）。
- CI 当前 3 job（`build-and-test` / `m3-end-to-end` / `m4-end-to-end`）与 3-VM 硬编码断言需在批次 5 改；`build-and-test` 当前含 `make test-run`（30s）、stage2/nested（各 60s）、`vms=3`、`vm=[0-2]`、`core=0..2`、`instrument adas service` 标签断言。

### 2.3 只读/范围约束（与总纲 §1 一致）

- 本批只读；不修改任何受跟踪文件；不改总纲/README/ADR/配置/脚本/CI；不生成 `artifacts.lock`；不 `git add/commit`。
- 后续批次各自单独会话、独立 commit/PR；不跳过 hooks/检查；提交信息传统格式；不跨无关仓库改动。
- 不新增 guest hypercall（批次 3 只用既有 HVC#4；批次 6 的 HVC#6 属 INV-7，不属 IPC；批次 7 不改 guest 调用接口）。
- 不扩大到 `MAX_IPC_CHANNELS`；IPC ring/EL2 不负载荷。
- 平台接口需要 `platform-trait` EVOLUTION 时同步冻结文档/ADR/边界/追溯，不破坏现有实现/ABI。

### 2.4 配置语义与命名

- 配置文件名改为场景名；`[hypervisor] name` 对**被复用**的配置保持既有值（避免改变既有输出/旧配置身份）；新配置使用语义新 name；所有 EL2/guest 期望输出与断言按语义名；不保留 `M3/M4/M5/SA-003/SA-004` 作为最终标识（仅保留追溯/映射表）。
- 不同场景的差异由配置值、脚本/载荷与 `make` 参数表达，不由 EL2 额外注入场景名/“场景专用 EL2 语义”。
- `qemu-4vm-full` 的 `sa004_test`、`inject_unauthorized`、`tdm_measure` 必须为 **false**。
- 禁止“只有 qemu-4vm 场景才知道 4 个 VM”的元数据构建语义；场景元数据必须单一真值、help 同步。
- 禁止同场景只删掉 `SCENARIO` 就误走别的配置；默认 `qemu-4vm` 要显式。

---

## 3. 00 §3.1 配置旧→新映射

| 旧文件 | 新文件 / 场景 | 沿用 `[hypervisor] name` | 旧 VM（index） | 新 VM（index） | 旧核心语义 | 批次 | 备注 |
|---|---|---|---|---|---|---|---|
| `default.toml` | `qemu-4vm.toml` | `default` | instrument0/adas1/service2 | primacy0/service1/guest1/guest2 | 3 VM → 4 VM | 1 | **批次 1 将 `default.toml` 扩为 4 VM 全 stub**；`primacy` stub；无 TDM/IPC/SMMU；本表新 VM 为四槽位 |
| `m3.toml` | `qemu-4vm-virtio.toml` | `m3` | instrument0/adas1/service2 | primacy0/service1/guest1/guest2 | 3 VM → 4 VM；virtio owner guest1 | 1/5 | guest2 2 vCPU@TDM；`test-virtio.py` |
| `m3-sa004.toml` | `qemu-4vm-service-fault-isolation.toml` | `m3-sa004` | 同 m3 + `sa004_test` | 同 virtio | 4 VM；`sa004_test=true` | 1/5 | `test-service-fault-isolation.py` |
| `m3-console.toml` | `qemu-4vm-console.toml` | `m3-console` | 同 m3 + `console_escape=1`/`console_shell=true` | 同 virtio | 4 VM + console | 1/4/5 | 双 UART 场景；`test-console.py` |
| `m4.toml` | `qemu-4vm-smmu-pcie.toml` | `m4` | instrument0/adas1/service2 | primacy0/service1/guest1/guest2 | 3 VM → 4 VM；SMMU owner service(index1) | 1/2/5 | service 由 index2/pCPU2 迁 index1/pCPU1；两阶段 |
| `m4-sa003.toml` | `qemu-4vm-smmu-audit-reject.toml` | `m4-sa003` | 同 m4 + `inject_unauthorized` | 同 smmu | 4 VM；审计拒绝 | 1/2/5 | `test-smmu.py` audit-reject 模式 |
| `m5.toml` | `qemu-4vm-tdm.toml` | `m5` | instrument0/adas1/service2/android3 | primacy0/service1/guest1/guest2 | 4 VM，android2@TDM | 1/5 | `test-tdm.py` |
| `m5-measure.toml` | `qemu-4vm-tdm-budget.toml` | `m5` | 同 m5 + `tdm_measure` | 同 tdm | 4 VM；测预算 | 1/5 | `test-tdm.py` 预算模式 |
| `ipc.toml` | `qemu-4vm-ipc.toml`（合并） | `ipc-test`（新 merge 名） | ipc-tx0/ipc-rx1 | primacy0/service1/guest1/guest2 | 2 bare-metal 1 通道 → 4 VM 6 通道 | 1/3/5 | 需 guest 工件；CI 移至 qemu-guest-scenarios |
| `ipc-linux.toml` | 同上（合并） | 同上 | instrument0/adas1/service2 | 同上 | 2 Linux 1 通道 → 同上 | 1/3/5 | `ipc_test=true`；端点由 DTB/descriptor |
| 无 | `qemu-4vm-single-uart.toml` | 新名 `qemu-4vm-single-uart` | — | 同上 | 单 UART | 4/5 | 目标单物理 UART；配置字段待确认（§6.3 Q4） |
| 无 | `qemu-4vm-irq.toml` | 新名 `qemu-4vm-irq` | — | 同上 | 4 VM 全 Linux；2 个 virtio-mmio | 6 | 不开 pcie/smmu/shim；无 IPC；独立配置 |
| 无 | `qemu-4vm-full.toml` | 新名 `qemu-4vm-full` | — | 同上 | 累积：stub+Linux×3、TDM、IPC、SMMU/PCIe、virtio、console | 1/5/7 | test-only 开关全 false；批次 7 预留 allowlist |

> 注：表中 `guest1/guest2` 的 `qemu-4vm` 行系“批次 1 的 4-VM 全 stub 目标”；当前 `default.toml` 仍是 3 VM（见 §4.4 变更矩阵，批次 1 改）。`qemu-4vm` 的 `guest2` 在 stub 场景为 1 vCPU、无 TDM。

---

## 4. 00 §3.2 每配置 4-VM 坐标表、内存/IRQ 无重叠核对

### 4.1 统一目标布局（所有新配置共用；旧值→新值的依据见 §4.4）

- `[memory] base=0x40000000 size=0x80000000`（2 GiB guest RAM，沿用）。
- `[hypervisor] name` 见 §3；`console_escape` 默认 0x01，`console_shell` 默认 false。
- `[[boot_group]] id=0 members=[primacy,service,guest1,guest2]`。
- `[vm]` 槽位：`primacy` index0 pCPU0、`service` index1 pCPU1、`guest1` index2 pCPU2、`guest2` index3 pCPU3。
- `safety=true` 仅 `primacy`；`guest2` 仅 Linux 场景 2 vCPU，TDM 仅 `guest2`。
- 图像：`guest-stub`（stub）或 `../../../../tarball/m3/Image`（Linux）；shim 场景另有 `[shim] image="smmu-shim"`。
- `uart`：`0x0a000000/32`（primacy）、`0x0a001000/33`（service）、`0x0a002000/34`（guest1）、`0x0a003000/39`（guest2）。
- Linux DTB：`primacy 0x57ffe000`、`service 0x67ffe000`、`guest1 0x77ffe000`、`guest2 0xB7ffe000`（=各分区 base+size-0x2000）；stub 无 DTB。
- 全场景 `smp=true`。

### 4.2 每配置 4-VM 完整表（目标值）

缩写：`S`=`guest-stub`；`I`=`../../../../tarball/m3/Image`；`—`=该字段不适用（stub 无 DTB、无 TDM 等）。`bg` 全为 0。

| 配置 | idx | name | kind | vCPU | pCPU | RAM base/size | UART base/IRQ | descriptor_base | image | TDM | DTB | safety |
|---|---:|---|---|---:|---:|---|---|---|---|---|---|---|
| **qemu-4vm** | 0 | primacy | stub | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0x50006000 | S | — | — | true |
| | 1 | service | stub | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0x58006000 | S | — | — | false |
| | 2 | guest1 | stub | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0x68006000 | S | — | — | false |
| | 3 | guest2 | stub | 1 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0x78006000 | S | — | — | false |
| **qemu-4vm-virtio** | 0 | primacy | stub | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0x50006000 | S | — | — | true |
| | 1 | service | Linux | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0 | I | — | 0x67ffe000 | false |
| | 2 | guest1 | Linux | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0 | I | — | 0x77ffe000 | false |
| | 3 | guest2 | Linux | 2 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0 | I | 2 slots（见 §4.3） | 0xB7ffe000 | false |
| **qemu-4vm-service-fault-isolation** | 0 | primacy | stub | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0x50006000 | S | — | — | true |
| | 1 | service | Linux | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0 | I | — | 0x67ffe000 | false |
| | 2 | guest1 | Linux | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0 | I | — | 0x77ffe000 | false |
| | 3 | guest2 | Linux | 2 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0 | I | 2 slots | 0xB7ffe000 | false |
| **qemu-4vm-console** | 0 | primacy | stub | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0x50006000 | S | — | — | true |
| | 1 | service | Linux | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0 | I | — | 0x67ffe000 | false |
| | 2 | guest1 | Linux | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0 | I | — | 0x77ffe000 | false |
| | 3 | guest2 | Linux | 2 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0 | I | 2 slots | 0xB7ffe000 | false |
| **qemu-4vm-single-uart** | 0 | primacy | stub | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0x50006000 | S | — | — | true |
| | 1 | service | Linux | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0 | I | — | 0x67ffe000 | false |
| | 2 | guest1 | Linux | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0 | I | — | 0x77ffe000 | false |
| | 3 | guest2 | Linux | 2 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0 | I | 2 slots | 0xB7ffe000 | false |
| **qemu-4vm-smmu-pcie** | 0 | primacy | stub | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0x50006000 | S | — | — | true |
| | 1 | service | Linux | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0x65000000 | I | — | 0x67ffe000 | false |
| | 2 | guest1 | Linux | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0 | I | — | 0x77ffe000 | false |
| | 3 | guest2 | Linux | 2 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0 | I | 2 slots | 0xB7ffe000 | false |
| **qemu-4vm-smmu-audit-reject** | 0 | primacy | stub | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0x50006000 | S | — | — | true |
| | 1 | service | Linux | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0x65000000 | I | — | 0x67ffe000 | false |
| | 2 | guest1 | Linux | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0 | I | — | 0x77ffe000 | false |
| | 3 | guest2 | Linux | 2 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0 | I | 2 slots | 0xB7ffe000 | false |
| **qemu-4vm-ipc** | 0 | primacy | stub | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0x50006000 | S | — | — | true |
| | 1 | service | Linux | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0 | I | — | 0x67ffe000 | false |
| | 2 | guest1 | Linux | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0 | I | — | 0x77ffe000 | false |
| | 3 | guest2 | Linux | 2 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0 | I | 2 slots | 0xB7ffe000 | false |
| **qemu-4vm-tdm** | 0 | primacy | stub | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0x50006000 | S | — | — | true |
| | 1 | service | Linux | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0 | I | — | 0x67ffe000 | false |
| | 2 | guest1 | Linux | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0 | I | — | 0x77ffe000 | false |
| | 3 | guest2 | Linux | 2 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0 | I | 2 slots | 0xB7ffe000 | false |
| **qemu-4vm-tdm-budget** | 0 | primacy | stub | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0x50006000 | S | — | — | true |
| | 1 | service | Linux | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0 | I | — | 0x67ffe000 | false |
| | 2 | guest1 | Linux | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0 | I | — | 0x77ffe000 | false |
| | 3 | guest2 | Linux | 2 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0 | I | 2 slots | 0xB7ffe000 | false |
| **qemu-4vm-full** | 0 | primacy | stub | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0x50006000 | S | — | — | true |
| | 1 | service | Linux | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0x65000000 | I | — | 0x67ffe000 | false |
| | 2 | guest1 | Linux | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0 | I | — | 0x77ffe000 | false |
| | 3 | guest2 | Linux | 2 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0 | I | 2 slots | 0xB7ffe000 | false |
| **qemu-4vm-irq** | 0 | primacy | Linux | 1 | 0 | 0x50000000/0x08000000 | 0x0a000000/32 | 0 | I | — | 0x57ffe000 | true |
| | 1 | service | Linux | 1 | 1 | 0x58000000/0x10000000 | 0x0a001000/33 | 0 | I | — | 0x67ffe000 | false |
| | 2 | guest1 | Linux | 1 | 2 | 0x68000000/0x10000000 | 0x0a002000/34 | 0 | I | — | 0x77ffe000 | false |
| | 3 | guest2 | Linux | 2 | 3 | 0x78000000/0x40000000 | 0x0a003000/39 | 0 | I | 2 slots | 0xB7ffe000 | false |

说明：
- 表中“同上”在对应配置内沿用 4.1 的统一区间；每一行都有确定的 RAM/UART/DTB。
- `qemu-4vm` 全 stub：`guest2` 1 vCPU、无 TDM；其余配置的 `guest2` 2 vCPU + TDM。
- `qemu-4vm-irq` 的 4 VM 全 Linux（按总纲 §2.3/§6.2.14），descriptor 全 0；仅 `primacy` 与 `guest2` 各 1 个 virtio-mmio。
- `descriptor_base=0` 的 Linux VM 不写/不用 EL2 descriptor；Linux 通过 DTB 获取端点/角色（批次 3 需确认端点表是否也写 Linux descriptor，见 §6.3 Q3）。

### 4.3 每配置设备 / IRQ / SMMU / shim / PCIe / 特性（目标值）

| 配置 | virtio（owner, reg, queue, doorbell, irq） | IPC | SMMU/shim | PCIe | `[[irq]]` 路由 | `[hypervisor]` 关键开关 |
|---|---|---|---|---|---|---|
| `qemu-4vm` | — | — | — | — | 32→primacy, 33→service, 34→guest1, 39→guest2 | 无 |
| `qemu-4vm-virtio` | 3×guest1：blk reg 0x0b000000 queue 0x68f00000 doorbell 0x0b000050 irq48；net 0x0b001000/0x68f10000/0x0b001050/49（mac 52:54:00:12:34:56）；vsock 0x0b002000/0x68f20000/0x0b002050/50 | — | — | — | +48/49/50→guest1 | `name="m3"` |
| `qemu-4vm-service-fault-isolation` | 同上 | — | — | — | 同上 | `name="m3-sa004"`; `sa004_test=true` |
| `qemu-4vm-console` | 同上 | — | — | — | 同上 | `name="m3-console"`; `console_escape=1`, `console_shell=true` |
| `qemu-4vm-single-uart` | — | — | — | — | 32/33/34/39 | `console_escape=1`, `console_shell=true`, `single_uart=true`（新增字段） |
| `qemu-4vm-smmu-pcie` | 同上 | — | owner service；base 0x09050000/size 0x20000；stream_table 0x66000000；log2size 6；shim load/entry = service+0x08000000=0x60000000；shim image `smmu-shim` | ecam_pa 0x4010000000 / ecam_ipa 0xC0000000 / ecam_size 0x10000000；mmio_pa 0x10000000 / mmio_size 0x2EFF0000；mmio64_pa 0x8000000000 / mmio64_ipa 0xE0000000 / mmio64_size 0x10000000；io_pa 0x3EFF0000 / io_size 0x10000；devices blk rid 0x08/net 0x10/serial 0x18，bypass=false | +35/36/37/38→service | `name="m4"`; `inject_unauthorized=false` |
| `qemu-4vm-smmu-audit-reject` | 同上 | — | 同上 | 同上 | 同上 | `name="m4-sa003"`; `inject_unauthorized=true` |
| `qemu-4vm-ipc` | — | 6 通道，base=0xB9000000+i×0x2000 (i=0..5)，8 KiB；IRQ 52..57；端点（见下） | — | — | +52→guest1, 53→primacy, 54→guest2, 55→primacy, 56→guest2, 57→guest1 | `ipc_test=true`; `console_shell=false` |
| `qemu-4vm-tdm` | 3×guest1（同 virtio） | — | — | — | +48/49/50→guest1 | `name="m5"` |
| `qemu-4vm-tdm-budget` | 同上 | — | — | — | 同上 | `name="m5"`; `tdm_measure=true` |
| `qemu-4vm-full` | 3×guest1（同 virtio） | 6 通道（同 ipc） | 同 smmu-pcie | 同 smmu-pcie | 32/33/34/39 + 35..38 + 48..50 + 52..57 | `name="qemu-4vm-full"`; `console_escape=1`, `console_shell=false`（建议值，见 Q5）, `ipc_test=true`; `sa004_test=false`, `inject_unauthorized=false`, `tdm_measure=false`; 批次7 allowlist 预留 |
| `qemu-4vm-irq` | 2×：primacy blk reg 0x0b000000 queue 0x50700000 doorbell 0x0b000050 irq40；guest2 blk reg 0x0b001000 queue 0x78f00000 doorbell 0x0b001050 irq41 | — | — | — | 32/33/34/39 + 40→primacy, 41→guest2 | 无（无 console/ipc/sa004/inject/tdm_measure） |

> 注：本表“同上”均指与紧邻上一行相同列的完整值（非占位、非 TBD）；完整坐标见 §4.2，完整 virtio/IPC/SMMU/PCIe 值见本节各段与 §4.3/§4.7。

**TDM**（所有 Linux 场景 `qemu-4vm-virtio`/`service-fault-isolation`/`console`/`single-uart`/`smmu-pcie`/`smmu-audit-reject`/`ipc`/`tdm`/`tdm-budget`/`full`/`irq`）：`pcpu=3, period_us=2000`，`slots=[{vm=guest2,vcpu=0,budget_us=1000},{vm=guest2,vcpu=1,budget_us=1000}]`；`qemu-4vm` 无 TDM。

**IPC 端点表（6 通道）**：

| 通道 i | 基址 | 发送方 | 接收方 | IRQ（接收方） | 接收端点所在 VM |
|---:|---|---|---|---:|---|
| 0 | 0xB9000000 | primacy | guest1 | 52 | guest1 |
| 1 | 0xB9002000 | guest1 | primacy | 53 | primacy |
| 2 | 0xB9004000 | primacy | guest2 | 54 | guest2 |
| 3 | 0xB9006000 | guest2 | primacy | 55 | primacy |
| 4 | 0xB9008000 | guest1 | guest2 | 56 | guest2 |
| 5 | 0xB900A000 | guest2 | guest1 | 57 | guest1 |

每个参与 VM 4 端点（2 发 2 收）：primacy send 0/2、recv 1/3（IRQ 53/55）；guest1 send 1/4、recv 0/5（IRQ 52/57）；guest2 send 3/5、recv 2/4（IRQ 54/56）。`service` 不参与 IPC、无端点（`qemu-4vm-ipc` 与 `full`）。端点表在 descriptor+0x100：`u64 count`（0x100）+ 每项 3×u64 `{ring_base, (channel<<32)|(role), irq}`（0x108 起；role 1=send/2=recv），容量 ≥8；不覆盖 shim 已用的 0x00..0x68。每个参与 VM 4 项；三 VM 共 12 项。

**virtio window 公共值**：3 个设备 owner=`guest1`；`reg_base/size` 分别为 0x0b000000/0x1000、0x0b001000/0x1000、0x0b002000/0x1000；`queue_base/size` 0x68f00000/0x10000、0x68f10000/0x10000、0x68f20000/0x10000（各 64 KiB）；`doorbell` 0x0b000050、0x0b001050、0x0b002050；irq 48/49/50。

**SMMU/PCIe 公共值**：`[smmu] owner_vm="service", base=0x09050000, size=0x20000, stream_table_base=0x66000000, log2size=6`；`[shim] vm="service", image="smmu-shim", load_offset=0x08000000, entry_offset=0x08000000`；`[pcie] host_vm="service"`，窗口同上表；INTx 35/36/37/38→service；`[[pcie.device]]` blk rid 0x08、net rid 0x10、serial rid 0x18、`bypass=false`。SMMU MMIO 只映射给 service；primacy/guest1/guest2 不映射。

### 4.4 当前 → 目标 → 依据 → 落地批次（变更矩阵）

| 项 | 当前值（旧配置） | 目标值 | 依据 | 批次 |
|---|---|---|---|---|
| VM 数/槽位 | 3 VM（instrument/adas/service）或 2 IPC VM 或 m5 4 VM（instrument/adas/service/android） | 4 VM：primacy/service/guest1/guest2；同槽位同 pCPU | 总纲 §2.1/§2.4 | 1 |
| 名称 | instrument/adas/service/android；ipc-tx/ipc-rx | primacy/service/guest1/guest2 | 总纲 §2.1 | 1 |
| primacy RAM | instrument 0x50000000/8M（default/m3/m4）；m5 0x50000000/128M | 0x50000000/0x08000000 | 4-VM 统一图；safety VM 128M | 1 |
| service RAM | adas 0x51000000/256M；service 0x61000000/256M；m5 service 0x68000000/256M | 0x58000000/0x10000000 | 4-VM 统一图；service index1 | 1 |
| guest1 RAM | service 0x52000000/8M（旧 service stub）/0x61000000/256M；m5 0x68000000/256M | 0x68000000/0x10000000 | 4-VM 统一图 | 1 |
| guest2 RAM | android 0x78000000/1G | 0x78000000/0x40000000 | 沿用 m5 android；2 vCPU@TDM | 1 |
| service pCPU | index2/pCPU2（旧 service） | index1/pCPU1 | 总纲 §2.1/§2.6 | 1 |
| guest2 pCPU/vCPU/TDM | android pCPU3/vCPU2/TDM（m5）；旧无 | 同；Linux 场景全部启用 TDM | 总纲 §2.1 | 1 |
| UART base/IRQ | instrument 0x0a000000/32；adas 0x0a001000/33；service 0x0a002000/34；android 0x0a003000/35 | 0x0a000000/32, 0x0a001000/33, 0x0a002000/34, 0x0a003000/39 | 4-VM 槽位；35..38 留给 PCIe INTx（SMMU/full） | 1 |
| descriptor | service 0x6e000000 (SMMU) / 0 (Linux)；旧 stub base+0x6000 | primacy stub 0x50006000；其余 stub base+0x6000；Linux 0；SMMU/full service 0x65000000 | 统一图；shim 2 页 descriptor+stream table | 1/2 |
| SMMU stream_table | 0x6f000000 | 0x66000000 | service 新分区内 0x58000000..0x68000000 | 1/2 |
| shim load/entry | image load_offset 0x08000000 + owner base（旧 service 0x61000000 → 0x69000000） | service base 0x58000000 + 0x08000000 = 0x60000000 | 同上；SMMU 约束 | 1/2 |
| service DTB | 0x61000000+0x10000000-0x2000 = 0x70ffe000（旧） | 0x67ffe000 | service 新分区 | 1/2 |
| virtio queue | 0x51f00000/0x51f10000/0x51f20000（旧 adas）；m5 0x59f... | 0x68f00000/0x68f10000/0x68f20000 | guest1 owner 分区内；不与 descriptor/DTB 重叠 | 1 |
| virtio reg/irq | 0x0b000000/0x0b001000/0x0b002000；48/49/50 | 同 | 沿用 m3/m4/m5；owner guest1 | 1 |
| SMMU base | 0x09050000/0x20000 | 同 | 不重叠；固定硬件地址 | 1/2 |
| PCIe 窗口 | 0x4010000000/0xC0000000/... 见 §4.3 | 同 | 沿用 m4；只 owner service | 1/2 |
| INTx | 35..38→service | 同 | 旧 m4；与 guest2 UART 39 不重叠 | 1/2 |
| IPC base/irq | `ipc`: 0x54000000/51（1 通道）；`ipc-linux`: 0x78000000/51（1 通道） | 0xB9000000..0xB900A000（6）；IRQ 52..57 | 6 通道 8 KiB 独立区；不重叠；在 RAM 内 | 1/3 |
| IPC 端点 | 2 VM / 每 VM 1 端点 | 3 VM 各 4 端点（共 12） | 总纲 §2.7 | 3 |
| `hypervisor.name` | default/m3/m3-sa004/m3-console/m4/m4-sa003/m5/ipc-test/ipc-linux | 被复用配置保留原 name；新配置新名（full/irq/single-uart） | 00 §2.1/§2.4；不改变既有身份 | 1 |
| console 开关 | `m3-console`: escape 1/shell true；其余无 | console/单串口设 escape/shell；full 建议 escape=1/shell=false（见 Q5）；其余非交互 | 总纲 §3；具体见 §5 | 4 |
| single_uart | 不存在字段 | 新增 `single_uart=true`（建议）

 | 总纲 §3.2 目标单 UART；实现建议 | 4/5 |
| 场景/脚本/CI | 旧 3-VM 场景与 3 job | 新 12 配置/20+ 场景/2 job | 总纲 §2.3/§2.4/§6.1 | 1/5 |

### 4.5 全量无重叠核对（所有新配置共同空间）

| 资源 | 区间 | 检查结论 |
|---|---|---|
| platform RAM | `[0x40000000, 0xC0000000)` | 覆盖 4 分区、IPC；符合配置校验 |
| primacy 分区 | `[0x50000000, 0x58000000)` | 在下表内；无重叠 |
| service 分区 | `[0x58000000, 0x68000000)` | 无重叠 |
| guest1 分区 | `[0x68000000, 0x78000000)` | 无重叠 |
| guest2 分区 | `[0x78000000, 0xB8000000)` | 无重叠 |
| IPC 6 区 | `[0xB9000000, 0xB900C000)`（6×0x2000） | 在 RAM 内；在 guest2 之后；不重叠分区/UART/virtio/PCIe |
| RAM 内间隙 | `[0x40000000,0x50000000)`、`[0xB8000000,0xB9000000)`、`[0xB900C000,0xC0000000)` | 未用；不产生重叠 |
| hypervisor | `0x40080000` 起（镜像 12,292,480 字节） | 位于 `[0x40000000,0x50000000)` 间隙；不与 4 分区/EL2 栈外资源重叠 |
| EL2 栈 | `0x4F000000..0x50000000` | 位于首间隙；紧邻 primacy 下界；无 VM/IPC 使用 |
| descriptor | 见 §4.2 每配置 | stub 0x...6000 与 `guest-stub` 实际加载段 `0x0..0xaec` 不重叠（已用 ELF program headers 核对）；SMMU/full service 0x65000000 在 service 分区内，与 Linux 镜像、shim（0x60000000）、stream_table（0x66000000）、DTB（0x67ffe000）不重叠 |
| UART | 0x0a000000/0x0a001000/0x0a002000/0x0a003000，各 4 KiB | 4 段互不重叠；均不在 RAM/设备窗口 |
| virtio reg | 3×(0x0b000000/0x0b001000/0x0b002000)，各 4 KiB | 互不重叠；不重叠 UART/PCIe/平台 RAM |
| virtio queue | 0x68f00000/0x68f10000/0x68f20000，各 64 KiB | 均在 guest1 分区；不重叠 descriptor（guest1 无）/DTB（0x77ffe000）/UART |
| IRQ qemu-4vm-irq virtio | primacy reg 0x0b000000 queue 0x50700000；guest2 reg 0x0b001000 queue 0x78f00000 | 分别在 primacy/guest2 分区；reg 不重叠；irq 40/41 独立 |
| SMMU MMIO | 0x09050000/0x20000 | 在 RAM 外；不重叠 PCIe、UART、virtio、IPC |
| PCIe 窗口（host PA / guest IPA） | ecam 0x4010000000/0x10000000（IPA 0xC0000000/0x10000000）；mmio 0x10000000/0x2EFF0000；mmio64 0x8000000000/0x10000000（IPA 0xE0000000/0x10000000）；io 0x3EFF0000/0x10000 | 与 RAM、UART、virtio、SMMU、IPC 不重叠；窗口之间互不重叠（按旧 m4 校验通过） |
| DTB 窗口 | 各 Linux 分区末 0x2000：0x57ffe000/0x67ffe000/0x77ffe000/0xB7ffe000 | 各在所属分区末；不重叠 descriptor/shim/stream_table/queue/DTB 彼此 |

> 核对依据：`murus/crates/hv-core/src/config.rs` 的校验器当前规则（descriptor 与 bare-metal image 重叠、UART/VM RAM/platform RAM、virtio owner/IRQ 路由、IPC 8 KiB/不重叠、PCIe/SMMU/shim 的窗口/流表/DTB 重叠、TDM 安全性），以及旧 `m4` 配置已通过 `MURUS_CONFIG=... make build` 的验证路径；本批未重跑构建。`qemu-4vm-full` 的所有资源是 `virtio + IPC + SMMU/PCIe` 的并集，已按上表逐项检查；`store` 在 service 内、`IPC` 在 guest2 之后，互不冲突。

### 4.6 逐配置 IRQ 无重叠核对表

| 配置 | 32 | 33 | 34 | 39 | 35–38 | 40 | 41 | 48–50 | 52–57 | 结论 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| `qemu-4vm` | P | S | G1 | G2 | — | — | — | — | — | 唯一；无重叠 |
| `qemu-4vm-virtio` | P | S | G1 | G2 | — | — | — | G1 | — | 唯一 |
| `qemu-4vm-service-fault-isolation` | P | S | G1 | G2 | — | — | — | G1 | — | 唯一 |
| `qemu-4vm-console` | P | S | G1 | G2 | — | — | — | G1 | — | 唯一 |
| `qemu-4vm-single-uart` | P | S | G1 | G2 | — | — | — | — | — | 唯一 |
| `qemu-4vm-smmu-pcie` | P | S | G1 | G2 | S | — | — | G1 | — | 唯一；INTx 35..38 与 UART 39 分离 |
| `qemu-4vm-smmu-audit-reject` | P | S | G1 | G2 | S | — | — | G1 | — | 唯一 |
| `qemu-4vm-ipc` | P | S | G1 | G2 | — | — | — | — | G1/P/G2/P/G2/G1 | 唯一 |
| `qemu-4vm-tdm` | P | S | G1 | G2 | — | — | — | G1 | — | 唯一 |
| `qemu-4vm-tdm-budget` | P | S | G1 | G2 | — | — | — | G1 | — | 唯一 |
| `qemu-4vm-full` | P | S | G1 | G2 | S | — | — | G1 | G1/P/G2/P/G2/G1 | 唯一；全部设备共存 |
| `qemu-4vm-irq` | P | S | G1 | G2 | — | P | G2 | — | — | 唯一；primacy/guest2 各有 virtio |

（P=`primacy`，S=`service`，G1=`guest1`，G2=`guest2`；空白=`—` 表示该 intid 未使用。`[[irq]]` 路由与 VM 的 `uart_irq` 均一致；`qemu-4vm-full` 的 52..57 为 G1/P/G2/P/G2/G1，单个 intid 只对应一个 VM。）

### 4.7 descriptor / DTB / shim / SMMU / IPC 细节与约束

- **descriptor**：旧 8 个 u64 在 0x00..0x3F 保持语义；0x18/0x30/0x38 填“该 VM 首个端点”的 `ipc_base/channel/irq`，无端点时为 `partition.ipc_addr()`/0/0。批次 3 在 0x100 扩展端点表：`0x100` 为数量（u64），`0x108` 起每项 3×u64 `{ring_base, (channel<<32)|role, irq}`，容量 ≥8；不覆盖 shim 使用的 0x00..0x68。必须同时更新冷启动与 `PSCI CPU_ON` 两处写入；Linux 当前不写 descriptor，批次 3 需决定端点表是否也要对 Linux 生效（建议：由 DTB 提供 Linux 端点，stub 用 descriptor；见 Q3）。扩展时更新 `BOOT_INFO_SIZE` 或新增独立常量，不能只改 8 u64 后 0x100 仍按旧 64 字节拷贝。
- **shim 布局**：descriptor（2 页：descriptor+staged stream table）与 service 的 Linux 镜像/DTB/stream_table 不重叠；服务占用 `descriptor_base` 起至少 2 页。SMMU/full service 的 descriptor=0x65000000，stream_table=0x66000000；`guest1` 的 descriptor=0（Linux 不用）。`[shim]` 的 load/entry 为相对 owner 分区 base 的偏移 0x08000000；旧 service 0x61000000 时为 0x69000000。
- **SMMU 五步与审计**：`service` 必须在无中断 shim 中完成 `audit → lock → probe → switch → Linux`；审计哈希/状态/ID/64 项/21 寄存器 lock 前的只读探测与写拒绝；lock 后写探测失败且状态不变；`inject_unauthorized` 仅 audit-reject 场景 true；其他 VM 不建立 SMMU 映射/不映射 MMIO；primacy 不得因 shim 窗口被阻塞；`test-smmu.py` 的旧硬编码（`vm=2`、`entry=0x61000000`、`far=0x9050020` 等）需改（§5.3）。`phase2` 真板边界与 Phase1/Phase2 口径不得删。
- **IPC**：只一个 `qemu-4vm-ipc` 配置/脚本；6 条单向通道，2 条/对，8 KiB 对齐、独立共享区和独立 SPI；`service` 不参与 IPC 但在场（`linux booted`）；`primacy` 只 stub；`guest1/guest2` Linux；`ipc_test=true` 仅 qemu-4vm-ipc/full；每个参与 VM 4 端点；HVC#4 语义不变、`MAX_IPC_CHANNELS` 不扩；ring/EL2 不负载荷；更新 `test-ipc.py` 合并两种旧脚本；CI 移至 `qemu-guest-scenarios`；`guest2` 2 vCPU@TDM 的 ICH_LR 归属与两 vCPU 推进需在批次 3 证明/最小修复；不等待就绪、不新增 barrier，必要时 `NOT_READY` 重试错误——不得让 `NOT_READY` 遮蔽真实错误或 fail。
- **console/单 UART**：`console_escape` 可配置单字节默认 0x01；`CONSOLE_ESCAPE=0x1d` 可由 make 覆盖；校验拒绝 0x00、可打印、CR/LF/TAB/BACKSPACE/ESC、Ctrl-C、Ctrl-D、Ctrl-Z；双 UART 语义按总纲 §3.1（UART0 标签日志/焦点镜像；UART1 焦点原始流+`[murus-console]`；log-only 抑制 guest 行；`CONSOLE_DROPPED`；双 escape 字面转义；escape+0/1..4 焦点）；`qemu-4vm-single-uart` 单物理 UART、单 chardev、标签同通道、同通道输入 escape mux、静态有界/丢弃计数/无堆分配；Platform trait 按 EVOLUTION 追加默认方法；删 `socat` 依赖，改 `nc`；交互 shell 需控制终端；保留 earlycon；不硬编码 Ctrl-A；本机 QEMU 11.1.3 + GitHub CI QEMU 10.2.1 双版本验证；启动/退出冒烟。`qemu-4vm-console` 与 `qemu-4vm-single-uart` 的具体 `[hypervisor]` 开关见 §4.3；`single_uart` 字段/机制见 Q4。
- **4-VM 通用性**：核心/校验器不硬编码 4 或名称；生成器/夹具提供 4-VM 配置；`config-tool` 夹具可保留不同 VM 数非法样例，但名称通用；`test-m4` 的 4 VM 假设可从配置读取。
- **`qemu-4vm-full`**：test-only 开关 false；与单功能场景同一默认入口/profile；配置同时含 SMMU/PCIe、IPC 6 通道/多端点、virtio、console；SMMU 坐标使用 qemu-4vm-smmu-pcie 的 service index1 值（不沿用旧 m4 的 service index2 坐标）；批次 7 静态 allowlist 预留（建议字段：`allowed_restart_vms = ["service", "guest1"]`，空/省略默认，批次 7 定义；本批不写入未知字段，批次 7 子提示词定名）。
- **`qemu-4vm-irq`**：4 VM 全 Linux；无 pcie/smmu/shim；2 个 virtio-mmio 分别给 primacy/guest2；`guest2` 2 vCPU@TDM；`primacy` Linux 需 `safety=true`，无 TDM 参与；`service`/`guest1` 无 virtio，验证不误投；`test-irq.py` 使用真 stub 固件/端口在 guest 内注入非法 intid/优先级并结合合法设备与 UART；`NOT_READY` 重试只对 IPC、不放过非法/无权限 IRQ；`smp=true`。
- **批次 7 复用**：不在 batch 7 新增配置；qemu-4vm-vm-fault-isolation（复用 virtio）和 qemu-4vm-vm-restart（复用 full）；`qemu-4vm-irq` 不作为 fault/restart 增量目标（`smp=true` 但聚焦 INV-7）；QEMU fixture 代替外部安全岛；ADR-018 状态/允许列表/静态重启资格/超时/次数/清理/EL2 栈/MMIO 边界需同步；不新增 guest hypercall。

---

## 5. 00 §3.3 场景、入口与脚本映射

### 5.1 目标用户入口

| 动作 | 目标行为 | 说明 |
|---|---|---|
| `make help` | 列出新场景/顶层动作，不启 QEMU；无旧目标 | 由单一 `SCENARIOS` 元数据生成 |
| `make build` | 构建 hypervisor；默认平台 qemu；缺目标早失败 | 默认场景/platform |
| `make run [SCENARIO=qemu-4vm]` | 默认 `qemu-4vm`；打印 Plan/QEMU 命令（含 4 VM、vCPU、内存、console、escape）；启动 4 VM | 全 stub 场景免工件 |
| `make test` | 无 `SCENARIO` 仅 host 单测/检查；不启 QEMU | 与 `make check` 分工明确 |
| `make test SCENARIO=...` | 用场景元数据运行对应配置/脚本，TAP 逐条断言 | 禁止只凭脚本内无判据 |
| `make check` | 本地可执行静态/动态检查统一入口 | CI 等价 |
| `make debug [SCENARIO=...]` | GDB stub 调试；脚本按需新增 | 见 §6.2 风险（N1 等） |
| `make clean` | 清理构建产物；不删交付物 | — |
| `make run SCENARIO=qemu-4vm-console` | 双 UART 交互；`--console-port` 可覆盖；`nc 127.0.0.1:4444` | QEMU 10.2.1/11.1.3 |
| `make run SCENARIO=qemu-4vm-single-uart` | 单 UART 交互（批次 4/5） | 单 chardev；输入 escape mux |

### 5.2 场景全表（目标；总纲 §2.3）

| 场景 | 类型 | 配置 | 要件 | 自动化/判据 | 脚本 | 批次 | 需工件 |
|---|---|---|---|---|---|---|---|
| `qemu-4vm` | 交互/默认；也可 smoke 配置 | `qemu-4vm.toml` | 4×stub；guest2 1 vCPU；无 TDM | `make run` 4 VM/Plan/命令；`test-run`（`qemu-4vm-smoke`） | `test-smoke.py`（原 `test-run`） | 1/5 | 否 |
| `qemu-4vm-console` | 交互/自动化 | `qemu-4vm-console.toml` | 双 UART；`console_escape`/`console_shell` | 焦点/转义/退出/nc/双 QEMU 版本 | `test-console.py` | 1/4/5 | 是 |
| `qemu-4vm-single-uart` | 交互/自动化 | `qemu-4vm-single-uart.toml` | 单 UART；`console_escape`/`console_shell`；`single_uart` | 单 chardev/焦点/escape/标签/丢弃 | `test-single-uart.py` | 4/5 | 是 |
| `qemu-4vm-smoke` | 自动 | `qemu-4vm.toml` | 4×stub；`test-run`；免工件 | `test-run` 12 switches / `TEST PASS` / 4 VM banner | `test-smoke.py` | 1/5 | 否 |
| `qemu-4vm-stage2-fault` | 自动 | `qemu-4vm.toml` | 4×stub；stage2 fault；gdb | `TEST FAIL` + exit 4 + guest fault | `test-stage2-fault.py` | 1/5 | 否 |
| `qemu-4vm-nested-el2-fault` | 自动 | `qemu-4vm.toml` | 4×stub；nested EL2 fault | `TEST FAIL` + exit 5 | `test-nested-el2-fault.py` | 1/5 | 否 |
| `qemu-4vm-ipc` | 自动 | `qemu-4vm-ipc.toml` | 4 VM；primacy stub + service/guest1/guest2 Linux；6 通道 | 6 通道成对证据；无 FAIL/fault；端点名单；HVC#4；guest2 TDM | `test-ipc.py`（合并） | 1/3/5 | 是 |
| `qemu-4vm-virtio` | 自动 | `qemu-4vm-virtio.toml` | primacy stub + service/guest1/guest2 Linux；guest1 3 设备 | `net/vsock PASS`；new labels；无旧 `[adas]` | `test-virtio.py`（原 test-m3 normal） | 1/5 | 是 |
| `qemu-4vm-service-fault-isolation` | 自动 | `qemu-4vm-service-fault-isolation.toml` | 同 virtio + `sa004_test=true` | service 故障隔离/SMCCC/PSCI/非恢复/guest 不串扰的非恢复断言；无旧标签 | `test-service-fault-isolation.py` | 1/5 | 是 |
| `qemu-4vm-smmu-pcie` | 自动 | `qemu-4vm-smmu-pcie.toml` | 4 VM；service 两阶段；SMMU/PCIe | 五步顺序、哈希/状态/ID、lock 后拒绝、probe 失败、新地址；`lock ok vm1` | `test-smmu.py` normal | 1/2/5 | 是 |
| `qemu-4vm-smmu-audit-reject` | 自动 | `qemu-4vm-smmu-audit-reject.toml` | 同 + `inject_unauthorized=true` | audit failed / 不进入 Linux；保留失败安全 | `test-smmu.py` audit-reject | 1/2/5 | 是 |
| `qemu-4vm-tdm` | 自动 | `qemu-4vm-tdm.toml` | 4 VM；guest2 2 vCPU@TDM | boot/tdm/test-run；`[android] 2 CPUs`；`net/vsock PASS`；`TDM` 证据 | `test-tdm.py` | 1/5 | 是 |
| `qemu-4vm-tdm-smp` | 自动 | `qemu-4vm-tdm.toml` | 同 tdm；boot | 2 vCPU 与 SMP 启动 | `test-tdm.py` boot | 1/5 | 是 |
| `qemu-4vm-tdm-budget` | 自动 | `qemu-4vm-tdm-budget.toml` | 同 + `tdm_measure=true` | 每 vCPU ≥20 samples；预算/周期 | `test-tdm.py` tdm | 1/5 | 是 |
| `qemu-4vm-tdm-deterministic` | 自动 | `qemu-4vm-tdm.toml` | 同；`test-run` | 12 switches/结果可复现 | `test-tdm.py` test-run | 1/5 | 是 |
| `qemu-4vm-irq` | 自动 | `qemu-4vm-irq.toml` | 4 VM 全 Linux；2 virtio-mmio（primacy/guest2）；无 pcie/smmu/shim；guest2 2 vCPU@TDM | 合法/非法 IRQ、优先级/抢占、同 VM 跨 vCPU SGI、每 vCPU 状态、pending 队列；无虚假时间结论 | `test-irq.py` | 6 | 是 |
| `qemu-4vm-full` | 自动（可交互） | `qemu-4vm-full.toml` | 4 VM；primacy stub + service/guest1/guest2 Linux；TDM+IPC 6+SMMU/PCIe+virtio+console；test-only 全 false | 批次 5 完整测试（所有功能共存）；同默认入口/profile；阶段标识/差异 | `test-full.py`（批次 1 骨架，批次 5 完成） | 1/5 | 是 |
| `qemu-4vm-vm-fault-isolation` | 自动 | 复用 `qemu-4vm-virtio.toml` | 批次 7 INV-10 故障遏制 | 不恢复/清理/隔离；不新增配置 | `test-vm-fault-isolation.py` | 7 | 是 |
| `qemu-4vm-vm-restart` | 自动 | 复用 `qemu-4vm-full.toml` | 批次 7 INV-9/INV-10 + 外部重启接口 | 静态 allowlist、超时/次数/清理、EL2 栈/MMIO、序号/并发、QEMU fixture | `test-vm-restart.py` | 7 | 是 |

> 备注：总纲 §2.3 中 `qemu-4vm-virtio`/`service-fault-isolation` 的脚本名为 `test-virtio.py`/`test-service-fault-isolation.py`；§2.4 明确脚本重命名；`test-ipc.py` 合并旧两个；`test-run`→`test-smoke.py`；`inject-*.sh`→`test-stage2-fault.py`/`test-nested-el2-fault.py`；`test-console.py` 保留；`test-m4.py`/`test-m5.py` 改名。本表按总纲 §2.4 统一。

### 5.3 脚本映射（旧→新）

| 旧脚本/入口 | 新脚本/入口 | 迁移要点 | 批次 |
|---|---|---|---|
| `tools/test-run`/`test-run` | `scripts/test-smoke.py` | `--features test-run`；4 VM；12 switches；`vms`/`vm`/`core` 断言 4；免工件 | 1/5 |
| `tools/inject-stage2-fault.sh` | `scripts/test-stage2-fault.py` | 4 VM；默认 `qemu-4vm.toml`；exit 4/`TEST FAIL`；gdb stub | 1/5 |
| `tools/inject-el2-nested.sh` | `scripts/test-nested-el2-fault.py` | 4 VM；exit 5；gdb stub | 1/5 |
| `tools/test-m3.py` (normal) | `scripts/test-virtio.py` | 配置名；4 VM；guest1 owner；net/vsock PASS；新标签 | 1/5 |
| `tools/test-m3.py` (sa004) | `scripts/test-service-fault-isolation.py` | 配置名；4 VM；sa004=true；服务故障隔离语义 | 1/5 |
| `tools/test-m4.py` (normal/audit-reject) | `scripts/test-smmu.py` | 4 VM；service index1；`vm=1`/`entry=0x60000000`；SMMU 五步/锁定/探针/拒绝/注入；更新硬编码 | 1/2/5 |
| `tools/test-m5.py` (boot/tdm/test-run) | `scripts/test-tdm.py` | 4 VM；guest2 2 vCPU；TDM 预算/周期；test-run 12 switches | 1/5 |
| `tools/test-ipc.py` + `tools/test-linux-ipc.py` | `scripts/test-ipc.py`（合并） | 4 VM；6 通道；Linux/stub；每 VM 4 端点；`/dev/murus-ipcN`；service 不参与但 booted；CI 移至 qemu-guest-scenarios | 1/3/5 |
| `tools/test-console.py` | 保留 `scripts/test-console.py` | 双 UART/焦点/escape/nc；`\x01` 参数化；新标签；QEMU 10.2.1/11.1.3 | 1/4/5 |
| — | `scripts/test-single-uart.py` | 单 UART；标签/焦点/丢弃/输出；双 QEMU 版本 | 4/5 |
| — | `scripts/test-irq.py` | 4 VM 全 Linux；2 virtio-mmio；INV-7；`NOT_READY` 例外 | 6 |
| — | `scripts/test-full.py` | 批次 1 骨架、批次 5 完成；SMMU coords/TDM/IPC/virtio/console | 1/5 |
| — | `scripts/test-vm-fault-isolation.py` | 批次 7；复用 virtio 配置 | 7 |
| — | `scripts/test-vm-restart.py` | 批次 7；复用 full 配置 | 7 |
| `Makefile` 目标 `test-m3`/`test-m4`/`test-m5`/`test-ipc`/`test-ipc-linux`/`test-console`/`test-4vm-smp`/`test-tdm-budget`/`test-4vm-deterministic`/`test-m4-sa003`/`test-m3-sa004` | `make test SCENARIO=qemu-4vm-*`（场景名） | 删除无前缀旧目标/别名；场景语义；help 同步 | 1/5 |

### 5.4 `qemu-4vm-full`、`qemu-4vm-irq`、批次 7 的脚本/CI 安排

- **full**：配置批次 1 先建 4 VM 初版（4.2/4.3 目标）与 `test-full.py` 骨架；批次 5 完成脚本、CI/`qemu-guest-scenarios` 与 final acceptance 第 10/12 项；`test-full.py` 必须覆盖 SMMU 五步、IPC 6 通道、virtio、TDM、console 组合；`qemu-guest-scenarios` job manifest/summary 首次覆盖 full；配置的 `sa004_test`/`inject_unauthorized`/`tdm_measure` 均 false；同默认入口/profile。
- **irq**：配置/脚本/CI manifest 在批次 6 新增；不进 `qemu-guest-scenarios` 直到批次 6（或按总纲批次 5 “在批次 6 首次覆盖”）；`build-and-test` 不跑需 guest 工件的 irq 场景；CI 场景清单由单一元数据驱动。
- **批次 7**：不在 07 新增配置；`qemu-4vm-vm-fault-isolation` 复用 `qemu-4vm-virtio.toml`、`qemu-4vm-vm-restart` 复用 `qemu-4vm-full.toml`；脚本/测试/场景行为按 07 子提示词；`qemu-4vm-full` 的 test-only 开关保持 false；qemu-4vm-irq 不作为 fault/restart 增量目标。

### 5.5 CI 现状与目标

- 现状（`.github/workflows/ci.yml`）：3 job：`build-and-test`、`m3-end-to-end`、`m4-end-to-end`；QEMU `10.2.1`；`build-and-test` 含 host 单测/框架检查/`test-run`/stage2/nested/deny/geiger/unsafe/REUSE 等；m3/m4 job 分别 checkout 兄弟仓库/构建工件/跑 m3、ipc-linux、m3-sa004、m5、m4、m4-sa003。当前 3-VM 断言（`vms=3`、`vm=[0-2]`、`core=0..2`、`instrument adas service`）需批次 5 改。
- 目标（批次 5）：两逻辑 job `build-and-test`、`qemu-guest-scenarios`；`build-and-test` 不含兄弟仓库/guest 工件；`qemu-guest-scenarios` 一次 checkout + 一次安装 + 一次 `guests/scripts/build-all.sh` + 场景目标（`qemu-4vm-*`）；下游只引本次输出；Job summary/manifest；QEMU 双版本；无 `qemu-4vm` 作为 job 名；不新增多余 job；`m3-end-to-end`/`m4-end-to-end` 改造成两类职责并保留实际等价覆盖。
- 现有脚本 `make test-run`（30s）/`stage2`（60s）/`nested`（60s）保持到批次 5 迁移为 `test-smoke.py` 等；`QEMU_UPSTREAM_VERSION=10.2.1` 为 CI 值，本地 11.1.3 需实际验证（QEMU monitor/chardev 参数）。
- `make check` 本地与 CI 等价；CI 失败必须在 PR 可读（检查名/步骤/退出原因/重建命令/缺失工件）。

### 5.6 旧 Make 目标/别名 → 新动作/场景映射

> 总纲 §2.2 要求删除所有无前缀的旧独立目标/别名；`test` 无 `SCENARIO` 时仅跑 host 测试，`run`/`test SCENARIO=qemu-4vm*` 为统一入口。以下按当前 `murus/Makefile` 与 §2.2 删除清单列全。

| 旧目标/别名 | 新动作/场景 | 迁移说明 | 批次 |
|---|---|---|---|
| `run` | `make run SCENARIO=qemu-4vm`（默认） | 保留顶层动作，场景由元数据选择 | 1/5 |
| `console` | `make run SCENARIO=qemu-4vm-console` | 删除旧 `console` 目标；交互连接/端口走单真值 | 1/4/5 |
| `test-console` | `make test SCENARIO=qemu-4vm-console` | 旧脚本保留名但参数化 | 1/4/5 |
| `test-m3` | `make test SCENARIO=qemu-4vm-virtio` | 4 VM；guest1 owner | 1/5 |
| `test-m3-sa004` | `make test SCENARIO=qemu-4vm-service-fault-isolation` | 4 VM；sa004=true | 1/5 |
| `test-m4` | `make test SCENARIO=qemu-4vm-smmu-pcie` | service index1；新坐标 | 1/2/5 |
| `test-m4-sa003` | `make test SCENARIO=qemu-4vm-smmu-audit-reject` | 同上 + 注入拒绝 | 1/2/5 |
| `test-m5` | `make test SCENARIO=qemu-4vm-tdm` | 覆盖 boot/tdm/test-run 三态 | 1/5 |
| `test-4vm-smp` | `make test SCENARIO=qemu-4vm-tdm-smp` | TDM 2 vCPU 场景 | 1/5 |
| `test-tdm-budget` | `make test SCENARIO=qemu-4vm-tdm-budget` | TDM 预算 | 1/5 |
| `test-4vm-deterministic` | `make test SCENARIO=qemu-4vm-tdm-deterministic` | test-run 确定性 | 1/5 |
| `test-ipc`、`test-ipc-linux` | `make test SCENARIO=qemu-4vm-ipc` | 合并为 6 通道；需 guest 工件，CI 移 `qemu-guest-scenarios` | 1/3/5 |
| `test-run` | `make test SCENARIO=qemu-4vm-smoke` | 免 guest 工件；30s | 1/5 |
| `test-inject` | `make test SCENARIO=qemu-4vm-stage2-fault` | 免 guest 工件；gdb stub；exit 4 | 1/5 |
| `test-inject-nested` | `make test SCENARIO=qemu-4vm-nested-el2-fault` | 免 guest 工件；gdb stub；exit 5 | 1/5 |
| `test-smoke` | 删除；不保留别名（新名 `qemu-4vm-smoke`） | 旧名仅在历史/迁移表追溯 | 1/5 |
| `test-stage2-fault`、`test-nested-el2-fault` | 删除；不保留别名 | 同上 | 1/5 |
| `test-linux-virtio` | 删除；语义并入 `qemu-4vm-virtio` | 旧名仅追溯 | 1/5 |
| `test-service-fault-isolation` | 删除；语义用 `qemu-4vm-service-fault-isolation` | 旧名仅追溯 | 1/5 |
| `test-smmu-pcie`、`test-smmu-audit-reject` | 删除；语义用 `qemu-4vm-smmu-pcie` / `-audit-reject` | 旧名仅追溯 | 1/2/5 |
| `test-4vm` | 删除（历史状态测试；结构成立后不再作为场景） | 不再保留别名 | 1/5 |
| `test-list` | 删除；由 `make help`/场景元数据替代 | 不保留旧清单 | 1/5 |
| `build`、`clean`、`help`、`debug`、`test`、`check` | 保留顶层动作并支持 `SCENARIO`（`test` 无 SCENARIO 仅 host） | 顶层动作名不在“场景目标”清理范围；参数化 | 1/5 |

### 5.7 `make help` 场景元数据字段与单一真值落点建议

> 总纲要求“场景清单与目标映射（Make/help/CI 单一事实来源，避免多份清单漂移）”；以下为建议字段，不改变本批只读范围。

| 字段 | 示例 | 用途 |
|---|---|---|
| `scenario` | `qemu-4vm-virtio` | 唯一场景名（`qemu-4vm*` 前缀；`make test SCENARIO=` 的键） |
| `config` | `qemu-4vm-virtio.toml` | 指向 `crates/platform-qemu-virt/config/` 的具体配置；不复制配置 |
| `kind` | `interactive` / `auto` / `both` | `make run` 还是 `make test`，help 分组 |
| `needs_artifacts` | `true`/`false` | `tarball/m3` 工件需求；`build-and-test` 只跑 false |
| `needs_gdb` | `true`/`false` | stage2/nested 的 gdb 夹具；非交互场景 |
| `qemu` | `virt,virtualization=on,gic-version=3[,iommu=smmuv3]` | QEMU 机器/设备参数；版本 `10.2.1`/`11.1.3` |
| `console` | `dual` / `single` / `none` | 双/单 UART 与焦点行为；console 场景专用 |
| `escape` | `0x01`（或 `0x1d` 参数化） | 测试默认/覆盖；不得硬编码 |
| `timeout_s` | `30` / `60` / `140` / `300` | 成功/失败上限；失败时保留日志尾/退出码 |
| `success` | `RESULT: PASS`、退出码、fault 断言 | 统一判据；不允许仅“启动即 PASS” |
| `script` | `scripts/test-virtio.py` | 入口脚本；与 `make`/CI 同源 |
| `ci_job` | `build-and-test` / `qemu-guest-scenarios` | 两逻辑 job 归属；不出现 `qemu-4vm` 作为 job 名 |
| `batch` | `1`…`7` | 首次可用/首次 CI 覆盖的批次；避免“全部一次上线” |
| `default`/`description` | `true`/一行说明 | 默认场景与 `make help` 文案 |

- **单一真值建议**：在 `murus/` 下新增一个机器可读清单（建议 `scenarios.toml` 或 `scenarios/*.toml`；最终文件名/格式由批次 1 子提示词决定），由一个小型 host 工具（如 `murus/tools/scenario.py`，或 Makefile `include`）生成 `make help` 的场景表、校验 `SCENARIO`、校验 `config`/`script`/`artifact` 存在、并把场景清单传给 CI/PR 报告。**禁止**在 `Makefile`、`help`、CI YAML、脚本、文档里各维护一份场景清单。
- `scenario` 与 `config` 的差别：同一配置可被多个场景复用（如 `qemu-4vm-tdm` 沿用 `m5` 配置；`qemu-4vm-tdm-smp`/`binary` 复用同一配置）；场景差异由脚本/载荷模式/参数表达，**不得**在 EL2 增设场景特判。
- `[hypervisor] name` 作为配置身份/日志前缀保留；不得由场景名自动派生覆盖（见 Q2）。
- 机器校验：`make help` 中每个 `SCENARIO` 都能找到 config+script+（如需）artifact；`qemu-4vm-full`/`irq` 的 `needs_artifacts`/`batch` 与 CI 首次覆盖批次一致；无 `TBD`/空字段。

### 5.8 QEMU 特殊参数、版本、超时与成功判据

| 场景类别 | QEMU 参数/设备 | 版本 | 超时/判据 |
|---|---|---|---|
| 全部 4-VM | `-M virt,virtualization=on,gic-version=3`；`-cpu cortex-a72`；`-m 2048`（`RAM_SIZE_MIB`）；`-smp 4`（与 `MAX_PCPUS`/配置一致）；Hypervisor `-kernel`/`-append`；4 个 `-device loader` 或等价 | CI `10.2.1`；本机 `11.1.3` | 启动/退出冒烟；`make run` 显示 Plan 与完整 4 VM；无硬编码 4 名称 |
| `qemu-4vm-console` / `-single-uart` | console：`-chardev ...` + monitor 与 UART0/UART1 分离；单 UART：单 chardev/单通道；连接 `nc 127.0.0.1:$(CONSOLE_PORT)`；删除 `socat` 说明 | 两版本实测 | `test-console`/`test-single-uart`：焦点/escape/双 escape/丢弃计数/退出/启动冒烟；非 TTY 的局限在 README 说明 |
| `qemu-4vm-smoke` / `stage2-fault` / `nested-el2-fault` | 4×stub；stage2/nested 用 gdb stub（非交互）；无 guest 工件 | 两版本 | smoke 30s；stage2/nested 60s（CI 现用值）；QEMU exit 4/5 + `TEST FAIL` + fault 日志 |
| `qemu-4vm-virtio` / `service-fault-isolation` / `tdm*` | 4 VM（primacy stub + service/guest1/guest2 Linux）；`guest2` 2 vCPU@TDM；guest1 3 virtio-mmio；无 PCIe/SMMU/shim | 两版本 | 旧脚本实测等待值（virtio 140s/90s；smmu 300s/90s；tdm 200s/25s）；按 PID/退出码/日志，失败即报 |
| `qemu-4vm-ipc` | 4 VM，primacy stub + guest1/guest2 Linux；service Linux 不参与；6 通道/2 端点；TDM guest2 2 vCPU；无 PCIe/SMMU/shim | 两版本 | 超时须容纳 2 个 Linux 与全部收发（不得沿用 bare-metal 短超时）；6 通道成对/无 `[adas]` 依赖；`make test SCENARIO=` |
| `qemu-4vm-smmu-pcie` / `-smmu-audit-reject` / `full` | `-M ...,iommu=smmuv3` + 虚拟 PCIe 设备（`virtio-blk-pci`/`virtio-net-pci`/`virtio-serial-pci`；无 VFIO）；`service` 两阶段 shim；INTx 35..38 | 两版本 | SMMU 五步/审计/锁/探针/拒绝/注入/两阶段；CI `qemu-guest-scenarios`；full 同 profile/test-only 开关 false |
| `qemu-4vm-irq`（批次 6） | 4 VM 全 Linux；virtio-mmio 2 个（primacy/guest2 各一）；无 PCIe/SMMU/shim | 两版本 | `test-irq.py`：SPI 注入/路由/不误投/同 VM 跨 vCPU SGI/优先级；不写“QEMU TCG 无虚拟时间”伪结论 |
| `qemu-4vm-vm-fault-isolation` / `-vm-restart`（批次 7） | 复用 `qemu-4vm-virtio` / `qemu-4vm-full`；QEMU fixture；`-vm-restart` 需 `iommu=smmuv3` + 虚拟 PCIe（或 07 子提示词指定等价夹具）；不新增配置 | 两版本 | 07 脚本/INV-9/10；`qemu-guest-scenarios` 首次覆盖；full 的 test-only 开关保持 false |

- **超时**：新脚本从旧脚本实测值迁移，不盲目放大；统一 `wait_for_log` 轮询（≤0.5s）、`sleep(2)` 改为轮询（如 `test-m4.py:244`）；失败时打印最近日志、QEMU PID/退出码、日志路径与重建命令；不因超时静默忽略。
- **进程/端口健康**：每次 `make test` 结束清理 QEMU 进程与 `CONSOLE_PORT` 监听；检查残留监听；`test-m4.py` 等以 `terminate/wait/kill` 处理；`test-console` 用真实 PTY/nc，不用“仅日志存在”代替。
- **双版本门控**：CI `10.2.1` 与本机 `11.1.3` 都需实测 `-chardev`/`-object monitor-hmp`/`iommu=smmuv3`；差异记入 `test/README` 或脚本注释；不得以文档声称本机缺工具代替实际检查。
- **版本/参数单一真值**：QEMU 路径/版本、`CONSOLE_PORT`、`RAM_MIB`（当前 `tools/ram_mib.sh`）、`MAX_PCPUS` 由场景元数据/配置派生；`inject-el2-nested.sh` 旧固定 `-m 2048 -smp 4` 迁入参数化后不保留。

---

## 6. 00 §3.4 批次前置、风险、不变量与待确认

### 6.1 批次 1–7 前置/改动/不变量（摘要）

| 批次 | 前置 | 主要产出 | 不变量/风险 | 验收 |
|---|---|---|---|---|
| 0 | 只读；无改动 | 本文件 | 不得改代码/总纲；基线差异记录 | 表格完整、无 TBD、无跟踪改动 |
| 1 | 0 确认；仓库干净 | 配置名/目标/脚本名/场景元数据/名称/日志/help；4 VM；`qemu-4vm-full.toml` 累积配置骨架（`qemu-4vm-irq` 留批次 6）；guest init 通用化；`test-smoke.py` 骨架；`test-full.py` 骨架 | 核心不硬编码 4；primacy stub；启动偏序；不新增 barrier；旧名仅追溯；`[hypervisor] name` 保留策略；baseline reflog 不重写 | §6.2 项 1/3 与主机检查；rename gate 通过 |
| 2 | 1 完成 | SMMU/full service index1 坐标/配置/脚本/断言；两阶段/审计/锁定/拒绝；INTx 35..38；重算 | stream_table 关系与 shim 窗口；两阶段前置；不弱化审计；primacy 不被阻塞；QEMU 10.2.1/11.1.3；`test-smmu.py` 新坐标；timers CNTHP 回归 | 第 11 项；SMMU 全断言 |
| 3 | 1/2 | 既有 HVC#4；6 通道/2 端点/descriptor 0x100；kernel/init/ipc-test 适配；合并 `test-ipc.py`; CI 移到 qemu-guest-scenarios；guest2 TDM/LR | 不改 HVC#4；不扩 MAX；不负载荷；两写入路径；NOT_READY；guest2 2 vCPU 可推进且不重复；不等待就绪 | 第 13 项；6 通道成对证据 |
| 4 | 1 | console escape 可配置/单 UART；`--console-port`；`nc`；交互 shell 控制终端；标签；静态缓冲区；Platform EVOLUTION（若需） | escape 校验/双 escape；QEMU monitor 前缀冲突；双 QEMU 版本；单 UART 配置字段；无 heap；单物理 UART 真板边界 | 第 2/7 项；console/single-uart 全断言 |
| 5 | 1-4 | CI 两 job；doc 拆分/链接/命令一致性；legacy close/`artifacts.lock` 移除/SHA256SUMS 未跟踪；full 完成/CI；rename 机械检查；final acceptance | 不弱化门禁；不删 `gdbstub` 夹具边界/SA-004 标签缺失语义；full 同 profile；未跟踪工件不污染仓库；两次运行一致 | 第 4/5/6/8/9/10/12 项；两 job 首次 full/irq manifest |
| 6 | 1/5 | `qemu-4vm-irq` 独立配置/脚本；4 VM 全 Linux；2 virtio-mmio（primacy/guest2）；无 pcie/smmu/shim；guest2 2 vCPU TDM；INV-7（vGIC 优先级/抢占、通用 SPI 注入、同 VM 跨 vCPU SGI、每 vCPU 状态静态池、优先级/pending 队列优先级/溢出可见性）；`test-irq.py` | 32-bit uint64 宽度；pending 队列优先级出队/溢出观测；每 vCPU 状态静态池无动态分配；当前 `vgic_inject_virtual` 只写当前 core 的 4 LR，无跨 vCPU SGI；`NOT_READY` 只对 IPC、不放过非法/无权限 IRQ；禁止“QEMU TCG 无虚拟时间”虚假结论；不动 guest hypercall | 第 14 项；`qemu-4vm-irq` CI 首次覆盖 |
| 7 | 5/6 | 复用配置；INV-9/10；ADR-018 状态/允许列表；外部安全岛事件/重启接口（Platform EVOLUTION）；reset_vm 一致清零/TDM/上下文/EL2 栈/MMIO/部分完成清理；故障遏制/隔离/重启时序；QEMU fixture | 静态有界允许列表（空默认）、不可逃逸、有界/拒绝记录、通知通道同类隔离、并发/序号/异常；不新增 guest hypercall；full 的 `sa004_test`/`inject_unauthorized`/`tdm_measure` false、guard 可验证；ADR-018 状态/文档同步；不重写 history | 第 15 项；fault/restart 回归 |

### 6.2 风险/不变量逐条对照

| 风险/不变量 | 事实/位置 | 结论/对策 |
|---|---|---|
| **descriptor 0x100 vs shim 布局** | `BOOT_INFO_SIZE=64`；shim 写 0x00..0x68 的 magic/stream table；descriptor+page 为 staged stream table；v2 端点表从 0x100 起，未覆盖 shim 布局 | 批次 3 按 0x100 扩展并更新 size/拷贝；保留 shim 0x00..0x68；新增 `BOOT_INFO_SIZE` 或常量；冷启动/CPU_ON 两路径；`descriptor+page` 仍为 shim stream table，不与端点表冲突（0x100..0x1D8 在 page0；stream table 在 page1）。 |
| **HVC#4 / NOT_READY** | 当前 `hvc_ipc_call` 首行 `vm_is_halted` 即返回 `IPC_ERR_NOT_READY`（1）；无等待/队列；`set_pending` 传 0；stub 支持 `IPC_ENDPOINT_INVALID=-3`/`NOT_READY=-1`；`boot.rs` 的 `pending` key 为 `vm_id | irq_id`；host pending 集只匹配 intid 35..38 | 批次 3 只在既有 HVC#4 上补队列/错误语义；stub 等 ACK 时允许 IRQ、NOT_READY 重试不报错，但不得遮蔽真实错误/悬挂；Linux driver 统一 `-ENOENT`/`-EAGAIN`/`-EIO`；`NOT_READY` 仅对 IPC，不用于放行非法 IRQ。 |
| **guest2 2 vCPU / 两个 ICH_LR** | `vgic_inject_virtual` 只找当前 core 的 LR0..3；`ich_lr` 不在 `context.rs` 保存/恢复；`PendingQueue` FIFO；`pending` key `vm|irq` | 批次 3/6：按每 vCPU 静态池保存/恢复 ICH_LR；IPC 通道注入目标 vCPU 需证明（ring/归属）；不得改 1 vCPU/去 TDM；必要时最小修复并记录假设/复现命令。 |
| **console escape / monitor / nc / 控制终端** | `m3-console` 已 `console_escape=1`/`console_shell=true`；`console_escape` 可配置；`QEMU_ARGS_CONSOLE` 用 `-chardev stdio,mux=on` + `-object monitor-hmp` + `-serial tcp`；`make console` 仍打印 `socat`；test-console 硬编码 `\x01`；QEMU 11.x monitor-hmp 已用；host QEMU 10.2.1 未本机验证 | 批次 4：escape 参数化/校验；双 escape；`nc`；setsid/cttyhack 控制终端；本机 11.1.3 + GitHub CI 10.2.1 实测；删 `socat` 说明；QEMU monitor 前缀冲突处理；保留 earlycon；单/双 UART 标签/丢弃/静态缓冲；Platform EVOLUTION 同步。 |
| **4-VM 核心通用性** | 核心使用 `MAX_VMS=8`/`id>=vms.len()`；`config-tool` 有 4 VM 测试夹具；boot/代码未硬编码 4 个名（`std` VM 名读取） | 保持泛化；场景 4 只是配置约定；不得为 4 VM 写死名称；新增 full/irq/single-uart 配置后跑校验/单测。 |
| **full 组合共存** | full 计划 = virtual + IPC + SMMU + console；资源图 4.4/4.5 无重叠；SMMU 坐标必须用 service index1 新值；console_shell/ipc_test 取值需确认 | 批次 1 建初版、批次 5 完整；test-only 开关 false；config 校验通过；默认入口/profile 与单功能一致；CI manifest 首覆盖。 |
| **批次 7 / INV-9/10 + ADR-018** | ADR-017 状态：INV-9“未满足”（`lower_unexpected_handler` 调 `p.exit(3)`，生产态 SYSTEM_RESET，非故障遏制）；INV-10“未满足”（`reset_vm` 仅清 `service` 部分状态，不重置 SMMU 锁/IPC/virtio/console pending；`SMMU_LOCKED` 等静态不随复位清除）；ADR-018 目前仅有“待新增静态 allowlist/配置/权限/事件通道”草案；`Platform::exit` 无外部安全岛通知；`platform_exit` 生产非零走 `SYSTEM_RESET` | 批次 7 需复位策略/一致清零/TDM/EL2 栈/MMIO/部分完成清理、故障 VM 时序、外部事件/重启接口；静态有界 allowlist；`reset_vm`/`SMMU_LOCKED`/`SMMU_PROBE_DONE`/`SMMU_LOCKED_STAGE2` 等需清理；ADR-018 状态/文档同步；不新增 guest hypercall；QEMU fixture 代替外部安全岛；`qemu-4vm-irq` 不作为故障/重启增量目标；gdbstub 夹具边界不得删。 |
| **INV-7 输入事实（当前代码）** | `boot.rs` 注入优先级 `0xA0`；host INTx 只匹配 35..38 的 4 位 pending 位图；`PendingQueue` 为 FIFO（满丢弃、去重）；`vgic_inject_virtual` 只写当前 core 的 4 个 LR；`context.rs` 不保存/恢复 `ich_lr`；guest 侧 `GICR_ISPENDR0`（SGI pending）写路径未独立接线；同 VM 跨 vCPU SGI 目前没有专门 HVC（批次 6 新增 `HVC#6` 不在本批） | 批次 6 按 §6.2 第 14 项：vGIC 优先级/抢占、通用 SPI 注入、同 VM 跨 vCPU SGI、每 vCPU 静态状态池、优先级/pending 队列优先级出队/溢出可观测性；`qemu-4vm-irq` 用 2 个 virtio-mmio 验证路由与不误投；不得用“QEMU TCG 无虚拟时间”作虚假时间截止结论；不得扩大 `MAX_PENDING`/引入堆分配。 |
| **INV-6 / AOU-009 / EVID-NO-WATCHDOG** | ADR-017 的 INV-6 指出生产退出路径依赖 `p.exit` → PSCI `SYSTEM_RESET`；`AOU-009`/`EVID-NO-WATCHDOG` 仍列出 panic/`wfi` 循环作为未闭合路径；`Platform::exit` 无外部安全岛事件/重启通道 | 批次 7 需把 panic/`wfi` 等路径纳入故障遏制/重启基线，区分“已满足/未满足/不适用”，并作为必须修复的基线项；恢复/重启/事件通过 `Platform` EVOLUTION 追加（默认方法）表达；QEMU 侧用 fixture 代替外部安全岛；不得新增 guest hypercall；ADR-018 状态同步。 |
| **full 中 `service` shim→Linux 与 virtio 后端** | `qemu-4vm-full` 同时含 `[shim]`/`[smmu]`/`[pcie]` 与 virtio；service 先 shim 后 Linux，virtio 后端在 service 启动后提供；旧 m4/m3 单场景未组合 | 批次 2 保留 service 两阶段/锁后才 Linux；批次 5 的 `test-full.py` 验证 shim→Linux 切换后 virtio 客户端（guest1 等）仍能完成后端初始化/数据传输；不弱化五步与审计；组合顺序在报告/场景元数据中注明，不新增 EL2 特殊场景。 |
| **批次 7 QEMU fixture / CI** | 复用 `qemu-4vm-virtio.toml`/`qemu-4vm-full.toml`；`vm-restart` 需 QEMU `iommu=smmuv3` 与虚拟 PCIe 夹具（无 VFIO）；本机 11.1.3、CI 10.2.1 | 07 子提示词定义夹具/事件/重启语义；CI `qemu-guest-scenarios` 首次覆盖；不新增 guest 工件/独立 job；fixture 不得替代真实设备边界论证；两版本实测。 |
| **基线 commit 漂移** | `murus c3cf9f0` vs `cf0cd0e`；`review 5359a2e` vs `482921d`；`guests artifacts.lock` clean vs `M` | 按总纲 §0 以新提交为准；不修改/不回退；批次 1+ 在新基线上做；本报告记录。 |
| **musl/工具链** | 本机无 `aarch64-linux-musl-gcc`；`~/.local/aarch64-unknown-linux-gnu/bin` 为 glibc；`install-musl-toolchain.sh` 需网络/glibc 交叉；`build-all.sh` 优先 musl、回退 glibc；`aarch64-linux-gnu-gcc -static` 探测成功；当前 `tarball/m3` 工件含 `GLIBC_PRIVATE`/`GLIBC_TUNABLES`（glibc 静态）；`murus-archive/design/toolchain-setup.md:153` 称 musl 为验收工具链，CI 以 musl sysroot 构建 | 批次 0 不阻塞；本地可用 glibc 回退重建（当前工件即 glibc 静态），但产品/验收口径若要求与 CI 的 musl 一致，批次 5 前安装 musl sysroot（`install-musl-toolchain.sh`，需网络；包装的仍是同一 `aarch64-linux-gnu-gcc`）；不因本机缺 musl 直接宣称 CI 不可用。见 Q13。 |
| **qemu-4vm-virtio 场景的 service/guest1 无 virtio** | 4 VM 全 Linux 时，`run_adas_tests` 对无 eth0/vsock 的 VM 会打印 `[adas] net/vsock ... FAIL`（旧标签）；guest2 无 virtio 同类风险；`guest init` 仍硬编码 `[adas]`/`adas` | 批次 1 改通用角色/标签；批次 5 的 test-virtio/service-fault/TDM/console 断言按 VM 角色门控（仅对拥有设备/网络能力的 VM 断言 net/vsock；service 作为后端不跑 guest 网络测试）；不在批次 0 修代码。 |
| **`qemu-4vm-irq` 的 primacy Linux** | 4 VM 全 Linux；primacy 需 `safety=true`（非 TDM）；Linux primacy 无 guest 网络设备；`run_adas_tests` 需门控；TDM 不包含 primacy | 批次 6 配置/脚本按 §6.2 第 14 项验证 IRQ 路由；primacy 只做 IRQ 证据，不要求 net/vsock；确保 `safety=true` 校验允许（非 TDM）；`test-irq.py` 不把“无时间”当结论。 |
| **`qemu-4vm-full` console_shell/ipc_test** | full 同时含 console 与 ipc；若 `console_shell=true`，启动会进 shell 循环，可能影响自动测试；`ipc_test=true` 让所有 Linux 尝试 IPC | 建议 full：`console_escape=1, console_shell=false, ipc_test=true`（自动测试无需交互 shell；IPC 需测）；若负责人希望 full 可交互，需在 test-full 用非交互入口或脚本切模式；见 Q5。 |
| **测试判据/健康检查** | old test 只检查输出，未检查 QEMU 进程是否健康/退出码/残留监听；`test-console`/`test-m3` 等仅 `sleep`；QEMU 10.2.1 与 11.1.3 版本差异 | 新 `test-*.py` 统一：按 PID 收集退出码、等待日志、失败即报、清理进程/端口；`--console-port` 可覆盖；启动/退出冒烟；CI 步骤显式失败。 |
| **`test-smmu.py` 旧硬编码** | 旧断言 `vm=2`（旧 service index2）、`entry=0x61000000`（旧 service 0x61000000）、`far=0x9050020`、`[service] linux booted` 等；新坐标 service index1/0x58000000/shim 0x60000000/DTB 0x67ffe000 | 批次 2 更新为 `vm=1`、`entry=0x60000000`、`far` 仍 0x9050020（SMMU base 未变）、新 DTB；保留 audit 64/21、哈希/状态/ID、lock 后拒绝、probe 失败、SA-003 注入、两阶段、Phase2 边界。 |
| **consoles 双 UART 场景的 `-serial mon:stdio`** | `QEMU_ARGS_RUN` 使用 `-serial mon:stdio`，会占用 Ctrl-A；`QEMU_ARGS_CONSOLE` 用 monitor-hmp；`make console` 交互需 nc/socat；QEMU 10.2.1 vs 11.1.3 的 `-chardev`/`-object` 行为 | 批次 4 需用本机 11.1.3 + GitHub CI 10.2.1 实测；分离 EL2 escape 与 QEMU monitor；`make run` 不依赖 monitor mux 时保持 `-serial mon:stdio` 的语义或注释清楚；文档不得虚构退出方式。 |
| **单 UART 配置字段** | 当前 `[hypervisor]` 无 `single_uart`（`console_escape`/`console_shell` 已有）；`Platform trait` 冻结为 1.1.0 EVOLUTION | 批次 4 需新增字段或替代机制；建议 `[hypervisor] single_uart = true`，默认 false；使用同一 hypervisor/页表/ABI；Platform trait 仅追加默认方法并同步 freeze/ADR/边界/追溯。 |
| **文档/命令一致性** | `docs` 当前无 murus docs；`murus/doc` 有 README/phase1-audit/phase2-preflight 等；`review` 目录；README 仍有旧 socat/旧名；`make help`/README 命令需与目标同步 | 批次 5 按 §4 拆分，链接检查，命令与实际 Makefile/help 一致；`docs` 仓库交付物保持 untracked；不把 ADR-apply 等秘密文档纳入用户安装说明。 |
| **`git status` 证明** | 所有仓库 clean；`docs` 目标 untracked；无 `.gitignore` 忽略该路径 | 批次 0 仅本文件 untracked；`git -C docs status --short` 应显示 `?? murus-refactor/`；`git -C guests ...` 应 clean；不 `git add`。 |

### 6.3 待确认问题与建议（需负责人在批次 1 前确认）

> 以下不是“代码已改”或“契约已私自变更”；是只读复核发现、需要负责人裁决的边界/口径。未确认前，批次 1 不应开工。
> **状态（2026-12-26）：Q1–Q13 均已由负责人确认，按本文建议执行；Q13 选择 A（批次 5 前安装 musl sysroot，本地/CI 使用 musl 构建）。批次 0 至此关闭。**

| # | 问题 | 事实/依据 | 建议 |
|---|---|---|---|
| Q1 | 基线 HEAD/工作树差异：`murus c3cf9f0`（00 为 `cf0cd0e`）、`review 5359a2e`（00 为 `482921d`）、`guests artifacts.lock` clean（00 为 `M`）；负责人 2026-12-26 确认 `artifacts.lock` 不需要 | 实际 `git rev-parse`/`git status`；总纲 §0 要求“以新提交为准”；`artifacts.lock` 无运行时/构建消费者，仅被 `verify-artifacts.py` 自校验、`build-all.sh` 写回及文档引用，受跟踪会导致跨机器重建哈希变动；总纲 §2.4/§6.2.9 已要求批次 5 移除 | 采用实际新 HEAD，不修改/不回退；批次 0 不人为制造 `artifacts.lock` 的 `M`；该文件在批次 5 按总纲移除（`verify-artifacts.py` 去 lock 逻辑、保留结构校验、`tarball/m3/SHA256SUMS` 不跟踪、清理引用）；批次 0-4 不顺手改 |
| Q2 | `[hypervisor] name` 保留 vs 旧名清理：被复用配置保留旧 name（`default`/`m3`/`m3-sa004`/`m3-console`/`m4`/`m4-sa003`/`m5`）与“旧名清理”的边界；`qemu-4vm-ipc` 合并后是否用新 name | 00 §2.1/§2.4 明确 reused 保留旧 name；不能为旧名保留 EL2 特殊行为；§6.2.9 要求旧名清理 | 配置名/场景名全部语义化；`[hypervisor] name` 保留仅作为既有身份/输出兼容；脚本/文档/注释旧名仅保留追溯/映射；`qemu-4vm-ipc` 建议新 name（如 `qemu-4vm-ipc`），不混用旧 `ipc-linux`；如要求全部 name 语义化，需负责人明确（会改变既有输出身份） |
| Q3 | Linux 端点表：批次 3 的 descriptor 0x100 端点表是只给 stub，还是也写给 Linux？ | 当前 Linux 启动只从 DTB 读 `ipc@`，不写 descriptor；00 §2.7 要求“所有 VM 的 descriptor 0x100 端点表”，同时允许“Linux 用 initramfs 枚举 `/dev/murus-ipcN`，不要求 DTB 解析” | 建议：stub 通过 descriptor 0x100；Linux 通过 DTB（兼容既有 kernel driver），descriptor 同步写入作为调试/校验冗余；若负责人要求 Linux descriptor 也写，需同时约定 Linux 是否读它；避免双真值 |
| Q4 | `qemu-4vm-single-uart` 的**配置/机制**：总纲 §3 业务输入要求新增目标；当前 `config.rs` 无 `single_uart` 字段 | 代码事实；单 UART 是目标形态，非本批可改 | 建议新增 `[hypervisor] single_uart = bool`（默认 false）和/或场景元数据；不改变现有双 UART 默认语义；字段名/时机由批次 4 子提示词定，批次 0 仅冻结目标行为。若负责人要求“单 UART 由平台入口/场景元数据驱动，不新增配置字段”，请在批次 4 明确 |
| Q5 | `qemu-4vm-full` 的 `console_shell` / `ipc_test` 取值 | full 需同时覆盖 console 与 IPC；`console_shell=true` 会影响自动化（shell 循环/控制终端）；`ipc_test=true` 让所有 Linux 运行 IPC 测试 | 建议：full 自动化默认 `console_shell=false`、`ipc_test=true`、`console_escape=1`；若需人工交互 full，可在 `qemu-4vm-full` 加 `console_shell` 的 test-only 覆盖/脚本切换，但默认自动测试应非交互；full 仍需覆盖 console 焦点/escape（可用 log-only/脚本），`test-full.py` 负责组合断言 |
| Q6 | SMMU 启动偏序：`service` 先于 `guest1/guest2` 完成 SMMU lock 是否要求 EL2 等待？ | 总纲 §2.1 说 `primacy→service→guest1/guest2`，且“不得引入等待就绪或 boot_group 分阶段”；当前 `boot` 按 index 顺序 `PSCI CPU_ON`，不等待 service shim/锁完成；旧 m4 的 service 先 online 后其他 VM | 按总纲字面**不新增等待/barrier**；批次 2 在 `test-smmu.py` 断言五步顺序与锁完成后才出现 guest1/guest2 的关键测试标记（如由 guest 侧输出/事件），证明实际观测顺序；如负责人要求硬性 EL2 屏障，需改总纲/另行批准（与“不得引入等待就绪”冲突） |
| Q7 | `qemu-4vm-irq` 的 `service`/`guest1` 无 virtio 时的 init 行为/失败门控；primacy Linux 的 `safety=true` | guest init 当前 `run_adas_tests` 对无 eth0/vsock 会打印旧 `[adas] net/vsock FAIL`；primacy Linux 需 `safety=true`（非 TDM 校验允许）；TDM 不包含 primacy | 批次 1 改通用角色/标签；批次 6 的 `test-irq.py` 只对具备能力的 VM 断言 net/vsock，service 不跑 guest 网络测试；不要把“无 virtio 的 guest 测试失败”当 IRQ 失败/成功；保留 safety=true 且无 TDM |
| Q8 | `qemu-4vm-full` 的批次 7 静态 allowlist 字段是否本批冻结字段名？ | 00 §3.1/总纲 §8 要求 full 预留批次 7 allows 字段；本批只读；批次 7 才定义语义 | 建议本批只冻结“在 full 配置中预留静态允许重启集合（空/默认）”；字段名/权限/事件通道由 07 子提示词定义；批次 1/5 不写未知字段。若要求本批给出字段名，请负责人给出/批准（避免与 07 冲突） |
| Q9 | 控制台“真实 TTY/nc”与 QEMU 11.x `-object monitor-hmp` 的兼容性、QEMU 10.2.1 行为 | 本机 QEMU 11.1.3；CI 10.2.1；`make console` 旧说明用 socat；00 要求 nc + 控制终端 + 双版本；尚未在 QEMU 10.2.1 实测（批次 0 只读，不构建/不启 GUI）；负责人 2026-12-26 决定本机只测 11.1.3，10.2.1 交由 GitHub CI 实测 | 批次 4：本机 11.1.3 实测；10.2.1 在 GitHub Actions 上实测（CI 固定 10.2.1，需在推送的 PR 中实际运行 `qemu-4vm-console`/`qemu-4vm-single-uart`；**当前 ci.yml 尚无 console 步骤**，应加临时/最小 CI 步骤或在 PR 上手动触发等价命令并记录 run URL/版本输出）；`test-console`/`test-single-uart` 加启动/退出冒烟；两版本均通过前不得宣称“两版本兼容”；若不支持某参数，改用两版本都支持的 chardev 组合并同步文档/CI；不保留虚假的 Ctrl-C 退出说明 |
| Q10 | guest2 的 UART IRQ 取 39（而非旧 m5 的 35）与 SMMU/PCIe 的 INTx 35..38 是否冲突 | 旧 m5 guest2 uart_irq=35；`qemu-4vm-smmu-pcie`/`full` 的 INTx 35..38 是 PCIe legacy 中断；若 35 被 guest2 UART 占用，SMMU/PCIe 的 `[[irq]]` 35→service 与 guest2 UART 35 形成同一 intid 双路由，违反“每个 SPI 仅一个接收 VM”的意图（校验器不强制检查所有 irq 唯一，但总纲要求不重叠） | 建议：guest2 UART 用 39（本报告采用），35..38 专用于 PCIe INTx；若负责人希望保留 35 以兼容旧 m5 输出，则 SMMU/PCIe INTx 改用 35..38 之外的 SPI 并同步所有断言/文档；不能在 SMMU/full 与旧 m5 坐标间二选一而不记录（本批只读，未改） |
| Q11 | `qemu-4vm-irq` 的 virtio-mmio 设备分配与“`service`/`guest1` 无设备”验证 | 总纲 §2.3 要求 irq 预留 ≥2 个 virtio-mmio SPI 分别给 primacy/guest2，并验证 service/guest1 不误投；当前草拟 primacy irq40/reg 0x0b000000，guest2 irq41/reg 0x0b001000，service/guest1 无设备 | 建议：按 Q11 草拟；服务/guest1 保持无 virtio 设备但 guest 仍可能跑 `run_adas_tests`（Q7 门控）；`test-irq.py` 需证明同一 irq 只投递到目标 VM/目标 vCPU，primacy/guest2 不互相误投；若负责人要求增加第三个 virtio-mmio 以验证“未分配/越权”路径，请在批次 6 明确 |
| Q12 | `/dev/murus-ipcN` 枚举数量与“每 VM 4 端点”是否要求严格 4 个（还是 2 个方向端点按 pair 计） | 总纲 §2.7 要求每 VM 4 端点（本场景），但 Linux driver 的 `/dev` 名称/数量/枚举顺序由 guest 侧实现决定；当前 2-VM 测试只验证单通道 | 建议：stub 的 descriptor 0x100 端点表按“每个 (peer, 方向)”4 个/VM 编码；Linux 侧通过 DTB 每端点一个 `ipc@` 节点（或等价枚举）注册 `/dev/murus-ipc0..N-1`，测试只断言“本 VM 收到/拥有 4 个端点”的可机判输出；若 Linux driver 以 channel 为单位而非每端点一个节点，需在批次 3 的统一输出中明确，避免 6 通道/4 端点两个口径冲突 |
| Q13 | 产物工具链：静态用户态是否必须 musl？已有 `aarch64-linux-gnu-gcc` 能否替代？ | `guests/scripts/build-all.sh:37-50` 的 userland 选择顺序是 musl→glibc；`murus-archive/design/toolchain-setup.md:153` 要求 musl；CI 安装 musl 1.2.5 sysroot 并以 `USER_CROSS_COMPILE=aarch64-linux-musl-` 构建；但当前 `tarball/m3` 的 busybox/murus-service/vsock-test/murus-ipc-test 含 `GLIBC_PRIVATE`/`GLIBC_TUNABLES`（glibc 静态，GCC 15.2.0），本机 `aarch64-linux-gnu-gcc -static` 探测成功，`verify-artifacts.py` 只查静态不查 libc | 负责人 2026-12-26 确认选 A：批次 5 前运行 `guests/scripts/install-musl-toolchain.sh` 安装 musl sysroot（需网络，复用现有 `aarch64-linux-gnu-gcc`），并以 `USER_CROSS_COMPILE=aarch64-linux-musl-` 重建 guest 工件；本地与 CI 均使用 musl，满足文档/CI 口径。批次 0/1 不阻塞；不再采用 glibc 回退作为交付口径 |

**总纲相对现状的缺口（00 §3.4 要求列出）**：
- 启动偏序的“`service` 先于 guest1/guest2 完成 SMMU lock”没有现成的 EL2 等待/握手语义；总纲同时禁止新增等待/分阶段（见 Q6）。
- `qemu-4vm-single-uart` 的目标形态没有现成配置字段/实现（Q4）；总纲未指定字段名。
- `qemu-4vm-full` 的批次 7 allowlist/故障/重启接口尚未定义（Q8、ADR-018 仅草案）；总纲要求预留而不改 batch 7 语义。
- IPC 的 Linux 端点/descriptor 双真值问题（Q3）；当前 Linux 只从 DTB 发现，stub 从 EL2 descriptor 读。
- `qemu-4vm-irq` 的 primacy Linux/safety=true/无 virtio 的 guest 测试门控（Q7）；4 VM 全 Linux 与既有 init 的 `[adas]`/网络测试假设不兼容。
- 当前 `boot.rs` 的 pending/IRQ 仅支持 host INTx 35..38（PCIe），vGIC 只写当前 core 的 LR；这是批次 6 INV-7 的已存在缺口（总纲 §2.1/§6.2.14），不是本批要修的。
- 当前 `reset_vm` 不清 SMMU 锁/probe/console/IPC/virtio 状态；INV-9/10 未满足（ADR-017）——批次 7 范围，full 的 test-only 开关与 allowlist 需先冻结。
- 基线/工具链缺口：机器无 musl；`review`/`murus` 新 commit；`guests artifacts.lock` 实际 clean；QEMU 10.2.1 未本机验证。
- INV-7 当前输入事实：host INTx 只 35..38（4 位位图）；`PendingQueue` FIFO；`vgic_inject_virtual` 只写当前 core 4 LR；`context.rs` 无 `ich_lr` 保存/恢复；guest `GICR_ISPENDR0` SGI pending 未独立接线；同 VM 跨 vCPU SGI 无专门 HVC——批次 6 需逐项覆盖，不得以 QEMU TCG 计时替代。
- INV-6/AOU-009/EVID-NO-WATCHDOG：ADR-017 的 exit→PSCI SYSTEM_RESET 路径与恐慌/`wfi` 路径仍未闭合；批次 7 必须把 panic/`wfi` 与外部安全岛事件/重启通道纳入，不能只做 `reset_vm` 部分清理。
- 批次 7 QEMU fixture：`qemu-4vm-vm-restart` 需 `iommu=smmuv3` + 虚拟 PCIe，由 `qemu-guest-scenarios` 覆盖；不得引入 VFIO/新 job/新 guest 工件；本机 11.1.3 与 CI 10.2.1 均需验证。

### 6.4 风险应对建议（操作级）

1. 批次 1 先做 `config-tool` 单测和各新配置校验（不启动 QEMU）验证坐标/重叠/IRQ；再 `make test` host。
2. 批次 1 的 4-VM 全 stub 是“最小可运行闭环”；不要等 full/irq 全部实现才验证 4 VM。
3. SMMU/PCIe 坐标变更必须同时改配置、DTB/Init、`test-smmu.py` 硬编码与驱动解析；用旧 m4 真实 PASS 输出作为语义对照，不照搬旧索引/旧地址。
4. IPC 先把现有 2 VM/1 通道测试迁移到新配置（批次 3 前期），再加多通道；不要同时改 ring 语义与端点表。
5. 任何测试“断言”必须从输出/退出码/PID/端口/时间戳获取；禁止仅因脚本启动即判 PASS。
6. 所有 `make test` 命令都经 `SCENARIO` 元数据；不新增“隐藏脚本”路径。
7. 交互/控制台测试用真实 PTY/nc，不只看日志；QEMU 版本差异记录在 test/README。
8. 文档拆分后先链接检查，再跑 `make help`/命令对照；不把旧名/旧命令留作“习惯用法”。
9. 批次 7 前先让 `qemu-4vm-full` 在 test-only 全 false 下通过并可在 QEMU 复现故障/重启；再开 allowlist/接口。

---

## 7. `git status` 证明（无受跟踪文件改动）

- 所有其他仓库已逐一核对并 clean（§1.1）。`docs` 仓库在写入本交付物前为 clean，写入后仅本文件为 untracked：

```text
$ git -C /Users/aningsk/work/Hypervisor/docs status --short
?? murus-refactor/
```

- `docs` 无 `.gitignore` 忽略该路径；未执行 `git add`/`git commit`；未修改任何受跟踪文件。
- `murus`、`guests`、`service-vm`、`manifest`、`review` 在批次 0 全部未写、未构建、工作树保持 §1.1 的干净状态；`git status --short` 为空（`murus` 的 `develop...gitee/develop [ahead 1]` 是既有提交，不是本次改动）。
- 本批未运行任何会改动工作树的构建（只做 `--version`/帮助/`git`/文件读取/`python` ELF 解析；`mkdir` 只创建交付物目录）。

---

## 8. 附录：精确值/代码锚点（便于批次 1+ 复核）

- `murus/crates/hv-core/src/config.rs`：`MAX_VMS=8`、`MAX_PCPUS=4`、`MAX_VCPUS_PER_VM=4`、`MAX_TDM_SLOTS=16`、`MAX_IRQ_ROUTES=32`、`MAX_VIRTIO_DEVICES=16`、`MAX_MMIO_REGIONS=16`、`MAX_BOOT_GROUPS=8`、`MAX_BOOT_GROUP_MEMBERS=8`、`MAX_NAME_LEN=32`、`PAGE_SIZE=4096`、`BLOCK_SIZE_2M`、`IPC_MAP_BYTES=8192`、`CONFIG_VERSION=1`；`config.rs:385-395` 的 `console_escape`/`console_shell`；`config.rs:1417-1418` 校验。
- `murus/crates/hv-core/src/ipc.rs:30` `IPC_MAP_BYTES=2*IPC_PAGE_BYTES`；`:34` `MAX_IPC_CHANNELS=8`。
- `murus/crates/hv-core/src/partition.rs`：`GUEST_CODE_OFFSET=0`、`GUEST_COUNTER_OFFSET=0x1000`、`GUEST_IPC_OFFSET=0x2000`、`GUEST_STACK_OFFSET=0x8000`；分区 base/size 2 MiB 对齐。
- `murus/crates/hv-core/src/boot.rs`：`BOOT_INFO_SIZE=64`；descriptor 偏移 0x00 index / 0x08 counter / 0x10 ipc_base / 0x18 ipc_channel / 0x20 ipc_irq / 0x28 uart_base / 0x30 uart_irq / 0x38 stack_top（旧 8 u64）；shim magic 在 0x40；冷启动/`reset_vm` 写 descriptor 仅 `!linux`；x0=DTB（Linux）/descriptor（stub）；`HVC#4` 首行 `vm_is_halted` 返回 NOT_READY；`SMMU_LOCKED` 0x14（`:87`）、`SMMU_PROBE_DONE` 0x18（`:93`）、`LOCKED_STAGE2` 0x10（`:84`）、`LOCKED_REGS` 0x1c（`:100`）；`reset_vm` 不重置这些静态；`lower_unexpected_handler` 调 `p.exit(3)`（`boot.rs` 2.3K 结果 `:2334`）。
- `murus/crates/hv-core/src/vgic.rs`：存在 `vgic_inject_virtual(intid, priority)` 返回 bool；`inject_vtimer_if_needed`；`inject_pending` 先出队再 `vgic_inject_virtual(intid, 0xA0)`，失败再入队；`MAX_PENDING=8` FIFO、push 去重/满丢弃；`pending` 键 `vmid | irq`；`context.rs` 当前不保存/恢复 `ich_lr`。
- `murus/crates/hv-core/src/boot.rs` 旧逻辑：host IRQ pending 仅 `intid 35..=38`、4 位 pending 位图；`[[irq]]` 路由在 `boot.rs` 2229-2261；`host PendingQueue` 在 `vgic`/`boot`；`Platform::exit`（`hv-core/src/platform.rs:141`）；QEMU `platform_exit`（`platform-qemu-virt/src/lib.rs:333-375`）：test-run semihosting；非 test-run status==0 → `SYSTEM_OFF`(0x84000008)，status!=0 → `SYSTEM_RESET`(0x84000009)，再 `wfi` 循环。
- `murus/crates/platform-qemu-virt/src/dtb.rs:339-392`：DTB 的 `/chosen/bootargs` 追加 `murus.role=service`（仅 `vm.name=="service"`）、`murus.ipc_test=1`（全局 `config.ipc_test`，批次 3 应改 per-VM）、`murus.console=shell`、`murus.sa004_test=halt`；service 后端生成 `murus.virtio=<reg> murus.virtio_notify=<virtio_alias_base(reg)> murus.peer_ram=<owner ram_base>:<size>`；非 service 添加 `root=/dev/vda`；`ipc@<base>` 节点为每通道端点，含 `murus,channel-id`/`murus,role`（sender|receiver）/receiver `interrupts`；`reg size=0x2000`。
- `murus/crates/platform-qemu-virt/src/platform.rs`：`VIRTIO_SERVICE_ALIAS_OFFSET=0x0100_0000`；`virtio_alias_base(reg)=0x0A00_0000+reg`。
- `murus/crates/platform-qemu-virt/linker.ld`：hypervisor 链接 0x40080000；EL2 栈 0x4F000000..0x50000000；当前镜像 12,292,480 字节。
- `murus/crates/guest-stub/src/main.rs`：当前 stub 读 descriptor 的 `uart_base`/`uart_irq`/`ipc_base`/`ipc_channel`/`ipc_irq`/`counter`/`stack`，HVC#4 检查 base != 0、校验 `EP_RECV`、role/status；`IPC_OK=0`、`IPC_ERR_NOT_READY=-1`、`IPC_ERR_ENDPOINT_INVALID=-3`；不做队列/等待。
- `murus/crates/config-tool/src/dtb.rs:339-392`（见上）；`murus/crates/platform-qemu-virt/src/config.rs` 命名；`murus/crates/platform-qemu-virt/src/lib.rs` 参数解析（`--` QEMU passthrough、`--console-port` 旧值 4444）。
- `guests/rootfs/init`（192 行）：默认 `role=adas`；解析 `murus.role=service`、`murus.ipc_test=1`、`murus.sa004_test=halt`、`murus.console=shell`；`console_shell` 模式启动 shell 循环/退出后 respawn；service 打印 `[service] linux booted`；非 service `run_adas_tests` 打印 `[adas] net/vsock PASS/FAIL`；SA-004 测试 `[adas]` 标签；批次 1 改角色/标签/门控。
- `guests/scripts/build-all.sh`：构建 service daemon（musl 优先：`/opt/musl/bin`、`~/.local/aarch64-unknown-linux-gnu/bin`、`~/.local/bin`，否则 glibc `aarch64-linux-gnu-`）、busybox、guest tests、rootfs、initramfs、kernel、wrap、`verify-artifacts.py --write-lock`；`guests/scripts/install-musl-toolchain.sh` 存在；本机无 musl。
- `murus/Makefile`：`QEMU_HOME ?= ~/.local/qemu/bin/qemu-system-aarch64`；`QEMU_ARGS`/`QEMU_ARGS_RUN`（`-serial mon:stdio`）/`QEMU_ARGS_CONSOLE`（`-chardev stdio,id=console-mon,mux=on -object monitor-hmp,id=console-mon -serial file:$(HYPER_UART_LOG) -serial tcp:127.0.0.1:$(CONSOLE_PORT),server=on,wait=off`）；`CONSOLE_CONFIG ?= m3-console.toml`；`CONSOLE_PORT ?= 4444`；`make console` 旧 `socat` 提示；`TEST_SWITCHES=12`（scheduler.rs）。
- 当前测试：`test-m3.py` 178 行；`test-m4.py` 356 行；`test-m5.py` 259 行；`test-ipc.py` 111 行；`test-linux-ipc.py` 117 行；`test-console.py` 174 行；`inject-stage2-fault.sh` 4 VM→需迁；`inject-el2-nested.sh` 固定 `-m 2048 -smp 4`。
- `.github/workflows/ci.yml`：当前 3 job、QEMU 10.2.1、`vms=3`/`vm=[0-2]`/`core=0..2`/`instrument adas service` 旧断言。

---

**批次 0 到此结束。** 本文仅为契约冻结/坐标复核/执行计划；未改任何代码/配置，未执行 `git add/commit`。后续批次 1–7 需负责人明确确认后另开会话执行；本会话不自动进入批次 1。
