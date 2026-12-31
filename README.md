<!-- SPDX-FileCopyrightText: 2026 Murus contributors -->
<!-- SPDX-License-Identifier: CC-BY-NC-SA-4.0 -->
# Murus 文档仓库（docs）

本仓库存放采用 CC BY-NC-SA 4.0 的独立文档与采用 Apache-2.0 的文档：前者为 **AVPS（Automotive Virtual Platform Specification）中文整理版**（`avp-zh/`）；后者包括 **2026-12-22 Phase 1 重构的执行记录**（`murus-refactor/`）、**2026-12-30 4-VM 独立镜像会话执行记录**（`murus-distinct-images/`）与 2026-12-28 自 `murus/doc/` 迁出的设计、审计、调研、提示词与重构交接包（`murus-archive/`）。

> 工作区包含 `murus`、`guests`、`service-vm`、`manifest`、`docs`、`review` 六个仓库；完整的仓库下载、工具链准备、guest 工件构建与验证命令见 [`manifest/README.md`](../manifest/README.md)。本仓库保存文档与归档材料，不参与代码构建。

> 许可边界：`avp-zh/` 为 CC BY-NC-SA 4.0（署名-非商业性使用-相同方式共享 4.0 国际），**禁止商业使用**，不得并入 Apache-2.0 的 `murus` 仓库；`murus-refactor/` 与 `murus-archive/` 均为 Apache-2.0，与 `murus` 许可兼容，可由 `murus` 引用。详见下文「许可与署名」。

## 当前内容

| 路径 | 内容 | 许可 |
| --- | --- | --- |
| [`avp-zh/automotive-virtual-platform-specification-zh.md`](./avp-zh/automotive-virtual-platform-specification-zh.md) | 车载虚拟平台规范（AVPS）中文整理版，保留原规范章节结构与 `AVPS-XXX-N` 需求编号 | CC BY-NC-SA 4.0 |
| [`murus-refactor/run/`](./murus-refactor/run/) | 2026-12-22 Phase 1 重构：批次 0 契约与坐标计划、批次 1–7 完成报告，以及各批次的构建/测试/CI 证据日志 | Apache-2.0 |
| [`murus-distinct-images/`](./murus-distinct-images/) | 2026-12-30 4-VM 独立系统镜像（ADR-019 / M6–M9）：开发机会话执行报告（`run/01-report.md`–`06-report.md`）与进度索引 | Apache-2.0 |
| [`murus-archive/`](./murus-archive/) | 自 `murus/doc` 迁出的设计、审计、调研、提示词与重构交接包 | Apache-2.0 |

### AVPS 中文整理版来源

- 原规范：Automotive Virtual Platform Specification（AVPS），来源为 SOAFEE 成员（GENIVI 遗产）；版本日期 2025-02-14；整理基准为官方 readthedocs 最新版（2.0.90 线），整理日期 2026-11。
- 原文地址：<https://automotive-virtual-platform-specification.readthedocs.io/en/latest/>
- 开发仓库：<https://gitlab.com/soafee/hypervisor-wg/avps>
- 原规范主编：Adam Lackorzynski（SOAFEE）
- 许可依据：原 PDF 第 1 章正文前言声明 **CC BY-NC-SA 4.0**；官方页脚/脚注链接写作 "CC-BY-SA" 系上游笔误，本仓库按正文的 NC 口径从严执行（仍建议向 SOAFEE 确认）。
- 中文整理版是本仓库收录的**正本**；[`murus-archive/prompts/prompt-phase1.md`](./murus-archive/prompts/prompt-phase1.md) 引用的本地 `references/automotive-virtual-platform-specification-zh.md` 仅是工作区离线核对路径，条款以本仓库 `avp-zh/` 文件为准。
- 本次导入为逐字复制本地整理版（未改动正文），源文件中的版本、来源与许可声明原样保留；没有新增或改写任何 AVPS 条款。

### 2026-12-22 Phase 1 重构记录

