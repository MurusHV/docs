<!-- SPDX-FileCopyrightText: 2026 Murus contributors -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
# 会话 2 报告：命名前置清理

- 会话提示词：[`02-会话2-命名前置清理.md`](../../murus-archive/prompts/distinct-images-2026-12-30/02-会话2-命名前置清理.md)
- 规范真值：`review` 仓库 commit `c134faaf68e8d5fcade899eef470262ada161ed7` 的 `handoff-20261229-four-vm-distinct-images.md`（本地只读）
- 执行日期：2026-12-30（Asia/Shanghai）；停点：本报告写完即停止，未开始会话 3（M6 镜像外置）或任何 M6 代码改动。

## 1. 基线与提交

### 开始基线（2026-12-30）

| 仓库 | 分支 | HEAD | 工作树 |
| --- | --- | --- | --- |
| `docs` | `develop` | `f1efb901419e9a29474832f1685f994d6e49c17e` | 干净 |
| `murus` | `develop` | `40bd417f5e62501f53ca41435aa3c11c2a939a10` | 干净 |
| `guests` | `develop` | `d466787a55655ac729343f6d81babb18262e86af` | 干净 |
| `service-vm` | `develop` | `aba1e38c1c48166f18c4b688714e2f3e9d5cd03a` | 干净 |
| `review` | `main` | `c134faaf68e8d5fcade899eef470262ada161ed7` | 干净（只读，未改） |

### 本会话提交

- **`murus` / `develop`**：`83a6055f598e25a9cb1bc91dcb65ddf4cddfdd2d`（`refactor: use semantic names for artifacts and host features`）。
- **`guests` / `develop`**：`d2e7f2c67b43d6d919d969f83450501cd415c9e7`（`refactor: point artifact outputs at tarball/artifacts`）。
- **`service-vm` / `develop`**：`7e3cd86882a5a8a277b3bc42a05aa33e35275d86`（`refactor: point artifact outputs at tarball/artifacts`）。
- **`docs` / `develop` 交付 commit（设计现行文档路径更新）**：`3ced1332d330d625ecaffdaa9639d07db7f2875c`（`docs: point design guides at semantic artifact directory`）。
- **`docs` 报告与进度索引提交**：本报告与 [`README.md`](../README.md) 进度表更新在交付 commit 之后单独提交（不 amend）。报告无法自引用其所在提交 hash；结束时 `docs` HEAD 以 `git -C docs log --oneline -1` 为准。
- **双推状态**：`murus`/`guests`/`service-vm` 已双推 `github` 与 `gitee` 并 `git ls-remote` 复验一致（见 §4）；`docs` 交付 commit 与报告提交随后双推并复验。
- `review` 未做任何修改。

## 2. 改动清单

### 2.1 产物目录名决策

工作区根 `tarball/m3` 已迁移为 **`tarball/artifacts`**（`mv`，未触碰 `tarball/build` 及内核/BusyBox 缓存 tarball）。该目录不提交 Git。

### 2.2 `murus`（39 文件，+163/−165）

| 类别 / 文件 | 改动摘要与原因 |
| --- | --- |
| `tools/check-rename.py` | 第 208 行 `tarball/m3/Image` 断言改为 `tarball/artifacts/Image`，保持检查强度；旧文件名 denylist（`test-m3.py`、`m3.toml` 等）保留不动。 |
| `scenarios.json`、`tools/testlib.py` | artifact 目录引用改为 `../tarball/artifacts` / `WORKSPACE/tarball/artifacts`。 |
| `README.md`、`CONTRIBUTING.md`、`doc/user/quickstart.md`、`doc/user/troubleshooting.md` | 文档中的产物路径改为 `tarball/artifacts`。 |
| `crates/platform-qemu-virt/config/*.toml`（11 个） | `image = "../../../../tarball/m3/Image"` → `tarball/artifacts/Image`；并按语义名更新 `[hypervisor] name`（见 §3）。 |
| `crates/hv-core/src/{arch/fp.rs,arch/sysregs.rs,boot.rs,config.rs,image.rs,platform.rs,scheduler.rs,smmu.rs,virtio.rs,vm.rs}` | 去除源码注释中的 `(M1)`–`(M5)` 里程碑标记；按语义重命名主机 PCIe 相关标识（`have_m4`→`have_host_pcie`、`m4_fields`→`host_pcie_fields`、`M4_DEVICES`→`HOST_PCIE_DEVICES`、`m4_stream_table`→`host_pcie_stream_table`、`m4_config`→`pcie_config`、`accepts_valid_m4_config`→`accepts_valid_pcie_config`、`rejects_partial_m4_configuration`→`rejects_partial_pcie_configuration`）；错误文案去掉 `(M4)` 后缀，测试负载 `m4-test-payload`→`pcie-test-payload`。 |
| `crates/config-tool/src/{dtb.rs,lib.rs}`、`crates/config-tool/tests/{fixtures/README.md,negative_fixtures.rs}` | 同步清除注释/断言中的里程碑标记。 |
| `crates/guest-stub/src/main.rs`、`crates/platform-qemu-virt/{build.rs,linker.ld,src/lib.rs,src/timer.rs}`、`crates/smmu-shim/src/{entry.s,main.rs}` | 注释与构建配置中的里程碑标记清理（仅注释/说明文字，无行为改动）。 |

