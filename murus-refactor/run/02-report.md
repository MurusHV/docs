# Murus 2026-12-22 重构 — 批次 2：SMMU 回归复核（完成报告）

- 执行日期：2026-12-26
- 唯一规范真值：`murus-archive/refactor-2026-12-22/开发机重构提示词-2026-12-22.md`
- 本批子提示词：`murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/02-SMMU回归复核.md`
- 批次 0 数值依据：`~/work/Hypervisor/docs/murus-refactor/run/00-plan-and-coordinates.md`
- 批次 1 报告：`~/work/Hypervisor/docs/murus-refactor/run/01-report.md`
- 开工基线（与批次 1 报告一致）：
  - `murus` `develop` `d40ee16d4af6de779a70b0c1938fc8279bd2a01f`（工作树干净）
  - `guests` `develop` `b5bf9e8682610808f0cd26f53f44ea55f798dce8`（工作树干净）
- 交付：`murus` commit `8b2bf1970313028a8141106c66a339baa51968d1` — `refactor: batch2 SMMU regression review`
- 报告文件不在上述仓库（工作区根目录不是 git 仓库）；未创建远端 PR。
- 结论：在 4-VM 重排后的坐标上完成 SMMU 索引/地址/断言复核，补齐五步顺序、哈希/ID 快照、启动偏序、PCIe/virtio 与 guest 数据面断言；SA-003 拒绝语义和 program-then-lock 五步语义未改。两个 SMMU 场景实跑 PASS，`make check` 退出 0。未进入批次 3–7。

---

## 1. 改动文件清单

单 commit `murus` `8b2bf19`，只涉及测试、场景元数据与文档；未改 `crates/`、配置文件、`guests/`、`review/`：

- `tools/test-smmu.py`
  - 新增最小 TOML 子集解析器 `_parse_scenario_config`（本机 Python 3.9.6 无 `tomllib`，只解析本测试所需的 `[table]`、`[[array]]`、标量）。
  - 新增 `_expectations`，从所选场景配置推导 `service` 的 index/入口/UART/pCPU、`far`、流表项数与字节数；不再写死 `vm=1`、`far=0x9050020`、`64`、`4096` 等期望值。
  - 区分 `service` 的 shim 入口（`[Murus] vm1 ... entry=0x60000000`）与 Linux 入口（`[smmu] shim->linux switch ... entry=0x58000000`）。
  - 正常模式新增/强化断言：配置坐标、启动偏序、`[primacy] guest`、流表覆盖、enumerate 通道、`audit ok entries=64 registers=21`、`table_hash`/`state_hash`、`lock ok vm=1`、`pcie_mapped=1`、`smmu_mmio=AccessNone`、`window_ticks=`、`lock probe fault vm1 write=1`、`far=0x9050020`、`state_unchanged=1`、`shim->linux switch`、五步顺序、五个关键标记仅出现一次、原有 PCIe/ECAM/virtio/guest1 数据面断言。
  - audit-reject 模式在保留原有拒绝/禁止项基础上，新增 `ids=1`（ID 快照未变）、`registers=1`（寄存器审计通过）、`table_hash=0`、`state_hash_ok=0` 断言。
- `scenarios.json`
  - 两个 SMMU 场景的 `success` 从“batch 2 finalizes assertions”占位改为实际判据（五步顺序/哈希/ID 快照/PCIe/virtio/guest1 数据面；审计拒绝且不进入 service Linux）。
- `murus-archive/design/architecture-decisions.md`
  - ADR-003 追加“4-VM 基线复核（2026-12-26，重构批次 2）”与“证据命令更新（批次 2）”，记录坐标、断言、EVID-M4-* 保留及新旧命令映射。
  - ADR-010 第 4 项下追加 4-VM 重排复核，确认单一 `boot_group`、启动偏序、`primacy` 自包含且不被 shim 窗口阻塞，B/C 定案仍留 Phase 2。
- `murus-archive/design/aou-assumptions.md`
  - AOU-023 追加 QEMU SMMUv3 子集边界、64 项/21 寄存器/ID 快照与 N/A 保留。
  - AOU-024 追加 PCIe 坐标不变、`host_vm=service`（index 1/pCPU1）、INTx 35..38、DTB/descriptor/UART 坐标、guest DT 无 SMMU 节点。
  - AOU-025 追加旧 `vm2`→新 `vm1`、far、switch 入口、五步顺序与 audit-reject ID 断言。
  - AOU-026 追加 `[adas]`→`[guest1]` 历史称呼对应、新证据命令与 vhost-vsock-pci 限制保留。
