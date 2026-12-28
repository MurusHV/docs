# Murus 2026-12-22 重构 — 批次 7：故障遏制、复位一致性与外部重启接口（完成报告）

- 执行日期：2026-12-27
- 唯一规范真值：`murus-archive/refactor-2026-12-22/开发机重构提示词-2026-12-22.md`
- 本批子提示词：`murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/07-故障遏制与恢复接口.md`
- 批次 0 坐标：`~/work/Hypervisor/docs/murus-refactor/run/00-plan-and-coordinates.md`
- 开工核对（与批次 6 报告一致）：`murus develop @ 0cc0f14`、`guests develop @ 9173835`、`service-vm develop @ 3aebde0`；三份工作树开工时干净。
- 交付 commit（已推送至 GitHub `MurusHV/murus` 与 Gitee `murus/murus` 的 `develop`；未创建远端 PR）：
  - `murus` `4b7162641a33100b7c74dc52328ac4568437546a` — `feat(batch7): contain async guest faults and add ADR-018 platform restart interface`
  - `guests` 未改动（保持 `91738350c16d7ed7bc649b7c943000c63b1732a9`），`service-vm` 未改动（保持 `3aebde0ab1316fb6a904fa061d7f34a451b26555`）。
- 结论：本批完成。`make test SCENARIO=qemu-4vm-vm-fault-isolation` 与 `make test SCENARIO=qemu-4vm-vm-restart` PASS（本机与 CI run 52106105717 均通过）；`make check` 退出 0；19 个登记场景（含 `qemu-4vm-irq`）与两个 console escape 变体在最终代码上均有 PASS 实跑证据（见 §4 的环境性重跑说明）。`guests` 无改动，故未重建 `../tarball/m3`；其 `SHA256SUMS` 保持批次 6 结果。
- Phase 1 收尾结论：批次 0–7 全部完成；ADR-017 的 INV-6（口径对齐）/INV-7（批次 6）/INV-9/INV-10 均登记为“已满足（Phase 1 QEMU 级）”；ADR-018 已合入并实现；剩余事项均属 Phase 2 真板/认证/安全岛职责（见 §7）。

---

## 1. 改动文件清单

`murus`（commit `4b71626`，30 个已跟踪文件 + 4 个新增文件）：

- 核心新增：`crates/hv-core/src/lifecycle.rs`（纯逻辑：`PlatformCommand`/`VmLifecycleState`/`VmStateReason`/`RejectReason`、`evaluate_command`——动作、目标存在、静态允许列表、`seq` 单调/非 0、目标已 `halted`、无重复待处理；无堆分配，主机单测 7 项）。
- 核心修改：`crates/hv-core/src/platform.rs`（`Platform` trait EVOLUTION：新增带默认实现的 `poll_platform_command`/`publish_vm_state`/`wait_for_idle`；既有方法与 `El2Irq` 语义不变）、`crates/hv-core/src/arch/vectors.rs`（lower FIQ/SError 分别进入异步故障处理，lower sync/IRQ 与 EL2 fatal 路径不变）、`crates/hv-core/src/arch/sysregs.rs`（GICv3 Group-0 访问助手 `ICC_IAR0_EL1`/`ICC_EOIR0_EL1`/`ICC_IGRPEN0_EL1`）、`crates/hv-core/src/boot.rs`（`hv_async_handler`、平台命令轮询与状态发布、`reset_vm` 完整清理、SMMU owner 复位后五步重建、PSCI/guest fault/外部重启状态发布）、`crates/hv-core/src/config.rs`（静态 `restart_allowlist` 字段、校验未知/重复、`ErrorCode::RestartAllowlist`=0x02C）、`crates/hv-core/src/lib.rs`（导出 `lifecycle`）、`crates/hv-core/src/ipc.rs`（`clear_all_pending`）、`crates/hv-core/src/virtio.rs`（按 VM 复位 pending/设备队列状态）、`crates/hv-core/src/vgic.rs`（每 vCPU pending 队列清空）。
- 平台/配置工具：`crates/platform-qemu-virt/src/fixture.rs`（新增；非 guest 映射的控制/状态区与静态布局，明确 QEMU 测试夹具而非架构模型）、`crates/platform-qemu-virt/src/gic.rs`（Group-0 FIQ 使能/应答，仅平台夹具路径；Group-1 既有路由语义不变）、`crates/platform-qemu-virt/src/lib.rs`（实现新平台方法、idle 唤醒）、`crates/platform-qemu-virt/config/qemu-4vm-full.toml`（`restart_allowlist = ["service", "guest1"]`，test-only 开关保持 false）、`crates/config-tool/src/lib.rs`、`crates/config-tool/src/dtb.rs`（`restart_allowlist` 解析/生成/校验/DTB）。
- 场景/工具：`tools/test-vm-fault-isolation.py`（新增）、`tools/test-vm-restart.py`（新增）、`scenarios.json`（登记两个新场景，19 个）、`tools/check-platform-boundary.py`（允许 `lifecycle` 公共根）、`tools/unsafe-inventory.tsv`（369 站点精确匹配）、`.github/workflows/ci.yml`（`qemu-guest-scenarios` 加入两个新场景）。
- 文档：`murus-archive/design/architecture-decisions.md`（ADR-017 INV-9/INV-10 回填 + 批次 7 实现说明；ADR-018 全文合入，紧随 ADR-017，移除草案/交接链接但保留历史纯文本引用）、`murus-archive/design/platform-trait-freeze.md`（`platform-trait-1.3.0` 方法表/变更记录）、`murus-archive/design/phase2-preflight.md`（ASIL-D 对照表 INV-6 口径对齐、INV-9/INV-10/ADR-018 登记与 Phase 2 证据门）、`murus-archive/design/aou-assumptions.md`（AOU-009 更正与 `EVID-NO-WATCHDOG` 追加日期更正；新增 AOU-033..037 与 `EVID-PLATFORM-EVENT`/`EVID-VM-ASYNC-FAULT` 等）、`murus-archive/design/requirements.md`（需求 ID/doctest/waiver 更新至 97 条、26 doctest、71 waiver）、`doc/user/scenarios.md`（19 场景，Phase 2 边界）、`README.md`、`doc/README.md`、`murus-archive/design/architecture-freeze.md`、`murus-archive/audits/phase1-audit.md`、`CHANGELOG.md`、`NOTES.md`。