### 2.3 `guests`（11 文件，+31/−31）

| 文件 | 改动摘要与原因 |
| --- | --- |
| `README.md`、`kernel/README.md`、`kernel/patches/README.md` | `tarball/m3` → `tarball/artifacts`；`M3`/`M4` 描述改为角色/功能语义表述。 |
| `kernel/murus-defconfig` | 注释 `# M4 host net backend...` 去除里程碑编号。 |
| `scripts/build-all.sh`、`build-initramfs.sh`、`build-kernel.sh`、`build-rootfs.sh`、`build-tests.sh` | 默认 `OUT_DIR` 改为 `tarball/artifacts`；构建注释去除 `M3` 字样。 |
| `scripts/verify-artifacts.py` | docstring 去掉 `M3`；`DEFAULT_OUT` 改为 `WORKSPACE_ROOT / "tarball" / "artifacts"`。 |
| `tests/vsock-echo.c` | 注释改为 `Minimal guest vsock smoke test for the Murus service VM.` |

### 2.4 `service-vm`（7 文件，+20/−20）

| 文件 | 改动摘要与原因 |
| --- | --- |
| `README.md` | 产物路径改为 `tarball/artifacts`；`M3`/`M4` 文案改为语义表述；小节标题去掉 `(M3)`。 |
| `busybox/README.md`、`rootfs/README.md`、`rootfs/usr/bin/README.md` | 产物路径与 `M3` 语义表述更新。 |
| `daemon/murus-service.c` | 注释去掉 `M3`/`M4` 里程碑标记，保留语义说明。 |
| `scripts/build-busybox.sh`、`build-service.sh` | 默认 `OUT_DIR` 改为 `tarball/artifacts`。 |

### 2.5 `docs`（设计现行文档 3 文件 + 本报告/索引）

| 文件 | 改动摘要与原因 |
| --- | --- |
| [`murus-archive/design/toolchain-setup.md`](../../murus-archive/design/toolchain-setup.md) | 现行指南中的 `tarball/m3/SHA256SUMS`、产物目录与 Makefile 依赖路径改为 `tarball/artifacts`。 |
| [`murus-archive/design/phase2-preflight.md`](../../murus-archive/design/phase2-preflight.md) | 现行检查项中的 SHA256SUMS 路径改为 `tarball/artifacts`。 |
| [`murus-archive/design/aou-assumptions.md`](../../murus-archive/design/aou-assumptions.md) | `EVID-M3-IPC-LINUX` 证据记录中的路径改为 `tarball/artifacts`；证据 ID 保留（历史证据命名不改写）。 |
| [`murus-distinct-images/run/02-report.md`](../run/02-report.md) | 本报告（新增）。 |
| [`murus-distinct-images/README.md`](../README.md) | 进度表会话 2 行状态改为「已完成」，填入 docs 交付 commit。 |

未改写（按提示词要求）：`CHANGELOG.md`、`NOTES.md`、ADR 正文（含 ADR-019 决定 7 的原文）、`murus-archive/refactor-2026-12-22/`、历史审计与历史会话报告。`m3-c3` IPC 负载与 `check-rename.py` 旧文件名 denylist 保留。

