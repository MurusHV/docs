# Murus 2026-12-22 重构 — 批次 6：ASIL-D 仪表准入不变量（完成报告）

- 执行日期：2026-12-27
- 唯一规范真值：`murus-archive/refactor-2026-12-22/开发机重构提示词-2026-12-22.md`
- 本批子提示词：`murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/06-ASIL-D准入不变量.md`
- 批次 0 坐标：`~/work/Hypervisor/docs/murus-refactor/run/00-plan-and-coordinates.md`
- 开工核对（与批次 5 报告一致）：`murus develop @ 583e5b0`（`docs: ignore historical SPDX examples in REUSE lint`）、`guests develop @ 4691b59`、`service-vm develop @ 75ac9dd`；三份工作树开工时干净。
- 交付 commit（已推送至 GitHub `develop`；未创建远端 PR）：
  - `murus` `0cc0f14edab3074c50b18e11b7e73ff54562b224` — `feat(batch6): close ADR-017 INV-7 with HVC #6 and qemu-4vm-irq`
  - `guests` `91738350c16d7ed7bc649b7c943000c63b1732a9` — `feat(batch6): add virtio-mmio IRQ guest test payload`
  - `service-vm` `3aebde0ab1316fb6a904fa061d7f34a451b26555` — `fix(service): track peer RAM range per virtio device`
  - 报告与日志不在上述仓库（工作区根目录不是 git 仓库）。
- 结论：本批完成。`make test SCENARIO=qemu-4vm-irq` PASS（17.1s 条件满足）；16 个既有场景全部 PASS；`make check` 退出 0；`../tarball/m3` 已重建并生成 `SHA256SUMS`。ADR-017 INV-7 已在 `murus-archive/design/phase2-preflight.md` 登记为“已满足（Phase 1 QEMU 级）”；INV-9/INV-10 仍待批次 7。未进入批次 7。

---

## 1. 改动文件清单

`murus`（commit `0cc0f14`，22 个已跟踪文件 + 2 个新增文件）：

- 核心：`crates/hv-core/src/vgic.rs`（优先级有序静态 `PendingQueue`：`PendingEntry{intid,priority}`、数值优先级出队、去重、显式溢出计数；容量仍为常量 `MAX_PENDING=8`）、`crates/hv-core/src/vgic_mmio.rs`（优先级默认 `0xA0` 的 per-vCPU 取用）、`crates/hv-core/src/boot.rs`（per-vCPU 静态虚拟中断状态、通用 SPI 路由、HVC #6、guest GIC 优先级注入、优先级队列出队、溢出/路由标记）、`crates/hv-core/src/config.rs`（仅新增 `hypervisor.irq_test` 测试钩子；不改现有字段语义）。
- 配置/DT：`crates/config-tool/src/lib.rs`、`crates/config-tool/src/dtb.rs`（生成 `irq_test`、guest DT `murus,vm-name` 与 `murus.irq_test=1` 启动参数；不改既有节点语义）。
- 场景：`crates/platform-qemu-virt/config/qemu-4vm-irq.toml`（新增）、`scenarios.json`、`tools/test-irq.py`（新增）、`tools/check-rename.py`（route A 配置真值检查）、`.github/workflows/ci.yml`（加入 `qemu-guest-scenarios`）。
- 文档：`CHANGELOG.md`、`NOTES.md`、`README.md`、`CONTRIBUTING.md`、`murus-archive/design/architecture-decisions.md`（ADR-017 追加实现说明/攻击面/证据）、`murus-archive/design/aou-assumptions.md`（AOU-032）、`murus-archive/design/phase2-preflight.md`、`murus-archive/design/architecture-freeze.md`、`murus-archive/audits/phase1-audit.md`、`murus-archive/design/requirements.md`、`murus-archive/design/traceability-report.md`、`doc/user/scenarios.md`、`tools/unsafe-inventory.tsv`（325 处 unsafe 精确匹配）。

