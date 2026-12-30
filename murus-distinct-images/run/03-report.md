<!-- SPDX-FileCopyrightText: 2026 Murus contributors -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
# 会话 3 报告：M6 镜像外置

- 会话提示词：[`03-会话3-M6镜像外置.md`](../../murus-archive/prompts/distinct-images-2026-12-30/03-会话3-M6镜像外置.md)
- 规范真值：`review` 仓库 commit `c134faaf68e8d5fcade899eef470262ada161ed7` 的 `handoff-20261229-four-vm-distinct-images.md`（本地只读）与 ADR-019。
- 执行日期：2026-12-30（Asia/Shanghai）；停点：本报告写完即停止，未开始 M7 按角色独立镜像构建或 M8 场景配置切换。

## 1. 基线与提交

### 开始基线（2026-12-30）

| 仓库 | 分支 | HEAD | 工作树 |
| --- | --- | --- | --- |
| `docs` | `develop` | `44868e94e8f7df56d18db8a4ef0543d5468b7be0` | 干净 |
| `murus` | `develop` | `83a6055f598e25a9cb1bc91dcb65ddf4cddfdd2d` | 干净 |
| `guests` | `develop` | `d2e7f2c67b43d6d919d969f83450501cd415c9e7` | 干净 |
| `service-vm` | `develop` | `7e3cd86882a5a8a277b3bc42a05aa33e35275d86` | 干净 |
| `review` | `main` | `c134faaf68e8d5fcade899eef470262ada161ed7` | 干净（只读，未改） |

### 本会话提交

- **`murus` / `develop`**：`84c800bd3da0651be55c30551402b46d49196ea5`（`feat(images): externalize guest images to staging sources`）与 `cb00f11d35a19502b13722c5063d3252bc744048`（`docs: describe staging image sources`，修正最终 ELF 尺寸记录）。
- **`docs` / `develop` 交付 commit（设计现行文档）**：`6b2e644abc370819ee1da76a4b07b47b41e5a89a`（`docs: record M6 staging implementation evidence`）。
- **`docs` 报告与进度索引提交**：本报告与 [`README.md`](../README.md) 进度表更新在交付 commit 之后单独提交（不 amend）；报告无法自引用其所在提交 hash，结束时 `docs` HEAD 以 `git -C docs log --oneline -1` 为准。
- **`guests` / `service-vm`**：本会话未改，HEAD 与基线相同，不推送。
- **`review`**：未改。
- **双推状态**：`murus` 与 `docs` 的交付 commit、报告提交已按 `github`/`gitee` 双推并以 `git ls-remote` 复验（结束时状态见 `git -C <repo> ls-remote` 输出；报告提交不提前自引用）。

## 2. 改动清单

### 2.1 `murus`（54 文件）