- [`murus-refactor/run/00-plan-and-coordinates.md`](./murus-refactor/run/00-plan-and-coordinates.md) 是批次 0 的契约冻结、坐标复核与执行计划；`01-report.md` 至 `07-report.md` 是各批次的完成报告；`05-logs/`、`06-logs/`、`07-logs/` 保存对应的验证日志、CI 记录与工件哈希清单。
- 重构的规范真值（重构提示词的总纲与子提示词、ADR 草案、问题交接）现位于 [`murus-archive/refactor-2026-12-22/`](./murus-archive/refactor-2026-12-22/)，`murus-refactor/run/` 仍只保存执行过程与结果证据；日志中的历史路径原样保留，不参与构建。
- 日志中的本机绝对路径、工具链版本、CI run 编号与主机信息按原样保留，作为当时环境的证据；后续复跑请以 `murus` 仓库当前脚本与文档为准。

### 2026-12-30 4-VM 独立镜像执行记录

- [`murus-distinct-images/README.md`](./murus-distinct-images/README.md) 是本系列（ADR-019 / Phase 1.5 M6–M9）的进度索引；`murus-distinct-images/run/01-report.md`–`06-report.md` 为各开发机会话提交的执行报告（六次会话已于 2026-12-31 全部完成，[06 报告](./murus-distinct-images/run/06-report.md) 收口 M9），报告模板见 [`murus-distinct-images/run/README.md`](./murus-distinct-images/run/README.md)。
- 会话提示词位于 [`murus-archive/prompts/distinct-images-2026-12-30/`](./murus-archive/prompts/distinct-images-2026-12-30/00-总览与跨会话交接约定.md)（`00` 总览 + `01`–`06`）；规范真值为 `review` 仓库的 `handoff-20261229-four-vm-distinct-images.md`。
- 约定仿照 `murus-refactor/run/`：报告随各会话改动提交到本仓库 `develop` 并双推 `github`/`gitee`，供后续会话直接读取前序结论。

## 迁移状态

2026-12-28 起，`murus` 仓库 `doc/` 的非产品文档已迁入本仓库 `murus-archive/`（分类索引与原路径映射见 [`murus-archive/README.md`](./murus-archive/README.md)）：

- 设计与认证证据：`murus-archive/design/`
- 审计与历史核查：`murus-archive/audits/`
- 调研与分析：`murus-archive/research/`
- 阶段任务提示词：`murus-archive/prompts/`（含 4-VM 独立镜像会话提示词 `murus-archive/prompts/distinct-images-2026-12-30/`）
- 2026-12-22 重构交接包：`murus-archive/refactor-2026-12-22/`

仍不在本仓库的材料：

- 评审材料：`review` 仓库（<https://github.com/MurusHV/review>）。
- AVPS 英文原版 PDF 与 Git 分支管理中文译本：位于工作区 `references/`，仅作参考，未复制进本仓库；英文原版可从上面的原文地址获取。

## 许可与署名

`murus-archive/`、`murus-refactor/` 与 `murus-distinct-images/` 均为 **Apache-2.0**，版权归 Murus contributors，完整文本见 [`LICENSES/Apache-2.0.txt`](./LICENSES/Apache-2.0.txt)；`murus-archive/` 的逐文件 SPDX 头保持原样，`murus-refactor/` 与 `murus-distinct-images/` 由 [`REUSE.toml`](./REUSE.toml) 中的目录级注解声明。三者均与 Apache-2.0 的 `murus` 仓库许可兼容，可由 `murus` 引用。

本仓库 `avp-zh/` 以 [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode) 发布，完整许可文本见 [`LICENSE`](./LICENSE)（`LICENSES/CC-BY-NC-SA-4.0.txt`）。

- **署名（BY）**：AVPS 原规范由 SOAFEE Hypervisor 工作组（继承 COVESA/GENIVI Hypervisor 工作组）发布，主编 Adam Lackorzynski；中文整理版为衍生作品，署名并保留来源链接（见上）。
- **非商业性使用（NC）**：不得将 `avp-zh/` 的 CC 许可内容用于商业目的；商业使用需另行获得权利人许可。
- **相同方式共享（SA）**：对 `avp-zh/` CC 许可内容的改编、翻译或其他衍生作品必须以 CC BY-NC-SA 4.0 相同条款共享。
- `avp-zh/`（CC BY-NC-SA 4.0）不得并入 Apache-2.0 的 `murus` 代码仓库；`murus-archive/`、`murus-refactor/` 与 `murus-distinct-images/`（Apache-2.0）与 `murus` 许可兼容，可由 `murus` 引用。
- 第三方引用的商标、标准或外部资料归各自权利人所有。

SPDX/REUSE 合规信息见 `REUSE.toml`、`NOTICE` 与各文件头。
