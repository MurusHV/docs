# Murus 2026-12-22 重构 — 批次 4：console 与单 UART（完成报告）

- 执行日期：2026-12-26
- 唯一规范真值：`murus-archive/refactor-2026-12-22/开发机重构提示词-2026-12-22.md`
- 本批子提示词：`murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/04-console与单UART.md`
- 批次 0 坐标：`~/work/Hypervisor/docs/murus-refactor/run/00-plan-and-coordinates.md`
- 开工核对：与批次 3 报告 `03-report.md` 的当前基线一致，两份工作树均干净：
  - `murus` `develop` `639d5ae4809e2be349cddfa8a7b482325a6ca58c`
  - `guests` `develop` `4a9b739e0f2c80777bf54f009e0c5dfc009934d0`
- 交付：
  - `murus` commit `e326aaad679657bf1f82d733cb7a40bd30c87a34` — `refactor(batch4): console single-UART semantics and configurable escape`
  - `guests` commit `1bf43157f4edbf90f96242f9212047e93cd61bfe` — `refactor(batch4): give guest interactive console a controlling tty`
  - 报告文件不在上述仓库（工作区根目录不是 git 仓库）；未创建远端 PR。
- 结论：本批完成。`qemu-4vm-console` 与 `qemu-4vm-single-uart` 在默认 `Ctrl-A`（`0x01`）与非默认 `Ctrl-]`（`0x1d`，经 `CONSOLE_ESCAPE`）下均 PASS；`make check` 退出 0；`guests` 工件已重建并校验。本机 QEMU 11.1.3 实测通过；QEMU 10.2.1 本机不可用，由 CI 固定版本待复跑（见 §8）。未进入批次 5。

---

## 1. 改动文件清单

`murus`（commit `e326aaa`，26 个文件）：

- `crates/hv-core/src/config.rs`
  - `Console` 配置新增 `single_uart: bool`；新增 `CONSOLE_ESCAPE_DEFAULT: u8 = 0x01`、`console_escape_name(byte)`（默认/已知控制字节的按键名，派生 `console_escape_byte` 等辅助）；默认 escape 仍为 `0x01`，保留既有 `console_escape` 字段语义。
- `crates/hv-core/src/platform.rs`
  - `Platform` trait 追加带默认实现的 `console_output_dropped(&self) -> u64`（默认 0）；`platform-trait-1.2.0`。
- `crates/hv-core/src/boot.rs`
  - 启动日志与交互控制全部使用配置的生效前缀：`log_console_prefix`/`console_write_prefix` 输出 `prefix=<按键名> (0x<byte>)`，`Plan:`、帮助、焦点、暂停/恢复、非法命令、状态提示由当前前缀生成，不再硬编码 `Ctrl-A`。
  - 焦点/暂停/恢复、`?` 状态（各 VM `rx-dropped` 与平台 `tx-dropped`）、`log-only`、双按前缀字面量、无 tty 警告等控制行为；`console_status` 新增 per-VM `CONSOLE_DROPPED[MAX_VMS]` 计数与 `console_write_dec`；单 UART 启动日志与代码路径门控。
  - 单 UART 模式下 `uart::vm_init()`/`drain_tx()` 仅按配置启用，避免双 UART 专用地址在单 UART guest 上触发异常。
- `crates/platform-qemu-virt/src/uart.rs`
  - 单 UART 输入 mux：`console_getc(single_uart)` 从 UART0 或 UART1 取字节；`TX_RING_SIZE = 4096` 的静态有界 TX 环（`TX_HEAD`/`TX_TAIL`/`TX_COUNT`/`TX_DROPPED`）、`tx_lock`/`tx_unlock`、`try_putc_at_unlocked`、`tx_putc_locked`、`tx_puts`、非阻塞 `drain_tx`、`tx_dropped`；满环丢弃计数，不使用堆或忙等。
- `crates/platform-qemu-virt/src/lib.rs`
  - 单 UART 共享通道：EL2 与各 VM 日志/焦点 VM 原始流/带标签非焦点行/`log-only` 全部走同一 UART，带标签聚合；`console_output_dropped` 返回静态 TX 环丢弃数；双/单 UART 差异收敛在 platform crate。
- `crates/platform-qemu-virt/build.rs`
  - 增加 `cargo:rerun-if-env-changed=CONSOLE_ESCAPE`，构建期覆盖可触发重新生成。