| 类别 / 文件 | 改动摘要与原因 |
| --- | --- |
| `crates/hv-core/src/image.rs` | `ImageSource { base, max_len, kind }`、`ImageInfo { payload_addr, payload_len, kind }`；`validate` 从 staging 物理地址校验并返回地址/长度，不再返回内嵌 payload slice；保留 `0x101`–`0x10A` 语义，新增 `KindMismatch`（`0x10B`）与 `BeyondStaging`（`0x10C`）；增加 payload 不越 staging 上限、物理边界、地址读取的 `unsafe` 块及单测/文档。 |
| `crates/hv-core/src/config.rs` | `VmConfig.image`、`ShimConfig.image` 改为 `image::ImageSource`；新增 `STAGING_REGION_BASE`/`STAGING_SLOT_SIZE`/`STAGING_MAX_LEN`、`STAGING_*` 与 hypervisor 边界常量；新增 `ErrorCode::Staging`（`0x02D`）与 `StagingOverlap`（`0x02E`）；新增 `valid_staging_descriptor`、`staging_conflicts` 与 staging 布局/重叠校验；保留现有 VM 分区与设备校验，加入 staging 与 ELF/栈/locked stage-2/VM/MMIO/PCIe/SMMU/IPC 的冲突拒绝与 host 单测。 |
| `crates/hv-core/src/boot.rs` | 新增 `validate_staged_image`/`load_staged_image`、`validate_vm_image`/`load_vm_image`、`validate_shim_image`/`load_shim_image`（`boot.rs:820`、`:862`、`:899`、`:925`、`:950`、`:972`）；冷启动先预校验全部 VM 与 shim 再建 VM（`:1102`、`:1108`，实际加载 `:1138`、`:1177`）；`reset_vm` 先校验再清状态并加载（`:2440`、`:2444`，实际加载 `:2520`、`:2547`）；SMMU 锁定后探测完成才加载 Linux（`:2851`，`smmu_handle_probe_fault` 位于 `:2790`）；PSCI `CPU_ON` 仅重新校验、不覆盖运行中 VM 内存（`:2049`）。 |
| `crates/config-tool/src/{lib.rs,main.rs,dtb.rs}` | `load()` 不再读取/包装 guest 镜像字节，只解析 staging 配置并校验；`generate` 不再写 `vm*.mimg` 或发射 `include_bytes!`，只发 staging 布局/期望 kind；CLI/DTB 适配 staging/新 API；保留 DTB 生成与 `rerun-if-changed`。 |
| `crates/platform-qemu-virt/{build.rs,Cargo.toml,linker.ld}` | `build.rs` 用 `image::write_header` 包装 `guest-stub`/`smmu-shim`，输出稳定路径 `target/murus-images/{guest-stub,smmu-shim}.mimg`；`Cargo.toml` 增加 `murus-hv-core` build-dependency；`linker.ld` 以 `PHDRS`/独立 `.stage2_locked` 段避免内嵌段覆盖 staging，并新增 `ASSERT(__bss_end <= 0x44000000, ...)`；保留 EL2 栈与 locked stage-2 地址断言，清理旧内嵌 Linux 注释。 |
| `crates/platform-qemu-virt/config/*.toml`（12 个） | 每 VM 与 shim 显式配置 `staging_base`/`staging_max_len`；`qemu-4vm.toml` 保持 4×stub，Linux 过渡镜像继续指向 `../tarball/artifacts/guest-linux.img`。 |
| `scenarios.json` | 顶层新增 `staging`（按 config 路径索引的每 VM/shim `{image, vm, base, max_len, kind}`）；新增 `qemu-4vm-image-reject`、`qemu-4vm-image-reload-reject`、`qemu-4vm-staging-hidden` 三个场景；`artifact_files` 仍列 guest 工件，生成的 hypervisor 内 stub/shim 镜像由构建产出并由 staging precheck 校验。 |
| `tools/{testlib.py,scenario.py,test-smmu.py,check-rename.py}` | `testlib.py` 增加 `staging_images()`/`loader_args()`/`require_staging_images()`，启动路径追加 `-device loader,file=<img>,addr=<pa>,force-raw=on`；`scenario.py`/`test-smmu.py` 接入 loader 与 staging precheck；`check-rename.py` 更新检查到 `guest-linux.img` 与 staging 字段。 |
| `tools/test-image-reject.py`、`tools/test-image-reload.py`、`tools/test-staging-hidden.py` | 新增整机镜像拒绝 8 类负例、通过 gdb 破坏 staging CRC 后触发 `reset_vm` 的反向注入、以及 gdb 解码全部 VM/locked stage-2 表池证明 staging 不可见的场景脚本。 |
| `crates/config-tool/tests/{fixtures/*.toml,negative_fixtures.rs}` | 既有夹具适配 staging 字段；新增 `staging_overlap_{elf,stack,vm,locked_stage2,ipc,pcie_ecam}.toml` 与对应夹具测试；`negative_fixtures` 期望 6 个新夹具以 `StagingOverlap` 拒绝。 |
| `tools/unsafe-inventory.tsv` | 新增 21 条物理访问/调用站点（validate/load helpers 等），并重分类 `run` 的第 29 条；清单总数为 390 条。 |
| `.github/workflows/ci.yml` | `qemu-guest-scenarios` job 纳入三个新场景。 |
| `README.md`、`CHANGELOG.md`、`doc/user/scenarios.md` | 记录 staging 外置、构建产物、错误码、四条路径、三个新场景、ELF 尺寸与场景计数；不改历史条目。 |

### 2.2 `docs`（6 文件）

