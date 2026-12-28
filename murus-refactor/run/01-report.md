# Murus 2026-12-22 重构 — 批次 1：基础层与 4-VM 重排（完成报告）

- 执行日期：2026-12-26
- 唯一规范真值：`murus-archive/refactor-2026-12-22/开发机重构提示词-2026-12-22.md`
- 本批子提示词：`murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/01-基础层与4VM重排.md`
- 数值施工依据：`~/work/Hypervisor/docs/murus-refactor/run/00-plan-and-coordinates.md`
- 基线：`murus` `develop` `c3cf9f0`、`guests` `develop` `ea13e22`（与批次 0 记录一致；实际 HEAD 以新提交为准）
- 交付 commit：
  - `murus` `d40ee16d4af6de779a70b0c1938fc8279bd2a01f` — `refactor: batch1 base layer and 4-VM layout`
  - `guests` `b5bf9e8682610808f0cd26f53f44ea55f798dce8` — `refactor(batch1): use generic guest labels and rebuild artifacts`
- 报告文件不属于上述仓库（工作区根目录不是 git 仓库）；未创建远端 PR。
- 结论：批次 1 范围内的元数据、入口、配置/脚本/VM 改名、4-VM 重排、坐标重算、`qemu-4vm-full` 配置与骨架、guest 通用标签及工件重建均已完成。未进入批次 2–7。

---

## 1. 改动文件清单

### `murus`（commit `d40ee16`）

**入口与元数据**
- `scenarios.json`（新增，16 个场景的单一真值）
- `tools/scenario.py`（新增：`help`/`validate`/`plan`/`precheck`/`config`/`run`/`test`/`debug`）
- `tools/check-docs-commands.py`（新增：校验 README 命令与场景元数据一致）
- `Makefile`（改为 `help/build/run/test/check/debug/clean`；`test` 无 `SCENARIO` 只跑 host 检查；`build` 支持 `SCENARIO`）
- `README.md`、`CONTRIBUTING.md`（当前入口与通用命名同步）

**配置（旧文件全部删除，不保留副本）**
- 删除：`default.toml`、`m3.toml`、`m3-sa004.toml`、`m3-console.toml`、`m4.toml`、`m4-sa003.toml`、`m5.toml`、`m5-measure.toml`、`ipc.toml`、`ipc-linux.toml`
- 新增：`qemu-4vm.toml`、`qemu-4vm-virtio.toml`、`qemu-4vm-service-fault-isolation.toml`、`qemu-4vm-console.toml`、`qemu-4vm-single-uart.toml`、`qemu-4vm-smmu-pcie.toml`、`qemu-4vm-smmu-audit-reject.toml`、`qemu-4vm-ipc.toml`、`qemu-4vm-tdm.toml`、`qemu-4vm-tdm-budget.toml`、`qemu-4vm-full.toml`
- `crates/platform-qemu-virt/build.rs`（默认配置改为 `config/qemu-4vm.toml`，支持 `MURUS_CONFIG` 路径）
- `crates/platform-qemu-virt/src/gic.rs`（4-VM 注释/标识同步）

**脚本（旧文件删除，不保留别名）**
- 删除：`tools/test-m3.py`、`tools/test-m4.py`、`tools/test-m5.py`、`tools/test-linux-ipc.py`、`tools/inject-stage2-fault.sh`、`tools/inject-el2-nested.sh`
- 新增：`tools/testlib.py`、`tools/scenario.py`、`tools/test-smoke.py`、`tools/test-stage2-fault.py`、`tools/test-nested-el2-fault.py`、`tools/test-virtio.py`、`tools/test-service-fault-isolation.py`、`tools/test-smmu.py`、`tools/test-tdm.py`、`tools/test-console.py`（重写为通用标签/语义名）、`tools/test-ipc.py`（合并入口）、`tools/test-single-uart.py`、`tools/test-full.py`（批次 1 骨架）
- `tools/ram_mib.sh`、`crates/guest-stub/src/entry.s`（旧脚本引用改为新入口）

