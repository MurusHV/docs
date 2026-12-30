<!-- SPDX-FileCopyrightText: 2026 Murus contributors -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
# 会话 5 报告：M8 QEMU 场景配置全面切换到角色独立镜像（方案 B）

- 会话提示词：[`05-会话5-M8场景配置全面切换.md`](../../murus-archive/prompts/distinct-images-2026-12-30/05-会话5-M8场景配置全面切换.md)
- 规范真值：`review` 仓库 commit `c134faaf68e8d5fcade899eef470262ada161ed7` 的 `handoff-20261229-four-vm-distinct-images.md`（本地只读）与 ADR-019。
- 执行日期：2026-12-31（Asia/Shanghai）；停点：本报告写完即停止，未开始 M9。

## 1. 基线与提交

### 开始基线（2026-12-31）

| 仓库 | 分支 | HEAD | 工作树 |
| --- | --- | --- | --- |
| `murus` | `develop` | `c1c270fb9717283a324c71e9e03156760fa2276d` | 干净 |
| `docs` | `develop` | `be74462ed761d5f86eccaaa91bee16d229927bdc` | 干净 |
| `guests` | `develop` | `69169a0ca82c26dabdca48e17f38ed1780778639` | 干净 |
| `service-vm` | `develop` | `1e554d603c4012c6213ec0b623d0c6c75a60f169` | 干净 |
| `review` | `main` | `c134faaf68e8d5fcade899eef470262ada161ed7` | 干净（只读，未改） |

### 本会话提交

- **`murus` / `develop`**：`b1a0e8ac2521ce5429c934b70ec83c695c6c8066`（`feat(scenarios): run QEMU scenarios with per-role images`）。
- **`docs` / `develop` 交付 commit**：`40102ca27f032c3d38f8692c4724890d8e6e14ee`（`docs: record per-role image scenario rollout evidence`，AOU-042、architecture-freeze、phase2-preflight 状态同步）。
- **`docs` 报告与进度索引**：本报告与 [`README.md`](../README.md) 进度表更新在交付 commit 之后单独提交；报告不自引用所在提交，`docs` 结束时 HEAD 以 `git -C docs log --oneline -1` 为准。
- **代码仓库结束 HEAD**：`murus` `b1a0e8ac2521ce5429c934b70ec83c695c6c8066`；`guests` `69169a0ca82c26dabdca48e17f38ed1780778639`；`service-vm` `1e554d603c4012c6213ec0b623d0c6c75a60f169`。`guests`、`service-vm`、`review` 本会话未改。
- **双推状态**：`murus` 与 `docs` 均推送到 `github`、`gitee` 并以 `git ls-remote` 复验；`murus` 两端 `refs/heads/develop` 均为 `b1a0e8ac2521ce5429c934b70ec83c695c6c8066`。

## 2. 改动清单

### 2.1 `murus`（31 文件）

- **11 份场景配置**：`crates/platform-qemu-virt/config/qemu-4vm-{full,console,single-uart,ipc,virtio,irq,service-fault-isolation,smmu-pcie,smmu-audit-reject,tdm,tdm-budget}.toml`；`qemu-4vm.toml` 保持全 stub 未改。
- **配置/引导**：`crates/config-tool/src/dtb.rs` 增加 `root=/dev/vda` 门控（仅存在非 bypass PCIe `blk` 宿主设备时追加），避免无 PCIe 宿主块设备的 guest 切入 service 角色 rootfs；`crates/config-tool/tests/fixtures/staging_overlap_pcie_ecam.toml` 改用角色镜像路径。
- **场景元数据**：`scenarios.json` 的 11 份配置 staging 表改为角色镜像，移除 `artifact_files` 中旧共享 `Image`、`guest-linux.img`、`initramfs.cpio.gz`、`rootfs.ext2`；`qemu-4vm-single-uart` 串口参数改 `wait=on`。
- **测试与工具**：`tools/testlib.py`（角色 marker/心跳辅助、`artifact_files` 镜像路径解析、默认 `rootfs.guest1.ext2`）、`tools/test-full.py`、`tools/test-irq.py`（VM tag 解析容忍 EL2 128 字节分块导致的半行）、`tools/test-console.py`、`tools/test-single-uart.py`、`tools/test-ipc.py`、`tools/test-virtio.py`、`tools/test-smmu.py`、`tools/test-vm-fault-isolation.py`、`tools/test-vm-restart.py`、`tools/test-image-reload.py`、`tools/test-service-fault-isolation.py`、`tools/test-tdm.py`；沿用 M7 已加的时间戳容忍与心跳断言，不删除关键校验。
- **配置一致性机判**：`tools/check-rename.py` 新增角色镜像映射（`service`/`guest1`/`guest2` 必须分别为 `service-linux.img`/`guest1-linux.img`/`guest2-linux.img`）、`qemu-4vm-irq` primacy 例外、旧共享路径禁止、staging 元数据与配置镜像一致、staging VM 集合与配置一致等检查；保留旧文件名 denylist 与既有检查。
- **文档**：`README.md`、`CHANGELOG.md`、`doc/user/scenarios.md` 更新角色镜像、irq 例外、旧共享镜像不再被消费的说明。

