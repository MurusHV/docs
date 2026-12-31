<!-- SPDX-FileCopyrightText: 2026 Murus contributors -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
# 会话 6 报告：M9 真板前研契约与证据收口

- 会话提示词：[`06-会话6-M9真板前研契约与证据收口.md`](../../murus-archive/prompts/distinct-images-2026-12-30/06-会话6-M9真板前研契约与证据收口.md)
- 规范真值：`review` 仓库 commit `c134faaf68e8d5fcade899eef470262ada161ed7` 的 `handoff-20261229-four-vm-distinct-images.md`（本地只读）与 ADR-019。
- 执行日期：2026-12-31（Asia/Shanghai）；停点：本报告写完即停止，M6–M9 系列收口，不开始 Phase 2。

## 1. 基线与提交

### 开始基线（2026-12-31）

| 仓库 | 分支 | HEAD | 工作树 |
| --- | --- | --- | --- |
| `murus` | `develop` | `9f2191d9f046a8d708dad6c6af25536696db9d0f` | 干净（含 M8 后的 CI `llvm-tools` 修复提交） |
| `docs` | `develop` | `81792e039714822a0aac8d84a16ac84bf0922f26` | 干净 |
| `guests` | `develop` | `69169a0ca82c26dabdca48e17f38ed1780778639` | 干净 |
| `service-vm` | `develop` | `1e554d603c4012c6213ec0b623d0c6c75a60f169` | 干净 |
| `review` | `main` | `c134faaf68e8d5fcade899eef470262ada161ed7` | 干净（只读，未改） |

### 本会话提交

- **`murus` / `develop`**：`abd09a08e57724e528fe05e541ae10144391698d`（`docs: record M9 pre-board contract and closure evidence`，仅 `CHANGELOG.md`/`NOTES.md`）。
- **`docs` / `develop` 交付 commit**：`69ec57caa11f38cc89c009831914e921b46381b1`（`docs: close M9 pre-board contract and evidence`，6 份设计文档 + traceability 报告）。
- **`docs` 报告与进度索引**：本报告与 [`README.md`](../README.md) 进度表更新在交付 commit 之后单独提交；报告不自引用所在提交，`docs` 结束时 HEAD 以 `git -C docs log --oneline -1` 为准。
- **未改仓库**：`guests`、`service-vm` 未改；`review` 只读未改。本会话**未改任何实现代码、配置或脚本**（仅临时插桩测量后已还原，见 §4.5）。
- **双推状态**：`murus` 与 `docs` 均推送 `github`、`gitee`，并以 `git ls-remote` 复验（见 §4.7）。

## 2. 改动清单

### 2.1 `docs`（6 份设计文档 + traceability；本报告与索引另计）

- `murus-archive/design/phase2-preflight.md`：新增两项未勾选的真板前置项（启动期镜像校验/拷贝开销与启动时间实测、staging 常驻内存在完整平台内存图中的 2 GiB/`RAM_SIZE_MIB` 预算复核）；M8 状态段追加 M9 收口说明；新增「真板引导器/分区加载契约（ADR-019，QEMU 形态已固化）」节，记录保留 RAM 布局、镜像加载/校验顺序、staging 私有与身份边界、QEMU 耗时参考值及全部「真板待验」项。
- `murus-archive/design/architecture-decisions.md`：ADR-019 状态改为「已实现并完成 Phase 1.5 收口，真板引导器/保留内存/认证链待验」；只在证据条后追加 `2026-12-31 实现说明（Phase 1.5 收口）`，含实际 staging 布局/字段/新增错误码、四条装载路径与场景元数据/装载参数、产物命名与验收结果；未改写 ADR-001..018 与 ADR-019 既有决定正文。
- `murus-archive/design/aou-assumptions.md`：AOU-038–042 各追加 `当前状态（2026-12-31，Phase 1.5 收口）`，明确 QEMU 形态已满足、真板相关保持待验，并指向本报告。
- `murus-archive/design/requirements.md`：新增 `6.5 镜像 staging / 重载需求对账（2026-12-31 收口）`，登记 M6–M9 未新增需求 ID、staging/布局/重载行为由既有 `image`/`config`/`boot`/`murus_config` 需求承载，E1 保持 95 = 26 doctest + 69 书面降级。
- `murus-archive/design/architecture-freeze.md`：追加 `2026-12-31 追加说明（ADR-019 Phase 1.5 收口）`，确认冻结机制语义、`Platform` trait、E1 与检查结果不变；真板不提前宣称。
- `murus-archive/design/platform-trait-freeze.md`：追加 `2026-12-31 M9 收口确认（ADR-019）`，确认 M6–M9 未新增/修改 `Platform` trait 方法，保持 `platform-trait-1.3.0`，边界检查通过。
- `murus-archive/design/traceability-report.md`：用 `python3 tools/traceability.py --report ../docs/murus-archive/design/traceability-report.md` 重生成；仅 `image::validate`/`offsets`/`write_header` 3 行因 M6–M8 代码行号变化各前移 2 行，计数不变（95/26/69/0）。