| 文件 | 改动摘要 |
| --- | --- |
| [`murus-archive/design/aou-assumptions.md`](../../murus-archive/design/aou-assumptions.md) | 回填 AOU-038/039/040/041 的 `EVID-IMAGE-STAGING`、`EVID-IMAGE-VALIDATE`、`EVID-IMAGE-RELOAD` 证据与 Phase 2 残留。 |
| [`murus-archive/design/architecture-freeze.md`](../../murus-archive/design/architecture-freeze.md) | 更新 M6 已实现、M7–M9 未实施的状态说明。 |
| [`murus-archive/design/platform-trait-freeze.md`](../../murus-archive/design/platform-trait-freeze.md) | 记录 M6 未改 `Platform` trait（保持当前冻结版本）。 |
| [`murus-archive/design/phase2-preflight.md`](../../murus-archive/design/phase2-preflight.md) | 标记 QEMU 形态的 M6 证据与真板待验状态；真板复选框仍未勾选。 |
| [`murus-archive/design/requirements.md`](../../murus-archive/design/requirements.md) | E1 对账更新为 95 requirements、26 doctests、69 waivers。 |
| [`murus-archive/design/traceability-report.md`](../../murus-archive/design/traceability-report.md) | 由 `python3 tools/traceability.py --report ../docs/murus-archive/design/traceability-report.md` 重新生成，95/26/69/0 uncovered。 |

### 2.3 未改仓库

`guests`、`service-vm`、`review` 未修改；未触碰 `tarball/` 下的 guest 工件，也未重建 guest 工件。

## 3. 决策与契约登记

### 3.1 staging 布局（最终定案）

| 角色 / 槽位 | 基址 | 长度上限（`max_len`） | 期望 kind | 场景/配置映射说明 |
| --- | --- | --- | --- | --- |
| `primacy`（stub） | `0x44000000` | `0x00006000`（24 KiB） | `2`（bare-metal） | 除 `qemu-4vm-irq.toml` 外所有配置的 primacy 为 stub；`qemu-4vm` 全 4 槽均 `0x6000`。 |
| `service` | `0x46000000` | `0x02000000`（32 MiB） | `3`（Linux） | `qemu-4vm-full` 等多 Linux 配置；`qemu-4vm.toml` 为 stub，`0x6000`。 |
| `guest1` | `0x48000000` | `0x02000000` | `3`（Linux） | 同上；`qemu-4vm.toml` 为 stub，`0x6000`。 |
| `guest2` | `0x4a000000` | `0x02000000` | `3`（Linux） | 同上；`qemu-4vm.toml` 为 stub，`0x6000`。 |
| `shim`（SMMU owner 的 EL1 shim） | `0x4c000000` | `0x02000000` | `2`（bare-metal） | 仅 `qemu-4vm-full`、`qemu-4vm-smmu-pcie`、`qemu-4vm-smmu-audit-reject`（带 SHIM 的配置）。 |
| `qemu-4vm-irq.toml` primacy | `0x44000000` | `0x02000000` | `3`（Linux） | 4 个 Linux 占位 VM 之一。 |

派生规则：

- `STAGING_REGION_BASE = 0x44000000`（紧接 hypervisor ELF 上限 `0x44000000`），`STAGING_SLOT_SIZE = 0x02000000`（32 MiB），`STAGING_MAX_LEN = 0x02000000`；实际槽位为 `0x44000000`、`0x46000000`、`0x48000000`、`0x4a000000`，shim 槽位 `0x4c000000`。
- 保留区：EL2 栈 `0x4efc0000`–`0x4f000000`（4×64 KiB）、locked stage-2 池 `0x4f100000`（64 KiB）；staging 最高到 `0x4e000000`（含 shim 槽），不与二者重叠。
- 2 GiB RAM（`RAM_BASE = 0x40000000`、`RAM_SIZE_MIB = 2048`）中，hypervisor 预留 `0x40000000`–`0x44000000`（64 MiB）；`qemu-4vm-full` 实际 5 个 staging 源（4 VM + shim）的最大声明总长 `0x8006000`（128 MiB + 24 KiB，stub 24 KiB + 4×32 MiB）。SMMU owner Linux 镜像虽已预置在 staging，但仍只在 SMMU 锁定与锁定后写探测完成后才写入分区。
- `qemu-4vm-full` 的 `scenarios.json.staging` 为 5 项：primacy `guest-stub.mimg`、service/guest1/guest2 共用 `../tarball/artifacts/guest-linux.img`、shim `smmu-shim.mimg`。

