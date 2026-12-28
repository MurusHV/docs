# Murus 2026-12-22 重构 — 批次 3：统一 IPC 多端点（完成报告）

- 执行日期：2026-12-26
- 唯一规范真值：`murus-archive/refactor-2026-12-22/开发机重构提示词-2026-12-22.md`
- 本批子提示词：`murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/03-统一IPC多端点.md`
- 批次 0 数值依据：`~/work/Hypervisor/docs/murus-refactor/run/00-plan-and-coordinates.md`
- 批次 1 报告：`~/work/Hypervisor/docs/murus-refactor/run/01-report.md`
- 开工基线（与当前仓库一致，工作树干净）：
  - `murus` `develop` `8b2bf1970313028a8141106c66a339baa51968d1`（批次 2 已落地的 SMMU 回归复核 commit；因此不是批次 1 报告中的 `d40ee16`，已用 `02-report.md` 复核确认）
  - `guests` `develop` `b5bf9e8682610808f0cd26f53f44ea55f798dce8`（批次 1 commit）
- 交付：
  - `murus` main commit `efd4683cc76a61e930e989edf56feffeb9604c85` — `refactor(batch3): unify static IPC multi-endpoint support`（不含 SGI）
  - `murus` 独立偏差 commit `639d5ae4809e2be349cddfa8a7b482325a6ca58c` — `fix(batch3): add minimal same-VM SGI delivery for SMP guests`（按确认 1A 单独拆出，供批次 6 审查/替换）
  - `guests` commit `4a9b739e0f2c80777bf54f009e0c5dfc009934d0` — `refactor(batch3): discover all IPC endpoints in guest test`
- 报告文件不在上述仓库（工作区根目录不是 git 仓库）；未创建远端 PR。
- 结论：4-VM `qemu-4vm-ipc` 统一 IPC 场景实跑 PASS（`make test SCENARIO=qemu-4vm-ipc`），6 条静态单向通道逐条成对成功、`service` 只启动存活不跑 IPC、`guest2` 保持 2 vCPU@pCPU3 TDM；IPC/多端点 host 单测 PASS，`make check` 退出 0。未进入批次 4。

---

## 1. 改动文件清单

`murus`（main commit `efd4683` + SGI 独立 commit `639d5ae`，仅本批相关）：

- `crates/hv-core/src/ipc.rs`
  - 新增 descriptor 端点表 ABI：`IPC_ENDPOINT_COUNT_OFFSET=0x100`、`IPC_ENDPOINT_TABLE_OFFSET=0x108`、`IPC_ENDPOINT_BYTES=24`、`IPC_ENDPOINT_CAPACITY=MAX_IPC_CHANNELS`、`IPC_DESCRIPTOR_BYTES=0x1C8`；`IpcEndpoint{ring_base, channel_and_role, irq}`；`endpoint_table()`、`first_endpoint_fields()`。
  - 新增 host 单测：`descriptor_layout_keeps_legacy_fields_and_fits_page`、`endpoint_table_empty_vm_uses_fallback_fields`、`endpoint_table_encodes_single_sender_and_receiver`、`endpoint_table_encodes_multiple_endpoints_in_channel_order`、`endpoint_table_handles_maximum_channel_count`。
  - **未改** `IPC_RING_BYTES`/偏移/`IPC_TOTAL_BYTES`/`IPC_MAP_BYTES`/`MAX_IPC_CHANNELS=8`/`IPC_DOORBELL_HVC=4`。