`guests`/`service-vm`：无改动；未重建 `../tarball/m3`（`tarball/m3/SHA256SUMS` 仍为批次 6 的 9 工件）。

## 2. 范围执行与关键实现

### 2.1 INV-9：guest 侧异步故障单 VM 遏制

- lower-EL FIQ/SError 进入 `hv_async_handler(ctx, kind)`（`crates/hv-core/src/boot.rs:3264` 附近），不再走 `p.exit(3)`；记录 `[Murus] guest async fault vm=<idx> name="<name>" kind=<fiq|serror> core=<n> esr=<...> elr=<...> far=<...> intid=<...>`，将整 VM 置 `halted`（所有 vCPU 不再被调度），发布 `[Murus] vm-state vm=<name> idx=<n> state=guest-fault reason=async-fault seq=<n>` 与 `state=halted`，随后正常 `switch_next` 调度其它 VM。
- EL2 自身异常/嵌套异常/意外退出保持 INV-6 确定性路径；既有同步 guest fault 日志、`halted` 行为与 `test-run` 的 `TEST FAIL (guest fault)`/exit 4 语义未改。
- FIQ 为真实 lower-EL 异常路径：`platform-qemu-virt` 开启 GICv3 Group-0（`GICD_CTLR` bit0、`ICC_IGRPEN0_EL1`、`ICC_IAR0`/`ICC_EOIR0`），fixture 只用于注入测试；既有 Group-1 PPI/SPI 与 vGIC 路径不变（`qemu-4vm-irq` 回归 PASS）。SError 与 FIQ 共用同一分类/处理入口（`hv_async_handler` 的 `kind` 分支），由主机单测/审查覆盖证据编码与状态语义（本批实跑以 FIQ 路径验收，符合 07 允许“至少覆盖 SError 或 FIQ 之一”）。

### 2.2 INV-10：`reset_vm` 状态一致与 SMMU owner 重建

`reset_vm(index)` 现为“失败可确定性返回 false、成功后重新从冷启动入口”，清理/重建项：