**校验器与测试**
- `crates/config-tool/src/lib.rs`、`crates/config-tool/src/main.rs`（4-VM 夹具/通用名称；`validate` 增加 `--shim`，便于无构建现场验证配置）
- `crates/hv-core/src/config.rs`（核心单测中的旧业务 VM 名改为通用名，保留不同 VM 数量的非法/边界用例）
- `crates/config-tool/tests/negative_fixtures.rs` 与 `tests/fixtures/*.toml`（通用名；新增 `valid_four_vm.toml`，合法基准对齐 4-VM）

### `guests`（commit `b5bf9e8`）

- `rootfs/init`：移除 `[adas]` 等硬编码业务标签；按 `murus.role=service` 与通用 guest 角色驱动；日志统一为 `linux booted`，由 EL2 添加配置 VM 名称前缀；测试钩子改名为 `run_guest_tests`。
- `scripts/verify-artifacts.py`：校验通用标签与 `run_guest_tests`，不再依赖业务角色文本。
- `README.md`：当前说明同步为通用角色/新标签与 `make test SCENARIO=qemu-4vm-ipc`。
- `artifacts.lock`：执行 `guests/scripts/build-all.sh` 重建后的实际工件摘要。

---

## 2. 旧 → 新命名映射

### 2.1 配置、场景与 `[hypervisor] name`

| 旧文件/目标 | 新配置/场景 | `[hypervisor] name` | 载荷/关键特性 |
|---|---|---|---|
| `default.toml` / `make run` | `qemu-4vm.toml` / `make run SCENARIO=qemu-4vm` | `default` | 4 VM 全 stub；guest2 1 vCPU；无 TDM/IPC/SMMU |
| `m3.toml` / `test-m3` | `qemu-4vm-virtio.toml` / `qemu-4vm-virtio` | `m3` | primacy stub + service/guest1/guest2 Linux；guest1 3×virtio；guest2 2 vCPU@TDM |
| `m3-sa004.toml` / `test-m3-sa004` | `qemu-4vm-service-fault-isolation.toml` / `qemu-4vm-service-fault-isolation` | `m3-sa004` | 同上 + `sa004_test=true` |
| `m3-console.toml` / `test-console` | `qemu-4vm-console.toml` / `qemu-4vm-console` | `m3-console` | 同上 + `console_escape=1`、`console_shell=true` |
| `m4.toml` / `test-m4` | `qemu-4vm-smmu-pcie.toml` / `qemu-4vm-smmu-pcie` | `m4` | 4 VM；service index1 两阶段 SMMU/PCIe |
| `m4-sa003.toml` / `test-m4-sa003` | `qemu-4vm-smmu-audit-reject.toml` / `qemu-4vm-smmu-audit-reject` | `m4-sa003` | 同上 + `inject_unauthorized=true` |
| `m5.toml` / `test-m5` | `qemu-4vm-tdm.toml` / `qemu-4vm-tdm`（及 `-tdm-smp`/`-tdm-deterministic`） | `m5` | 4 VM；guest2 2 vCPU@TDM；guest1 virtio |
| `m5-measure.toml` / `test-tdm-budget` | `qemu-4vm-tdm-budget.toml` / `qemu-4vm-tdm-budget` | `m5` | 同上 + `tdm_measure=true` |
| `ipc.toml` + `ipc-linux.toml` / `test-ipc` + `test-ipc-linux` | `qemu-4vm-ipc.toml` / `qemu-4vm-ipc` | `ipc-test`（合并新名） | primacy stub + service/guest1/guest2 Linux；6 通道；`ipc_test=true`；service 不参与端点 |
| —（新增） | `qemu-4vm-single-uart.toml` / `qemu-4vm-single-uart` | `qemu-4vm-single-uart` | 4-VM 基线；单 UART 语义由批次 4 落地 |
| —（新增） | `qemu-4vm-full.toml` / `qemu-4vm-full` | `qemu-4vm-full` | stub+3 Linux、TDM、6 路 IPC、virtio、SMMU/PCIe、console；test-only 开关均 false；组合验收批次 5 |

`default.toml` 等被复用配置保留原 `[hypervisor] name`（批次 0 §2.4），新配置使用语义新名。

