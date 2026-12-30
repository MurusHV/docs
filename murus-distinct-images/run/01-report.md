<!-- SPDX-FileCopyrightText: 2026 Murus contributors -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
# 会话 1 报告：ADR-019 合入与 docs 同步落档

- 会话提示词：[`01-会话1-ADR合入与同步文档.md`](../../murus-archive/prompts/distinct-images-2026-12-30/01-会话1-ADR合入与同步文档.md)
- 规范真值：`review` 仓库 commit `c134faaf68e8d5fcade899eef470262ada161ed7` 的 `handoff-20261229-four-vm-distinct-images.md`（本地只读）
- 执行日期：2026-12-30（Asia/Shanghai）；停点：本报告写完即停止，未开始会话 2 或 M6 代码改动。

## 1. 基线与提交

### 开始基线（2026-12-30）

| 仓库 | 分支 | HEAD | 工作树 |
| --- | --- | --- | --- |
| `docs` | `develop` | `28bc72bd1ccbed3177b8366da1bd69568915c8ca` | 干净 |
| `murus` | `develop` | `40bd417f5e62501f53ca41435aa3c11c2a939d10` | 干净（跟踪 `gitee/develop`） |
| `guests` | `develop` | `d466787a55655ac729343f6d81babb18262e86af` | 干净 |
| `service-vm` | `develop` | `aba1e38c1c48166f18c4b688714e2f3e9d5cd03a` | 干净 |
| `review` | `main` | `c134faaf68e8d5fcade899eef470262ada161ed7` | 干净（跟踪 `gitee/main`） |

- `review` HEAD 与提示词要求的 handoff commit 一致。
- `docs` 实际 HEAD 比 handoff 快照 `98d484d` 新 3 个提交（`bc1d1e6` prompts、`65a7e71` untracked handoff report handling、`28bc72b` session reports），已记录实际值，未回退或覆盖。
- 开工检查 `docs/murus-archive/design/architecture-decisions.md` 现状到 ADR-018、ADR-019 尚未合入；`project-vision.md`、`phase2-preflight.md`、`aou-assumptions.md`、`platform-trait-freeze.md`、`architecture-freeze.md` 均存在，与 handoff 无冲突。

### 本会话提交（`docs` / `develop`）

- **交付 commit（ADR-019 与文档同步）**：`9a572ccaa7565c63aa93dba31ad5b19b9615313b`（`docs(adr): add ADR-019 four distinct VM images`），包含 ADR-019 合入与 5 个现行文档同步。
- **报告与进度索引提交**：本报告与 [`README.md`](../README.md) 进度索引更新在交付 commit 之后单独提交（不 amend）。报告无法自引用其所在提交 hash；**结束时 `docs` HEAD 以 `git -C docs log --oneline -1` 为准**，应为该报告提交。
- **双推状态**：`github` 与 `gitee` 的 `develop` 均已从 `28bc72b` 推至 `9a572cc`；报告/索引提交随后同样双推并 `git ls-remote` 复验（结果见 §4 与最终答复）。
- 本会话 `murus`/`guests`/`service-vm`/`review` 未做任何修改（HEAD 保持上表值）。

## 2. 改动清单

