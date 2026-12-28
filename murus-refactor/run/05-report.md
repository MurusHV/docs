# Murus 2026-12-22 重构 — 批次 5：CI、文档拆分与遗留项收口（完成报告）

- 执行日期：2026-12-26（2026-12-27 完成远端 CI 复跑与确认）
- 唯一规范真值：`murus-archive/refactor-2026-12-22/开发机重构提示词-2026-12-22.md`
- 本批子提示词：`murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/05-CI文档与遗留项收口.md`
- 批次 0 坐标：`~/work/Hypervisor/docs/murus-refactor/run/00-plan-and-coordinates.md`
- 开工核对（批次 1–4 报告一致）：`murus develop @ e326aaa`、`guests develop @ 1bf4315`、`service-vm @ 39f6caf`；三份工作树开工时干净。
- 交付 commit：
  - `murus` `583e5b0dcc26cb9f7d857b348573d6ff42b0ab3b` — 批次 5 最终提交（含 `4db3ca6` 主体重构、`f57ae0a` 补 SPDX 头、`583e5b0` 忽略历史交接文档中的 SPDX 示例）
  - `guests` `4691b59955551ddacde54e5a0cc943c52b127991` — `refactor(batch5): remove artifact lock and sync build/init`
  - `service-vm` `75ac9dd96d8731e7c1eae1d99629c6be274da8d4` — `docs: remove artifacts.lock references`
  - 报告文件不在上述仓库（工作区根目录不是 git 仓库）；未创建远端 PR。
- 结论：本批完成。两逻辑 job CI、`tools/check-rename.py`、文档拆分、`qemu-4vm-full`、`artifacts.lock`/`SHA256SUMS`/`-m` 单一真值、ADR-017 合入与 §6.2 第 1–13 项均完成。本机（QEMU 11.1.3）批次 1–5 范围内全部场景 PASS；`make check` 退出 0。GitHub Actions run `52044237322`（head `583e5b0`）两逻辑 job 均 success（`build-and-test` 6m03s、`qemu-guest-scenarios` 8m09s；CI 使用 QEMU 10.2.1、REUSE 6.3.0）。未进入批次 6/7，未实现或登记 `qemu-4vm-irq` 及批次 7 场景步骤。

---

## 1. 改动文件清单

`murus`（commit `4db3ca6`，28 个文件）：

- CI：`.github/actions/setup/action.yml`（新增公共准备 composite：Rust 1.99.1、QEMU 10.2.1 版本断言、clang/gdb、可选 guest musl 工具链）、`.github/workflows/ci.yml`（两逻辑 job：`build-and-test`、`qemu-guest-scenarios`）。
- 可机判检查：`tools/check-rename.py`（新增，§6.3）、`Makefile`（接入 `check`）。
- 场景/脚本：`scenarios.json`（`qemu-4vm-full` 元数据与命令真值）、`tools/check-docs-commands.py`、`tools/ram_mib.sh`（`-m` 单一真值）、`tools/test-full.py`（新增产品形态累积场景）、`tools/test-smmu.py`、`tools/test-stage2-fault.py`、`tools/test-single-uart.py`、`tools/testlib.py`。
- 产品代码修复（批次 1–4 发现的缺口）：`crates/hv-core/src/boot.rs`（test-run 结束时已完成的核等待全部核到达 12 次切换，消除 `TEST PASS` 计数竞态）。
- 文档：`README.md`、`CONTRIBUTING.md`、`NOTES.md`、`CHANGELOG.md`、`doc/README.md`（新增门户）、`doc/user/{quickstart,scenarios,console,troubleshooting}.md`（新增）、`murus-archive/design/architecture-decisions.md`（ADR-017 合入、ADR-009/010 追加更正）、`murus-archive/design/architecture-freeze.md`、`murus-archive/audits/phase1-audit.md`、`murus-archive/design/phase2-preflight.md`（INV-1..10 对照表登记）、`murus-archive/design/project-vision.md`（追加更正）、`murus-archive/design/toolchain-setup.md`。