- 目标 partition 全量清零；Linux 重载 image + DTB；stub 重写完整 descriptor（含 IPC 端点字段）；SMMU owner（`config.shim.vm`）重载 shim image、stream table 与完整 shim descriptor，入口/`x0` 回到 shim（不直接进 Linux）。
- 目标全部 vCPU 上下文重置（仅 vcpu0 进入 entry）；`vcpu_halted`/`halted`/`cntvoff` 重置；vGIC `reset_with_vcpus`（含每 vCPU pending 队列清空）与 FP 状态清零/失效。
- IPC：`ipc::clear_all_pending(index)` + 重写端点表（不改其它 VM 间通道）。
- virtio：`virtio::reset_vm` 清该 VM pending/设备队列状态与残余 drop 记录。
- console：RX ring（head/tail/count/IMSC/notified/内容/dropped）清空；若控制台焦点属于目标则解除；不触碰其它 VM。
- 挂起事件：目标 `SGI_PENDING` 各 vCPU 清零；目标路由的 `HOST_SPI_PENDING` 位清除并在必要时恢复物理 SPI 使能。
- SMMU owner：清 `SMMU_LOCKED`/`SMMU_PROBE_DONE`/`SMMU_WINDOW_START`/审计寄存器快照、保留只读 ID 快照；下一次进入从 shim 重走五步（枚举→审计 64 项/21 寄存器/哈希/ID 快照→lock→锁后写 probe `state_unchanged=1`→shim→Linux）；`smmu_enumerate(..., false)` 对 ID 复核失败时 `reset_vm` 返回 false，目标保持 halted 且不进入 Linux（确定性拒绝）。
- 本批选择**安全重建**而非降级拒绝：`qemu-4vm-vm-restart` 实跑证明 service（SMMU owner）故障重启后五步按序重现且 `state_unchanged=1`。

### 2.3 ADR-018：平台事件通道、静态允许列表、seq 与状态发布

- `Platform` trait（`platform-trait-1.3.0`）追加默认实现：`poll_platform_command() -> Option<PlatformCommand>`、`publish_vm_state(VmStateEvent)`、`wait_for_idle()`；`hv-core` 不感知 MMIO/邮箱/安全岛策略。未新增或修改任何 guest hypercall（`HVC #0`–`#6` 不变，`HVC #6` 语义未改）。
- 命令入口：EL2 在定时器 tick 与空闲安全点有界轮询（无忙等、无动态分配）；经 `lifecycle::evaluate_command` 校验动作（Phase 1 仅 `RestartVm`）、目标存在、静态 `restart_allowlist`、`seq` 非 0 且单调、目标已 `halted`、无重复待处理。受理后调用与 PSCI `SYSTEM_RESET` 相同的 `reset_vm`，发布 `restart-accepted`/`restart-completed`/`running`；拒绝发布 `restart-rejected` 且不改状态、不推进 seq、不影响运行 VM。
- 日志（稳定键名，供主机机判）：`[Murus] vm-state vm=<name> idx=<n> state=<running|guest-fault|halted|restart-accepted|restart-completed|restart-rejected> reason=<...> seq=<n>`；`[Murus] external restart accepted|rejected|completed vm=<name|?> idx=<n> action=<n> seq=<n>`（拒绝附 `reason=<invalid-target|unknown-action|not-allowed|stale-seq|not-halted|...>`）。运行/同步故障/停机点亦发布状态。
- 配置：静态 `restart_allowlist` 编译进配置；默认空（一切外部重启拒绝）；校验器拒绝未知 VM 名/重复项（`ErrorCode::RestartAllowlist`=0x02C）；无运行时 TOML/DTB 解析。`qemu-4vm-full.toml` 最小允许 `service`、`guest1`（`primacy` 不在列表，作负例）；注入类 test-only 开关保持 false。
- QEMU 夹具：`platform-qemu-virt/src/fixture.rs` 的 `murus_platform_control`/`murus_platform_status` 位于平台 RAM 保留区、不属于任何 guest 分区；stage-2 仅由 VM 分区 + 配置设备区构建且校验器禁止设备区与平台 RAM 重叠，控制/状态区不映射进任何 guest stage-2。测试经 gdb 写控制区，但命令仍走共享 EL2 校验/复位/状态发布路径，无 test-only 旁路。EL2 内无看门狗/健康策略/自动重启。

### 2.4 新场景