### 2.2 VM 命名与槽位

按总纲 §2.1 的迁移语义：旧 `instrument → primacy`、旧 `adas → guest1`、旧 `service` 保留为 `service`、旧 `android → guest2`（旧 `ipc-tx/ipc-rx` 迁入新的 IPC 场景）。目标槽位统一为：

`0 primacy(pCPU0) / 1 service(pCPU1) / 2 guest1(pCPU2) / 3 guest2(pCPU3)`

> 批次 0 §2.1 的 `adas→service、service→guest1` 一条已由负责人确认：它是**按新槽位承接旧位置**的顺序调整说明，不是身份改名；身份迁移以总纲 §2.1 为准（`adas→guest1`、`service` 保留）。本批按总纲执行：`adas→guest1`、`service` 保留；所有坐标/功能与批次 0 §4 的数值一致。二者无实质冲突，本项已澄清关闭。

### 2.3 旧 Make 目标 → 新入口

| 旧目标/别名 | 新入口 |
|---|---|
| `console` | `make run SCENARIO=qemu-4vm-console` |
| `test-console` | `make test SCENARIO=qemu-4vm-console` |
| `test-m3` | `make test SCENARIO=qemu-4vm-virtio` |
| `test-m3-sa004` | `make test SCENARIO=qemu-4vm-service-fault-isolation` |
| `test-m4` | `make test SCENARIO=qemu-4vm-smmu-pcie` |
| `test-m4-sa003` | `make test SCENARIO=qemu-4vm-smmu-audit-reject` |
| `test-m5`、`test-4vm-smp`、`test-tdm-budget`、`test-4vm-deterministic` | `make test SCENARIO=qemu-4vm-tdm` / `-tdm-smp` / `-tdm-budget` / `-tdm-deterministic` |
| `test-ipc`、`test-ipc-linux` | `make test SCENARIO=qemu-4vm-ipc` |
| `test-run` | `make test SCENARIO=qemu-4vm-smoke` |
| `test-inject` | `make test SCENARIO=qemu-4vm-stage2-fault` |
| `test-inject-nested` | `make test SCENARIO=qemu-4vm-nested-el2-fault` |
| `test-smoke`、`test-stage2-fault`、`test-nested-el2-fault`、`test-linux-virtio`、`test-service-fault-isolation`、`test-smmu-pcie`、`test-smmu-audit-reject`、`test-4vm`、`test-list` | 删除，不保留别名；由场景名/元数据替代 |

脚本改名：`test-m3.py → test-virtio.py`/`test-service-fault-isolation.py`；`test-m4.py → test-smmu.py`；`test-m5.py → test-tdm.py`；`test-ipc.py`+`test-linux-ipc.py` 合并为 `test-ipc.py`；`inject-*.sh → test-stage2-fault.py`/`test-nested-el2-fault.py`；`test-run → test-smoke.py`；新增 `test-single-uart.py`、`test-full.py`、`testlib.py`。

### 2.4 场景元数据单一真值

- 机器可读真值：`murus/scenarios.json`。字段包含场景名、说明、配置、脚本、脚本参数、是否需要 guest 工件、是否需要 gdb、QEMU 参数/版本、console 模式、escape、超时、成功判据、CI job、完成批次、默认标记。
- `make help`、`tools/scenario.py`、README 命令检查均读取同一文件；`tools/check-docs-commands.py` 验证文档中的 `make` 命令和场景存在性。
- `make test` 无 `SCENARIO` 只跑 host 检查；`make run` 默认显式落到 `qemu-4vm`。

---

## 3. 坐标重算表

统一基线（与批次 0 §4 一致，且实际配置解析通过）：