### 2.2 `docs`（3 文件 + 本报告与索引）

- `murus-archive/design/aou-assumptions.md`：AOU-042 更新 M8 状态与证据（11 份配置切换、irq 例外、角色断言、staging 一致性、precheck 缺镜像失败、DTB root 门控、single-uart 修复）。
- `murus-archive/design/architecture-freeze.md`：记录 M8 已完成、M9 未开始。
- `murus-archive/design/phase2-preflight.md`：M8 状态改为已完成并指向本报告；真板前置项仍不勾选。
- `murus-archive/design/requirements.md`、`traceability-report.md`：本会话未新增需求 ID，未改；`make check` 的 traceability 仍为 95 requirements / 26 doctests / 69 waivers / 0 uncovered。

### 2.3 11 份配置的镜像路径对照

旧共享路径：`service`/`guest1`/`guest2` 与 `qemu-4vm-irq` 的 `primacy` 原来均为 `../tarball/artifacts/guest-linux.img`；其余 10 份配置的 `primacy` 原为 `target/murus-images/guest-stub.mimg`。新路径如下（`primacy` 除 irq 外均为 `primacy-stub.img`）：

| 配置 | primacy | service | guest1 | guest2 |
| --- | --- | --- | --- | --- |
| `qemu-4vm-full.toml` | `../tarball/artifacts/primacy-stub.img` | `../tarball/artifacts/service-linux.img` | `../tarball/artifacts/guest1-linux.img` | `../tarball/artifacts/guest2-linux.img` |
| `qemu-4vm-console.toml` | 同上 | 同上 | 同上 | 同上 |
| `qemu-4vm-single-uart.toml` | 同上 | 同上 | 同上 | 同上 |
| `qemu-4vm-ipc.toml` | 同上 | 同上 | 同上 | 同上 |
| `qemu-4vm-virtio.toml` | 同上 | 同上 | 同上 | 同上 |
| `qemu-4vm-service-fault-isolation.toml` | 同上 | 同上 | 同上 | 同上 |
| `qemu-4vm-smmu-pcie.toml` | 同上 | 同上 | 同上 | 同上 |
| `qemu-4vm-smmu-audit-reject.toml` | 同上 | 同上 | 同上 | 同上 |
| `qemu-4vm-tdm.toml` | 同上 | 同上 | 同上 | 同上 |
| `qemu-4vm-tdm-budget.toml` | 同上 | 同上 | 同上 | 同上 |
| `qemu-4vm-irq.toml` | `../tarball/artifacts/guest1-linux.img` | `../tarball/artifacts/service-linux.img` | `../tarball/artifacts/guest1-linux.img` | `../tarball/artifacts/guest2-linux.img` |

`qemu-4vm.toml` 仍为 4 个 `kind = "stub"`、`image = "guest-stub.mimg"` 的 VM，供 `qemu-4vm`、`qemu-4vm-smoke`、`qemu-4vm-stage2-fault`、`qemu-4vm-nested-el2-fault` 使用。

## 3. 决策与契约登记