- `crates/hv-core/src/boot.rs`
  - `write_ipc_endpoint_table()`（约 510 行）：在冷启动、PSCI `CPU_ON` 重新拉起、`reset_vm` 三条路径写入端点表。
  - `ipc_descriptor_fields()` 改为首端点 legacy 字段（无端点回退 `partition.ipc_addr()`/0/0）。
  - `enter_guest_raw()` 恢复 vGIC 状态、注入 SGI 与 vTimer（SGI 调用在独立 commit `639d5ae`）。
  - 以最小实现补充 `ICC_SGI1R_EL1`/`ICC_ASGI1R_EL1`/`ICC_SGI0R_EL1` 的 guest SGI 投递（见 §4.2/§7 偏差；**独立 commit `639d5ae`**，main commit `efd4683` 不含该部分）。
  - `hv_irq_handler()` 增加 FP/SIMD helper 在途保护；`switch_next()` 保存/恢复 per-vCPU vGIC（VMCR + LR0..3）。
  - **`HVC #4` 分支（`boot.rs:2261`）语义未改**：只校验 sender、`vm_is_halted` 返回 `IPC_ERR_NOT_READY`、否则 `set_pending`，不解析 payload。
- `crates/hv-core/src/arch/context.rs`
  - 新增 per-vCPU `save_vgic_state`/`restore_vgic_state`（VMCR + 4 个 LR，不含 AP/完整 vGIC 状态）。
  - `save_sysregs`/`restore_sysregs` 补齐 `ESR_EL1`/`FAR_EL1`（见 §6 根因修复）。
- `crates/hv-core/src/vm.rs`
  - `GuestContext` 新增 `esr_el1`/`far_el1` 字段及初始化。
- `crates/hv-core/src/arch/fp.rs`
  - 新增 `pending_active(core)`，供 IRQ handler 判断 FP/SIMD helper 是否在途。
- `crates/hv-core/src/arch/sysregs.rs`
  - 注释/文档同步（VMCR/LR 归属）。
- `crates/config-tool/src/dtb.rs`
  - 为拥有 IPC 端点的 Linux VM 生成根 `murus,vm-index`、每端点 `murus,peer-vm`；`murus.ipc_test=1` bootarg 仅在 VM 有端点时写入；DTB 单测更新/新增 `emits_ipc_endpoint_node_and_bootarg`、`omits_ipc_test_bootarg_without_ipc_endpoints`。
- `crates/guest-stub/src/entry.s`
  - 按 endpoint 表工作：遍历全部 sender 端点，逐端点写 `"m<vm>-c<ch>\0"`（6 字节）并 `HVC #4`；`IPC_ERR_NOT_READY(-2)` 节流重试且保持 IRQ 使能；receiver IRQ handler 用 `ICC_IAR1_EL1` 匹配任一 receiver 端点、校验 payload、推进 read index 作 ACK。
  - 保留 `guest`/`psci`/`smc`/`vtimer`/`ipc sent`/`ipc recv` 输出与 `guest_loop` 符号；镜像仍 < 0x1000（实测扁平后 3049 B），不覆盖 descriptor/counter/栈。
- `tools/test-ipc.py`
  - 断言 4-VM 启动、`service` 启动存活、6 条通道逐条 sender+receiver 配对、每个成功标记**恰好一次**（无漏收/重复）；允许早期 `NOT_READY`（不列为 forbidden）；失败打印日志尾部。
- 文档：`murus-archive/design/aou-assumptions.md`（AOU-030/031）、`murus-archive/design/architecture-decisions.md`（ADR-013/014）、`murus-archive/design/architecture-freeze.md`、`murus-archive/audits/phase1-audit.md`（追加批次 3 行）。
- `tools/unsafe-inventory.tsv`：同步 13 个新增/调整 unsafe 站点。

`guests`（commit `4a9b739`）：

- `tests/murus-ipc-test.c`：重写为多端点单线程事件循环；从 `/proc/device-tree`（或 `/sys/firmware/devicetree/base`）枚举 `ipc@*`，读取 channel-id/role/peer-vm；sender 写 `"m<vm>-c<ch>\0"` + 门铃并等 ACK，receiver 等 IRQ、校验 channel/peer、ACK；输出 `send PASS channel=<idx> to=<vm>` / `recv PASS channel=<idx> from=<vm>`，整体 120s 超时并逐端点 `exit` 汇总。
- `rootfs/init`：`service` 角色不再运行 IPC 测试；仅当 cmdline 含 `murus.virtio=` 才启动 `murus-service`，否则保持存活输出 `service VM staying alive`（IPC 场景 `service` 无端点、无 virtio）；guest 角色沿用 `murus.ipc_test=1` 激活 IPC 测试。
- `artifacts.lock`：更新为本次重建后的工件 SHA256（见 §8）。