### 3.2 新增/保持的稳定错误码

| 类别 | 码 | 含义 | 触发位置 |
| --- | --- | --- | --- |
| `ImageError` | `0x101`–`0x10A` | 保持既有语义（缺失/短头/坏 magic/坏 version/坏 header/对齐/大小/CRC 等） | `image.rs` |
| `ImageError::KindMismatch` | `0x10B` | 镜像 kind 与 VM/shim 期望 kind 不匹配 | `image.rs:73`、`validate` |
| `ImageError::BeyondStaging` | `0x10C` | payload 超出 staging 源 `[base, base+max_len)` 上限 | `image.rs:75` |
| `config::ErrorCode::Staging` | `0x02D` | staging 描述符未对齐/零长度/超过上限/越 RAM | `config.rs:647`、`valid_staging_descriptor` |
| `config::ErrorCode::StagingOverlap` | `0x02E` | staging 与分区/ELF/栈/locked stage-2/MMIO/ECAM/共享区/另一个 staging 源重叠 | `config.rs:650`、`staging_conflicts` |

### 3.3 四条装载路径（统一 helper 实际位置）

| 路径 | 先校验 | 实际加载/拷贝 | 失败语义 |
| --- | --- | --- | --- |
| 冷启动（所有 VM 进入前） | `boot.rs:1102`（全部 VM）、`:1108`（shim） | `boot.rs:1138`、`:1177` | `image_failure` 打印 `[Murus] config error code=0x... index=...`，`exit(6)` 整机拒绝，不在部分 VM 启动后继续 |
| `reset_vm`（INV-10） | `boot.rs:2440`（shim）、`:2444`（VM） | `boot.rs:2520`（shim）、`:2547`（VM） | 校验失败返回 `false`，不先清 VM 状态；重载失败走确定性 `rebuild-failed` |
| PSCI `CPU_ON` 二次拉起 | `boot.rs:2049` | 不覆盖运行中 VM 内存（复用冷启动拷贝的镜像） | 打印 `[Murus] image error code=0x... index=...`，PSCI 返回 `-6` |
| SMMU owner 锁定后现场装载 | 校验在 `load_vm_image`（`boot.rs:2851`）内完成，位于锁定与锁定后写探测之后 | `boot.rs:2851` | 打印 `[Murus] LOCK FAILED: invalid service Linux image`，`exit(2)` |

统一 helper：`validate_staged_image`（`:820`）、`load_staged_image`（`:862`）、`validate_vm_image`（`:899`）、`load_vm_image`（`:925`）、`validate_shim_image`（`:950`）、`load_shim_image`（`:972`）。

### 3.4 包装产物路径与场景发现方式

- `crates/platform-qemu-virt/build.rs` 生成 `target/murus-images/guest-stub.mimg`、`target/murus-images/smmu-shim.mimg`（MURU 头 kind 2）；Linux 过渡镜像仍为 `../tarball/artifacts/guest-linux.img`（kind 3）。
- `scenarios.json` 顶层 `staging` 按配置路径列出每源 `{image, vm, base, max_len, kind}`；`tools/testlib.py:648` 读取，`:713` 生成 `-device loader,file=<img>,addr=0x<base>,force-raw=on`；`require_staging_images`（`:688`）在缺镜像时 precheck 清晰失败。场景启动路径（`scenario.py`、`test-smmu.py`）均调用该 helper。
- `artifact_files` 保持为 guest 工件清单（`Image`/`guest-linux.img`/…），生成的 stub/shim 镜像由 hypervisor 构建产物提供，不进入 guest 工件 `SHA256SUMS`；对应的 staging 表仍由 `staging` 元数据显式登记并检查存在性。
- 配置校验器不再依赖镜像文件内容；构建/启动时只按 staging 地址读取并校验。

### 3.5 新场景与追溯登记