- `murus-archive/audits/phase1-audit.md`
  - 里程碑表追加“4-VM 重排 SMMU 复核（重构批次 2，2026-12-26）”行；旧 `test-m4`/`test-m4-sa003` 行保留为历史记录。

## 2. 4-VM 重排后的 SMMU 索引/地址/断言值

从 `murus/crates/platform-qemu-virt/config/qemu-4vm-smmu-pcie.toml` 实测推导：

| 项 | 值 |
|---|---|
| service 槽位 | index 1 / pCPU 1 |
| service RAM / Linux 入口 | `ram_base=0x58000000` / `entry_offset=0` → `0x58000000` |
| Shim 入口 | `ram_base + shim.entry_offset(0x08000000)` = `0x60000000` |
| Shim load/entry offset | `0x08000000` / `0x08000000` |
| service UART / IRQ | `0x0a001000` / 33 |
| service DTB / descriptor | `0x67ffe000` / `0x65000000` |
| SMMU base/size | `0x09050000` / `0x20000` |
| SMMU CR0 fault 地址（far） | `0x9050020` |
| 流表 | `stream_table_base=0x66000000`，`log2size=6` → 64×64 B = 4096 B |
| 审计寄存器 / ID 快照 | 21 个寄存器 / 成功路径不出现 `ids=0` 或 `audit failed`；拒绝路径 `ids=1`、`registers=1` |
| `[pcie]` host_vm | `service`（index 1） |
| 启动偏序 | `primacy(0) → service(1) → guest1(2)`；`service(1) → guest2(3)`；guest1/guest2 之间不断言先后 |
| boot_group | 单一 id 0，成员 `primacy/service/guest1/guest2`，未引入等待就绪或分阶段 |

配置范围复核（只读，未改配置）：

- 含 `[smmu]`/`[pcie]`/`[shim]` 的配置仅 3 份：`qemu-4vm-smmu-pcie.toml`、`qemu-4vm-smmu-audit-reject.toml`、`qemu-4vm-full.toml`。
- `qemu-4vm-full.toml` 与 `qemu-4vm-smmu-pcie.toml`：service VM 块、`[shim]`、`[pcie]`、`[smmu]` 逐字段一致；`[shim]` 到文末的 diff 为空。
- `qemu-4vm-irq.toml` 本批尚不存在（批次 6 创建）；现有非 SMMU 配置均不含上述三段。
- `[shim].vm`、`[smmu].owner_vm`、`[pcie].host_vm` 均为 VM 名，由 `crates/config-tool/src/lib.rs` 的 `find_vm` 在构建期解析为索引；源码/脚本未按数字索引写死。

校验命令与结果：

```text
$ grep -l '^\[smmu\]\|^\[pcie\]\|^\[shim\]' crates/platform-qemu-virt/config/*.toml
crates/platform-qemu-virt/config/qemu-4vm-full.toml
crates/platform-qemu-virt/config/qemu-4vm-smmu-audit-reject.toml
crates/platform-qemu-virt/config/qemu-4vm-smmu-pcie.toml
```

另用 `tools/test-smmu.py` 的 `_parse_scenario_config` 对比：

```text
service block identical (pcie vs full): True
pcie identical (pcie vs full): True
smmu identical (pcie vs full): True
shim identical (pcie vs full): True
```

## 3. 实跑命令、完整日志与关键结果

完整输出保存在：

- `murus/target/batch2-smmu-pcie.out`
- `murus/target/batch2-smmu-audit-reject.out`
- `murus/target/batch2-make-check.out`
- 运行时日志目录：`murus/target/test-qemu-4vm-smmu-pcie-logs/`、`murus/target/test-qemu-4vm-smmu-audit-reject-logs/`

### 3.1 `qemu-4vm-smmu-pcie`（PASS）

```text
$ make test SCENARIO=qemu-4vm-smmu-pcie
...
RESULT: PASS (scenario=qemu-4vm-smmu-pcie)
```

关键行（`target/batch2-smmu-pcie.out` / 运行时 `stdio.log`+`uart.log`）：