---

## 2. descriptor 布局、端点数量与通道/IRQ 映射

### 2.1 descriptor 布局（固定偏移，per-VM）

| 偏移 | 内容 |
|---|---|
| `0x00` | `BOOT_INFO_MAGIC` (`0x4D555255535F5631`) |
| `0x08` | VM index |
| `0x10` | counter 地址 |
| `0x18` | legacy IPC ring base = 首端点 `ring_base`；无端点回退 `partition.ipc_addr()` |
| `0x20` | UART 地址 |
| `0x28` | 栈地址 |
| `0x30` | legacy `channel_and_role` = 首端点值（低 32 位 channel、role 1/2）；无端点 0 |
| `0x38` | legacy IRQ = 首端点 IRQ；无端点 0 |
| `0x100` | 本 VM 端点数量（u64） |
| `0x108` | 端点表，每项 3×u64 = `{ring_base, channel_and_role, irq}`（rôle 1=sender，2=receiver） |

容量 8 项；EL2 写入范围 `0x108 + 8*24 = 0x1C8`（456 B），在 descriptor 页（4 KiB）内，不覆盖 shim 独立布局 `0x00..0x68` 的既有字段语义。配置验证器仍保留整页。`BOOT_INFO_SIZE` 同步为 `IPC_DESCRIPTOR_BYTES`（EL2 实际写入长度）。

### 2.2 `qemu-4vm-ipc.toml` 的 4-VM 与 6 通道

| VM | role | vCPU/pCPU | descriptor_base | 端点数 |
|---|---|---|---|---|
| primacy | 裸机 stub | 1 / pCPU0 | `0x50006000` | 4（ch0 send、ch1 recv、ch2 send、ch3 recv） |
| service | Linux | 1 / pCPU1 | 0（DTB 发现） | 0 |
| guest1 | Linux | 1 / pCPU2 | 0 | 4（ch0 recv、ch1 send、ch4 send、ch5 recv） |
| guest2 | Linux | **2 / pCPU3 静态 TDM** | 0 | 4（ch2 recv、ch3 send、ch4 recv、ch5 send） |

| ch | from → to | base | IRQ | sender 端点 | receiver 端点 |
|---|---|---|---|---|---|
| 0 | primacy → guest1 | `0xB9000000` | 52 | primacy | guest1 |
| 1 | guest1 → primacy | `0xB9002000` | 53 | guest1 | primacy |
| 2 | primacy → guest2 | `0xB9004000` | 54 | primacy | guest2 |
| 3 | guest2 → primacy | `0xB9006000` | 55 | guest2 | primacy |
| 4 | guest1 → guest2 | `0xB9008000` | 56 | guest1 | guest2 |
| 5 | guest2 → guest1 | `0xB900A000` | 57 | guest2 | guest1 |

DTB 每个端点生成 `ipc@<base>` 节点，`reg` 为 `IPC_MAP_BYTES=0x2000`（8 KiB），属性 `murus,channel-id`、`murus,role`、`murus,peer-vm`；receiver 节点带中断 `[0, irq-32, 4]`；根节点有 `murus,vm-index`；`murus.ipc_test=1` 仅对至少有一个端点的 Linux VM 写入（`service` 不写）。

---

## 3. 旧单端点 → 新多端点行为与测试证据

- 旧行为：每个 guest descriptor 只暴露“该 VM 的第一个通道”为 legacy 字段（`0x18/0x30/0x38`），stub/Linux 测试只处理 1 个端点；`init` 在 `ipc_test=1` 时对 service 也会跑 IPC；`test-ipc.py` 只断言通用 `send PASS`/`recv PASS`。
- 新行为：descriptor 在 `0x100/0x108` 暴露本 VM 全部端点；bare-metal stub 与 Linux `murus-ipc-test` 都枚举全部端点并在同一事件循环/IRQ handler 内处理多发多收；`service` 保持存活且不跑 IPC；`test-ipc.py` 按 6 条通道逐条配对并且每个成功标记恰好一次。
- HVC #4、`MAX_IPC_CHANNELS`、8 KiB ring 布局与“EL2 不解析 payload”的边界不变（见 §7 反例自检）。