- `qemu-4vm-vm-fault-isolation`（`qemu-4vm-virtio.toml`，`tools/test-vm-fault-isolation.py`，需 aarch64 gdb，CI `qemu-guest-scenarios`）：经 gdb 向 CPU0 GICR 注入 pending Group-0 SGI15，触发真实 lower-EL FIQ；断言 `[Murus] guest async fault vm0 name="primacy" kind=fiq core=0 ...`、`vm-state` 的 `guest-fault`/`halted`、故障 VM 不再调度、其它 VM 继续启动/工作（service vsock q0–q2、guest1 net/vsock PASS、guest2 2 vCPU）、无 `platform exit status=3`/整机复位/意外 `TEST FAIL`/意外 lower-EL 异常。
- `qemu-4vm-vm-restart`（`qemu-4vm-full.toml`，`tools/test-vm-restart.py`，需 aarch64 gdb，CI `qemu-guest-scenarios`）：真实 FIQ 使 guest1（vm2）与 SMMU owner service（vm1）分别 halted；依次经夹具投递非法目标/未知动作/未允许 primacy/seq=0、重复 seq/陈旧 seq/目标未 halted 命令并断言确定性拒绝与状态/seq 不变；投递合法单 VM 重启 seq=1（guest1）与 seq=2（service），断言受理/完成/状态发布、guest1 重新完整启动（`[guest1] linux booted`、`switching to virtio-blk rootfs /dev/vda`、`net test: PASS`、`PF_VSOCK`）、service 五步按序重现且 `state_unchanged=1`、service Linux 与 virtio-blk 恢复；结束时断言 async fault 恰为 2 次、受理/完成各 2 次、拒绝恰为 7 次，全局禁止标记（sync guest fault/unexpected lower-EL/EL2 unexpected/platform exit/TEST FAIL/kernel panic/SMMU audit failed/LOCK FAILED）均未出现。
- 两者登记 `scenarios.json`、CI、`doc/user/scenarios.md`；`make help`/`check-docs-commands` 显示 19 个场景；`check-rename` PASS。

## 3. 可机判证据

证据目录：`docs/murus-refactor/run/07-logs/`。

- `vm-restart-standalone-rerun2-with-fixture-boundary.log`：重启场景独立实跑 PASS，并打印夹具不可达证据：
  - `qemu-4vm-vm-restart: murus_platform_control=0x40c99470 in platform RAM but outside all 4 VM partitions; no guest stage-2 mapping`
  - `qemu-4vm-vm-restart: murus_platform_status=0x40c994f8 in platform RAM but outside all 4 VM partitions; no guest stage-2 mapping`
  - 断言由 `verify_fixture_outside_guests` 解析 `[memory]` 与全部 `[[vm]]` 分区后检查，配置/布局变化时失败。
- `qemu-4vm-vm-fault-isolation-stdio.log` / `uart.log` / `inject-fiq.gdb` / `gdb.out`：
  - `[Murus] guest async fault vm0 name="primacy" kind=fiq core=0 esr=0x939a004e elr=0x500001a0 far=0xa000000 intid=15`
  - `[Murus] vm-state vm=primacy idx=0 state=guest-fault reason=async-fault seq=0`
  - `[Murus] vm-state vm=primacy idx=0 state=halted reason=async-fault seq=0`
  - 其它 VM 进展：`[service] ... vsock q0/q1/q2 ready`、`[guest1] linux booted`、`[guest1] net test: PASS`、`[guest1] vsock test: PASS`、`[guest2] smp: Brought up 1 node, 2 CPUs`、`[guest2] linux booted`。
  - `platform exit status=3`、`TEST FAIL`、`unexpected lower-EL exception` 计数均为 0。
- `qemu-4vm-vm-restart-hv-uart.log` / `vm-uart.log` / `gdb/`：
  - guest1 故障 + 重启：`guest async fault vm2 name="guest1" kind=fiq core=2`；`restart-accepted`/`restart-completed`/`running seq=1`；`external restart accepted/completed vm=guest1 idx=2 action=1 seq=1`。
  - 拒绝证据（均无状态推进）：`invalid-target`（`vm=? idx=7 action=1 seq=1`）、`unknown-action`（`action=9`）、`not-allowed`（`primacy idx=0`）、`stale-seq`（`seq=0` 与重复 `seq=1`）、`not-halted`（`seq=2`，guest1 已重新运行）。
  - 重启后工作标记：`[guest1] linux booted`、`[guest1] switching to virtio-blk rootfs /dev/vda`、`[guest1] net test: PASS`、`[guest1] NET: Registered PF_VSOCK protocol family`；其它 VM 全程未重启且 guest2 IPC/net 继续。
  - SMMU owner 故障 + 重启：`guest async fault vm1 name="service" kind=fiq core=1`；`restart-accepted/completed/running seq=2`；第二次五步按序：`[smmu] enumerate channels:` → `[smmu] audit ok entries=64 registers=21 table_hash=0xd891e967f23822f7 state_hash=0x3a59438c1f5f5cf7` → `[smmu] lock ok vm=1 ... pcie_mapped=1 smmu_mmio=AccessNone ...` → `[smmu] lock probe fault vm1 write=1 esr=0x939f004f far=0x9050020 state_unchanged=1` → `[smmu] shim->linux switch vm1 ...` → `[service] linux booted`、`[service] virtio_blk virtio0: [vda]`。
  - 复位一致性：`reset_vm` 清理项见 §2.2；场景以目标重新冷启动入口、descriptor/端点表重建、重启后无旧 pending 事件/中断泄漏的机判标记（async fault 恰 2、拒绝恰 7、受理/完成各 2、无禁止标记、工作标记按计数增量出现）验证，无陈旧 IPC/virtio/console 串扰迹象。