### 2.2 `murus`（2 文件）

- `CHANGELOG.md`：`[Unreleased]` 顶部新增 `### Changed (2026-12-31 M9 真板前研契约与证据收口)`，列明文档收口、复核证据、ELF/计时参考值及真板待验边界。
- `NOTES.md`：末尾新增 `## Phase 1.5 镜像外置与按角色镜像补充（2026-12-31）`，记录 staging 布局/槽位、角色产物/校验、ELF 与 QEMU 计时参考值、`Platform` trait/AOU/E1 状态与证据链。

### 2.3 未改文件核对

- `murus/README.md` 与 `murus/doc/user/scenarios.md` 已与 M6–M8 最终实现一致（staging 校验、场景与角色镜像说明），本会话未改。
- `guests`/`service-vm` 的角色镜像构建脚本、配置与产物命名与 M7 交付一致；本会话未重建工件，使用 `tarball/artifacts/` 中已有且经 precheck 验证的产物。

## 3. 决策与契约登记

1. **staging 布局**：`HYPERVISOR_ELF_BASE=0x40080000`、`HYPERVISOR_ELF_END=STAGING_REGION_BASE=0x44000000`；槽距/默认上限 `STAGING_SLOT_SIZE=STAGING_MAX_LEN=32 MiB`，绝对上限 `IMAGE_STAGING_MAX_LEN=64 MiB+4 KiB`；参考槽位 `primacy 0x44000000`、`service 0x46000000`、`guest1 0x48000000`、`guest2 0x4a000000`、shim `0x4c000000`。staging 最坏预留 `0x44000000–0x4e000000`（160 MiB）；`qemu-4vm-full` 实际声明 128 MiB+24 KiB；VM 分区总和 1664 MiB，`RAM_SIZE_MIB=2048` 未变。
2. **校验与失败出口**：冷启动先全量校验 4 个 VM 镜像与 shim（magic/version/kind/header/payload 上限/staging 边界/CRC），任一失败整机拒绝（`[Murus] config error code=0x... index=...`，QEMU `exit(6)`）；`reset_vm` 校验失败为 `rebuild-failed`；PSCI `CPU_ON` 只重校验不覆盖运行内存；SMMU 锁定后装载失败稳定退出（`[Murus] LOCK FAILED: invalid service Linux image`，QEMU `exit(2)`）；program-then-lock 五步次序不变。
3. **四条路径/helper**：冷启动、PSCI `CPU_ON`、复位重建（含 ADR-018 外部重启）、SMMU 锁定后现场装载共用 `validate_staged_image`/`load_staged_image`、`validate_vm_image`/`load_vm_image`、`validate_shim_image`/`load_shim_image`。
4. **镜像错误与配置错误**：镜像保留 `0x101–0x10A`，新增 `KindMismatch=0x10B`、`BeyondStaging=0x10C`；配置新增 `Staging=0x02D`、`StagingOverlap=0x02E`。真板同语义待验。
5. **staging 私有与身份边界**：staging 不映射进任何 guest stage-2，`qemu-4vm-staging-hidden` 解码全部 stage-2 表池断言 `staging_overlap=0`；EL2 只做格式/CRC/kind 校验，不校验角色内容/期望 SHA-256/签名，同 kind Linux 镜像互换不是安全边界；真板写入者可信假设与强身份/安全启动留 Phase 2。
6. **场景装载元数据**：`scenarios.json` 顶层 `staging` 按配置列 `{image, vm, base, max_len, kind}`；`tools/testlib.py` 以 `-device loader,file=<img>,addr=<pa>,force-raw=on` 预置。角色产物：`qemu-4vm-full.toml` 实际 staging 为 `primacy-stub.img`（24 KiB）+ `service-linux.img`/`guest1-linux.img`/`guest2-linux.img`（各 32 MiB）+ shim 32 MiB。
7. **真板前置项**：QEMU 地址不是 RK3588S 地址结论；真板保留内存/加载介质与顺序/可信链、完整内存图 2 GiB 预算、启动期校验/拷贝开销实测、SMMU 失败处置等均保持「真板待验」，未在本阶段勾选。

## 4. 验证证据