| 文件 | 改动摘要 |
| --- | --- |
| [`docs/murus-archive/design/architecture-decisions.md`](../../murus-archive/design/architecture-decisions.md) | 在 ADR-018 之后追加 ADR-019「4-VM 各自独立系统镜像（外置镜像源 + 按角色构建）（2026-12）」。去除草案头部的起草区位置说明 blockquote；保留状态/背景/决定/备选/后果/里程碑/证据结构。状态取值 **草案（2026-12-29）**。ADR-001..018 正文未改写。无 refactor-2026-12-22 链接；证据引用为纯文字；未保留草案副本。 |
| [`docs/murus-archive/design/project-vision.md`](../../murus-archive/design/project-vision.md) | 路线图在 Phase 1 与 Phase 2 之间新增「Phase 1.5 QEMU 产品形态补全（M6–M9）」行；4-VM 表后的说明处追加 2026-12-30 日期说明（M5 占位共享镜像 → 独立镜像目标形态，vCPU/内存/绑定/关键性不变）。 |
| [`docs/murus-archive/design/phase2-preflight.md`](../../murus-archive/design/phase2-preflight.md) | 新增「真板引导器/分区加载（ADR-019 新增，未完成前置项）」小节，列出 staging 物理布局、引导器加载契约、失败出口、staging 不映射 guest stage-2、四条重载路径共用校验、独立镜像构建/可替换性、Phase 2 真实镜像复核 **共 7 项，全部未勾选**；未提前勾选任何 M6–M9 收口项。 |
| [`docs/murus-archive/design/aou-assumptions.md`](../../murus-archive/design/aou-assumptions.md) | 追加 AOU-038（staging 由可信平台/引导器一次预置）、AOU-039（EL2 装载前读取并校验 staging 镜像）、AOU-040（staging 不映射进任何 guest stage-2）、AOU-041（冷启动/CPU_ON/复位重建/外部重启四条重载路径共用校验且 SMMU 两阶段次序不变）。均标注 ADR-019 草案，证据状态为待 M6–M8 落地回填、Phase 2 真板待验；未改写既有 AOU-001..037。 |
| [`docs/murus-archive/design/platform-trait-freeze.md`](../../murus-archive/design/platform-trait-freeze.md) | 末尾追加 2026-12-30 说明：ADR-019 预期不改 `Platform` trait、不在 `platform-trait-1.3.0` 冻结变更面内；实施确需接口时按 EVOLUTION 追加默认实现并升版本；不改写冻结正文与 Changelog。 |
| [`docs/murus-archive/design/architecture-freeze.md`](../../murus-archive/design/architecture-freeze.md) | 判定镜像源模型**触及**冻结面，追加 2026-12-30 说明：触及「静态分区与配置驱动」「Linux guest 平台」中镜像来源/内嵌方式一面；说明冻结机制语义保持不变、ADR-019 仍为草案且不构成实现证据；未改写冻结历史正文与既有批次说明。 |
| [`docs/murus-distinct-images/run/01-report.md`](../run/01-report.md) | 本报告（新增）。 |
| [`docs/murus-distinct-images/README.md`](../README.md) | 进度表会话 1 行状态改为「已完成」，交付 commit 填 `9a572cc`（即报告所述交付 commit；报告/索引自身的提交 hash 无法自引用，见 §1）。 |

未改文件（按提示词要求）：`docs/murus-archive/design/requirements.md` 与 `docs/murus-archive/design/traceability-report.md`。新需求 ID/E1 对账属于 M6–M8 各批，本会话不虚添实现证据。

## 3. 决策与契约登记

### 本会话定案/登记项

1. **ADR-019 状态 = 草案（2026-12-29）**。依据：工作区草案原件与 handoff 均表明其仍为草案，M6–M9 未实施、无新证据；文档记录中没有负责人裁决。因此不写「已裁决」。状态行同时注明「已合入本文档归档」，开发里程碑 M6–M9 的细节指向 2026-12-29 的 4-VM 独立镜像移交文档（纯文字，不作 ADR 正文链接）。
2. **镜像源模型（后续 M6–M9 依赖）**：
   - 每 VM 系统镜像由平台/引导器一次预置到静态配置声明的物理内存 staging 区；`murus` ELF 不再 `include_bytes!` guest 镜像；每 VM 的 DTB 仍为构建期静态嵌入。
   - staging 布局来自构建期静态配置（基址、长度上限、期望 kind）；EL2 装载前校验 MURU 头（magic/version/header_size/alignment/payload_size 与 64 MiB 上限/bounds/CRC-32）并校验 kind 与 VM kind 匹配、payload 不超 staging 长度上限；任一失败整机拒绝启动（`[Murus] config error: invalid image` + 非 0 退出），不得部分启动。
   - staging 与 hypervisor ELF、EL2 栈（保留 `0x4F000000` 栈顶）、locked stage-2 池（`0x4F100000`）、全部 VM 分区、MMIO/ECAM、共享区不重叠；**不映射进任何 guest stage-2**（INV-2 追加确认）。
   - 冷启动、PSCI `CPU_ON` 二次拉起、`reset_vm` 重建（含 ADR-018 外部重启）、SMMU owner 锁定后现场装载四条路径共用同一「校验 + 拷贝」实现；重载来源统一为 staging。
   - SMMU 两阶段次序不变：`service` Linux 镜像仍在审计、锁定与锁定后写探测完成后装载；平台预置 staging 不算写入分区。
   - 本 ADR 预期不改 `Platform` trait；实施确需平台接口时按 EVOLUTION 追加带默认实现的方法并升版本，登记 `platform-trait-freeze.md`。
   - 实现代码/目录/脚本/测试/配置/产物目录/镜像标识须用角色或功能语义名，不得用里程碑编号；`tarball/m3` 等现存命名由会话 2 及后续统一改名，历史记录不改写。