| 项 | 值 |
|---|---|
| VM 槽位/名称 | 0 `primacy`@pCPU0，1 `service`@pCPU1，2 `guest1`@pCPU2，3 `guest2`@pCPU3 |
| RAM 分区 | primacy `0x50000000/0x08000000`；service `0x58000000/0x10000000`；guest1 `0x68000000/0x10000000`；guest2 `0x78000000/0x40000000` |
| UART base/IRQ | primacy `0x0a000000/32`；service `0x0a001000/33`；guest1 `0x0a002000/34`；guest2 `0x0a003000/39` |
| DTB（Linux） | primacy `0x57ffe000`；service `0x67ffe000`；guest1 `0x77ffe000`；guest2 `0xB7ffe000` |
| guest2 TDM（Linux 场景） | 2 vCPU，period `2000us`，两个 slot 各 budget `1000us` |
| virtio queue（guest1） | `0x68f00000` / `0x68f10000` / `0x68f20000`（各 64 KiB） |
| virtio reg/IRQ | `0x0b000000/48`、`0x0b001000/49`、`0x0b002000/50` |
| IPC 6 通道 | base `0xB9000000 + i*0x2000`；IRQ `52..57`；端点映射 primacy↔guest1、primacy↔guest2、guest1↔guest2 各双向 |
| SMMU/PCIe（service） | SMMU `0x09050000/0x20000`；stream table `0x66000000`；shim load/entry `0x60000000`；descriptor `0x65000000`；PCIe INTx `35..38→service` |

关键旧 → 新变化：

| 项 | 旧 | 新 |
|---|---|---|
| service 槽位/pCPU | index2/pCPU2 | index1/pCPU1 |
| service RAM | `0x61000000/0x10000000`（旧 m4） | `0x58000000/0x10000000` |
| service descriptor | `0x6e000000` | `0x65000000` |
| SMMU stream table | `0x6f000000` | `0x66000000` |
| shim 地址 | `0x69000000` | `0x60000000` |
| service DTB | `0x70ffe000` | `0x67ffe000` |
| guest2 UART IRQ | 35 | 39（35..38 留给 PCIe INTx） |
| virtio queue | 旧 adas 分区 `0x51f...` | guest1 分区 `0x68f...` |
| IPC | 单通道 `0x54000000/51` 或 `0x78000000/51` | 6 通道 `0xB9000000..0xB900A000`，IRQ 52..57 |
| full 配置 SMMU/PCIe | — | 使用 service index1 的新 SMMU 坐标；`sa004_test/inject_unauthorized/tdm_measure=false` |

配置解析器仍按 VM **名**解析 owner/from/to，不把数字索引写死在源码；核心/校验器未硬编码 VM 数=4 或四个固定名称。所有 11 个 `qemu-4vm*.toml` 已用生成的 `murus-config` 校验器逐一解析（见 §5）。

---

## 4. 验收命令与真实结果

### 4.1 静态与构建门禁

| 命令 | 结果 |
|---|---|
| `make check` | **PASS（exit 0）**：host 单测/文档测试通过；`docs commands: PASS (7 top-level actions, 16 scenarios)`；`traceability: 89 requirements, 25 doctests, 64 waivers, 0 uncovered`；`platform boundary: PASS`；`fp-audit: OK scanned 35 files, no FP/SIMD/SVE`；`unsafe_check: OK 287 unsafe sites match inventory`；`cargo deny` 最终 `advisories ok, bans ok, licenses ok, sources ok`；geiger `murus-guest-stub 0/0`；`SKIP REUSE lint: reuse not installed` |
| `make test`（无 SCENARIO） | **PASS（exit 0）**；仅 host 单测/检查，未启动 QEMU |
| 逐配置校验：`target/debug/murus-config validate <cfg> --stub <guest-stub.bin> --shim <smmu-shim.bin>` | 11/11 `OK ... vms=4`（见下表） |
| `make build SCENARIO=qemu-4vm-full` | **PASS**，release 交叉编译成功（13.96s） |
| `make help` | 16 个场景，场景表来自 `scenarios.json`，未启动 QEMU |
| `python3 guests/scripts/verify-artifacts.py` | `artifacts.lock and SHA256SUMS match the artifacts`，全部 artifact 校验 OK |

配置校验摘要：