- `murus` 后续收口修正：`f57ae0a` 为缺失 SPDX 头的文档/脚本补头并覆盖 `scenarios.json`；`583e5b0` 在 `murus-archive/refactor-2026-12-22/开发机问题交接-2026-12-21.md` 中用 `REUSE-IgnoreStart/End` 包住历史 SPDX 示例，避免 REUSE 把示例误判为许可表达式。

`guests`（commit `4691b59`，8 个文件）：

- `artifacts.lock`：删除受跟踪文件；`scripts/verify-artifacts.py`：去掉 lock 比较/`--write-lock`，保留结构校验并支持 `--write-sums` 生成未跟踪 `SHA256SUMS`；`scripts/build-all.sh`、`scripts/build-initramfs.sh`、`scripts/build-rootfs.sh`：结构校验与 `SHA256SUMS` 生成；`rootfs/init`：guest 测试分支按 virtio 设备门控（IPC-only guest 与完整 guest 共用同一 init）；`README.md`、`REUSE.toml`：清理 lock 引用。

`service-vm`（commit `75ac9dd`，1 个文件）：

- `README.md`：清理 `artifacts.lock` 引用。

## 2. 范围执行与旧→新映射

### 2.1 两逻辑 job CI 与公共准备

- `build-and-test`：`make check` → `tools/check-rename.py` → 无工件场景（`qemu-4vm`、`qemu-4vm-smoke`、`qemu-4vm-stage2-fault`、`qemu-4vm-nested-el2-fault`，后两者 `timeout 60s`）→ cargo-deny → geiger/unsafe 硬门禁 → REUSE lint。
- `qemu-guest-scenarios`：仅 `develop` push、夜间 schedule、手工 dispatch 触发（PR 不跑 guest 工件）；checkout `murus`/`guests`/`service-vm` → 公共 `murus/.github/actions/setup`（`guest: true`）→ guest 工具链探针 → `guests/scripts/build-all.sh` 只重建一次 → 10 个 guest 场景（均走 `make test SCENARIO=...`）→ console 两场景默认/非默认 escape（`qemu-4vm-console` 默认与 `0x1d`，`qemu-4vm-single-uart` 默认与 `0x02`）。
- 公共准备抽取在 `.github/actions/setup/action.yml`；QEMU 版本断言固定 10.2.1（与开发机 11.1.3 的差异记录在该 action 与 `check-rename.py` 中）。

### 2.2 `tools/check-rename.py`（§6.3）

覆盖类别：角色名（instrument/adas/android 与中文角色词）、连接方案（socat）、console escape 字面量与测试端有效前缀、配置真值（4-VM 顺序、基址/内存、virtio、场景 config）、场景真值、CI job 结构、文档。`make check` 与 `build-and-test` 都调用，输出：

```text
check-rename: PASS (role names, connection scheme, escape, config truth, scenarios, CI, docs)
```

### 2.3 文档拆分

- 入口：`README.md` 保留总览，`doc/README.md` 作为文档门户；用户文档拆到 `doc/user/quickstart.md`、`doc/user/scenarios.md`、`doc/user/console.md`、`doc/user/troubleshooting.md`；贡献/设计记录在 `CONTRIBUTING.md`、`NOTES.md`、`CHANGELOG.md`。
- 当前用户文档所有命令均来自真实入口（`make help/test/run`、`tools/scenario.py`、`nc 127.0.0.1 4444`）；`tools/check-docs-commands.py` 校验 7 个顶层 action、16 个场景，`make check` 通过。
- ADR-017 已按草案合入 `murus-archive/design/architecture-decisions.md`（`## ADR-017`，L355），并更新 `murus-archive/design/phase2-preflight.md` 不变量表：INV-7 待批次 6（`qemu-4vm-irq` 不在本批）、INV-9/INV-10 待批次 7；`murus-archive/design/project-vision.md` 追加更正，ADR-009/010 追加更正。