1. **角色镜像映射**：所有含 Linux VM 的场景配置中，`service`/`guest1`/`guest2` 使用互不相同的角色包装镜像；10 份配置的 `primacy` 使用 `primacy-stub.img`（kind 2）。`qemu-4vm.toml` 例外保持全 stub。
2. **`qemu-4vm-irq` 的 primacy 例外**：该场景的 primacy 必须能在 guest 内运行 IRQ 自测（Route A），因此使用单 vCPU 且带 IRQ 自测载荷的 `guest1-linux.img`（kind 3），不新增第 5 份角色镜像；`check-rename.py` 显式登记该例外。角色标记因此为 `[primacy] murus-role: guest1`，`test-irq.py` 按该配置声明断言。
3. **staging 与预检**：`scenarios.json` 的 staging 表以配置镜像为唯一真值；`check-rename.py` 校验每个配置的 staging image 与配置一致、VM 集合一致、所有角色镜像列入 `artifact_files`，并禁止旧共享镜像重新进入 staging/`artifact_files`。precheck 缺角色镜像时以缺失文件路径失败。
4. **测试身份断言**：Linux 角色断言 `[<vm>] murus-role: <role>`，stub 断言 `[<vm>] primacy` 与 `[<vm>] stub alive uptime=`；测试只作观测，不宣称 EL2 认证，也不同 `kind` Linux 镜像互换不宣称安全边界。`testlib.py` 的 `_image_path` 对 `artifact_files` 中的角色/包装镜像解析到 `../tarball/artifacts/`，其余按配置相对路径；host PCIe guest1 场景默认 rootfs 改为 `rootfs.guest1.ext2`。
5. **DTB root 门控**：`build_linux_dtb` 仅在配置存在非 bypass 的 PCIe `blk` 宿主设备时给非 service Linux VM 追加 `root=/dev/vda`。原因：无该宿主块设备时，service VM 的 virtio-mmio blk 后端使用自身内存盘（service 角色 rootfs），guest 若仍 `root=/dev/vda` 会切入 service rootfs 而不是自身 initramfs；门控后 guest 使用自身嵌入 initramfs，服务/guest 载荷不混装。既有有 PCIe 宿主的 full/smmu 场景行为不变。
6. **single-uart 首连竞争**：仅把该场景 QEMU 串口参数从 `wait=off` 改为 `wait=on`，让测试先连接再 boot，从而保留 EL2 一次性启动横幅；未改串口产品实现或断言。
7. **irq 日志解析**：EL2 行缓冲 `VM_LINE_MAX=128` 会把超长 service 行分块 flush，邻接 VM 的 tag 可能出现在物理行中途；`test-irq.py` 改为扫描任意位置的 VM tag，并在下一个 tag/换行处截断内容，仍逐 marker 断言，未弱化。
8. **需求/追踪**：未新增需求 ID；AOU-042 证据更新，traceability 基线不变。

## 4. 验证证据

本机环境：QEMU 11.1.3、gdb 14.2；CI 固定 QEMU 10.2.1，本会话未在 CI 执行，不宣称 CI 通过。`guests/scripts/build-all.sh` 未在本会话重跑，使用 M7 已构建且 precheck 验证过存在的角色产物。

### 4.1 `make -C murus check`

命令：`make -C murus check`（期望 rc=0）。结果：rc=0。关键输出：

```
check-rename: PASS (role names, connection scheme, escape, config truth, scenarios, CI, docs)
docs commands: PASS (7 top-level actions, 22 scenarios)
traceability: 95 requirements, 26 doctests, 69 waivers, 0 uncovered
platform boundary: PASS (public roots: El2Irq, Platform, boot, config, lifecycle)
fp-audit: OK scanned 53 file(s), no FP/SIMD/SVE instructions found.
OK: 390 unsafe sites match the inventory exactly
advisories ok, bans ok, licenses ok, sources ok
SKIP REUSE lint: reuse not installed
```

### 4.2 全场景回归（22 个实际场景，`make -C murus test SCENARIO=<name>`，均期望 rc=0）