- `crates/config-tool/src/lib.rs`
  - escape 全链路：`is_allowed_console_escape(byte)`（允许非打印控制字节，拒绝 NUL/可打印/CR/LF/TAB/退格/ESC/Ctrl-C/Ctrl-D/Ctrl-Q/Ctrl-S/Ctrl-Z 等）、`validate_console_escape(byte)`、`parse_console_escape_spec(spec)`（`0x1d`、十进制、`Ctrl-]`、`^]`）；`[hypervisor] console_escape` 与构建期 `CONSOLE_ESCAPE` 解析后统一校验；非法值错误包含允许范围与示例；`single_uart` 解析并写入生成配置。
- `crates/config-tool/src/dtb.rs`
  - Linux bootargs 去掉 `keep_bootcon`（保留 `console=ttyAMA0,115200 earlycon rdinit=/init`），避免双 bootconsole 重复打印；DTB 单测同步更新。
- `crates/platform-qemu-virt/config/qemu-4vm-console.toml`
  - `console_escape = 1`；场景说明与 `single_uart=false`。
- `crates/platform-qemu-virt/config/qemu-4vm-single-uart.toml`
  - `console_escape = 1`、`single_uart = true`；补齐 4-VM 配置与 virtio 块设备等必需要素。
- `scenarios.json` / `tools/scenario.py` / `tools/testlib.py`
  - `qemu-4vm-console`：`-echr {qemu_echr} -monitor stdio -serial file:... -serial tcp:127.0.0.1:{console_port},server=on,wait=off`；`qemu-4vm-single-uart`：`-echr {qemu_echr} -monitor none -serial tcp:127.0.0.1:{console_port},server=on,wait=off`。
  - 测试库统一读取生效 escape（`CONSOLE_ESCAPE` 覆盖 `[hypervisor] console_escape`），`qemu_echr(escape)` 保证 QEMU mux escape 与 EL2 前缀不同（默认 `0x1d`，前缀为 `0x1d` 时用 `0x02`）；`console_port`/`--console-port`、`nc 127.0.0.1 4444` 连接；Plan 打印当前前缀、来源和覆盖说明。
  - 删除 `socat` 依赖与说明（当前改动范围零命中）。
- `tools/test-console.py`、`tools/test-single-uart.py`、新增 `tools/console_check.py`
  - 共用断言：双 UART 语义（UART0 完整日志含焦点镜像、UART1 焦点原始流 + `[murus-console]` 控制消息）、`p` 暂停/恢复（仅暂停 guest 行，EL2 日志仍可见，焦点 VM 仍可工作）、`log-only`、双按前缀字面量、焦点 0..4、帮助/非法命令/状态（各 VM `rx-dropped` + `tx-dropped`）、guest 伪造顶层 `[EL2]` 标签拒绝、两 Linux VM 交互、控制终端与 Ctrl-C/作业控制、shell respawn、无 `can't access tty`、`keep_bootcon` 移除后每个 Linux VM `Freeing unused kernel memory` 恰一次、QEMU monitor `quit` 冒烟（使用与 `make run` 相同的 QEMU 参数，`-monitor stdio` 上发 `quit` 且退出码 0）。
  - 以上断言对实际生效前缀循环执行，因此默认 `Ctrl-A` 与非默认 `Ctrl-]` 走同一验证逻辑。
- 文档：`README.md`、`CHANGELOG.md`、`NOTES.md`、`murus-archive/design/architecture-decisions.md`（ADR-015 更正、ADR-016 单 UART、ADR-007 追加 QEMU 形态定位）、`murus-archive/design/architecture-freeze.md`、`murus-archive/design/platform-trait-freeze.md`（`platform-trait-1.2.0`）、`murus-archive/audits/phase1-audit.md`、`murus-archive/design/phase2-preflight.md`、`murus-archive/prompts/prompt-phase1.md`。
- `tools/unsafe-inventory.tsv`：同步本批新增/调整的 12 个 unsafe 站点（共 312 个，与 inventory 完全一致）。

`guests`（commit `1bf4315`，2 个文件）：

- `rootfs/init`
  - 交互 shell 由后台 subshell 改为前台循环，并用 `/bin/busybox setsid /bin/busybox cttyhack sh -i </dev/ttyAMA0 >/dev/ttyAMA0 2>&1` 取得控制终端；消除 `can't access tty`，使 tty ioctl、Ctrl-C 与作业控制可用。原先 `( ... ) &` 会让 shell 继承非交互 init 忽略的 SIGINT/SIGQUIT，导致 guest 内 Ctrl-C 失效，已一并修复。
- `artifacts.lock`：更新为本次重建后的全部工件 SHA256（见 §7）。

---

## 2. Console 双 UART 语义与连接