| 配置 | 校验结果 |
|---|---|
| `qemu-4vm.toml` | `OK hash=0x212ac1e4013399ce vms=4` |
| `qemu-4vm-console.toml` | `OK hash=0x0de042b30de03324 vms=4` |
| `qemu-4vm-ipc.toml` | `OK hash=0x3100388ece2dd6fb vms=4` |
| `qemu-4vm-service-fault-isolation.toml` | `OK hash=0x1b86fc621f269dfd vms=4` |
| `qemu-4vm-single-uart.toml` | `OK hash=0x6c15fa25b69c182b vms=4` |
| `qemu-4vm-smmu-audit-reject.toml` | `OK hash=0xdece84b59ed5d40f vms=4` |
| `qemu-4vm-smmu-pcie.toml` | `OK hash=0x51cb90878642545c vms=4` |
| `qemu-4vm-tdm-budget.toml` | `OK hash=0xfec350e01d476a18 vms=4` |
| `qemu-4vm-tdm.toml` | `OK hash=0xa033d8e26b784f72 vms=4` |
| `qemu-4vm-virtio.toml` | `OK hash=0x49fe72d6f42fecec vms=4` |
| `qemu-4vm-full.toml` | `OK hash=0xf3f0b5a70c1f0504 vms=4` |

### 4.2 逐场景实跑

| 场景 | 命令 | 真实结果 |
|---|---|---|
| `qemu-4vm` | `make run SCENARIO=qemu-4vm`（检查 Plan/日志；交互不自动断言） | **Plan/日志正常**：4 个 stub VM、配置 `qemu-4vm.toml`、config/build/exec 计划正确；未把它记为自动化测试 PASS |
| `qemu-4vm-smoke` | `make test SCENARIO=qemu-4vm-smoke` | **PASS** |
| `qemu-4vm-stage2-fault` | `make test SCENARIO=qemu-4vm-stage2-fault` | **PASS**（exit 4/`TEST FAIL`/fault 判据；gdb 可用） |
| `qemu-4vm-nested-el2-fault` | `make test SCENARIO=qemu-4vm-nested-el2-fault` | **PASS**（exit 5/`TEST FAIL`/nested fault 判据） |
| `qemu-4vm-virtio` | `make test SCENARIO=qemu-4vm-virtio` | **PASS** |
| `qemu-4vm-service-fault-isolation` | `make test SCENARIO=qemu-4vm-service-fault-isolation` | **PASS** |
| `qemu-4vm-console` | `make test SCENARIO=qemu-4vm-console` | **PASS** |
| `qemu-4vm-single-uart` | `make test SCENARIO=qemu-4vm-single-uart` | **PASS** |
| `qemu-4vm-tdm` | `make test SCENARIO=qemu-4vm-tdm` | **PASS** |
| `qemu-4vm-tdm-smp` | `make test SCENARIO=qemu-4vm-tdm-smp` | **PASS** |
| `qemu-4vm-tdm-budget` | `make test SCENARIO=qemu-4vm-tdm-budget` | **PASS** |
| `qemu-4vm-tdm-deterministic` | `make test SCENARIO=qemu-4vm-tdm-deterministic` | **PASS** |
| `qemu-4vm-smmu-pcie` | `make test SCENARIO=qemu-4vm-smmu-pcie` | **PASS** |
| `qemu-4vm-smmu-audit-reject` | `make test SCENARIO=qemu-4vm-smmu-audit-reject` | **PASS**（audit failed/拒绝锁定/不进入 service Linux） |
| `qemu-4vm-ipc` | `make test SCENARIO=qemu-4vm-ipc` | **FAIL — 批次 3 待完成**：service 在 `qemu-4vm-ipc.toml` 中无 IPC 端点，但通用 `/init` 对全部 `ipc_test` 的 Linux guest 运行 `murus-ipc-test`，日志 `[service] [ipc-linux] FAIL (no /dev/murus-ipcN)`；脚本按预期在 `FAIL` 标记处失败。未在批次 1 越范围修改 IPC 语义。 |
| `qemu-4vm-full` | `make test SCENARIO=qemu-4vm-full` | **exit 2（NOT ACCEPTED）** — 批次 1 骨架明确要求组合验收留批次 5；`test-full.py` 输出 `batch 1 skeleton only; combined acceptance is batch 5`。构建与配置已通过。 |

