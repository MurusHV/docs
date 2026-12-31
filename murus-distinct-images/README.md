<!-- SPDX-FileCopyrightText: 2026 Murus contributors -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
# 4-VM 独立系统镜像执行记录（ADR-019 / M6–M9）

本目录保存 4-VM 各自独立系统镜像（ADR-019 / Phase 1.5 M6–M9）开发机会话的执行报告，供后续会话与负责人查阅。约定仿照 [`murus-refactor/run/`](../murus-refactor/run/)：每个会话把报告写入 `run/0N-report.md`，并随本会话改动提交到本仓库 `develop`、双推到 `github` 与 `gitee`。

- 规范真值：[`review` 仓库 `handoff-20261229-four-vm-distinct-images.md`](https://github.com/MurusHV/review/blob/c134faaf68e8d5fcade899eef470262ada161ed7/handoff-20261229-four-vm-distinct-images.md)；ADR-019 见 [`murus-archive/design/architecture-decisions.md`](../murus-archive/design/architecture-decisions.md)。
- 会话提示词：[`murus-archive/prompts/distinct-images-2026-12-30/`](../murus-archive/prompts/distinct-images-2026-12-30/00-总览与跨会话交接约定.md)（`00` 总览 + `01`–`06` 六个会话提示词）。
- 报告取用顺序：任意会话开始先读紧邻上一会话的 `run/0(N-1)-report.md`；涉及更早定案（产物目录名、镜像命名、staging 布局、错误码、场景元数据等）时按本索引读取对应前序报告。

## 进度

| 会话 | 里程碑 | 报告 | 状态 | 交付 commit（docs） |
| --- | --- | --- | --- | --- |
| 1 | ADR-019 合入与 docs 同步落档 | `run/01-report.md` | 已完成（2026-12-30） | `9a572cc` |
| 2 | 命名前置清理 | `run/02-report.md` | 已完成（2026-12-30） | `3ced133` |
| 3 | M6 镜像外置 | `run/03-report.md` | 已完成（2026-12-30） | `6b2e644` |
| 4 | M7 按角色独立镜像与日志可观测性 | `run/04-report.md` | 已完成（2026-12-30） | `f1ccf59` |
| 5 | M8 场景配置全面切换（方案 B） | `run/05-report.md` | 已完成（2026-12-31） | `40102ca` |
| 6 | M9 真板前研契约与证据收口 | `run/06-report.md` | 已完成（2026-12-31） | `69ec57c` |

各会话完成后更新本表：状态改为「已完成」，并填入报告所在提交或交付 commit hash；报告文件本身在对应会话中创建并提交。

## 写入与提交约定

- 报告文件名固定：`run/01-report.md` … `run/06-report.md`；命名与结构模板见 [`run/README.md`](./run/README.md)。
- 报告与其他 `docs` 改动一样提交在 `develop` 分支，提交信息用英文 Conventional Commits（如 `docs(distinct-images): add session 1 report`），可与本会话的 `docs` 同步改动合并提交。
- 只 `git add` 本次实际改动路径，不要 `git add -A`/`git add .`；推送按 `github` 与 `gitee` 双远端执行并 `git ls-remote` 复验。
- 日志/构建输出不入库；需要时只在报告中摘录关键行。
- 实现代码、目录、脚本、配置与镜像标识不得使用里程碑编号；本目录与提示词中的 M6–M9 只是文档排期标签。