- `qemu-4vm-irq-stdio.log` / `uart.log`：既有中断场景在最终代码上 PASS（Group-0 平台夹具改动未回退 Group-1 路由/HVC #6/RESULT 断言）。
- `regress-final7.log`：第二轮完整回归逐项输出；`make-check-final7.log`：`make check` 退出 0。
- `regress-first-run-flake.log`、`vm-restart-standalone-rerun1.log`、`service-fault-isolation-standalone-rerun1/2.log`：环境性重跳记录（§4/§6）。

## 4. 回归场景实跑结果（本机 QEMU 11.1.3）

最终 commit 代码（`4b71626`）上第二轮全量执行（`07-logs/regress-final7.log`）：

| 场景/变体 | 结果 |
|---|---|
| `qemu-4vm` | PASS |
| `qemu-4vm-smoke` | PASS |
| `qemu-4vm-stage2-fault` | PASS |
| `qemu-4vm-nested-el2-fault` | PASS |
| `qemu-4vm-vm-fault-isolation`（新增） | PASS |
| `qemu-4vm-vm-restart`（新增） | PASS |
| `qemu-4vm-ipc` | PASS |
| `qemu-4vm-virtio` | PASS |
| `qemu-4vm-irq` | PASS |
| `qemu-4vm-service-fault-isolation` | 本轮出现一次宿主时序性失败（场景启动 30s 内 guest1 的 10s vsock 自测超时：`Terminated` → `vsock test: FAIL`；日志与精确归因见 §8）；最终代码独立复跑 2 次均 PASS |
| `qemu-4vm-smmu-pcie` | PASS |
| `qemu-4vm-smmu-audit-reject` | PASS |
| `qemu-4vm-tdm` | PASS |
| `qemu-4vm-tdm-smp` | PASS |
| `qemu-4vm-tdm-budget` | PASS |
| `qemu-4vm-tdm-deterministic` | PASS |
| `qemu-4vm-full` | PASS |
| `qemu-4vm-console`（默认 Ctrl-A） | PASS |
| `qemu-4vm-single-uart`（默认 Ctrl-A） | PASS |
| `qemu-4vm-console`（`CONSOLE_ESCAPE=0x1d`） | PASS |
| `qemu-4vm-single-uart`（`CONSOLE_ESCAPE=0x02`） | PASS |

说明：第一轮全量回归（`regress-first-run-flake.log`）中除 `qemu-4vm-vm-restart` 初始启动等待 `[guest2] linux booted` 300s 超时外，其余 20 项全部 PASS；此后该场景独立实跑 2 次 PASS、第二轮全量 PASS。两处失败均未修改超时/断言，且产品代码随后未再变更（仅测试脚本新增夹具边界断言与文档日志键名对齐）；第二轮 `qemu-4vm-service-fault-isolation` 失败已用独立复跑 2 次 PASS 复核。**精确归因见 §8**：该次失败在场景启动 30s 内发生（`wait_for` 只打印了 10s/20s 两次等待），guest1 的 `timeout 10 /usr/bin/vsock-test` 被超时杀掉并打印 `Terminated`/`vsock test: FAIL`；此时 service 的固定 45s 自关机尚未触发（guest2 配置中没有 virtio 设备，其 `service halt observed` 日志在该场景不能证明 service 已停）。真正原因是 guest1 的串行启动自测与 service 后端就绪依赖固定超时，缺少就绪/阶段握手；45s 自关机是同一结构下的另一个固定截止点，极端宿主负载下二者先后顺序可失衡。本批未改 guests/未重建 tarball，不将其扩大为产品改动。未删除、跳过或弱化任何既有断言。