环境：开发机 x86_64 Intel Core i5-5257U；QEMU 11.1.3（`~/.local/qemu/bin/qemu-system-aarch64`）、gdb 14.2（`~/.local/gdb-aarch64/bin/aarch64-elf-gdb`）。CI 固定 QEMU 10.2.1，本会话未在 CI 执行，不宣称 CI 通过。

### 4.1 `make -C murus check`

命令：`cd murus && make check`（期望 rc=0）。结果：rc=0。关键输出：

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

另：`cargo test --doc --workspace` 中 26 个 doctest 全通过；`make check` 日志保存于本地 `murus/target/m9-check.out`（未入库）。

### 4.2 干净 release ELF 尺寸

临时计时插桩已用 `git checkout -- crates/hv-core/src/boot.rs` 还原，随后执行：

```
cd murus && cargo build --release --target aarch64-unknown-none -p murus-platform-qemu-virt
```

rc=0，`target/aarch64-unknown-none/release/murus` 为 **290,328 字节**；M6 前 ELF 为 12,781,480 字节，缩减约 97.73%。

### 4.3 需求/追踪对账

```
cd murus && python3 tools/traceability.py --report ../docs/murus-archive/design/traceability-report.md
```

输出 `traceability: 95 requirements, 26 doctests, 69 waivers, 0 uncovered`；`traceability-report.md` 仅 3 个 `image::*` 行号前移 2 行。`requirements.md` 记录 M6–M9 未新增需求 ID，E1 计数不变。

### 4.4 场景复跑（`make -C murus test SCENARIO=<name>`，均 rc=0）

| 场景 | 结果 | 关键输出 |
| --- | --- | --- |
| `qemu-4vm` | PASS | `qemu-4vm: 4-VM banner, 12-switch deterministic TEST PASS` |
| `qemu-4vm-full` | PASS | `RESULT: PASS (scenario=qemu-4vm-full)`（4 VM + TDM/SMMU/PCIe/virtio/IPC/console 累积） |
| `qemu-4vm-vm-restart` | PASS | `RESULT: PASS (scenario=qemu-4vm-vm-restart)`（外部单 VM 重启与 SMMU 五步重放） |
| `qemu-4vm-vm-fault-isolation` | PASS | `RESULT: PASS (scenario=qemu-4vm-vm-fault-isolation)` |
| `qemu-4vm-image-reject` | PASS | `qemu-4vm-image-reject: all eight image defects rejected; restored boot passes` |
| `qemu-4vm-image-reload-reject` | PASS | `qemu-4vm-image-reload-reject: corrupt staging reload rejected with rebuild-failed; restored image reloaded through reset_vm` |
| `qemu-4vm-staging-hidden` | PASS | `qemu-4vm-staging-hidden: staging absent from every VM stage-2 mapping` |
| `qemu-4vm-irq` | PASS | `qemu-4vm-irq: vGIC priority/preempt/EOI PASS; SPI routing PASS; HVC #6 negatives and bidirectional SGI PASS` |

`qemu-4vm-image-reject` 日志含八类缺陷拒绝码（如 `payload_over_staging rejected with code 0x10c`）；`qemu-4vm-staging-hidden` 日志含 `vm3 descriptors=665 staging_overlap=0`、`locked descriptors=2094 staging_overlap=0`。本会话只复跑上述 8 个 M9 关键场景；其余 14 个场景沿用会话 5 的 22/22 回归证据（实现未改）。

### 4.5 staging 校验冷启动开销参考值（QEMU TCG，非真板结论）

方法：临时在 `murus/crates/hv-core/src/boot.rs` 冷启动全量镜像校验循环前后读取 `CNTPCT_EL0`，打印 `[Murus] staging validation ticks=`；测量后已还原源码，未提交。`CNTFRQ_EL0=62.5 MHz`。

| 运行 | `qemu-4vm-full` ticks | 折算时间 | 条件 |
| --- | --- | --- | --- |
| 1 | 79,517,625 | 约 1.272 s | 4 VM Linux/shim 全量校验 |
| 2 | 82,514,188 | 约 1.320 s | 同上 |
| 3 | 82,929,125 | 约 1.327 s | 同上 |
| 4 | 78,883,438 | 约 1.262 s | 同上 |
| 基线 | 55,750 | 约 0.0009 s | `qemu-4vm`（4 个 stub，无 shim） |

结论：本机 `qemu-4vm-full` 冷启动校验约 1.26–1.33 s；数值受 TCG 与镜像尺寸影响，**不是真板启动时间结论**，真板须用板载定时器复测。证据日志：`murus/target/test-qemu-4vm-full-logs/hv-uart.log`、`murus/target/test-qemu-4vm-logs/stdio.log`（本地，未入库）。