`guests`（commit `9173835`，8 个已跟踪文件 + 5 个新增文件）：

- 内核驱动：`kernel/driver/murus-irq.c`（新增；原始 IAR/EOI、优先级/抢占、HVC #6 负例与 SGI 交换；仅 `murus.irq_test=1` 生效）、`include/linux/murus_irq.h`（新增）、`kernel/patches/0002-murus-irq.patch`（新增；目标补丁队列，0001 之后应用）、`kernel/murus-defconfig`（`CONFIG_MURUS_IRQ=y`）。
- 测试/rootfs/构建：`tests/murus-irq-test.c`（新增）、`rootfs/init`、`scripts/build-all.sh`、`scripts/build-tests.sh`、`scripts/build-rootfs.sh`、`scripts/build-initramfs.sh`、`scripts/build-kernel.sh`、`scripts/verify-artifacts.py`。

`service-vm`（commit `3aebde0`，1 个文件）：

- `daemon/murus-service.c`：peer RAM 从单一全局区间改为按设备记录/映射；支持同一后端服务不同 VM 拥有的多个 virtio-mmio 设备。未改 virtio 寄存器/队列转发语义。另将汇聚缓冲 `GATHER_SIZE` 从 64KiB 提高到 4MiB，以容纳 Linux virtio-blk 的读描述符（实测最高 512KiB；此前 64KiB 导致 guest2 根文件系统读取返回 I/O error）。

## 2. 范围执行与关键实现

### 2.1 vGIC 优先级/抢占/EOI

- 注入优先级不再硬编码 `0xA0`：`irq_priority()` 从目标 vCPU 的 guest `GICD_IPRIORITYR`/`GICR_IPRIORITYR0` 读取（未实现位默认 `0xA0`），SPI/SGI、UART、IPC、virtio、vTimer 统一使用该来源。
- 每 vCPU 独立静态 `PendingQueue`（静态池，无动态分配/忙等）；队列按数值优先级出队，容量 `MAX_PENDING=8` 不变，队列满时递增溢出计数并输出 `[irq] overflow count=<k>`（不再静默丢弃）。
- 已存在 LR 状态只按目标 vCPU 恢复/注入；`inject_sgi_if_needed` 与 `inject_vtimer_if_needed` 均接收当前 vCPU。guest 自身 `ICC_SGI1R_EL1` 写入与 HVC #6 都使用目标 vCPU 的优先级/使能视图。

### 2.2 通用 SPI 注入

- 所有 `[[irq]]` 路由统一走物理掩码/待投递记账/EOI 恢复；`HOST_SPI_PENDING` 位从“INTID 35..38”改为“路由索引”（仍为编译期 `MAX_IRQ_ROUTES=32`），完整保留 PCIe INTx 35..38 行为。
- 物理 SPI 到 EL2 时按路由的 `vm`/`vcpu` 目标投递；目标 vCPU 当前未运行时保留为该 vCPU 的队列/待注入状态；启用检查基于目标 vCPU。虚拟 UART 的 `console_inject_rx` 保留嵌套与异常路径，仅改用统一优先级/目标路由。
- SPI 路由计数只在 `irq_test` 场景输出 `[irq] spi route vm=<name> intid=<n> count=<k>`。

### 2.3 HVC #6（唯一新增 hypercall）

- 立即数 `6`；`x0`=调用者 VM 内目标 vCPU 索引（0 基），`x1`=SGI INTID `0..=15`；返回 `x0`：`0`=OK，`u64::MAX`=INVALID，`u64::MAX-1`=NOT_READY。
- 无 VM 选择器、无 payload、无优先级参数；越界目标或 `INTID>15` 直接 INVALID 且不设置 pending；目标 vCPU 未 live（`vm.vcpu_halted` 位仍置位/VM halted）返回 NOT_READY 且不设置 pending。仅同 VM 可表达、跨 VM 不可表示。
- `HVC #0`–`#5` 语义与 IPC ring 布局未改；未扩大 `MAX_IPC_CHANNELS`、`MAX_VMS`；未硬编码 VM 数=4。未改调度/TDM 算法、SMMU 五步、stage-2 规则、FP 策略、virtio 转发语义。