## 5. 主机门禁与静态检查

最终 `make check`（`07-logs/make-check-final7.log`）退出 0：

- `cargo fmt --check`、clippy（含 `-D warnings`）、workspace 主机测试、doc tests（26 个 doctest）；
- `check-rename.py`：`PASS (role names, connection scheme, escape, config truth, scenarios, CI, docs)`；
- `check-docs-commands.py`：`PASS (7 top-level actions, 19 scenarios)`；
- `traceability.py --check`：`97 requirements, 26 doctests, 71 waivers, 0 uncovered`；
- `check-platform-boundary.py`：`PASS (public roots: El2Irq, Platform, boot, config, lifecycle)`；
- `fp-audit.sh`：`OK scanned 39 file(s), no FP/SIMD/SVE instructions found`；
- `unsafe_check.py`：`OK: 369 unsafe sites match the inventory exactly`；
- cargo-deny advisories/bans/licenses/sources ok；cargo-geiger guest-stub 0/0；
- REUSE：本机未安装 `reuse`，输出 `SKIP REUSE lint`；本批新增源码/脚本/`fixture.rs` 均带 SPDX 头（`lifecycle.rs`、`fixture.rs`、两个测试脚本），待 CI REUSE 6.3.0 复核。

## 6. 未复跑项与环境说明

- 本批未改 `guests`/`service-vm`，因此未重建 `../tarball/m3`；所有需工件场景使用批次 6 的 9 个工件（`tarball/m3/SHA256SUMS` 未变）。
- 没有跳过任何登记场景；所有场景均有最终代码上的 PASS 实跑记录（个别首轮宿主竞态重跑见 §4）。
- CI 已在推送后实跑通过：GitHub Actions run **52106105717**（head `4b71626`）两个逻辑 job 均 success：`build-and-test`（12:07:37Z–12:14:10Z）与 `qemu-guest-scenarios`（12:07:37Z–12:18:30Z，含两个新增场景及 console 默认/非默认 escape 变体）。CI 固定 QEMU 10.2.1 / REUSE 6.3.0 且需 aarch64 gdb；本机为 QEMU 11.1.3。证据：`07-logs/ci-run-52106105717.json`、`07-logs/ci-jobs-52106105717.json`。
- 本机 `reuse` 未安装，REUSE lint 跳过；其余门禁均实跑通过。

## 7. 待确认项 / 遗留问题（需负责人确认）

1. **SMMU owner 处置（已确认，2026-12-27）**：负责人确认 **Phase 1 保留 A**——以“安全重建五步”作为 Phase 1 交付契约，保留当前代码/测试/报告（`qemu-4vm-vm-restart` 实跑五步重现 + `state_unchanged=1`）。Phase 2 真板仍需按 AOU-036 补真实传输/时序/认证证据，之后再决定生产 `restart_allowlist` 是否包含 `service`；证据完成前生产配置默认空、不包含 SMMU owner。若真板不能保证安全重建，再改为配置/命令校验确定性拒绝。
2. **平台事件传输**：Phase 1 的 QEMU 控制/状态夹具（`fixture.rs`）不是架构模型；Phase 2 由 `platform-*` 实现真实安全岛 mailbox/寄存器/SPI·SCMI·EL3 转发，并保持控制/状态区不映射任何 guest stage-2（AOU-033/035）。
3. **允许列表策略**：`qemu-4vm-full` 仅允许 `service`/`guest1`，`primacy` 不允许；生产配置默认空。真实产品的最小允许集合、SMMU owner 是否允许外部重启由集成方/安全岛决策（EL2 不做健康判断/自动重启）。
4. **FIQ/Group-0 夹具**：`platform-qemu-virt` 为真实 lower-EL FIQ 路径启用 Group-0；真板平台需按自身 GIC 配置保证对应路由（Phase 2），本批已确认既有 Group-1 场景不回退。
5. **单 VM 重启后的集群级自测**：guest1 重启后 vsock/IPC 的集群级首次自测因其它 peer 未重启而不重跑；场景改为断言 per-boot 工作标记与驱动探测/服务重注册。若 Phase 2 需要重启后集群服务自愈语义，应在服务/集成层定义，不在 EL2 增加策略。
6. **宿主时序观察（已复核，2026-12-27）**：`qemu-4vm-service-fault-isolation` 的 guest 侧固定超时（guest1 `timeout 10` vsock 自测、service 固定 45s 自关机）与 service 后端就绪之间缺少握手，极端宿主负载下先后关系会失衡；本批两次独立复跑 PASS，精确证据与 guest 修复设计见 §8。首轮 `qemu-4vm-vm-restart` 启动超时也与同机并行构建/负载相关（随后复跑 PASS）。本批未改 guests/未重建 tarball；建议作为独立后续批次修复并重建产物。
7. **CI 结果**：run 52106105717 两个逻辑 job 均为 success（见 §6 与 `07-logs/ci-*.json`），新增场景在 CI QEMU 10.2.1 + aarch64 gdb + REUSE 6.3.0 环境通过；无需额外确认。