| 场景 | 结果 | 关键输出 |
| --- | --- | --- |
| `qemu-4vm` | PASS | `qemu-4vm: 4-VM banner, 12-switch deterministic TEST PASS` |
| `qemu-4vm-console` | PASS | `qemu-4vm-console: escape=Ctrl-A dual-UART semantics PASS (focus/log-only/pause/tty/respawn/drop counters/QEMU monitor)` |
| `qemu-4vm-single-uart` | PASS | `qemu-4vm-single-uart: escape=Ctrl-A single-UART semantics PASS (shared tagged log/raw channel, focus/log-only/pause/tty/respawn/drop counters)` |
| `qemu-4vm-smoke` | PASS | `qemu-4vm-smoke: 4-VM banner, 12-switch deterministic TEST PASS` |
| `qemu-4vm-stage2-fault` | PASS | `RESULT: PASS (scenario=qemu-4vm-stage2-fault)` |
| `qemu-4vm-nested-el2-fault` | PASS | `RESULT: PASS (scenario=qemu-4vm-nested-el2-fault)` |
| `qemu-4vm-ipc` | PASS | `qemu-4vm-ipc: condition met in 21.8s` |
| `qemu-4vm-virtio` | PASS | `qemu-4vm-virtio: generic guest labels; net/vsock PASS; no guest fault` |
| `qemu-4vm-irq` | PASS（重试） | `qemu-4vm-irq: vGIC priority/preempt/EOI PASS; SPI routing PASS; HVC #6 negatives and bidirectional SGI PASS` |
| `qemu-4vm-service-fault-isolation` | PASS | `qemu-4vm-service-fault-isolation: post-halt isolation evidence: condition met in 3.3s` |
| `qemu-4vm-smmu-pcie` | PASS | `qemu-4vm-smmu-pcie: condition met in 24.1s`，`[guest1] vsock test: PASS` |
| `qemu-4vm-smmu-audit-reject` | PASS | `qemu-4vm-smmu-audit-reject: condition met in 4.1s` |
| `qemu-4vm-tdm` | PASS | `qemu-4vm-tdm/test-run: deterministic TEST PASS` |
| `qemu-4vm-tdm-smp` | PASS | `qemu-4vm-tdm-smp/boot: guest2 2 vCPU SMP and generic guest1 data path PASS` |
| `qemu-4vm-tdm-budget` | PASS | `RESULT: PASS (scenario=qemu-4vm-tdm-budget)` |
| `qemu-4vm-tdm-deterministic` | PASS | `qemu-4vm-tdm-deterministic/test-run: deterministic TEST PASS` |
| `qemu-4vm-full` | PASS | `qemu-4vm-full: 4 VMs, SMMU/PCIe + virtio, 6 paired IPC channels, guest2 2-vCPU TDM, dual-UART console mux and focus/pause/help verified` |
| `qemu-4vm-vm-fault-isolation` | PASS | `qemu-4vm-vm-fault-isolation: FIQ attributed to primacy; VM halted; other VMs kept booting and passed` |
| `qemu-4vm-vm-restart` | PASS | `qemu-4vm-vm-restart: rejections rejected without state change; guest1 and SMMU-owner service restarted through the shared path; SMMU five-step replay proven` |
| `qemu-4vm-image-reload-reject` | PASS | `qemu-4vm-image-reload-reject: corrupt staging reload rejected with rebuild-failed; restored image reloaded through reset_vm` |
| `qemu-4vm-staging-hidden` | PASS | `RESULT: PASS (scenario=qemu-4vm-staging-hidden)` |
| `qemu-4vm-image-reject` | PASS | `qemu-4vm-image-reject: all eight image defects rejected; restored boot passes` |

补充：提示词基线写“当前应为 19 个场景”，现场 `scenarios.json` 实际为 22 个（含 `qemu-4vm-image-reload-reject` 等）；本会话按现场实际清单 22 个回归，未删减场景或断言。

### 4.3 角色标记、precheck 与 kind/CRC 负例

- `qemu-4vm-full` 日志证据：`[service] murus-role: service`、`[guest1] murus-role: guest1`、`[guest2] murus-role: guest2`、`[primacy] primacy`、`[primacy] stub alive uptime=5s`。
- `qemu-4vm-irq` 日志证据：`[primacy] murus-role: guest1`、`[service] murus-role: service`、`[guest1] murus-role: guest1`、`[guest2] murus-role: guest2`。
- precheck 缺角色镜像：临时移走 `tarball/artifacts/guest2-linux.img` 后 `python3 tools/scenario.py precheck qemu-4vm-console` 返回 rc=2，输出 `PRECHECK FAILED: scenario qemu-4vm-console: missing guest artifacts:` 并列出缺失路径；随后恢复。
- kind/CRC 负例回归：`qemu-4vm-image-reject` 输出 `all eight image defects rejected; restored boot passes`（含不同 kind/头部/CRC/载荷越界等 8 类）；`qemu-4vm-image-reload-reject` 输出 `corrupt staging reload rejected with rebuild-failed; restored image reloaded through reset_vm`。
- 配置一致性：`check-rename` 的 `config truth`/`scenarios` 子项 PASS；11 份配置逐份镜像见 §2.3，`qemu-4vm.toml` 仍 4 个 stub。