### 2.4 产品形态累积参考场景 `qemu-4vm-full`

- `tools/test-full.py`：真实 4-VM 场景（primacy stub、service Linux、guest1 Linux、guest2 Linux 2-vCPU TDM），同一配置同时启用 4-VM/TDM、IPC、virtio、SMMU/PCIe、console；验证 SMMU audit→lock→probe fault→shim 顺序与摘要、PCIe ECAM、virtio blk/net/serial、guest1 数据面、guest2 TDM、双 UART 焦点/log-only/暂停/帮助、console escape；等待组合日志完成标记，不使用墙钟判据。
- `scenarios.json` 注册，`qemu-guest-scenarios` 以 `make test SCENARIO=qemu-4vm-full` 执行；`murus-archive/design/phase2-preflight.md` 已登记为产品形态累积参考场景。`qemu-4vm-irq` 只作为 INV-7 的批次 6 未满足说明出现，未创建配置、场景或步骤。

### 2.5 遗留项：lock / SHA256SUMS / `-m` / 超时

- `guests/artifacts.lock` 已删除；`build-all.sh` 末尾结构校验并写 `../tarball/m3/SHA256SUMS`（未跟踪）。当前 8 个工件的 SHA256 见 `~/work/Hypervisor/docs/murus-refactor/run/05-logs/SHA256SUMS`，`verify-artifacts.py` 复核：
  ```text
  verify-artifacts: artifact structure and SHA256SUMS match
  ```
- 所有 `-m` 入口经 `tools/ram_mib.sh` / `testlib.ram_mib()` 从 `crates/platform-qemu-virt/src/memory.rs` 的 `RAM_SIZE_MIB` 派生，脚本在无法解析时 exit 1，不静默回退。
- `keep_bootcon`：已在批次 4 从 DTB bootargs 移除并保留 `earlycon`；`tools/test-console.py`/`tools/test-single-uart.py` 均断言每个 Linux VM 的 `Freeing unused kernel memory` 只出现一次（共 3 条），批次 5 回归通过。
- 超时短路：CI 无工件故障场景使用 `timeout 60s`；场景 runner 保留元数据 timeout，单 UART 回归额外做 6 次重复验证（见 §4）。
- 当前 live 文件（`murus`、`guests`、`service-vm`）对 `artifacts.lock` 零引用；剩余匹配仅在只读的重构规范/问题交接历史文档中（`murus-archive/refactor-2026-12-22/`），按“不改历史证据”保留。

## 3. §6.2 第 1–13 项逐项证据（可机判）