## 3. 决策与契约登记

1. **产物目录语义名 = `tarball/artifacts`**（工作区根，不入 Git）。在本报告中已登记，后续会话（会话 3–6）依赖此路径。未使用里程碑编号命名。
2. **`[hypervisor] name` 语义名映射**：

   | 配置文件 | 旧 name | 新 name |
   | --- | --- | --- |
   | `qemu-4vm-virtio.toml` | `m3` | `virtio` |
   | `qemu-4vm-smmu-pcie.toml` | `m4` | `smmu-pcie` |
   | `qemu-4vm-smmu-audit-reject.toml` | `m4-sa003` | `smmu-audit` |
   | `qemu-4vm-tdm.toml` | `m5` | `tdm` |
   | `qemu-4vm-tdm-budget.toml` | `m5` | `tdm-budget` |
   | `qemu-4vm-service-fault-isolation.toml` | `m3-sa004` | `service-fault-isolation` |

3. **镜像标识 / 配置 / 场景元数据**：场景名 `qemu-4vm-*`、`[hypervisor] version = 1`、`image` 路径（`tarball/artifacts/Image`）保持不变；只改上述 `name` 值，不引入 `Platform` trait 或配置模式改动。
4. **实际配置数量为 11 个**（提示词写「12 个」为按实际文件数更新），全部 `qemu-4vm-*.toml` 已更新 `image` 路径。
5. **源码标识重命名契约**：`have_host_pcie`、`host_pcie_fields`、`HOST_PCIE_DEVICES`、`host_pcie_stream_table`、`pcie_config` 为后续会话/测试引用名；错误文案不再含 `(M4)`。
6. **`check-rename.py` 旧文件名 denylist 保持原样**（用于防回归 `test-m3.py`、`m3.toml` 等旧命名再出现）。
7. **IPC 负载 `m3-c3` 保留**（属于接口约定的实际负载，不是目录/标识命名）。

## 4. 验证证据

| 命令（原文） | 期望 rc 语义 | 关键输出 |
| --- | --- | --- |
| `cat docs/murus-archive/prompts/distinct-images-2026-12-30/02-会话2-命名前置清理.md` | 读取提示词 | 已读取全部要求。 |
| `ls -la tarball/m3` | 探测产物存在 | 11 个文件（含 `Image`、`SHA256SUMS`、`murus-service.new` 等）。 |
| `mv tarball/m3 tarball/artifacts` | rc 0，旧目录消失 | `tarball/m3` 不存在；`tarball/artifacts` 11 个文件保留。未触碰 `tarball/build`。 |
| `cd guests && ./scripts/verify-artifacts.py --out-dir ../tarball/artifacts --write-sums` | rc 0；结构校验通过并写 SHA256SUMS | `verify-artifacts: wrote /Users/aningsk/work/Hypervisor/tarball/artifacts/SHA256SUMS`；`Image magic/text_offset, embedded initramfs, BusyBox/murus-service/vsock-test static ELFs, ext2 superblock and Murus wrapper OK`；9/9 工件 SHA256 输出。 |
| `make -C murus check` | rc 0 | `check-rename: PASS (role names, connection scheme, escape, config truth, scenarios, CI, docs)`；`docs commands: PASS (7 top-level actions, 19 scenarios)`；`traceability: 97 requirements, 26 doctests, 71 waivers, 0 uncovered`；`platform boundary: PASS`；`fp-audit: OK scanned 39 file(s)`；`OK: 369 unsafe sites match the inventory exactly`；`advisories ok, bans ok, licenses ok, sources ok`（本地 advisory DB 锁只读警告非致命）；`SKIP REUSE lint: reuse not installed`。 |
| `make -C murus test SCENARIO=qemu-4vm-virtio` | rc 0，场景 PASS | `RESULT: PASS (scenario=qemu-4vm-virtio)`；`condition met in 16.3s`；`generic guest labels; net/vsock PASS; no guest fault`。QEMU 11.1.3（本机）/10.2.1（CI）参见场景元数据；gdb 未要求/未使用。 |
| 复扫：`for r in murus guests service-vm docs; do (cd $r && git grep -nE 'tarball/m3\\|tarball\\\\\\\\m3' -- . ':!CHANGELOG.md' ':!NOTES.md' ':!murus-archive/refactor-2026-12-22' ':(exclude)target' ':!Cargo.lock' \|\| echo "(none)"); done` | 代码/配置/现行文档无残留 | `murus`/`guests`/`service-vm` 均 `(none)`；`docs` 仅剩历史/档案记录（`murus-archive/audits/phase1-audit.md`、ADR-019 正文 `architecture-decisions.md:429`、`prompts/`、`murus-refactor/run/*` 历史报告），按提示词不改写；会话 1 报告中的历史引述也保留。 |
| `git -C <repo> push github develop && git -C <repo> push gitee develop` + `git ls-remote` | rc 0；两远端同 hash | `murus`：两远端 `83a6055f...`；`guests`：两远端 `d2e7f2c6...`；`service-vm`：两远端 `7e3cd868...`；`docs` 交付 commit `3ced1332...` 与报告提交随后双推复验。 |
| `git -C <repo> status --short` | 无输出（干净） | 各实现仓库提交后干净；`docs` 在本报告提交后干净。 |