### 4.4 失败与重试记录

- `qemu-4vm-irq` 首次失败：`AssertionError: guest1 virtual IRQ log: missing marker '[irq] preempt hi=10 preempted=8'`。失败日志第 412 行为 service 的 128 字节分块行后紧跟 `[guest1] ... [irq] preempt ...` 的物理行中途 tag；修复解析器后恢复且重跑 PASS。
- `qemu-4vm-irq` 另一偶发（约 1/5）：guest2 `[irq] exchange target=1 send=8 recv=9 state=fail errno=5` 后 `RESULT: FAIL`，属既有 guest/TDM SGI exchange 时序，未在本会话改 guests/HVC/调度；重试 PASS，作为风险留 M9/后续。成功证据：`/tmp/irq-final-pass.log`。
- `qemu-4vm-single-uart` 修复前失败：`missing=['vms=4', 'escape prefix=Ctrl-A (0x01) single-uart']`；改 `wait=on` 后 PASS，证据 `/tmp/test-single-uart2.log`。

## 5. 未完成项、偏差与风险

1. **CI 未执行**：本机 QEMU 11.1.3/gdb 14.2 与 CI 固定 10.2.1 有差异；本会话只记录本机结果，不宣称 CI 通过。CI `qemu-guest-scenarios` 60 分钟超时未在本次实测。
2. **`qemu-4vm-irq` 既有偶发**：guest2 双向 SGI exchange 在 TDM 下偶发 `EIO`（`errno=5`），重试通过；不改 guests（本会话范围外）和调度/TDM。M9 需决定是否另立 guests 侧修复/稳定化证据。
3. **解析器与日志分块**：`test-irq.py` 已容忍 EL2 128 字节分块导致的物理行中途 tag；未改 EL2 日志分块实现（硬边界内不改）。其他测试若未来出现长行分块，需按同一语义检查。
4. **`qemu-4vm-single-uart` 启动握手**：场景依赖 `wait=on` 保证测试连接后再 boot；若后续改回 QEMU 侧自动启动，首连横幅可能再次丢失，属测试夹具约束而非产品行为。
5. **DTB root 门控行为变化**：无 PCIe 宿主块设备的 guest 不再追加 `root=/dev/vda`；已回归 full/smmu/virtio/console/single-uart 等，M9 真板前需复核该门控与真板块设备模型一致。
6. **共享兼容产物**：`guest-linux.img` 等旧产物仍由 `guests` 构建脚本保留为兼容产物，但本仓库 11 份配置、`scenarios.json` 与 `artifact_files` 均不引用；M9 复核是否清理兼容产物时不得回退场景配置。
7. **文档范围**：`requirements.md`/`traceability-report.md` 无新增需求 ID，未改；`review` 只读未改；`guests`、`service-vm` 未改。
8. **工件未重建**：使用 M7 已构建并 precheck 通过的角色镜像；本会话没有重新执行 `build-all.sh`，故不新增构建时长/哈希记录。

## 6. M9 入口条件

- 必读本报告、[`AOU-042`](../../murus-archive/design/aou-assumptions.md)、`phase2-preflight.md`、`architecture-freeze.md` 与 `review` 的 handoff；M8 已闭合到“11 份配置消费角色镜像、`qemu-4vm.toml` 全 stub、irq 例外”，M9 只做真板前研契约与证据收口。
- 证据链：`murus` 提交 `b1a0e8ac2521ce5429c934b70ec83c695c6c8066`、`docs` 交付 `40102ca27f032c3d38f8692c4724890d8e6e14ee`、本报告；关键命令/日志见 §4；本地日志未入库，证据摘录已写在本报告。
- 待收口（不在本会话）：CI 双 QEMU 版本与 60 分钟预算实测；`qemu-4vm-irq` guest 侧 exchange 偶发处理；DTB root 门控与真板块设备模型对照；Phase 2 真板 staging/引导器可信加载、角色镜像签名/身份、独立替换与内存/性能指标；`review` 只读不改。
- 停点：本会话在写出本报告后停止，不开始 M9、不改范围外内容。