3. **AOU 编号与证据 ID（后续回填用）**：
   - AOU-038 → `EVID-IMAGE-STAGING`（staging 一次预置 + 不映射 guest stage-2 的证据）
   - AOU-039 → `EVID-IMAGE-VALIDATE`（启动期镜像格式/kind/边界/CRC 校验及整机拒绝负例）
   - AOU-040 → `EVID-IMAGE-STAGING`（与 AOU-038 共用；映射断言）
   - AOU-041 → `EVID-IMAGE-RELOAD`（四条重载路径共用校验、SMMU 序列与既有重启场景回归）
   - 证据状态：**均未实现/未取得**。QEMU 证据待 M6–M8 落地后回填；Phase 2 真板引导器/加载契约待验。未写成已成立实现事实。
4. **`phase2-preflight.md` 新增 7 项未完成前置项**（均为 `- [ ]`），M6–M9 收口后再逐项勾选；本会话未勾选任何里程碑收口项。
5. **architecture-freeze 判定**：触及冻结面（镜像来源/内嵌方式、配置校验器新增静态布局项），已按提示词附录追加说明；冻结机制语义未改，历史正文未改。
6. **requirements.md / traceability-report.md**：未新增需求 ID、未做 E1 对账；留待 M6–M8 各批按实际实现与场景证据回填。

## 4. 验证证据

本会话只改 `docs`，按提示词**不运行** `murus`/`guests` 构建或测试；未使用 QEMU/gdb，因此无 QEMU/gdb 版本参与。

| 命令（原文） | 期望 rc 语义 | 关键输出 |
| --- | --- | --- |
| `git -C docs status -sb && git -C docs rev-parse HEAD && git -C docs log --oneline -3` | rc 0；无未预期修改 | 开始：`## develop`、`28bc72bd1ccbed3177b8366da1bd69568915c8ca`、最近提交 `28bc72b`/`65a7e71`/`bc1d1e6`；工作树干净 |
| `git -C docs diff --stat`（提交前） | rc 0 | 6 files changed, **92 insertions(+)**；仅 `murus-archive/design/{aou-assumptions,architecture-decisions,architecture-freeze,phase2-preflight,platform-trait-freeze,project-vision}.md` |
| `grep -n "起草区位置\|随移交\|refactor-2026-12-22" murus-archive/design/{...}.md` | 期望**无输出**（rc 1 表示未匹配，不是失败） | 无输出 |
| `grep -n "\.\./\.\./murus/" murus-archive/design/*.md` | 期望无输出（rc 1） | `no ../../murus/ links`（用 `\|\|` 回显，确认无工作区专用链接） |
| python3 相对链接检查（提取 6 个改动文档中的本地 Markdown 链接目标并解析存在性） | 期望 `bad relative links: none` | `bad relative links: none`（含新增的 `../../murus-distinct-images/README.md`） |
| `git -C docs add <6 个文件>` + `git -C docs commit -m "docs(adr): add ADR-019 four distinct VM images"` | rc 0 | `9a572ccaa7565c63aa93dba31ad5b19b9615313b` |
| `git -C docs push github develop && git -C docs push gitee develop` | rc 0 | `28bc72b..9a572cc  develop -> develop`（两远端） |
| `git -C docs ls-remote github refs/heads/develop; git -C docs ls-remote gitee refs/heads/develop` | rc 0，两行同 hash | `9a572ccaa7565c63aa93dba31ad5b19b9615313b	refs/heads/develop`（两远端一致） |

- 说明：报告与进度索引的单独提交在 §1 所述最终提交中完成，其推送与 `ls-remote` 复验在会话末尾执行（不 amend，故 hash 不写入本报告正文）。

## 5. 未完成项、偏差与风险