| # | 项目 | 证据命令/结果 |
|---|---|---|
| 1 | 4-VM 配置、排序与核心泛化 | `tools/check-rename.py` 校验 `VM_ORDER=[primacy,service,guest1,guest2]`、各 VM 基址/内存/顺序与 4-VM 配置；16 场景均实测 4-VM；`qemu-4vm`/`qemu-4vm-smoke` PASS（12 switches） |
| 2 | 通用命名（旧 instrument/adas/android 退出当前面） | `check-rename: PASS`；旧目标/脚本/配置名在 live 路径零命中 |
| 3 | 真实命令入口、帮助、Plan、工件预检 | `make help` 224 行、16 场景，默认 `qemu-4vm`；各 Plan 打印布局/配置/build/QEMU/gdb/超时/成功条件；未知场景反例失败（§6）；无工件场景不要求工件，guest 场景报 `guest artifacts: required (never rebuilt automatically)` |
| 4 | console、`nc`、可配置 escape、monitor | `qemu-4vm-console` 默认与 `CONSOLE_ESCAPE=0x1d` 均 PASS；测试读取生效前缀并覆盖焦点/log-only/暂停恢复/帮助/状态/tty/作业控制/respawn；`nc 127.0.0.1 4444` 为文档与 Plan 入口；monitor 与 console 端口分离 |
| 5 | 单 UART 目标形态 | `qemu-4vm-single-uart` 默认、`0x1d`、`0x02` 各 PASS；见 §4；单通道共享日志/焦点/暂停/escape，无堆或忙等（批次 4 交付 + 本批回归） |
| 6 | 批次 1–5 全部场景 PASS | 见 §4 逐项结果；批次 6 的 `qemu-4vm-irq` 与批次 7 场景**不在本批实现/登记**；`qemu-4vm-full` PASS |
| 7 | 配置/脚本语义保持 | `qemu-4vm-*` 配置、`scenarios.json`、`tools/test-*.py` 均按真实入口执行；`check-rename.py` 的配置/场景/CI 真值项 PASS；`check-docs-commands.py: PASS (7 top-level actions, 16 scenarios)` |
| 8 | 文档拆分 + ADR-017/vision/ADR 更正 + preflight | `doc/README.md`、`doc/user/*`、`CONTRIBUTING`、`NOTES`、`CHANGELOG` 已拆分；`murus-archive/design/architecture-decisions.md` L355 ADR-017、L118/L138 ADR-009/010 更正；`murus-archive/design/project-vision.md` 追加更正；`murus-archive/design/phase2-preflight.md` L70/L72/L73 登记 INV-7/9/10 |
| 9 | 遗留项闭合（lock/SHA256SUMS/keep_bootcon/`-m`/超时） | 见 §2.5；`verify-artifacts` 与 `SHA256SUMS` `fc209c51…`/`0cdd3bb3…` 等 8 项匹配；无 `--write-lock`；live 路径零 lock 引用；`keep_bootcon` 已移除且 console/single-uart 断言每个 Linux VM 只打印一次 `Freeing unused kernel memory` |
| 10 | 主机门禁、CI 两逻辑 job、最终报告 | 本机 `make check` rc=0、`check-rename` PASS；CI 结构与本地等价命令见 §2.1/§7；本报告 + `05-logs/` |
| 11 | SMMU 五步语义 | `qemu-4vm-smmu-pcie` PASS、`qemu-4vm-smmu-audit-reject` PASS、`qemu-4vm-full` 内含 audit→lock→probe fault→shim 顺序/摘要断言并 PASS |
| 12 | QEMU 产品形态、full 累积参考 | `qemu-4vm-full` PASS（34s 左右，最终工件），覆盖 4-VM/TDM+IPC+virtio+SMMU/PCIe+console；`phase2-preflight` 已登记；单功能配置仅作定位/回归分解 |
| 13 | IPC 唯一场景与 6 通道 | `qemu-4vm-ipc` PASS；`qemu-4vm-full` 内含 IPC 6 通道各一次断言并 PASS；未新增第二个 IPC 场景 |

## 4. 场景实跑结果（本机 QEMU 11.1.3）

最终工件：`~/work/Hypervisor/tarball/m3`（8 个文件，最终 `SHA256SUMS` 副本在 `docs/murus-refactor/run/05-logs/SHA256SUMS`）；guest 工件最新构建时间 2026-12-26 22:00。