- **双 UART**：UART0 为完整日志通道（EL2 日志 + 所有 VM 带 `[name]` 标签行，含焦点 VM 镜像）；UART1 仅焦点 VM 原始流与 `[murus-console]` 控制消息。`log-only` 时 guest 行全部带标签进入 UART0。
- **控制键**：`prefix + 0` 进 log-only；`prefix + 1..n` 切换焦点（名称来自配置的通用 VM 名）；`prefix + p` 暂停/恢复 guest UART 行；`prefix + ?` 状态与帮助；`prefix + prefix` 发送字面前缀字节；非法命令给出当前前缀下的提示。
- **连接**：`nc 127.0.0.1 4444`（`CONSOLE_PORT` 或 `--console-port` 可覆盖端口），不再要求 SOCAT/串口转发工具；Makefile、README、帮助与测试均以 `nc` 为准。
- **QEMU monitor 冲突**：`qemu-4vm-console` 使用 `-monitor stdio -echr {qemu_echr}`，monitor 与 console 的 TCP/文件 chardev 分离，且 `qemu_echr` 永远不等于 EL2 前缀；`make run` 当前终端是 monitor，输入 `quit` 回车退出。旧的 `Ctrl-A x`/`Ctrl-C` 退出说明已从当前文档移除并保留为历史说明。
- **交互 tty**：guest init 取得控制终端；测试断言 tty 为 `/dev/ttyAMA0`、Ctrl-C 可中断前台命令、`jobs`/`kill %1` 作业控制可用、退出后自动 respawn 且新命令可用。
- **keep_bootcon**：DTB bootargs 移除 `keep_bootcon`，保留 `earlycon`；测试断言 3 个 Linux VM 各恰有一条 `Freeing unused kernel memory`，总计 3 条。
- **rx 丢弃**：状态 `?` 报告各 VM `rx-dropped`；测试制造 guest1 RX 溢出并验证计数可见。

---

## 3. `console_escape` 全链路可配置（默认 Ctrl-A）

- 配置源优先级：环境变量 `CONSOLE_ESCAPE` 覆盖 `[hypervisor] console_escape`（默认 `0x01`）。配置生成阶段把最终字节写入 `MURUS_CONFIG.console_escape`，EL2 启动日志与所有交互文案只使用该生效值。
- 接受格式：`0x1d`、十进制、`Ctrl-]`、`^]` 等；同时 `testlib` 在 Plan/预检阶段解析同一格式并复现相同校验，避免测试端与实际 EL2 语义漂移。
- 允许/拒绝：允许非打印控制字节 `0x01..=0x1f` 中除去 NUL、Ctrl-C、Ctrl-D、退格、TAB、LF、CR、Ctrl-Q、Ctrl-S、Ctrl-Z、ESC；拒绝可打印字节与上述冲突键。
- 非法值证据（预检与 Rust 配置校验均列出范围与示例）：

  ```text
  CONFIG ERROR PARSE: PARSE: console_escape 0x03 (Ctrl-C) is not a usable prefix byte; allowed: non-printable control bytes 0x01..=0x1f except 0x00 (NUL), 0x03 (Ctrl-C), 0x04 (Ctrl-D), 0x08 (backspace), 0x09 (TAB), 0x0a (LF), 0x0d (CR), 0x11 (Ctrl-Q), 0x13 (Ctrl-S), 0x1a (Ctrl-Z), 0x1b (ESC); examples: 0x01 (Ctrl-A), 0x02 (Ctrl-B), 0x1d (Ctrl-])
  ```

  对应命令：`CONSOLE_ESCAPE=0x03 cargo run -q -p murus-config -- validate crates/platform-qemu-virt/config/qemu-4vm-console.toml`（退出码 1）；`CONSOLE_ESCAPE=0x03 python3 tools/scenario.py plan qemu-4vm-console` 同样在预检阶段失败并给出相同范围信息。
- 非默认用例：`CONSOLE_ESCAPE=0x1d` 下两场景均 PASS，测试同时验证前缀字节确实变为 `0x1d`、QEMU `-echr` 自动改为不同字节，以及全部控制文案随生效前缀变化。

---

## 4. 单 UART 目标形态

- `qemu-4vm-single-uart` 只保留一个虚拟 PL011 chardev（TCP console `127.0.0.1:4444`），并设 `-monitor none`，不依赖第二 UART 或 monitor mux。
- 单通道同时承载：EL2 日志、所有 VM 带标签日志、焦点 VM 原始流（`log-only` 时仍全部带标签）、输入 escape mux。焦点切换、帮助/状态、`p` 暂停/恢复、非法命令、字面前缀等与双 UART 场景共用断言；另外验证静态 TX 环在满时丢弃并有界，不引入堆或忙等。
- 双串口（`qemu-4vm-console`）只保留为测试夹具；单 UART 是目标架构形态，记录在 ADR-016。`Platform` trait 的 `console_output_dropped` 为 1.2.0 追加默认方法，旧平台无需迁移。