- `qemu-4vm-image-reject`（`tools/test-image-reject.py`，config `qemu-4vm.toml`，CI `build-and-test`）：八类整机拒绝（missing/short/bad_magic/bad_version/kind_mismatch/crc/payload_over_64m/payload_over_staging）+ 恢复后 `qemu-4vm` 启动通过。
- `qemu-4vm-image-reload-reject`（`tools/test-image-reload.py`，config `qemu-4vm-full.toml`，CI `qemu-guest-scenarios`）：gdb 破坏 guest1 staging CRC 后经外部重启到达 `reset_vm`，返回 `rebuild-failed`；恢复 CRC 后同路径重载并启动 guest1。
- `qemu-4vm-staging-hidden`（`tools/test-staging-hidden.py`，config `qemu-4vm-full.toml`，CI `qemu-guest-scenarios`）：gdb 在 `enter_core` 断点转储 `VM_STAGE2`（4 个 VM）与 `SMMU_LOCKED_STAGE2` 表池，逐项解码；5 个 staging 源与 4 个 VM 表/1 个 locked 表的 `staging_overlap` 全为 0。
- `doc/user/scenarios.md` 场景总数更新为 22；AOU-038/040 使用 `EVID-IMAGE-STAGING`、AOU-039 使用 `EVID-IMAGE-VALIDATE`、AOU-041 使用 `EVID-IMAGE-RELOAD`，均按实现回填，未改历史 ADR 正文。

## 4. 验证证据

环境：本机 QEMU `$HOME/.local/qemu/bin/qemu-system-aarch64` 版本 **11.1.3**；gdb `$HOME/.local/gdb-aarch64/bin/aarch64-elf-gdb` 版本 **14.2**；`cargo` 来自 `$HOME/.cargo/bin/cargo`。CI 使用 QEMU 10.2.1，本次本机未运行 CI。