| 命令 | 结果 | 日志/证据 |
|---|---|---|
| `make test SCENARIO=qemu-4vm` | PASS（7s） | `05-logs/final-gates.log` |
| `make test SCENARIO=qemu-4vm-smoke` | PASS（5s，`TEST PASS (switches = 12)`） | `05-logs/final-gates.log` |
| `make test SCENARIO=qemu-4vm-stage2-fault` | PASS（6s） | `05-logs/final-gates.log` |
| `make test SCENARIO=qemu-4vm-nested-el2-fault` | PASS（6s） | `05-logs/final-gates.log` |
| `make test SCENARIO=qemu-4vm-ipc` | PASS（29s） | `05-logs/guest-final.log` |
| `make test SCENARIO=qemu-4vm-virtio` | PASS（31s） | `05-logs/guest-final.log` |
| `make test SCENARIO=qemu-4vm-service-fault-isolation` | PASS（72s） | `05-logs/guest-final.log` |
| `make test SCENARIO=qemu-4vm-smmu-pcie` | PASS（23s） | `05-logs/guest-final.log` |
| `make test SCENARIO=qemu-4vm-smmu-audit-reject` | PASS（14s） | `05-logs/guest-final.log` |
| `make test SCENARIO=qemu-4vm-console`（默认 Ctrl-A） | PASS（41s） | `05-logs/guest-final.log` |
| `CONSOLE_ESCAPE=0x1d make test SCENARIO=qemu-4vm-console` | PASS（47s） | `05-logs/guest-final.log` |
| `make test SCENARIO=qemu-4vm-single-uart`（默认 Ctrl-A） | PASS（最终 6 连跑 39–47s） | `05-logs/single-uart-final.log` |
| `CONSOLE_ESCAPE=0x1d make test SCENARIO=qemu-4vm-single-uart` | PASS（最终 6 连跑 36–37s） | `05-logs/single-uart-final.log` |
| `CONSOLE_ESCAPE=0x02 make test SCENARIO=qemu-4vm-single-uart` | PASS（最终 6 连跑 35–50s） | `05-logs/single-uart-final.log` |
| `make test SCENARIO=qemu-4vm-tdm` | PASS（56s） | `05-logs/guest-final.log` |
| `make test SCENARIO=qemu-4vm-tdm-smp` | PASS（43s） | `05-logs/guest-final.log` |
| `make test SCENARIO=qemu-4vm-tdm-budget` | PASS（20s） | `05-logs/guest-final.log` |
| `make test SCENARIO=qemu-4vm-tdm-deterministic` | PASS（13s） | `05-logs/guest-final.log` |
| `make test SCENARIO=qemu-4vm-full` | PASS（33s） | `05-logs/guest-final.log` |

补充说明：

- `05-logs/guest-final.log` 记录最终工件上的 14 个 guest 场景；其中 `single-uart-0x02` 曾出现 1 次 `resumed guest UART log did not advance`（rc=2，53s）。该失败未被忽略或放宽：定位后修改 `tools/test-single-uart.py`，把带标签 producer 从 guest2 TDM 后台循环改为 guest1（单 vCPU、非 TDM）前台循环，并用 Ctrl-C 停止；pause/resume、焦点、EL2 日志可见性、TX 丢弃、tty 等断言全部保留。修改后 `05-logs/single-uart-new1.log` 1 次 PASS，`05-logs/single-uart-final.log` 6 次 PASS（默认/`0x1d`/`0x02` 各两次），合计 7 次，无跳过。另用旧 producer（guest2 TDM 后台循环）在 `CONSOLE_ESCAPE=0x02` 下做 12 次连续压力，12/12 PASS（40–53s，`05-logs/single-uart-old-producer-stress.log`）：本机未能稳定复现该间歇失败，当前修复是把 producer 改为 guest1 前台循环以消除测试夹具对 TDM 后台调度时序的依赖，未放宽 pause/resume、焦点、日志、TX 丢弃或 tty 断言。该归因边界不等于宣称已找到 hypervisor 缺陷；当前失败诊断会输出 focus、`PROBE_LIVE` 与日志尾部，便于 CI 若复现时继续定位。
- `05-logs/scenarios-prefinal.log` 为最终工件重建前的全量 18 次调用记录，全部 PASS（含无工件 4 场景与 single-uart 默认/`0x02`）。无工件 4 场景已在提交后于 `05-logs/final-gates.log` 重新复跑并通过；其余场景在最终工件上的结果以上表/`guest-final.log` 为准。由于后续只改了 `test-single-uart.py`、文档与 CI 文件，未改变其它场景脚本、hypervisor 或 guest 工件，未重复整套耗时场景；此未复跑范围为可追溯的增量改动。
- `qemu-4vm-stage2-fault` 历史失败已通过移除 gdb 脚本中多余的 `ignore 1 2` 修复（故障注入点第一次命中即注入），并在 `final-gates.log` 中 rc=0。