验证：

1. `make test SCENARIO=qemu-4vm-ipc`：**PASS**。本轮先单跑 1 次 PASS（18.4s），再做 6 次连续压力复跑全部 PASS（14.3/14.5/14.0/16.8/14.7/14.4s）；共 7/7 PASS。关键输出：
   - `qemu-4vm-ipc: 6 static channels paired; primacy stub + service/guest1/guest2 alive; every doorbell delivered exactly once under guest2 2-vCPU TDM`
   - `RESULT: PASS (scenario=qemu-4vm-ipc)`
2. host IPC 单测：`cargo test -p murus-hv-core ipc` → **12 passed; 0 failed**（含 `endpoint_table_encodes_multiple_endpoints_in_channel_order`、`endpoint_table_handles_maximum_channel_count`、`descriptor_layout_keeps_legacy_fields_and_fits_page`、`pending_doorbells_coalesce_and_clear` 等；另 48 个非 IPC 测试被过滤）。
3. DTB 多端点/门控单测：`cargo test -p murus-config dtb` → **4 passed; 0 failed; 1 ignored**（`emits_ipc_endpoint_node_and_bootarg`、`omits_ipc_test_bootarg_without_ipc_endpoints`）。
4. `make check` 全量 host 门禁：退出 0（fmt、clippy、hv-core/config 测试、doc tests、`check-docs-commands.py`、`traceability.py --check`、`check-platform-boundary.py`、`fp-audit.sh` OK：35 文件 0 FP/SIMD、`unsafe_check.py`：300 个 unsafe 站点与 inventory 完全一致）。

### 3.1 本轮 `qemu-4vm-ipc` 串口证据摘要

日志目录：`murus/target/test-qemu-4vm-ipc-logs/{stdio.log,uart.log}`。关键行（当前最后一次 PASS，行号为该文件行号）：

```
198:[guest2] smp: Bringing up secondary CPUs ...
201:[guest2] GICv3: CPU1: found redistributor 1 region 0:0x00000000080c0000
203:[guest2] CPU1: Booted secondary processor 0x0000000001 [0x410fd083]
206:[guest2] SMP: Total of 2 processors activated.
...
377:[primacy] ipc sent c0
378:[guest1] [ipc-linux] recv PASS channel=0 from=0
379:[primacy] ipc recv c1 m2-c1
381:[guest1] [ipc-linux] send PASS channel=1 to=0
...
412:[primacy] ipc sent c2
414:[guest2] [ipc-linux] recv PASS channel=2 from=0
415:[guest2] [ipc-linux] recv PASS channel=4 from=2
416:[primacy] ipc recv c3 m3-c3
417:[guest1] [ipc-linux] send PASS channel=4 to=3
418:[guest1] [ipc-linux] recv PASS channel=5 from=3
419:[guest2] [ipc-linux] send PASS channel=3 to=0
420:[guest2] [ipc-linux] send PASS channel=5 to=2
421:[guest1] linux ipc test exit 0
422:[guest2] linux ipc test exit 0
```

（`service` 只有 `linux booted` 与 `service VM staying alive`，无 `[service] [ipc-linux]` / `linux ipc test`；六个通道成功标记各 1 次，由 `test-ipc.py` 的 `count != 1` 断言。）

### 3.2 早期 `IPC_ERR_NOT_READY` 证据