| 命令（原文） | 期望 rc 语义 | 关键输出/日志行 |
| --- | --- | --- |
| `make -C murus check` | rc=0，全部子检查通过 | `check-rename: PASS (role names, connection scheme, escape, config truth, scenarios, CI, docs)`；`docs commands: PASS (7 top-level actions, 22 scenarios)`；`traceability: 95 requirements, 26 doctests, 69 waivers, 0 uncovered`；`platform boundary: PASS`；`fp-audit: OK scanned 53 file(s), no FP/SIMD/SVE instructions found.`；`OK: 390 unsafe sites match the inventory exactly`；`advisories ok, bans ok, licenses ok, sources ok`；`SKIP REUSE lint: reuse not installed`。cargo-deny 的 advisory DB 只读锁告警为非致命环境提示。 |
| `cargo test -p murus-hv-core --lib config::tests` | rc=0，22 passed | `test result: ok. 22 passed; 0 failed; 53 filtered out`。 |
| `cargo test -p murus-config --test negative_fixtures` | rc=0，3 passed | `test result: ok. 3 passed; 0 failed`（6 个 staging 重叠夹具由 `rejects_every_invalid_fixture` 覆盖）。 |
| `cargo test -p murus-hv-core --lib image::tests` | rc=0，10 passed | `test result: ok. 10 passed; 0 failed`。 |
| `make -C murus build` | rc=0，产物生成 | `target/aarch64-unknown-none/release/murus` 大小 **290,328** 字节；`target/murus-images/guest-stub.mimg` 3113 字节；`smmu-shim.mimg` 288 字节。 |
| ELF 尺寸对比：基线 `83a6055` 临时 worktree 构建产物 + 当前构建 | 两次均 rc=0；比较大小 | 基线 **12,781,480** 字节 → 当前 **290,328** 字节，减少 12,491,152 字节（约 97.73%）；临时 worktree `/Users/aningsk/work/Hypervisor/murus-base` 已 `git worktree remove --force` 清理。 |
| `make -C murus test SCENARIO=qemu-4vm` | rc=0，`RESULT: PASS` | `qemu-4vm: 4-VM banner, 12-switch deterministic TEST PASS`；`RESULT: PASS (scenario=qemu-4vm)`。 |
| `make -C murus test SCENARIO=qemu-4vm-full` | rc=0，`RESULT: PASS` | `qemu-4vm-full: 4 VMs, SMMU/PCIe + virtio, 6 paired IPC channels, guest2 2-vCPU TDM, dual-UART console mux and focus/pause/help verified`。 |
| `make -C murus test SCENARIO=qemu-4vm-vm-restart` | rc=0，`RESULT: PASS` | `qemu-4vm-vm-restart: rejections rejected without state change; guest1 and SMMU-owner service restarted through the shared path; SMMU five-step replay proven`。 |
| `make -C murus test SCENARIO=qemu-4vm-vm-fault-isolation` | rc=0，`RESULT: PASS` | `FIQ attributed to primacy; VM halted; other VMs kept booting and passed`。 |
| `make -C murus test SCENARIO=qemu-4vm-image-reject` | rc=0，`RESULT: PASS` | `missing`/`short`/`bad_magic` → `config error code=0x102 index=0`；`bad_version` → `0x103`；`kind_mismatch` → `0x10b`；`crc` → `0x109`；`payload_over_64m` → `0x107`；`payload_over_staging` → `0x10c`；`recovery: condition met`，随后 4-VM `TEST PASS`。 |
| `make -C murus test SCENARIO=qemu-4vm-image-reload-reject` | rc=0，`RESULT: PASS` | `guest1 staging base=0x48000000 crc_addr=0x4800001c`；`corrupt reload rejected: condition met`；`restored reload accepted/completed: condition met`；`restored guest1 boot: condition met`；最终 `RESULT: PASS`。 |
| `make -C murus test SCENARIO=qemu-4vm-staging-hidden` | rc=0，`RESULT: PASS` | `staging sources: 5`；`vm0 descriptors=73 staging_overlap=0`；`vm1 descriptors=951 staging_overlap=0`；`vm2 descriptors=284 staging_overlap=0`；`vm3 descriptors=665 staging_overlap=0`；`locked descriptors=2094 staging_overlap=0`。 |
| 配置负例（staging 重叠） | rc=0，单元测试/夹具拒绝 | `config.rs:2288` `staging_conflicts_cover_platform_regions` 覆盖 ELF、EL2 栈、locked stage-2、PCIe 四窗口、MMIO、IPC、SMMU 的具体基址样例；6 个 `staging_overlap_*` 夹具在 `negative_fixtures.rs` 均按 `StagingOverlap` 拒绝；MMIO 与 RAM 重叠在既有校验中已先被拒绝，helper 单测覆盖防御性路径。 |
| staging 不可见性 | 场景 PASS / 断言 0 | 见 `qemu-4vm-staging-hidden`：5 个 staging 源，无任何 stage-2 描述符覆盖 staging；`locked` 表亦为 0。 |
| `git diff --check`（`murus`、`docs`） | 无输出且 rc=0 | 无空白/冲突标记错误。 |
| QEMU/gdb 版本 | 版本记录 | QEMU 11.1.3；gdb 14.2；CI 10.2.1 未在本机实跑。 |

### 4.1 预算核验（2 GiB RAM 图）

- `RAM_BASE = 0x40000000`，`RAM_SIZE = 2048 MiB`；hypervisor 预留 64 MiB（`0x40000000`–`0x44000000`）。
- staging 槽位及最高地址见 §3.1；EL2 栈 `0x4efc0000`–`0x4f000000`，locked stage-2 `0x4f100000` 保持原布局。
- `qemu-4vm-full` 最大声明 staging 占用 `0x8006000`（128 MiB + 24 KiB）；QEMU 实际加载的 guest-stub/shim 文件为 3113/288 字节，Linux 仍使用约 12.5 MB 的共享 `guest-linux.img`。ELF 减少的约 12.49 MB 不再占用 hypervisor 静态镜像段；2 GiB 内存预算与 VM 分区/共享区/设备窗口无新增重叠（配置校验器与 `platform boundary` 检查均通过）。

## 5. 未完成项、偏差与风险