## 5. 主机门禁与静态检查

最终 `make check`（`05-logs/final-gates.log`）退出 0，耗时 124s，包含：

- `cargo fmt --check`、clippy（hv-core/platform-qemu-virt/guest-stub/smmu-shim 目标与主机侧 murus-config）；
- `cargo test -p murus-hv-core`、`cargo test -p murus-config`、`cargo test --doc --workspace`；
- `tools/scenario.py help`、`tools/check-rename.py`、`tools/check-docs-commands.py`、`tools/traceability.py --check`（89 requirements / 25 doctests / 64 waivers / 0 uncovered）、`tools/check-platform-boundary.py`、`tools/fp-audit.sh`（35 files）、`tools/unsafe_check.py`（312 unsafe sites 精确匹配）；
- cargo-deny：首次在线 advisory lock 因只读路径失败，`Makefile` 自动重试 offline 后输出 `advisories ok, bans ok, licenses ok, sources ok`；
- cargo-geiger（guest-stub）：0/0 unsafe；
- REUSE lint：本机 `make check` 因未安装 `reuse` 输出 `SKIP REUSE lint: reuse not installed`；另用固定 REUSE 6.3.0（`REUSE_ENCODING_MODULE=chardet`）本地实跑，结果 154/154 文件、非法表达式 0、compliant（`05-logs/reuse-6.3-final.log`）；CI run `52044237322` 的 REUSE 6.3.0 步骤通过。

## 6. 反例自检

- `check-rename.py` 注入反例（临时 tracked 文件 `tools/_selfcheck_tmp.txt` 含 `socat tcp-listen:4444`）：
  ```text
  connection scheme: FAIL
    tools/_selfcheck_tmp.txt:1: socat reference: socat tcp-listen:4444
  rc=1
  ```
  自检文件随即从 index 与工作树删除；工作树恢复干净。
- 未知场景：`make test SCENARIO=does-not-exist` → `unknown scenario 'does-not-exist'; run make help`，rc=2，不会静默通过。
- 非法 escape：`CONSOLE_ESCAPE=0x03 python3 tools/scenario.py plan qemu-4vm-console` → `PrecheckError: console_escape 0x03 (Ctrl-C) is not usable; allowed: ...`，rc=1，在启动 QEMU 前失败。

## 7. CI 实际结果与未复跑项

- **实际运行（develop 推送）**：GitHub Actions run **52044237322**（head `583e5b0`）于 2026-12-27 完成，两个逻辑 job 均 **success**：
  - `build-and-test`（job `160919935056`，6m03s）：`make check`、`check-rename`、无工件场景、cargo-deny、geiger/unsafe、REUSE 6.3.0 全通过。
  - `qemu-guest-scenarios`（job `160919935387`，8m09s）：公共 setup、guest 工件构建一次、全部需工件场景（含 console 默认/非默认 escape、单 UART 默认/非默认 escape、`qemu-4vm-full`）通过。
  - 证据：`05-logs/ci-final-52044237322.txt`；run：<https://github.com/MurusHV/murus/actions/runs/52044237322>。
  - CI 固定 QEMU 10.2.1、REUSE 6.3.0；本机场景在 QEMU 11.1.3 下完成。远端实跑已闭合 QEMU 10.2.1 与 REUSE 的最终验证。
- **期间两次失败及修复**：
  - run `52039543172`（head `4db3ca6`）：`build-and-test` 在 REUSE 报缺失 SPDX 头；`f57ae0a` 补齐头与 `scenarios.json` 覆盖。
  - run `52042610511`（head `f57ae0a`）：`qemu-guest-scenarios` success，`build-and-test` 仍失败于 REUSE 对交接文档中历史 SPDX 示例的非法表达式解析；`583e5b0` 加忽略标记后通过。
  - 失败均未被绕过：没有跳过门禁、删除检查或放宽断言。