## 5. 未完成项、偏差与风险

1. **产物未重建**：本会话只做了目录迁移 + `verify-artifacts.py --write-sums` 校验；未执行 `guests/scripts/build-all.sh` 重新编译（构建脚本路径已更新，后续需要时可用新目录重建）。`tarball/artifacts/murus-service.new` 为遗留文件，未删除。
2. **提示词称 12 个配置，实际 11 个** `qemu-4vm-*.toml`；已按实际文件全部更新。
3. **docs 历史记录仍有 `tarball/m3`**：位于审计/ADR 正文/提示词/历史会话报告，符合「历史证据不改写」要求；后续会话不要把这些当作现行路径。
4. **`review` 未改动**：本轮无审阅/提交到 `review`。
5. **本地 cargo advisory DB 锁只读警告**：`make check` 中 cargo-deny 打印 `failed to acquire advisory database lock`，但随后 `advisories ok, bans ok, licenses ok, sources ok` 且命令 rc 0；属环境性警告。
6. **QEMU 版本差异**：本机实跑为 QEMU 11.1.3，CI 验收环境为 10.2.1；本报告只记录本机 PASS，CI 结果需下次流水线确认。
7. **停点遵守**：未开始会话 3 / M6 镜像外置，未改镜像源模型 / `Platform` trait / 配置模式。

## 6. 下一会话（会话 3：M6 镜像外置）入口条件

- **必须先读**：本报告 `docs/murus-distinct-images/run/02-report.md`、会话 3 提示词 `murus-archive/prompts/distinct-images-2026-12-30/03-会话3-M6镜像外置.md`、`review/handoff-20261229-four-vm-distinct-images.md` §0/§1/§5/§6、ADR-019 决定 7。
- **产物目录**：工作区根 **`tarball/artifacts/`**，含 9 个受校验工件：`Image`、`guest-linux.img`、`initramfs.cpio.gz`、`busybox`、`murus-service`、`vsock-test`、`murus-ipc-test`、`murus-irq-test`、`rootfs.ext2`，以及生成的 `SHA256SUMS`（不跟踪）。另遗留 `murus-service.new`。
- **实现语义名**：主机 PCIe 相关标识已改为 `have_host_pcie` / `host_pcie_fields` / `HOST_PCIE_DEVICES` / `host_pcie_stream_table` / `pcie_config`；配置 `[hypervisor] name` 已按 §3 映射；场景名 `qemu-4vm-*` 不变。
- **仓库基线**：`murus` `83a6055f`、`guests` `d2e7f2c6`、`service-vm` `7e3cd868`、`docs` 交付 commit `3ced1332`（以实际 HEAD 为准），均已双推并干净。
- **已知注意点**：`tools/check-rename.py` 的旧文件名 denylist 与 `m3-c3` IPC 负载是有意保留的；`tarball/artifacts/SHA256SUMS` 是未跟踪构建产物，校验走 `guests/scripts/verify-artifacts.py`；`make check` 和场景测试均须继续通过。