```text
[Murus] vm0 name="primacy" entry=0x50000000 uart=0xa000000 pcpu=0
[Murus] vm1 name="service" entry=0x60000000 uart=0xa001000 pcpu=1
[Murus] vm2 name="guest1" entry=0x68000000 uart=0xa002000 pcpu=2
[Murus] vm3 name="guest2" entry=0x78000000 uart=0xa003000 pcpu=3
[Murus] smmu audit coverage: table=4096 bytes registers=21
[smmu] enumerate channels: mmio=checked alias=N/A qemu-single-window secure_el3=N/A qemu-no-el3 power_clock_reset=N/A qemu-virt
[smmu] audit ok entries=64 registers=21 table_hash=0xd891e967f23822f7 state_hash=0x3a59438c1f5f5cf7
[smmu] lock ok vm=1 vttbr_table=0x4f100000 pcie_mapped=1 smmu_mmio=AccessNone window_ticks=326000
[smmu] lock probe fault vm1 write=1 esr=0x939f004f far=0x9050020 state_unchanged=1
[smmu] shim->linux switch vm1 entry=0x58000000 dtb=0x67ffe000
[primacy] guest
[guest1] net test: PASS
[guest1] vsock test: PASS
```

测试断言并实跑通过：

- 五步顺序 `[smmu] audit ok < [smmu] lock ok < [smmu] lock probe fault < [smmu] shim->linux switch < [service] linux booted`。
- 五个关键标记各只出现一次（`exactly_once`，同时覆盖 timer 风暴/重复进入的防回归）。
- 启动日志偏序 `vm0 primacy < vm1 service < vm2 guest1`、`vm1 service < vm3 guest2`。
- `[primacy] guest` 存在，确认 primacy 在 SMMU 场景中运行；`primacy` 配置无 SMMU/PCIe/shim 段，路径不经过 service。
- PCIe host bridge / ECAM `0xc0000000-0xcfffffff` / `00:01.0` virtio-blk `[vda]` / `00:02.0` virtio-net / `00:03.0` virtio-serial 与 guest1 net/vsock PASS 均保留。
- 禁止 `smmuv3`、`arm-smmu`、`[smmu] audit failed`、`[Murus] guest fault`、`[Murus] LOCK FAILED`、`panic`。

### 3.2 `qemu-4vm-smmu-audit-reject`（PASS）

```text
$ make test SCENARIO=qemu-4vm-smmu-audit-reject
...
RESULT: PASS (scenario=qemu-4vm-smmu-audit-reject)
```

关键行：

```text
[smmu] audit failed table=0 table_hash=0 ids=1 registers=1 state_hash_ok=0 table_hash=0x4d70fbe2539e2aff expected_table_hash=0xd891e967f23822f7 state_hash=0xec492b1e7549b5f expected_state_hash=0x3a59438c1f5f5cf7
[smmu] audit failed: refusing to lock; service VM Linux not entered
```

测试断言并实跑通过：

- 审计失败内容包含 `ids=1`（只读 ID 快照未变）、`registers=1`（可编程寄存器审计仍通过）、`table_hash=0`（表哈希不匹配）、`state_hash_ok=0`（状态哈希不匹配）。
- 未出现 `[smmu] audit ok`、`[smmu] lock ok`、`[smmu] lock probe fault`、`[smmu] shim->linux switch`、`[service] linux booted`；即拒绝锁定且 service Linux 未进入。
- 原有越权流表项（`inject_unauthorized=true`）注入路径与拒绝语义未改。

### 3.3 主机门禁（退出 0）

```text
$ make check
...
EXIT=0
```

覆盖结果：

- `cargo fmt --all -- --check`：通过。
- `cargo clippy`（hv-core / platform-qemu-virt / guest-stub / smmu-shim，`-D warnings`；以及 hv-core/config all-targets）：通过。
- host 单元/集成测试：`55 passed`、`25 passed`、`9 passed（1 ignored）`、`3 passed` 等；无失败。
- `cargo test --doc --workspace`：通过。
- `python3 tools/check-docs-commands.py`：通过（无输出）。
- `python3 tools/traceability.py --check`：`89 requirements, 25 doctests, 64 waivers, 0 uncovered`。
- `python3 tools/check-platform-boundary.py`：通过（无输出）。
- `tools/fp-audit.sh`：`OK scanned 35 file(s), no FP/SIMD/SVE instructions found.`
- `python3 tools/unsafe_check.py`：`OK: 287 unsafe sites match the inventory exactly`。
- `cargo deny check`：首次因 `~/.cargo/advisory-dbs/db.lock` 只读路径告警，Makefile 离线回退路径随后输出 `advisories ok, bans ok, licenses ok, sources ok`；门禁总退出 0。
- `cargo-geiger`：`murus-guest-stub` 0/0 unsafe。
- `SKIP REUSE lint: reuse not installed`（本机未安装，非本批改动导致）。