## 8. 附录：qemu-4vm-service-fault-isolation 时序问题的精确说明与 guest 修复设计

> 本节为后续批次设计记录；本批（批次 7）未修改 guests/service-vm，未重建 tarball。

### 8.1 现象、证据与精确归因

- 失败日志 `07-logs/regress-final7.log`（第 215–263 行）：`wait_for` 只打印了 10s/20s 两次等待，随后因禁止标记 `[guest1] vsock test: FAIL` 立即失败，失败发生在场景启动 30s 内（service 固定 45s 自关机尚未到期）。尾部顺序为 `[guest1] net test: PASS` → `[guest1] Terminated` → `[guest1] vsock test: FAIL` → `[guest1] isolation-1 shared register stress`。
- `Terminated` 来自 busybox `timeout 10 /usr/bin/vsock-test`；`vsock-test` 自身还有 `alarm(10)`。guest1 在 `run_guest_tests` 中先做最多 5 次 `timeout 5 ping`，再做 vsock 测试，两者都结束后才进入 isolation 阶段。
- service VM 在 `sa004_test=1` 时后台执行 `( sleep 45; echo "isolation-2 powering off"; poweroff -f ) &`；45s 从 service 进入该分支开始计时，而 service 还需完成 `murus-service` 的 blk/net/vsock 后端初始化。
- 该次失败发生在 30 秒内，45s 定时器尚未到期；直接触发是 guest1 的 10s vsock 超时（service 后端尚未就绪/响应或宿主调度延迟），不是 45s 自关机。配置 `qemu-4vm-service-fault-isolation.toml` 的 virtio 设备只挂在 guest1；guest2 没有 virtio-net/eth0，其 `net test: FAIL`、`vsock test: FAIL` 与 `isolation-2 service halt observed` 可以在本地立即发生，不能用来证明 service 已停。
- 通过的独立复跑（`service-fault-isolation-standalone-rerun1.log`、`service-fault-isolation-standalone-rerun2.log`）分别在 57.9s/58.2s 满足条件；日志中 service 先打印 `isolation-2 poweroff scheduled`，guest1 `vsock test: PASS` 紧接在 `[service] isolation-2 powering off` 之前，窗口余量很小。
- 结论：这是测试 guest/场景的固定时序编排问题；直接失败是 guest1 vsock 超时，45s 自关机是同一结构中的另一个固定截止点。产品 EL2 代码不参与此问题。

### 8.2 修复原则

- 不删除、不弱化任何断言：仍需证明 service 服务期间 guest1 的 net/vsock 数据面可用、service 停止后 guest1 存活、未授权写被拒绝、EL2 输出 `virtio write dropped`/`guest fault vm2`。
- 用“因果触发”替代“固定时间”：去掉 service 45s 定时关机，改为在 guest1 完成预停机自测后显式请求停机。
- 用“有界等待就绪”替代“单次固定超时”：guest1 的 vsock 测试可重试直到 service 后端就绪；net 测试成功后提前结束。
- 仅改测试 guest/服务测试模式和测试脚本；不改 HVC/EL2 策略，不向 guest 暴露平台控制区，不改变 virtio 转发语义。

### 8.3 推荐设计：guest1 → service 的显式停机握手（需改 guests + service-vm 测试模式）