1. **CI 未在本机复跑**：本机只验证 QEMU 11.1.3；CI 固定 QEMU 10.2.1 与 `qemu-guest-scenarios` 分支的最终日志以 CI 为准，报告不声称 CI 已通过。`qemu-4vm-image-reject`/`reload`/`staging-hidden` 已接入 CI 配置，但未在本机执行 CI。
2. **M6 过渡镜像**：3 个 Linux VM 仍共用 `../tarball/artifacts/guest-linux.img`（kind 3），未按角色拆分；`tarball/artifacts` 目录名保持会话 2 定案，未重建 guest 工件或 SHA256SUMS。
3. **`artifact_files` 不含 stub/shim**：`guest-stub.mimg`/`smmu-shim.mimg` 是 `murus` 构建产物（`target/murus-images/`），不是 guest 工件，因此未加入 `scenarios.json.artifact_files`/guest `SHA256SUMS`；其可发现性由 `staging` 元数据与 `require_staging_images` 检查保证，未做额外的跨构建哈希校验。
4. **Phase 2 / 真板证据未完成**：AOU-038..041 的 QEMU 证据已回填，但真板引导器加载契约、保留内存、可信且一次写入的 staging、身份/签名校验仍为 Phase 2 待验；`phase2-preflight.md` 真板复选框未勾选。`image::validate` 不提供 SHA-256/签名，按边界要求未引入。
5. **MMIO 与 RAM 重叠的负例路径**：staging 与 MMIO 的重叠由 helper 单测的具体地址样例覆盖；由于配置校验先拒绝 MMIO 与 RAM 重叠，无法构造“仅 MMIO 与 staging 重叠”的完整 TOML 夹具而不先触发早期错误。ECAM、IPC、ELF、栈、locked stage-2、VM 分区有独立 TOML 夹具。
6. **QEMU 10.2.1 差异**：只在本机 QEMU 11.1.3 验证了 `-device loader,file=...`；未在本机降级复跑 10.2.1，记录为待 CI 验证。
7. **本地工具环境**：`reuse` 未安装，`make check` 跳过 REUSE lint；`cargo-deny` 因只读 advisory DB 锁打印非致命告警但检查通过。不影响代码/文档提交。
8. **基线 worktree 已清理**；guest/service-vm 未改未推送。

## 6. 下一会话入口条件

1. 必读：本报告、`01-report.md`、`02-report.md`、`06` 系列提示词中的会话 4 提示词，以及 `review` 的 handoff §1 表（后续会话依赖）；ADR-019 契约以本报告 §3 为准。
2. 固定契约：
   - staging 槽位 `0x44000000`/`0x46000000`/`0x48000000`/`0x4a000000` 与 shim `0x4c000000`，slot 32 MiB；`staging_base`/`staging_max_len` 显式写入每份 config；`ImageSource { base, max_len, kind }`、`STAGING_REGION_BASE`/`STAGING_SLOT_SIZE`/`STAGING_MAX_LEN`；
   - 错误码 `0x02D`/`0x02E`/`0x10B`/`0x10C` 与日志格式 `[Murus] config error code=0x... index=...`；
   - `scenarios.json.staging` 按 config 路径生成 JSON 的 `{image, vm, base, max_len, kind}`，场景通过 `testlib.staging_images/loader_args/require_staging_images` 注入；`artifact_files` 与生成的 stub/shim 镜像边界见 §3.4/§5。
3. M7 入口注意：Linux 过渡仍为共享 `../tarball/artifacts/guest-linux.img`；M7 按角色拆分时须保持 staging 契约与四条装载路径不变、更新所有 config 的 `image`/staging 元数据与场景 precheck、`artifact_files`/`SHA256SUMS`、以及 `doc/user/scenarios.md`。产物目录名在 M8 前仍为 `tarball/artifacts`。
4. 源码注释清理项：`crates/platform-qemu-virt/linker.ld` 中“内嵌 Linux payload”旧语义已改；后续若发现其余旧里程碑/内嵌说明，按语义描述清理，禁止在实现代码/目录/配置/镜像标识中引入 M6–M9 编号。
5. 回归门槛：每次改动至少运行 `make -C murus check`；涉及镜像/装载路径时复跑 `qemu-4vm`、`qemu-4vm-full`、`qemu-4vm-vm-restart`、`qemu-4vm-vm-fault-isolation`、`qemu-4vm-image-reject`、`qemu-4vm-image-reload-reject`、`qemu-4vm-staging-hidden`，并记录实际 QEMU/gdb 版本；CI 结果以 CI 日志为准。