- guest stub 的 `IPC_ERR_NOT_READY`（返回值 `-2`，即 `u64::MAX-1`）视为可重试：`crates/guest-stub/src/entry.s:130-143` 在 `hvc #4` 后比较 `-2`，进入有节流的 `ipc_send_retry` 循环，期间 IRQ 使能（`entry.s:96` 已 `msr daifclr,#2`），不打印 `ipc error`、不退出；`IPC_ERR_INVALID`/未知非零状态才失败。
- `tools/test-ipc.py` 的 forbidden 列表**不包含** `NOT_READY`，只把 `send FAIL`/`recv FAIL`/`ipc error`/`ipc FAIL`/`linux ipc test exit 1`/panic 等列为最终错误，因此允许启动早期先 `NOT_READY` 后成功。
- 如实说明：本场景运行日志中 **没有** 直接出现 `NOT_READY` 字样（stub 只在 ACK 后打印 `ipc sent`，不打印该返回码）；当前 `boot.rs` 的 `vm_is_halted()` 对已初始化的 VM 返回 `false`，因此该场景启动早期实际更可能走 `IPC_OK`+pending 合并路径而不是 `NOT_READY`。本批保留并验证了可重试语义，但**未构造出运行时 NOT_READY 的直接日志证据**；若后续要求直接日志，可在批次 5/6 的延迟就绪或 fault 注入场景中补充。

### 3.3 多 vCPU TDM 投递证据

- `guest2` 保持 2 vCPU@pCPU3（未降为 1 vCPU、未移除 TDM），日志确认 `CPU1: Booted` 与 `SMP: Total of 2 processors activated`。
- `test-ipc.py` 对 6 条通道的每个 sender/receiver 标记做 `count != 1` 断言（恰好一次），覆盖 guest2 作为 receiver（ch2/ch4）与 sender（ch3/ch5）；本轮 7/7 PASS 均无重复/漏收。
- 调试阶段曾确认 TDM 调度进入/离开 guest2 vCPU1（`[dbg3] enter vcpu1 ... halted=0` 等，临时日志已删除）。正式构建中由 final 日志的 `CPU1: Booted` + `SMP 2 processors` + 精确一次通道标记共同证明。

---

## 4. 为满足验收补充的最小正确性修复（并标明偏差）

子提示词限定“仅做满足本场景验收的最小正确性修复，不得扩展 vGIC 优先级/抢占、SPI/SGI 或完整 per-vCPU 虚拟中断状态”。实际执行中 guest2 2 vCPU Linux 暴露了下列前置缺陷，均已最小化修复并在本报告标注：

1. **per-vCPU `ICH_VMCR` + `ICH_LR0..3` 保存/恢复**（`arch/context.rs:71/87`，`boot.rs:2665` 等）：vCPU 切换时 vGIC LR 是物理核 bank 的，否则 guest2 两 vCPU 会串扰/丢中断。**仅**保存 VMCR 与 4 个 LR，未实现 AP/ICPENDR/完整 per-vCPU 虚拟中断状态；LR 归属语义属于本批允许的最小修复。
2. **最小 SGI 投递**（**独立 commit `639d5ae`**；`boot.rs:1474` `emulate_gic_sgi`，`boot.rs:2183` 调用，`SGI_PENDING[vm][vcpu]`，`boot.rs:391` `inject_sgi_if_needed`）：guest2 SMP 启动时 Linux 通过 `ICC_SGI1R_EL1` 发 IPI，原实现未模拟，导致 guest2 在 secondary CPU bring-up 阶段异常/卡死；为让 2 vCPU guest2 正常收包必须处理。**这是对子提示词“不得扩展 SGI”的偏差**：只做同 VM、target vCPU 的最小 SGI 入 LR/待注入，支持 `ICC_SGI1R/ASGI1R/SGI0R` 的写/读，不实现跨 VM SGI、优先级/抢占或完整 vGIC 语义；建议由批次 6 的完整 per-vCPU 虚拟中断状态接管并复核（见 §9 确认记录）。
3. **FP/SIMD helper 在途保护**（`arch/fp.rs` `pending_active`，`boot.rs:2336` 及 IRQ 分支）：实跑观察到 EL2 timer IRQ 可在 EL1 FP/SIMD helper（vCPU 切换的 save/restore helper）执行期间到来，若不保护会在 helper 未完成 HVC #5 前切走 vCPU、破坏 pending 状态；现改为重装 timer 并返回到 helper（Timer 分支），SPI 注入在 helper 期间暂缓并保持 pending，避免切换。
4. **per-vCPU `ESR_EL1`/`FAR_EL1` 保存/恢复**（`vm.rs`、`arch/context.rs:29/109`）：在 12 次压力复跑中 guest2 仍出现 1 次 `Unhandled 64-bit el1h sync exception`（报告 `ESR=0x56000000 SVC`，但实际 PC 指向 `schedule_tail+0x3c` 的 `str x0,[x3,#16]`）；根因是 vCPU 在 EL1 异常入口被 TDM 切走期间，另一 vCPU 覆盖了共享物理 `ESR_EL1`/`FAR_EL1`，恢复后该 vCPU 读到被偷换的 syndrome。补齐 per-vCPU 保存/恢复后连续 7/7 PASS。该修复不改变 vGIC 语义，属于多 vCPU TDM 场景的正确性要求。