超时/未复跑项：本机 16 个场景均已实际执行（`qemu-4vm` 为交互 Plan 检查，SMOKE 另测）。未执行：GitHub CI（本机无远端运行环境）、批次 2–7 的最终断言。批次 1 的 SMMU 场景已按现配置实跑 PASS，但 SMMU 最终断言验收仍按 `complete_batch: 2` 留批次 2；IPC 完整验收按 `complete_batch: 3` 留批次 3；console 完整语义按 `complete_batch: 4` 留批次 4；full 组合按 `complete_batch: 5` 留批次 5。

### 4.3 反例自检

| 反例 | 命令 | 结果 |
|---|---|---|
| 旧目标不应存在 | `make test-m3` | exit 2，`No rule to make target 'test-m3'`，无隐式别名/回退 |
| 未知场景不应静默回退 | `make test SCENARIO=no-such-scenario` | exit 2，`unknown scenario 'no-such-scenario'; run make help` |
| `make test` 不应启 QEMU | `make test` | exit 0，仅 host 单测/doctest/静态检查，无 QEMU |
| 默认配置不应误走旧配置 | `make run SCENARIO=qemu-4vm` / `build.rs` | 默认路径 `config/qemu-4vm.toml`；Plan 显示 4-VM 4×stub |
| full 的 test-only 开关 | 检查 `qemu-4vm-full.toml` | `sa004_test=false`、`inject_unauthorized=false`、`tdm_measure=false`；`ipc_test=true` 仅作 guest 载荷激活 |
| 旧业务名残留 | `grep -rnE 'instrument|adas|android|m3\.toml|m4\.toml|m5\.toml'`（排除历史文档/CHANGELOG/目标产物） | 可运行代码/配置/脚本/当前 README 无旧 VM 业务名；历史文档、`.github/workflows/ci.yml`、当前架构规范文档中的旧名仍按批次 5 收口（见 §5） |
| 核心 VM 数/名称硬编码 | 检查 `hv-core`/校验器/启动代码 | 仅测试夹具使用具体名称；核心/校验器按配置解析，不硬编码 4 或固定 VM 名 |

---

## 5. `guests` 工件重建与校验

- 修改 `guests/rootfs/init` 等后执行：`guests/scripts/build-all.sh`
- 重建位置：`../tarball/m3/`；`guests/artifacts.lock` 已更新。
- 校验命令：
  - `python3 guests/scripts/verify-artifacts.py` → `artifacts.lock and SHA256SUMS match the artifacts`，各产物与 Magic/ELF/ext2/wrapper 检查全部 OK。
  - `cd tarball/m3 && shasum -a 256 -c SHA256SUMS` → 8/8 `OK`。

实际产物与 SHA-256：

| 文件 | 大小 | SHA-256 |
|---|---:|---|
| `Image` | 12,054,536 | `91474baccd7e6e6354e2287f90ea38a2aee6330b3470804536403cced0fbdea4` |
| `guest-linux.img` | 12,054,600 | `08ab97868020d1fd358508120c5ec83a5b263054f1071cb93a2746581fac9ae5` |
| `initramfs.cpio.gz` | 3,885,564 | `c149b21a451ed6b3b262d845abe364f26626be3d9161d6689c81134027d10de4` |
| `busybox` | 2,041,128 | `67fe561cd2520012b306505e20971b9e35b2bef89cf581ee82de004c2726d75e` |
| `murus-service` | 599,464 | `ff1ec9287ad6ef517a9a74fbe9eb4e6f7917a55fe6f946fdc00518aff10848b0` |
| `vsock-test` | 533,048 | `9bd06543cc37b46e3aa79fdc91723079267a6b8c66723f4233fcd77f5e538aab` |
| `murus-ipc-test` | 533,048 | `13f230675eca77344ac11ed374a4c37a3b29f857f7273c207d572f2e19e59378` |
| `rootfs.ext2` | 3,932,160 | `a545924eee5ab524f0b686768c30d602b8e939ce7990febb6e67bf65027c0f0c` |

---