### 2.4 `qemu-4vm-irq`（路线 A）

- 4 个 Linux 占位 VM（primacy/service/guest1/guest2）；`guest2` 2 vCPU@pCPU3 静态 TDM（周期 2000us，两 slot 各 1000us）；无 `[pcie]`/`[smmu]`/`[shim]`。
- primacy 挂 virtio-mmio net（SPI 49）与 vsock（SPI 50）；guest2 挂 virtio-mmio blk（SPI 48）；service/guest1 无 virtio 设备，用于非误投验证。
- 所有 Linux 占位 guest 均由同一 `murus-irq-test` 程序/驱动执行断言；primacy 承担主要证据，guest2 验证多 vCPU 通用性。事件顺序判定全部使用 guest/EL2 标记，不依赖 QEMU TCG 墙钟（AOU-028）。
- 机判断言在 `tools/test-irq.py`：每 VM 日志原子检查、优先级顺序/抢占/EOI 顺序、HVC #6 负例、guest2 双向 SGI 各恰好一次（`count=1`，重复出现即失败）、SPI 48/49 仅到 guest2/primacy、service/guest1 无路由、所有溢出为 0、`RESULT: PASS`、禁止故障/异常/panic/`RESULT: FAIL`。

### 2.5 文档与追踪

- `murus-archive/design/architecture-decisions.md`：ADR-017 追加实现说明、攻击面与 INV-7 证据，不改写 ADR-009/010 历史。
- `murus-archive/design/phase2-preflight.md`：INV-7 登记为“已满足（Phase 1 QEMU 级；批次 6 `qemu-4vm-irq` 实跑）”；INV-9/INV-10 保持“待批次 7 闭合”；UART 验证说明保留，`console_inject_rx` 嵌套/异常路径保留。
- `murus-archive/design/requirements.md` E1 更新（90 需求条目；`tools/traceability.py --check` 输出 `90 requirements, 25 doctests, 65 waivers, 0 uncovered`）；`murus-archive/design/aou-assumptions.md` 增加 AOU-032（HVC #6 边界/攻击面）；`murus-archive/design/architecture-freeze.md`/`murus-archive/audits/phase1-audit.md` 追加记录；`CHANGELOG.md`/`NOTES.md` 更新。

## 3. 可机判证据

证据目录：`docs/murus-refactor/run/06-logs/`。

- `irq-final1.log`：`make test SCENARIO=qemu-4vm-irq`，条件 17.1s 满足，`RESULT: PASS (scenario=qemu-4vm-irq)`。
- `qemu-4vm-irq-uart.log` / `qemu-4vm-irq-stdio.log`：本次 QEMU 原始日志。关键标记实测：
  - `[guest2] [irq] sgi send from_vcpu=0 to_vcpu=2 intid=8 status=INVALID`（目标越界）
  - `[guest2] [irq] sgi send from_vcpu=0 to_vcpu=0 intid=16 status=INVALID`（INTID>15）
  - `[guest2] [irq] sgi send from_vcpu=0 to_vcpu=1 intid=9 status=NOT_READY`（目标 vCPU 未 live）
  - `[guest2] [irq] sgi send from_vcpu=0 to_vcpu=1 intid=8 status=OK`
  - `[guest2] [irq] sgi send from_vcpu=1 to_vcpu=0 intid=9 status=OK`
  - `[guest2] [irq] sgi recv vcpu=0 intid=9 count=1`
  - `[guest2] [irq] sgi recv vcpu=1 intid=8 count=1`
  - primacy/guest1/service 均出现单 vCPU 越界与 INTID>15 负例 `status=INVALID`。
  - `[irq] spi route vm=primacy intid=49 count=<k>`
  - `[irq] spi route vm=guest2 intid=48 count=<k>`
  - service/guest1 无任何 SPI 路由记录。
  - 所有 `[irq] overflow count=0`。
  - `[primacy] RESULT: PASS`、`[guest1] RESULT: PASS`、`[guest2] RESULT: PASS`。
  - 优先级/抢占标记：`[irq] prio order hi=10 lo=8`、`[irq] preempt hi=10 preempted=8`、`[irq] eoi intid=10/9/8 state=ok`。