---

## 5. 文档与架构记录

- `murus-archive/design/architecture-decisions.md`：ADR-015 更正（双 UART 语义、交互控制、行/字符模式说明、`nc` 与 QEMU monitor 口径）；新增 ADR-016 单物理 UART 目标形态；ADR-007 追加 QEMU 产品形态定位（4-VM 通用场景与单 UART 目标的关系）。
- `murus-archive/design/architecture-freeze.md`、`murus-archive/design/platform-trait-freeze.md`：同步 `platform-trait-1.2.0` 与 `console_output_dropped`；说明 1.1.0/1.2.0 console 方法均带默认实现。
- `murus-archive/audits/phase1-audit.md`：追加批次 4 证据行（双 UART/单 UART、escape、keep_bootcon、nc、monitor、平台 trait、QEMU 版本限制）。
- `murus-archive/design/phase2-preflight.md`、`murus-archive/prompts/prompt-phase1.md`、`NOTES.md`、`CHANGELOG.md`、`README.md`：同步入口、配置、连接方式、限制与历史口径；当前改动范围已清除串口转发工具依赖表述。

---

## 6. 验证证据

### 6.1 验收场景（本机 QEMU 11.1.3）

最终复跑命令与结果（日志：`murus/target/batch4-acceptance-final2.log`）：

| 命令 | 前缀 | 结果 |
|---|---|---|
| `make test SCENARIO=qemu-4vm-console` | `Ctrl-A (0x01)`，来源配置文件 | **PASS** |
| `CONSOLE_ESCAPE=0x1d make test SCENARIO=qemu-4vm-console` | `Ctrl-] (0x1d)`，来源 `CONSOLE_ESCAPE` | **PASS** |
| `make test SCENARIO=qemu-4vm-single-uart` | `Ctrl-A (0x01)`，来源配置文件 | **PASS** |
| `CONSOLE_ESCAPE=0x1d make test SCENARIO=qemu-4vm-single-uart` | `Ctrl-] (0x1d)`，来源 `CONSOLE_ESCAPE` | **PASS** |

关键输出：

```text
qemu-4vm-console: escape=Ctrl-A dual-UART semantics PASS (focus/log-only/pause/tty/respawn/drop counters/QEMU monitor)
qemu-4vm-console: escape=Ctrl-] dual-UART semantics PASS (focus/log-only/pause/tty/respawn/drop counters/QEMU monitor)
qemu-4vm-single-uart: escape=Ctrl-A single-UART semantics PASS (shared tagged log/raw channel, focus/log-only/pause/tty/respawn/drop counters)
qemu-4vm-single-uart: escape=Ctrl-] single-UART semantics PASS (shared tagged log/raw channel, focus/log-only/pause/tty/respawn/drop counters)
```

- 首轮非默认 dual-UART 曾因测试等待 `LOOP_TICK` 与 shell 提示符同行的时序竞态失败一次；已把等待/计数改为 `LOOP_TICK` 子串（不改变暂停前后计数与输出通道断言），随后以上 4/4 全量复跑 PASS。没有跳过或弱化任何门禁/断言。
- QEMU monitor 冒烟在实际 `qemu_special_args`（与 `make run` 同一构造）下启动 `-monitor stdio`，向 monitor stdin 发送 `quit`，确认 QEMU 正常退出且退出码 0；测试期间 console 流量未误触 QEMU 退出。

### 6.2 全量主机门禁

`make check` 退出 0（日志：`murus/target/batch4-check-final2.log`）：

- fmt / clippy / hv-core、config、platform host 测试 / doctests：通过；
- `python3 tools/check-docs-commands.py`：`docs commands: PASS (7 top-level actions, 16 scenarios)`；
- `python3 tools/traceability.py --check`：`89 requirements, 25 doctests, 64 waivers, 0 uncovered`；
- `python3 tools/check-platform-boundary.py`：`PASS (public roots: El2Irq, Platform, boot, config)`；
- `tools/fp-audit.sh`：`OK scanned 35 file(s), no FP/SIMD/SVE instructions found`；
- `python3 tools/unsafe_check.py`：`OK: 312 unsafe sites match the inventory exactly`；
- 依赖审计（advisories/bans/licenses/sources）通过（本机 advisory DB 只读锁报错但检查结果为 `advisories ok, bans ok, licenses ok, sources ok`）；REUSE 因本机未安装而 SKIP，与既有门禁口径一致。