另外：TDM 期间“Maintenance IRQ 与 FP helper 交错”的完整状态机仍按批次 6 的完整 vGIC 范围处理，本批未扩展；本报告不声称已解决该方向的所有 corner case。

---

## 5. 未进入/未改动范围自检

- **未新增/修改 IPC 相关 hypercall**：`HVC #4` 仍是唯一 IPC 门铃，`boot.rs:2261` 分支的校验/`NOT_READY`/`set_pending`/不解析 payload 语义未改；`IPC_DOORBELL_HVC=4` 未变。
- **未改 `MAX_IPC_CHANNELS`**：仍为 8（`crates/hv-core/src/ipc.rs:34`）。
- **未改 ring 布局**：读索引 `0`、写索引 `4`、数据 `8`、ring 4096 B、总 4104 B、映射 8192 B（`IPC_RING_BYTES/READ/WRITE/DATA/TOTAL/MAP` 等常量在本批 diff 中只增不减）。
- **未改 EL2 不解析 payload 边界**：新增代码只读写 descriptor 端点表、vGIC/系统寄存器与 SGI 元数据；没有在 EL2 中解析 ring payload。
- **未把 guest2 降为 1 vCPU / 未去掉 TDM**：`qemu-4vm-ipc.toml` 中 `guest2.vcpus=2`、`pcpu=3`，静态 TDM `[[tdm]]` 保持。
- 未改 `service` 的 virtio/daemon 行为，仅在无 virtio 且无 IPC 端点场景让 init 保持存活；未改 kernel 驱动源码或内核 patch queue。

---

## 6. guest 工件重建与校验（`../tarball/m3`）

已执行 `guests/scripts/build-all.sh` 重建；`guests/artifacts.lock` 更新并随 guests commit 提交。`tarball/m3/SHA256SUMS` 校验结果：

```
shasum -a 256 -c SHA256SUMS
Image: OK
guest-linux.img: OK
initramfs.cpio.gz: OK
busybox: OK
murus-service: OK
vsock-test: OK
murus-ipc-test: OK
rootfs.ext2: OK
```

关键工件 SHA256：

| 工件 | SHA256 |
|---|---|
| `tarball/m3/Image` | `808eb3d6337ffc7def682f78df7900e19714363589f3b9136f868bb21187001e` |
| `tarball/m3/guest-linux.img` | `d9b76162085aef7ab8ab3bf06f1c3748f1cd406c4a58bfaa6dbdd108aa89fb3d` |
| `tarball/m3/initramfs.cpio.gz` | `f76b1ec94c6e66b820600d7a94eaf1d020216bff9d4897467474f83f76fa384b` |
| `tarball/m3/murus-ipc-test` | `c6ed4ae66480c7ed50a797fe3ced2e87523c46b64d59df19349df75634c19e59` |
| `tarball/m3/rootfs.ext2` | `6e09a8999ecac9e501b1fce43f28c979bd627cf0be4528c52435fac820cbf69a` |
| `tarball/m3/vsock-test` | `9bd06543cc37b46e3aa79fdc91723079267a6b8c66723f4233fcd77f5e538aab` |

（`tarball/` 不在 git 仓库；`murus-service.new` 是 Dec 19 遗留文件，不在 lock/校验清单内。）

---