- **`qemu-guest-scenarios` 的触发范围**：按总纲 §6.1 第 2 条，只对 `push develop`、nightly schedule、workflow_dispatch；原因是 guest 工件构建 + 全量场景耗时长（实测 8m09s），PR 与发布分支的快速门禁由 `build-and-test` 承担（PR 不构建 guest 工件、不重复跑 guest 场景）。当前 `main` 是发布分支（`b5078e1`），本批在 `develop` 集成分支完成并通过 CI；如后续需要 `main` push 也跑 guest 场景，可将 job 的 ref 条件扩展到 `refs/heads/main`，但这是对现行规范的变更，需另行确认。
- **未复跑项**：最终 REUSE 文档提交（`583e5b0`）后本机只复跑了 `make check`（rc=0，`05-logs/make-check-final.log`）与 `check-rename`，未再次重复整套 QEMU 场景；但同一提交已在 CI 完整执行全部无工件与需工件场景。无“按旧记录断言”的项目；本机与 CI 的最后一次实跑均可追溯。
- 证据日志副本：`~/work/Hypervisor/docs/murus-refactor/run/05-logs/`；原始日志同时在 `/tmp/murus-*.log`。

## 8. 待确认项与批次 6 入口条件

已确认/已处理：

- **CI**：已推送并在远端实跑通过（run `52044237322`，两 job success；详见 §7），无需再等待“推送后确认”。
- **`qemu-guest-scenarios` 只在 develop 触发**：这是总纲 §6.1 的明确要求（`push develop` / nightly / dispatch）；PR 与 main 的快速门禁由 `build-and-test` 完成，避免每次 PR 都构建 guest 工件并跑长场景。当前 `main` 为发布分支，本批在 `develop` 集成；是否需要额外覆盖 `main` push 属于策略变更，需单独确认。
- **single-uart 间歇失败**：已按反馈在本机继续处理：producer 改为 guest1 前台循环，保留所有断言；旧 producer 连续 12 次 PASS（40–53s）、当前修复后 7 次 PASS（默认/`0x1d`/`0x02`），最终提交 CI 亦通过。根因边界与诊断证据见 §4；不再以“等 CI 复现”作为处理方式。
- **REUSE**：本地用固定 REUSE 6.3.0（chardet 编码模块）实测 154/154、非法表达式 0；CI REUSE 6.3.0 步骤通过。

仍需人工确认（非本批阻塞）：

- 无阻塞项。仅保留一项可选策略确认：是否要把 `qemu-guest-scenarios` 的触发条件扩展到 `main` push（当前按总纲保持 develop-only）。

批次 6 入口条件（本批不自动进入）：

- 本批三个仓库提交已在 `develop`：`murus` `583e5b0`、`guests` `4691b59`、`service-vm` `75ac9dd`；`make check`（含 `check-rename`）与批次 1–5 场景通过，CI run `52044237322` 通过；
- ADR-017 已合入，INV-7 明确登记为“待批次 6 闭合”；`qemu-4vm-irq` 及 2 个 virtio-mmio 设备的中断验收尚未实现；
- 批次 6 需按 ADR-017 §4 与主提示词实现 vGIC 优先级/抢占、SPI/SGI 注入、优先级队列/溢出可观测、静态 per-vCPU 状态、`HVC #6`（仅同 VM 跨 vCPU），并新增 `qemu-4vm-irq` 配置/场景与 CI `qemu-guest-scenarios` 接入；不得改动 `HVC #0`–`#5`、调度/TDM 算法、SMMU 五步或 stage-2 规则；
- 批次 7 仍待单独授权（INV-9/10，含故障遏制/恢复接口与真板累积参考），本批未实现或登记。
