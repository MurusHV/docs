<!-- SPDX-FileCopyrightText: 2026 Murus contributors -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
# murus-archive：murus 非产品文档归档

## 定位

本目录保存 2026-12-28 自 Apache-2.0 的 `murus` 仓库 `doc/` 迁出的设计与档案文档（共 32 篇）。正本维护位置为本 `docs` 仓库，`murus` 仓库不再保留同名文件；`murus` 仓库的 `doc/` 只保留产品使用者文档。迁入文件保留原有 SPDX 头（Apache-2.0），除链接与路径修订外正文语义未改写。

> 任务书按 33 篇核算，`murus/doc` 实际为 37 篇（5 篇保留 + 32 篇迁出），其中 `refactor-2026-12-22/` 实际 12 个文件；本目录按实际 32 篇迁移。
> 2026-12-30 新增：`prompts/distinct-images-2026-12-30/` 收录 4-VM 独立镜像（ADR-019 / M6–M9）开发机会话提示词 7 篇（00 总览 + 01–06），不计入上述 2026-12-28 迁移的 32 篇。

## 分类索引

| 目录 | 篇数 | 包含文档 | 用途 |
| --- | --- | --- | --- |
| `design/` | 12 | `architecture-decisions.md`、`architecture-freeze.md`、`platform-trait-freeze.md`、`requirements.md`、`aou-assumptions.md`、`phase2-preflight.md`、`project-vision.md`、`dependencies.md`、`toolchain-setup.md`、`ferrocene-certified-subset.md`、`traceability-report.md`、`m5-tdm-report.md` | 架构决策（ADR）、架构与平台 trait 冻结、需求、AOU 假设、Phase 2 预检、项目愿景、依赖、工具链、Ferrocene 认证子集、需求追踪报告、M5 TDM 报告；开发与认证依据。 |
| `audits/` | 2 | `phase1-audit.md`、`核查报告-2026-11-24.md` | Phase 1 审计与 2026-11-24 历史核查报告；审计证据。 |
| `research/` | 3 | `车机Hypervisor调研-Rust实现.md`、`hypervisor-ecosystem-fragmentation.md`、`functional-safety-certification.md` | 车机 Hypervisor Rust 实现调研、生态碎片化分析、功能安全认证分析；技术选型与论证。 |
| `prompts/` | 10 | `prompt.md`、`prompt-phase0.md`、`prompt-phase1.md`、`distinct-images-2026-12-30/`（7 篇会话提示词） | 项目总纲与阶段 0/1 任务提示词、2026-12-30 4-VM 独立镜像各会话启动提示词；历史与任务输入。 |
| `refactor-2026-12-22/` | 12 | `ADR-017-ASIL-D仪表准入不变量-草案.md`、`ADR-018-安全岛重启命令接口-草案.md`、`开发机重构提示词-2026-12-22.md`、`开发机问题交接-2026-12-21.md`、`重构子提示词-2026-12-22/00-契约与坐标复核.md`、`重构子提示词-2026-12-22/01-基础层与4VM重排.md`、`重构子提示词-2026-12-22/02-SMMU回归复核.md`、`重构子提示词-2026-12-22/03-统一IPC多端点.md`、`重构子提示词-2026-12-22/04-console与单UART.md`、`重构子提示词-2026-12-22/05-CI文档与遗留项收口.md`、`重构子提示词-2026-12-22/06-ASIL-D准入不变量.md`、`重构子提示词-2026-12-22/07-故障遏制与恢复接口.md` | 2026-12-22 重构总纲、批次 0–7 子提示词、ADR-017/018 草案与问题交接；重构交接包。 |

## 原 murus/doc 路径 → 新路径映射