## 6. 偏差、范围边界与需确认事项

1. **名称迁移方向（已澄清，已关闭）**：总纲 §2.1 的身份迁移为 `adas→guest1、service 保留`；批次 0 §2.1 的 `adas→service、service→guest1` 是按新槽位承接旧位置的顺序调整说明。两者维度不同、无实质冲突；本批按总纲及批次 0 的数值坐标/功能归属（service=index1、SMMU owner；guest1=旧 adas 的 virtio/guest 角色）执行。
2. **`qemu-4vm-ipc` 当前失败**：这是批次 3 的完整 IPC 验收项（`complete_batch: 3`）；批次 1 仅完成配置/场景入口合并，未改 HVC#4/多端点/guest 测试程序。service 当前在配置中无端点，通用 `ipc_test` 却会对它跑测试；请确认由批次 3 统一按端点/角色收敛 `init` 行为（或明确“service 不运行 IPC 测试”的实现归属）。
3. **`qemu-4vm-full`**：按子提示词只建配置与骨架；`make test` 返回 2 是预期占位，不能当作通过。
4. **CI/当前架构文档**：`.github/workflows/ci.yml`、`murus-archive/design/architecture-*.md`、`murus-archive/design/aou-assumptions.md`、`murus-archive/design/phase2-preflight.md` 等仍含旧目标/旧业务角色名，属于批次 5 的 CI/文档收口；历史交接文档、CHANGELOG 迁移映射按白名单保留。本批未越范围修改。
5. **`qemu-4vm-single-uart.toml`**：批次 1 已建立独立配置并纳入元数据；`single_uart` 字段/单 UART 完整语义按批次 4/5 落地。
6. **工件摘要**：本地完整重建使 `guests/artifacts.lock` 记录的大小/哈希较基线变化（含 `busybox`、`murus-service`、`vsock-test` 等）；`guests` 工件已重建并校验通过。批次 5 仍按计划处理 `artifacts.lock`/`SHA256SUMS` 的遗留收口。
7. **`make check` 环境适配**：本机 `cargo deny` 因 advisory DB 只读锁失败时，Makefile 回退到复制数据库并 `--offline` 检查；本机未安装 `reuse`，按现有约定 `SKIP REUSE lint`，不是伪称通过。
8. **未改范围**：未进入批次 2（SMMU 断言最终验收）、批次 3（统一 IPC 语义/多端点）、批次 4（console 完整语义）、批次 5（CI/文档/组合验收）、批次 6（IRQ）、批次 7（故障恢复）。

---

## 7. 下一批入口条件

- 批次 1 两个 commit 作为后续基线；`murus` 工作树与 `guests` 工作树干净，可直接在 `d40ee16`/`b5bf9e8` 之上开始批次 2。
- 场景真值固定为 `murus/scenarios.json`；后续批次新增场景/脚本/CI 引用必须走该元数据或由批次 5 统一改造，不得在各处另建清单。
- 11 个 `qemu-4vm*.toml` 已通过校验器解析；批次 2 更新 SMMU 断言/硬编码时，仍必须以 `qemu-4vm-smmu-pcie.toml`/`qemu-4vm-smmu-audit-reject.toml` 的实际配置坐标为准（service index1、shim `0x60000000`、descriptor `0x65000000`、DTB `0x67ffe000`、INTx 35..38）。
- 批次 2 开始前确认上述名称迁移方向与 `qemu-4vm-ipc` 失败归属（批次 3）无异议；批次 2 不得把 `qemu-4vm-ipc` 失败或 full 骨架 exit 2 误记为通过。
- 批次 2 的入口验收应重跑本报告的 `make check`、`qemu-4vm-smmu-pcie`、`qemu-4vm-smmu-audit-reject`；若改动配置/脚本，重新验证 `make help`、配置解析与相关场景，并更新本报告之外的新批次报告。
- `guests` 侧跨批次约定：本批已重建并校验 `tarball/m3`；若后续批次再改 `guests`，必须重新执行 `guests/scripts/build-all.sh` 并记录 `SHA256SUMS` 校验，不得只改源码不重建。