- `regress-final.log`：16 个既有场景逐项 `rc=0`（见 §4）。
- `make-check-final6.log`：`make check` 退出 0。
- `patch-queue-check.txt`：干净 `linux-6.18.68` 解包上按序应用 `0001-murus-ipc.patch`、`0002-murus-irq.patch` 得到 `QUEUE_OK`，且生成的 `drivers/misc/murus-irq.c` 与 `guests/kernel/driver/murus-irq.c` 字节一致；补丁队列签名 `2 1fe760b0855404479b4e113d1c7a4266c72e32681c78cfdf30ab297eefa5c418`。
- `SHA256SUMS`（`../tarball/m3`，9 个工件）：

```text
75fd3d9c0493d11151d91178763200dffb087e7e586e48b75de865b9a9cc2895  Image
2a9abb9f2f89b87fc04336ff11bb13b2dd40e6a19cb5444df89d7fbb7dad65f2  guest-linux.img
351c6457a4e4d698e89b0e2ff22e1d059b2d43839b524a402c5923a08471c12c  initramfs.cpio.gz
67fe561cd2520012b306505e20971b9e35b2bef89cf581ee82de004c2726d75e  busybox
b071aeb3ea168c68bf827488868646a23d29f3bdc6bc39164c30c00bc2a47a6d  murus-service
9bd06543cc37b46e3aa79fdc91723079267a6b8c66723f4233fcd77f5e538aab  vsock-test
c6ed4ae66480c7ed50a797fe3ced2e87523c46b64d59df19349df75634c19e59  murus-ipc-test
09e275e8f8729cc9f48986883a9e62bfbe5fdabd975549f92b92838e920c7d04  murus-irq-test
5ab774dbb20e7a73c137e02255aef8a648a81dd3cd1cf90420ea7ac64b76f33e  rootfs.ext2
```

- guest 构建：`guests/scripts/build-all.sh`（`SKIP_SERVICE=1 SKIP_BUSYBOX=1` 复用已构建的 service/busybox 二进制）成功，`verify-artifacts.py` 校验结构与 SHA256SUMS 通过。内核 `Image` 在最终源码上重建（`build-kernel: Image 12513288 bytes`），`guest-linux.img` 包裹并校验通过。

## 4. 回归场景实跑结果（本机 QEMU 11.1.3）

最终工件（2026-12-27 15:26–15:27）上逐项执行，全部 `RESULT: PASS` / `rc=0`：

| 场景 | 结果 |
|---|---|
| `qemu-4vm` | PASS |
| `qemu-4vm-smoke` | PASS |
| `qemu-4vm-stage2-fault` | PASS |
| `qemu-4vm-nested-el2-fault` | PASS |
| `qemu-4vm-ipc` | PASS |
| `qemu-4vm-virtio` | PASS |
| `qemu-4vm-service-fault-isolation` | PASS |
| `qemu-4vm-smmu-pcie` | PASS |
| `qemu-4vm-smmu-audit-reject` | PASS |
| `qemu-4vm-tdm` | PASS |
| `qemu-4vm-tdm-smp` | PASS |
| `qemu-4vm-tdm-budget` | PASS |
| `qemu-4vm-tdm-deterministic` | PASS |
| `qemu-4vm-console`（默认 Ctrl-A） | PASS |
| `qemu-4vm-single-uart`（默认 Ctrl-A） | PASS |
| `qemu-4vm-full` | PASS |
| 新增 `qemu-4vm-irq` | PASS（17.1s） |