| 原 `murus/doc/` 路径 | 新 `docs/` 路径 |
| --- | --- |
| `doc/architecture-decisions.md` | `murus-archive/design/architecture-decisions.md` |
| `doc/architecture-freeze.md` | `murus-archive/design/architecture-freeze.md` |
| `doc/platform-trait-freeze.md` | `murus-archive/design/platform-trait-freeze.md` |
| `doc/requirements.md` | `murus-archive/design/requirements.md` |
| `doc/aou-assumptions.md` | `murus-archive/design/aou-assumptions.md` |
| `doc/phase2-preflight.md` | `murus-archive/design/phase2-preflight.md` |
| `doc/project-vision.md` | `murus-archive/design/project-vision.md` |
| `doc/dependencies.md` | `murus-archive/design/dependencies.md` |
| `doc/toolchain-setup.md` | `murus-archive/design/toolchain-setup.md` |
| `doc/ferrocene-certified-subset.md` | `murus-archive/design/ferrocene-certified-subset.md` |
| `doc/traceability-report.md` | `murus-archive/design/traceability-report.md` |
| `doc/m5-tdm-report.md` | `murus-archive/design/m5-tdm-report.md` |
| `doc/phase1-audit.md` | `murus-archive/audits/phase1-audit.md` |
| `doc/核查报告-2026-11-24.md` | `murus-archive/audits/核查报告-2026-11-24.md` |
| `doc/车机Hypervisor调研-Rust实现.md` | `murus-archive/research/车机Hypervisor调研-Rust实现.md` |
| `doc/hypervisor-ecosystem-fragmentation.md` | `murus-archive/research/hypervisor-ecosystem-fragmentation.md` |
| `doc/functional-safety-certification.md` | `murus-archive/research/functional-safety-certification.md` |
| `doc/prompt.md` | `murus-archive/prompts/prompt.md` |
| `doc/prompt-phase0.md` | `murus-archive/prompts/prompt-phase0.md` |
| `doc/prompt-phase1.md` | `murus-archive/prompts/prompt-phase1.md` |
| `doc/ADR-017-ASIL-D仪表准入不变量-草案.md` | `murus-archive/refactor-2026-12-22/ADR-017-ASIL-D仪表准入不变量-草案.md` |
| `doc/ADR-018-安全岛重启命令接口-草案.md` | `murus-archive/refactor-2026-12-22/ADR-018-安全岛重启命令接口-草案.md` |
| `doc/开发机重构提示词-2026-12-22.md` | `murus-archive/refactor-2026-12-22/开发机重构提示词-2026-12-22.md` |
| `doc/开发机问题交接-2026-12-21.md` | `murus-archive/refactor-2026-12-22/开发机问题交接-2026-12-21.md` |
| `doc/重构子提示词-2026-12-22/00-契约与坐标复核.md` | `murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/00-契约与坐标复核.md` |
| `doc/重构子提示词-2026-12-22/01-基础层与4VM重排.md` | `murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/01-基础层与4VM重排.md` |
| `doc/重构子提示词-2026-12-22/02-SMMU回归复核.md` | `murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/02-SMMU回归复核.md` |
| `doc/重构子提示词-2026-12-22/03-统一IPC多端点.md` | `murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/03-统一IPC多端点.md` |
| `doc/重构子提示词-2026-12-22/04-console与单UART.md` | `murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/04-console与单UART.md` |
| `doc/重构子提示词-2026-12-22/05-CI文档与遗留项收口.md` | `murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/05-CI文档与遗留项收口.md` |
| `doc/重构子提示词-2026-12-22/06-ASIL-D准入不变量.md` | `murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/06-ASIL-D准入不变量.md` |
| `doc/重构子提示词-2026-12-22/07-故障遏制与恢复接口.md` | `murus-archive/refactor-2026-12-22/重构子提示词-2026-12-22/07-故障遏制与恢复接口.md` |

## 许可

本目录全部文档为 **Apache-2.0**：逐文件 SPDX 头保持原样，完整许可文本见 [`../LICENSES/Apache-2.0.txt`](../LICENSES/Apache-2.0.txt)。版权归 Murus contributors。本目录与 Apache-2.0 的 `murus` 仓库许可兼容，可由 `murus` 引用。

本目录的 Apache-2.0 许可与仓库中 `avp-zh/` 的 CC BY-NC-SA 4.0 许可相互独立；与 `murus-refactor/` 同为 Apache-2.0。

## 关联

- 2026-12-22 重构执行记录与日志保留在 [`../murus-refactor/run/`](../murus-refactor/run/)，本目录 `refactor-2026-12-22/` 只保存重构交接包（总纲、子提示词、ADR 草案、问题交接），二者配套。
- 产品使用文档与门户仍在 `murus` 仓库：[`README.md`](https://github.com/MurusHV/murus/blob/develop/README.md)、[`doc/README.md`](https://github.com/MurusHV/murus/blob/develop/doc/README.md) 与 `doc/user/`。