## 7. 与总纲/批次 1/批次 2 的偏差

1. **基线 commit**：批次 1 报告的 murus 基线为 `d40ee16`；开工时 murus 已在 `8b2bf19`（批次 2），已核对 `02-report.md` 与工作树，从 `8b2bf19` 出发提交本批。guests 基线仍为批次 1 的 `b5bf9e8`。
2. **SGI 最小模拟**：见 §4.2；这是对 03 子提示词“不得扩展 SGI（归批次 6）”的显式偏差，原因是 guest2 2 vCPU Linux 在无 SGI 时无法完成 SMP bring-up，无法在不绕过（降 vCPU/去 TDM）的前提下通过本批验收。已按用户确认 1A 拆为独立 commit `639d5ae`（main commit `efd4683` 不含 SGI），供批次 6 复核/替换。
3. **per-vCPU vGIC 仅 VMCR+LR**：符合 03 子提示词允许的 LR 归属最小修复范围，未扩展优先级/抢占/SPI/AP；与总纲 §2.7 将完整 vGIC 留到批次 6 的安排一致。
4. **per-vCPU ESR_EL1/FAR_EL1 与 FP helper guard**：属于 2 vCPU TDM 场景暴露的正确性修复，不属于 IPC 语义变更。
5. **`service` init 激活方式**：没有新增独立 bootarg；用 `murus.virtio=` 这个既有 cmdline 标记决定是否启动 daemon，无 virtio/无端点时打印 `service VM staying alive` 保持 PID1 存活。
6. **DTB ABI 增补**：新增根 `murus,vm-index` 与端点 `murus,peer-vm`，用于 Linux 测试按 peer 配对；`ipc@<base>` 节点和旧 ABI 均保留。未改 EL2 对 DTB 的处理边界（EL2 仍不解析）。

---

## 8. 本批验收命令与结果汇总

| 项目 | 命令 | 结果 |
|---|---|---|
| 场景 | `make test SCENARIO=qemu-4vm-ipc` | PASS（含压力 7/7 PASS，14.0–18.4s） |
| IPC host 单测 | `cargo test -p murus-hv-core ipc` | 12 passed / 0 failed |
| 多端点 DTB 单测 | `cargo test -p murus-config dtb` | 4 passed / 1 ignored |
| 全量门禁 | `make check` | 退出 0（fmt/clippy/host tests/doc tests/traceability/fp-audit/unsafe inventory 等） |
| 工件校验 | `cd tarball/m3 && shasum -a 256 -c SHA256SUMS` | 8/8 OK |
| 拆分 commit 自检 | `murus` main commit `efd4683`（不含 SGI）独立 `make check` | 退出 0（unsafe inventory 292 站点一致） |

拆分后最终树与测试时的原 commit `8c4932a` 完全一致（`git diff` 为空），故上述场景/单测结果对最终 HEAD 仍然成立。

---

## 9. 确认记录 / 下一批入口条件

用户已确认（2026-12-26）：

- **1A**：接受 SGI 最小模拟偏差，并拆成独立 commit `639d5ae`（main commit `efd4683` 不含 SGI）。
- **2A**：接受早期 `NOT_READY` 的现有证据（代码路径 + 测试允许 + 路径审查），后续再补直接运行日志。
- **3A**：认可三个最小正确性修复（per-vCPU `VMCR+LR0..3`、FP helper 在途保护、per-vCPU `ESR_EL1/FAR_EL1`）保留在批次 3。

下一批入口条件：

1. 批次 4（若按顺序）可直接使用本批的 descriptor `0x100/0x108` 端点表 ABI 与 6 通道配置；若批次 4 改变 VM 布局/编号，需保持端点表偏移与 legacy 首端点字段一致，并重新跑 `qemu-4vm-ipc`、`make check` 与工件校验。
2. 批次 6 入口需复核 SGI 最小实现是否由完整 per-vCPU vGIC 状态接管；早期 `NOT_READY` 的直接运行日志可在批次 5/6 的延迟就绪或 fault 注入场景补充。
3. **未进入批次 4**，本批在此停止。