## 4. 五步语义与 SA-003 未弱化声明

本批 commit 未修改 `crates/`（含 SMMU/启动/配置解析）和任何配置文件，也未修改 `guests/`。五步顺序（映射 → 配置 → 审计 → 枚举 → 锁定）以及 shim→Linux 切换的实现保持原样；审计比较、锁定后写探针、stage-2 映射规则保持原样。测试只做了以下变化：期望值由场景配置推导、补齐既有语义的断言、增加顺序/唯一性/ID 快照断言；没有删除或放宽既有断言，没有改变 SA-003 的注入方式与拒绝条件。

## 5. 证据同步

- 追溯 ID 全部保留：`EVID-M4-SMMU-WINDOW`、`EVID-M4-SA003-1`、`EVID-M4-SA003-3`、`EVID-M4-S2-STE`、`EVID-M4-PCIE`、`EVID-M4-HOST-DATA`。
- 执行命令统一记录为 `make test SCENARIO=qemu-4vm-smmu-pcie`、`make test SCENARIO=qemu-4vm-smmu-audit-reject`；旧 `tools/test-m4.py normal|sa003`、`make test-m4` 保留为历史记录。
- 文档同步位置：ADR-003（含 EVID 命令更新）、ADR-010 第 4 项、AOU-023..026、`murus-archive/audits/phase1-audit.md` 里程碑表。
- `scenarios.json` 中两个场景的成功判据已从批次 1 的占位文本改为批次 2 实际判据。

## 6. 未复跑项与偏差

### 6.1 未复跑项

- 非 SMMU 场景（`qemu-4vm`、`qemu-4vm-virtio`、`qemu-4vm-ipc` 等）本轮未重新运行：本批未改其配置/脚本，已通过配置静态核对确认它们不含 `[smmu]`/`[pcie]`/`[shim]`，不会意外启用 SMMU；运行时回归属于后续批次或负责人要求的额外验证。
- `qemu-4vm-full` 未实跑：按子提示词，本批只确认其 SMMU/PCIe 坐标与两阶段语义配置与 SMMU 场景一致，组合验收归批次 5。
- `qemu-4vm-irq` 尚不存在（批次 6 创建），无法对其做配置核对；现有非 SMMU 配置已核对。
- 真板 SMMU 行为未验证：QEMU 无 EL3、单 MMIO 窗、无 power/clock/reset；AOU-023 已保留 Phase 2 真板重枚举要求。

### 6.2 偏差/实现说明

- 本机 Python 为 3.9.6，标准库没有 `tomllib`；`tools/test-smmu.py` 采用最小 TOML 子集解析器读取场景配置，未引入第三方依赖。两份 SMMU 配置的推导结果与批次 0/1 坐标一致。
- `[Murus] vm1 ... entry=` 打印的是 shim 入口（`0x60000000`），不是 Linux 入口；测试已明确区分并分别断言，未改变启动实现。
- `make check` 中 `cargo deny` 的 advisory DB 只读锁告警来自本机 `~/.cargo/advisory-dbs` 权限/锁状态，Makefile 离线回退后通过；`reuse` 未安装故 SKIP。二者均非本批代码改动引入，也未影响退出码。
- 批次 0 计划文本中 `adas→service、service→guest1` 一条已由负责人确认（2026-12-26）：其表述是**按新槽位承接旧位置**的顺序调整，不是身份改名；身份迁移以唯一规范真值总纲 `adas→guest1、service 保留` 为准。维度不同、无实质冲突，本项已澄清关闭；批次 2 的执行结果不变。

## 7. 下一批入口条件

- `murus` 当前 HEAD：`8b2bf1970313028a8141106c66a339baa51968d1`，工作树干净；`guests` 保持 `b5bf9e8682610808f0cd26f53f44ea55f798dce8`，工作树干净。
- 批次 2 验收项：`qemu-4vm-smmu-pcie` PASS、`qemu-4vm-smmu-audit-reject` PASS、`make check` 退出 0、证据文档已同步。
- 批次 3（统一 IPC 多端点）可以在该基线上开始；批次 2 未改动 IPC 相关配置/脚本，未进入批次 3 范围。