### 6.3 其他核对

- 当前改动范围 `git grep -n socat -- . ':!murus-archive/refactor-2026-12-22'` 无输出；Makefile、README、工具脚本、用户提示均不要求串口转发工具。
- 用户可见前缀文案由 `config.console_escape` 驱动；代码中 `Ctrl-A` 仅作为 `console_escape_name(0x01)` 的名称映射与允许范围示例出现，不作为当前前缀写死。

---

## 7. guests 工件重建与 SHA256SUMS

- 通过 `guests/scripts/build-all.sh` 重建（含 `rootfs/init` 更新），并同步 `guests/artifacts.lock`（`1bf4315`）。
- 校验命令：`cd tarball/m3 && shasum -a 256 -c SHA256SUMS` → **8/8 OK**。`SHA256SUMS` 内容：

```text
146acca6368e106143eb5004faffa3083c846eb4bc69bf6e238f2f06753d58cf  Image
f5cd7de81526ef314f0c17130b892ae558df0cc55f97e87a9746ab614448a843  guest-linux.img
2049e4a6d9c67bf304d85dad521fca94c9c1366eb5e1b98529c86e45af67f1c0  initramfs.cpio.gz
67fe561cd2520012b306505e20971b9e35b2bef89cf581ee82de004c2726d75e  busybox
ff1ec9287ad6ef517a9a74fbe9eb4e6f7917a55fe6f946fdc00518aff10848b0  murus-service
9bd06543cc37b46e3aa79fdc91723079267a6b8c66723f4233fcd77f5e538aab  vsock-test
c6ed4ae66480c7ed50a797fe3ced2e87523c46b64d59df19349df75634c19e59  murus-ipc-test
d8215318e70b0b9f492e4d7fa45162cb69bd6b729b9abc91d01a39245e47d14b  rootfs.ext2
```

- `guests/artifacts.lock` 中记录的各工件尺寸/SHA256 与上述 `SHA256SUMS` 一致。

---

## 8. 未复跑项与限制（如实记录）

- **QEMU 10.2.1**：本机只有 QEMU 11.1.3（`qemu-system-aarch64` 不在当前 shell PATH；测试经 `testlib` 使用 `~/.local/qemu/bin/qemu-system-aarch64`，实测 `QEMU emulator version 11.1.3`）；已检查 PATH、`~/.local/` 与 `QEMU` 覆盖入口，未找到 10.2.1。CI 已固定 `QEMU_UPSTREAM_VERSION: '10.2.1'`（`.github/workflows/ci.yml:19`），本批两场景的 10.2.1 结果待 CI 首次复跑后补充；开发机 11.1.3 的默认/非默认 escape 均 PASS。 用户已于 2026-12-26 确认接受 CI 复跑结果作为 10.2.1 证据。
- **其他 QEMU 场景**：本批只复跑 `qemu-4vm-console`、`qemu-4vm-single-uart`；其余场景未在本批重跑，按既有 CI 回归。
- **`make run` 交互会话**：未手工占用真实终端长时间交互；monitor 启动/`quit` 退出与 `nc`/TCP console 连接由上述场景以 `make run` 同一 QEMU 参数构造自动验证（含 monitor 与 console 隔离、escape 不冲突）。
- **单 UART 真板生产化**：本批只验证 QEMU 机制；每 VM 独立静态缓冲/时间戳、服务 VM vsock/virtio-console 聚合落盘、安全 VM 日志采集不依赖服务 VM 存活、生产配置禁用交互输入、物理 UART IP/时钟/波特率/pinmux 归 platform crate 等仍属 Phase 2 后续工作（已在 `phase2-preflight.md` 保留未勾选项）。

---

## 9. 待确认项

1. ~~QEMU 10.2.1 兼容性是否接受“本机未复跑、由 CI 固定版本复跑”作为本批证据~~ **已确认（2026-12-26）**：用户接受以 CI 复跑结果作为 QEMU 10.2.1 兼容性证据；CI 已固定 `QEMU_UPSTREAM_VERSION: '10.2.1'`，待该作业结果产出后归档。
2. ~~单 UART 形态作为目标架构、双 UART 仅作测试夹具（ADR-016）是否符合预期~~ **已确认（2026-12-26）**：用户确认符合预期；核心共用 console 状态机，差异仅在 `platform-qemu-virt` 接线层，双 UART 明确为测试夹具。
3. 批次 5 由用户手动另起会话开始（2026-12-26 确认）；批次 4 交付完成，不再自动推进。