- 以上 16 个既有场景是在最终 guest 工件与最终 hypervisor 源码上执行的；未删除、跳过或弱化任何既有断言。
- `qemu-4vm-irq` 在最终工件上也独立通过了 `make test SCENARIO=qemu-4vm-irq`；其原始日志在 `06-logs/qemu-4vm-irq-*.log`。
- `qemu-4vm-console`/`qemu-4vm-single-uart` 本机只跑了默认 escape（Ctrl-A）；非默认 escape 变体（`CONSOLE_ESCAPE=0x1d` 的 console、`0x02` 的 single-uart）由推送后的 CI `qemu-guest-scenarios` 按既有矩阵实跑并通过；本批未改 console mux/escape 代码。

## 5. 主机门禁与静态检查

最终 `make check`（`06-logs/make-check-final6.log`）退出 0，包含：

- `cargo fmt --check`、clippy、`cargo test`（hv-core/config-tool/集成）、doc tests；
- `tools/check-rename.py`：PASS（role names, connection scheme, escape, config truth, scenarios, CI, docs）；
- `tools/check-docs-commands.py`：PASS（7 top-level actions, 17 scenarios）；
- `tools/traceability.py --check`：`90 requirements, 25 doctests, 65 waivers, 0 uncovered`；
- `tools/check-platform-boundary.py`：PASS；
- `tools/fp-audit.sh`：`scanned 35 file(s), no FP/SIMD/SVE instructions found`；
- `tools/unsafe_check.py`：`OK: 325 unsafe sites match the inventory exactly`；
- cargo-deny / cargo-geiger（guest-stub 0/0 unsafe）。

REUSE：本机未安装 `reuse`，`make check` 输出 `SKIP REUSE lint: reuse not installed`；本批新增的源码/脚本均带 SPDX 头（`guests/include/linux/murus_irq.h`、`guests/kernel/driver/murus-irq.c`、`guests/tests/murus-irq-test.c`、`guests/kernel/patches/0002-murus-irq.patch`、`murus/tools/test-irq.py`、`murus/crates/platform-qemu-virt/config/qemu-4vm-irq.toml`），待 CI 的 REUSE 6.3.0 门禁复核。

## 6. 未复跑项与环境说明

- CI 已在推送后实跑通过：GitHub Actions run **52088871097**（head `0cc0f14e`）两个逻辑 job 均 success：`build-and-test`（09:34:44Z–09:40:30Z）与 `qemu-guest-scenarios`（09:34:48Z–09:43:06Z，含 `qemu-4vm-irq` 及 console/single-uart 默认与非默认 escape 变体）。CI 固定 QEMU 10.2.1、REUSE 6.3.0；本机 QEMU 11.1.3 全部实测通过。证据：`06-logs/ci-run-52088871097.json`。
- 本机无其它未复跑项；所有需工件场景均已在最终工件上实跑。
- 本机 REUSE lint 因 `reuse` 未安装跳过；其余主机门禁与静态检查均实跑通过。

## 7. 待确认项 / 边界

- INV-7 已闭合（Phase 1 QEMU 级）；INV-9/INV-10 按规范仍待批次 7，本批未代做。
- 三个仓库均已推送至 GitHub `develop`（`murus` 触发 CI run 52088871097，两逻辑 job success）；未创建远端 PR。
- service-vm 的按设备 peer 区间与 4MiB 汇聚缓冲是 `qemu-4vm-irq` 路线 A 的必要支撑修复；不改变 virtio 转发协议语义，但属于对既有 service-vm 后端的扩展，建议在 PR 中作为独立说明项审阅。
- 批次 6 之外未进入批次 7；未修改调度/TDM 算法、SMMU 五步、stage-2、FP 策略与 IPC 布局。