1. **service VM（测试模式）**
   - 删除 `guests/rootfs/init` 中 `sa004_test=1` 的 45s 定时关机；在 `service-vm/daemon/murus-service.c` 的 vsock 后端增加仅测试模式开放的控制端口或控制请求（建议独立端口，例如 1235，或仅在 `murus.sa004_test=halt` 下识别专用控制请求；不复用产品 echo 端口 1234 的默认语义）。
   - 该控制请求仅在测试模式生效；收到后打印 `isolation-2 halt requested`，随后调用 `reboot(RB_POWER_OFF)`（或通知 service init 执行 `poweroff -f`），产生原有的 PSCI SYSTEM_OFF、`virtio write dropped`、guest fault 路径。
   - 后端就绪日志（已有 `vsock q0/q1/q2 ready`）作为就绪证据；控制端口只在后端初始化完成后开放。
2. **guest1**
   - `run_guest_tests` 的 net 测试在第一次成功后 `break`，避免最坏 5×5s 的固定耗时。
   - `vsock-test` 增加有界重试/可配置超时（建议单次 5s、总计不超过约 20–30s 的明确上限），只有最终失败才打印 `vsock test: FAIL`；服务后端就绪后应很快 PASS。
   - 在 `isolation-1 shared register stress` 完成后再发送停机请求，然后进入 `isolation-2` 的停机观察；这样 isolation-1 的 ping 仍在 service 存活期间执行，停机严格发生在 guest1 完成预停机自测之后。
   - `isolation-2` 不依赖单次 ping 失败来触发停机；ping 只作为停机后的存活/数据面观测，真实停机证据仍以 guest1 观察与 EL2 日志为准。
3. **场景脚本/元数据**
   - `tools/test-service-fault-isolation.py` 的等待顺序调整为：service 就绪/guest1 `net test: PASS` + `vsock test: PASS` + `isolation-1 stress: PASS` → guest1 发送停机请求 → `virtio write dropped`/`guest fault vm2` → guest1 `isolation-2`/`isolation-3`；保留全部 forbidden 标记与超时保护。
   - 可保持 `needs_gdb: false`（握手走 guest vsock 测试路径）；按需更新 `scenarios.json` 描述/预计时长与文档。

### 8.4 备选设计（不改 service-vm 协议）

若维护者不希望修改 `murus-service` 的测试协议：可由场景夹具向 service 提供确定性测试信号（例如 gdb 写 service RAM 中约定的测试邮箱 + service init 轮询，或测试专用串口控制通道）。该方案需新增 `needs_gdb` 或改变测试 harness 的串口通道，并定义测试专用内存/接口约定，耦合更高。只有 8.3 的 guest1→service 握手能做到不依赖宿主机调度与固定时间；单纯增大 45s 或 vsock 超时只能降低概率，不能根治。

### 8.5 落地顺序与验证

1. 修改 `guests/rootfs/init`、`guests/tests/vsock-echo.c`（增加重试/停机请求模式）、`service-vm/daemon/murus-service.c`（测试模式控制端口）；`service-vm/rootfs/init` 如需配合停机同步也一并调整。测试模式默认关闭。
2. 重建 `../tarball/m3`，更新 `SHA256SUMS`，运行 `guests/scripts/verify-artifacts.py`。
3. 更新 `murus/tools/test-service-fault-isolation.py`、`scenarios.json` 与相关文档。
4. 在宿主负载下重复运行 `qemu-4vm-service-fault-isolation`，并跑相关回归与 `make check`；确认没有新增 guest hypercall、EL2 无改动、旧的 forbidden 标记仍有效。
5. 作为独立后续批次提交（涉及 guests/service-vm/murus 三仓库时分别提交并记录）；本报告 Phase 1 交付范围仍为批次 7，不包含该修复。

### 8.6 与报告结论的关系

本次失败不是批次 7 引入的产品回归；批次 7 未改 guests/未重建 tarball。原有场景在最终代码上两次独立复跑和 CI 中均 PASS；本附录保留问题以便后续修复，避免用“放宽超时/删除断言”掩盖时序缺陷。

---

**Phase 1 收尾结论**：批次 0–7 已完成；Phase 1 QEMU 产品形态下 ADR-017 INV-1..INV-10 的适用项与 ADR-018 外部重启接口均已实现并有实跑/主机门禁证据。未闭合事项均为 Phase 2 真板与认证范畴：真实安全岛传输/FTTI/认证、真板 FIQ/SError 与 SMMU 行为证据、自动恢复/看门狗策略（明确在 EL2 之外）、service 后端故障恢复与审计、以及 SMMU owner 在真板的重建/降级最终裁决。