1. **ADR-019 仍为草案**：未见负责人裁决，故状态写「草案」。若负责人后续裁决为通过，需更新状态与相关说明（并保持历史记录口径），由后续会话/负责人处理。
2. **AOU 证据尚未取得**：提示词要求「分清 QEMU 当前证据与真板待验」；实际 M6–M9 尚未实施，仓库中不存在 staging 镜像源实现，因此 AOU-038..041 的 QEMU 证据同样只能标为「待 M6–M8 落地后回填」，没有可引用的当前 QEMU 正向证据。未把 ADR 设计意图写成既有实现事实。
3. **architecture-freeze 触及判定**：本会话判为「触及」，依据是镜像来源/内嵌方式属于已冻结「静态分区与配置驱动」「Linux guest 平台」一面，且配置校验器将新增静态布局项；因此追加了说明。若负责人认为仅属机制扩展、不判为触及冻结面，可在确认后移除该追加说明；该说明本身未改历史正文，且明确指出 ADR-019 仍为草案、非实现证据。
4. **`platform-trait-freeze.md`**：仅追加 2026-12-30 预期说明；`platform-trait-1.3.0` 仍是当前冻结版本。实施阶段若确需平台接口，按 EVOLUTION 追加默认方法并升版本，届时需同步 `platform-trait-freeze.md` 与 `check-platform-boundary.py` 允许清单（如涉及契约类型）。
5. **requirements.md / traceability-report.md 未改**：按提示词留待 M6–M8 添加需求 ID 与 E1 对账，不伪造结果；ADR-019 决定 7 中提到的「新稳定错误码」也只在实施时分配并同步。
6. **草案原件**：工作区根 `ADR-019-四VM四种独立系统镜像-草案.md` 仍由负责人处理；`docs` 或其他仓库未保留草案副本。
7. **停点遵守**：未执行会话 2（命名前置清理）、未做 M6 代码改动；未改动 `murus`/`guests`/`service-vm`/`review`。

## 6. 下一会话（会话 2：命名前置清理）入口条件

- **必须先读**：本报告 `docs/murus-distinct-images/run/01-report.md`、会话 2 提示词 [`02-会话2-命名前置清理.md`](../../murus-archive/prompts/distinct-images-2026-12-30/02-会话2-命名前置清理.md)、`review/handoff-20261229-four-vm-distinct-images.md` §0/§1/§5/§6、已合入 `docs/murus-archive/design/architecture-decisions.md` 的 ADR-019（尤其决定 7「命名与产物目录」）。
- **前序产物**：ADR-019 已在 `architecture-decisions.md`（状态为草案）；AOU-038..041 已登记（证据待 M6–M8 回填）；`phase2-preflight.md` 已新增全未勾选的「真板引导器/分区加载」前置项；`project-vision.md` 已加 Phase 1.5 行与 4-VM 日期说明。
- **`docs` 基线**：`develop` 上包含交付 commit `9a572cc` 及本报告/README 索引提交（以 `git -C docs rev-parse HEAD` 为准）；`github` 与 `gitee` 应同步到该 HEAD，开工先 `git status -sb` 确认干净。
- **本会话定案约束**：镜像源目标模型为 staging 外置 + 按 VM kind 校验 + 不映射 guest stage-2 + 四条重载路径共用校验 + SMMU 两阶段次序不变 + 预期不改 `Platform` trait；实现命名须用角色/功能语义名，不得用里程碑编号（`M*`/`m*`）；`tarball/m3` 等现存名称由会话 2/后续按 handoff 与 prompt 统一改，历史证据不改写。
- **已知注意点**：`architecture-freeze.md` 已按「触及」追加说明，后续会话不要再改写其历史正文；`platform-trait-freeze.md` 任何版本变更须按 EVOLUTION 规则登记；AOU 证据在 M6–M8 实现前不得提前写为已取得。

## 7. 2026-12-30 后续状态更新（负责人裁决）

- 负责人在会话后确认认可 ADR-019，ADR-019 状态条目已更新为「已裁决（2026-12-30，负责人确认认可；草案 2026-12-29）」。
- 同步更新 AOU-038～041 的标题与证据状态措辞：去掉「草案」表述，证据状态改为「ADR-019 已于 2026-12-30 裁决（M6–M9 尚未实施），QEMU 证据待回填」；证据内容与待验状态不变。
- `architecture-freeze.md` 与 `platform-trait-freeze.md` 中 2026-12-30 追加说明的「草案」措辞同步去掉。
- 本报告 §1–§6 保留会话当时的事实记录，不改写；本节记录其后的裁决更新。
