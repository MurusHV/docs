<!-- SPDX-FileCopyrightText: 2026 Murus contributors -->
<!-- SPDX-License-Identifier: CC-BY-NC-SA-4.0 -->
# Murus 文档仓库（docs）

本仓库存放 Murus 项目中采用 **CC BY-NC-SA 4.0** 许可的独立文档，与 Apache-2.0 的 `murus` 代码仓库分离。当前收录 **AVPS（Automotive Virtual Platform Specification）中文整理版**，以及 **2026-12-22 Phase 1 重构的执行计划、批次报告与验证日志**。

> 工作区包含 `murus`、`guests`、`service-vm`、`manifest`、`docs`、`review` 六个仓库；完整的仓库下载、工具链准备、guest 工件构建与验证命令见 [`manifest/README.md`](../manifest/README.md)。本仓库只保存独立许可文档，不参与代码构建。

> 许可边界：本仓库内容为 CC BY-NC-SA 4.0（署名-非商业性使用-相同方式共享 4.0 国际），**禁止商业使用**，且不得并入 Apache-2.0 的 `murus` 仓库。详见下文「许可与署名」。

## 当前内容

| 路径 | 内容 | 许可 |
| --- | --- | --- |
| [`avp-zh/automotive-virtual-platform-specification-zh.md`](./avp-zh/automotive-virtual-platform-specification-zh.md) | 车载虚拟平台规范（AVPS）中文整理版，保留原规范章节结构与 `AVPS-XXX-N` 需求编号 | CC BY-NC-SA 4.0 |
| [`murus-refactor/run/`](./murus-refactor/run/) | 2026-12-22 Phase 1 重构：批次 0 契约与坐标计划、批次 1–7 完成报告，以及各批次的构建/测试/CI 证据日志 | CC BY-NC-SA 4.0 |

### AVPS 中文整理版来源

- 原规范：Automotive Virtual Platform Specification（AVPS），来源为 SOAFEE 成员（GENIVI 遗产）；版本日期 2025-02-14；整理基准为官方 readthedocs 最新版（2.0.90 线），整理日期 2026-11。
- 原文地址：<https://automotive-virtual-platform-specification.readthedocs.io/en/latest/>
- 开发仓库：<https://gitlab.com/soafee/hypervisor-wg/avps>
- 原规范主编：Adam Lackorzynski（SOAFEE）
- 许可依据：原 PDF 第 1 章正文前言声明 **CC BY-NC-SA 4.0**；官方页脚/脚注链接写作 "CC-BY-SA" 系上游笔误，本仓库按正文的 NC 口径从严执行（仍建议向 SOAFEE 确认）。
- 中文整理版是本仓库收录的**正本**；工作区 `murus/doc/prompt-phase1.md` 引用的本地 `references/automotive-virtual-platform-specification-zh.md` 仅用于离线核对，条款以本仓库文件为准。
- 本次导入为逐字复制本地整理版（未改动正文），源文件中的版本、来源与许可声明原样保留；没有新增或改写任何 AVPS 条款。

### 2026-12-22 Phase 1 重构记录

- [`murus-refactor/run/00-plan-and-coordinates.md`](./murus-refactor/run/00-plan-and-coordinates.md) 是批次 0 的契约冻结、坐标复核与执行计划；`01-report.md` 至 `07-report.md` 是各批次的完成报告；`05-logs/`、`06-logs/`、`07-logs/` 保存对应的验证日志、CI 记录与工件哈希清单。
- 重构的规范真值（总纲、子提示词、ADR 草案、问题交接）仍在 `murus` 仓库的 `doc/refactor-2026-12-22/`，未复制到本仓库；本目录只保存执行过程与结果证据，不参与构建。
- 日志中的本机绝对路径、工具链版本、CI run 编号与主机信息按原样保留，作为当时环境的证据；后续复跑请以 `murus` 仓库当前脚本与文档为准。

## 尚未迁移的内容

以下材料目前仍在 `murus` 仓库（Apache-2.0）或工作区 `references/` 中，**本仓库尚未包含**，迁移与否、何时迁移由后续工作决定：

- Phase 1 任务提示词：`murus/doc/prompt-phase1.md`（<https://github.com/MurusHV/murus/blob/develop/doc/prompt-phase1.md>）；在迁移前请直接查阅该文件。
- 2026-12-22 重构提示词与子提示词：`murus/doc/refactor-2026-12-22/`（开发机重构提示词、批次 0–7 子提示词、ADR-017/018 草案、开发机问题交接）；本仓库仅保存执行记录 `murus-refactor/`，提示词与草案本身未迁移。
- 项目需求、偏差记录（ADR）、AOU 假设等：`murus/doc/`。
- 评审材料：`review` 仓库。
- AVPS 英文原版 PDF 与 Git 分支管理中文译本：位于工作区 `references/`，仅作参考，未复制进本仓库；英文原版可从上面的原文地址获取。

## 许可与署名

本仓库以 [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode) 发布，完整许可文本见 [`LICENSE`](./LICENSE)（`LICENSES/CC-BY-NC-SA-4.0.txt`）。

- **署名（BY）**：AVPS 原规范由 SOAFEE Hypervisor 工作组（继承 COVESA/GENIVI Hypervisor 工作组）发布，主编 Adam Lackorzynski；中文整理版为衍生作品，署名并保留来源链接（见上）。
- **非商业性使用（NC）**：不得将本仓库内容用于商业目的；商业使用需另行获得权利人许可。
- **相同方式共享（SA）**：对本仓库内容的改编、翻译或其他衍生作品必须以 CC BY-NC-SA 4.0 相同条款共享。
- 本仓库不得并入 Apache-2.0 的 `murus` 代码仓库，也不应复制 `murus` 的正文进入此处。
- 第三方引用的商标、标准或外部资料归各自权利人所有。

SPDX/REUSE 合规信息见 `REUSE.toml`、`NOTICE` 与各文件头。