### 4.6 文档与链接检查

- `git -C docs diff --check`、`git -C murus diff --check` 均 rc=0。
- 改动的设计文档与 `murus` 文档路径存在；docs 内新链接均为相对路径（如 `../../murus-distinct-images/run/06-report.md`），跨仓引用均为 GitHub URL；不新增 `../../murus/` Markdown 链接，不写回已迁出的 `murus/doc/<文件>` 路径。
- ADR-019 只追加实现说明与状态更新，未改写 ADR-001..018 与 ADR-019 既有决定；`review` 只读未改。

### 4.7 提交与双推复验

`murus` 与 `docs` 的改动分别提交到 `develop` 后推送到 `github`/`gitee`；`git ls-remote <remote> refs/heads/develop` 复验：`murus` 两端为 `abd09a08e57724e528fe05e541ae10144391698d`，`docs` 报告提交后的最终 HEAD 以 `git -C docs log --oneline -1` 为准。本报告与进度索引提交后同样双推并复验。

## 5. 未完成项、偏差与风险

1. **CI 未执行**：本机 QEMU 11.1.3/gdb 14.2 与 CI 固定 10.2.1 存在差异；本会话只记录本机结果，不宣称 CI 通过。
2. **场景范围**：本会话复跑 8 个 M9 关键场景，未重跑其余 14 个；会话 5 的 22/22 证据仍是完整基线，实现未变。`qemu-4vm-irq` 会话 5 记录的 guest2 SGI exchange 偶发（`errno=5`）仍属既有风险，本会话一次通过，未改 `guests`/调度。
3. **staging 实测仅 QEMU TCG**：1.26–1.33 s 与 290,328 字节是开发机/QEMU 参考值，不是 RK3588S 或 CI 10.2.1 结论；真板需复测启动时间、拷贝/校验开销与内存占用。
4. **真板未覆盖项（均为「真板待验」）**：RK3588S 保留 RAM 地址/对齐与加载介质、ATF/U-Boot 加载顺序与可信链、安全启动/镜像签名与真实 Linux/Android 镜像、SMMU/设备模型与失败处置、完整平台内存图（BSP/ATF/U-Boot/EL2/四 VM/staging）在 2 GiB 与 `RAM_SIZE_MIB` 预算下的复核；Phase 2 前不勾选。
5. **角色镜像未重建**：本会话未重跑 `guests/scripts/build-all.sh`，使用 M7 已构建且 precheck 通过的 `tarball/artifacts/` 产物；M9 未改 `guests`/`service-vm`。
6. **traceability 行号漂移**：`traceability-report.md` 仅 3 行行号变化，无增删项；后续代码改动仍需重生成并检查。
7. **需求覆盖边界**：M6–M9 未新增需求 ID；staging/重载行为由既有需求与 AOU-038–042 承载，未新增 doctest/豁免项；如需更细粒度需求，应在 Phase 2 立项时补，不在本会话改写既有 ID。
8. **历史文档兼容**：`architecture-decisions.md` 等仍保留历史重构目录的纯文字/既有链接，本会话未改写；新增引用均指向现行设计文档与本报告。

## 6. 下一会话入口条件

- 本系列 M6–M9 已收口，不再有下一会话提示词；Phase 2 入口须先读本报告、[`ADR-019 实现说明`](../../murus-archive/design/architecture-decisions.md)、[`AOU-038–042`](../../murus-archive/design/aou-assumptions.md)、[`requirements.md` §6.5](../../murus-archive/design/requirements.md)、[`phase2-preflight.md`「真板引导器/分区加载契约」](../../murus-archive/design/phase2-preflight.md) 与 `review` 的 handoff。
- 证据链：`murus` 提交 `abd09a08e57724e528fe05e541ae10144391698d`、`docs` 交付 `69ec57caa11f38cc89c009831914e921b46381b1`、本报告；关键命令与日志摘录见 §4，本地日志未入库。
- 复现基线：`tarball/artifacts/` 中 `primacy-stub.img`、`service-linux.img`、`guest1-linux.img`、`guest2-linux.img` 与 `SHA256SUMS`；`murus` 干净构建后用 `make -C murus check` 与 `make -C murus test SCENARIO=<name>` 复验；场景与装载元数据以 `scenarios.json` 为单一真值。
- 待 Phase 2：真板引导器/保留内存/安全启动链与真实镜像、板载定时器下的启动/校验/拷贝实测、完整平台内存图复核、SMMU 真板处置；`review` 只读不改。
- 停点：本报告与进度索引提交并双推后停止，不开始 Phase 2，不改范围外内容。
