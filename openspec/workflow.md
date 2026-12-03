# kube-chart OPSX 动作模型

本文件定义制品职责、文件状态、四向闭包和通用门禁原则；命令职责见 [`commands/`](commands/)，规范约束见 [`rules/`](rules/)，实现细节与外部事实见 [`references/`](references/)。

## 动作模型

- 命令是可独立执行、可按需重复的动作，不存在阶段、状态机或前置命令。
- 每个命令只依据当前命令输入、当前文件事实和本轮工具结果完成职责，不得以会话历史结论替代。
- 当前事实由文件位置、文件内容、checkbox、代码和测试结果表达；不得用状态字段、归档记录或会话摘要推导工作流状态。

## 制品职责

| 制品 | 唯一职责 |
|---|---|
| `draft.md` | 用户意图、已形成共识、约束、非目标和开放问题。 |
| `spec.md` | 可观察行为、失败边界和非目标。 |
| `design.md` | 技术目标、设计决策、依赖契约和精确代码边界。 |
| `tasks.md` | 实施与验证顺序及 checkbox 进度。 |

- `notes/` 只保存讨论记录，不替代正式制品。
- 任一制品都可独立存在或更新；文件缺失只表示当前事实缺失，不构成工作流状态。
- 活动 change 位于 `openspec/changes/<change-id>/`；归档位于 `openspec/changes/archive/YYYY-MM-DD-<change-id>/`。

## 文件即状态

| 事实 | 判断依据 |
|---|---|
| change 是否存在 | `openspec/changes/<change-id>/` 是否存在。 |
| 是否已有意图入口 | `draft.md` 是否存在。 |
| 是否已有规格、设计或任务 | `spec.md`、`design.md`、`tasks.md` 各自是否存在。 |
| 任务进度 | `tasks.md` 中对应 checkbox 是否勾选，并有当前代码、测试或渲染证据。 |
| 是否已实现 | 代码、测试结果和版本控制变更共同证明，不由单个标记推断。 |
| 是否已归档 | change 是否位于 `openspec/changes/archive/YYYY-MM-DD-<change-id>/`。 |
| 文档是否完成 | `docs/` 和根 `README.md` 是否已按当前行为更新。 |

## 共享门禁原则

- 门禁只判定当前动作的目标身份、必要输入是否可唯一确定、写入授权，以及本次动作是否会使现行行为契约失效。
- 门禁条件必须能由路径、文件内容、命令结果或版本控制事实判定，不得依赖命令执行顺序、会话历史或主观完成度。
- 缺少输入、制品、代码或证据时，只报告确切缺失项；不得表述为“尚未进入某阶段”，也不得要求先执行其他命令。
- 命令可独立执行；用户在当前动作输入中明确确认的精确变化不构成“必须先执行其他命令”的门禁。当前动作可按该输入实施，但 MUST 在报告中标记变化并提示用户执行 `/opsx:sync` 回写；实际回写由用户执行，不是自动回写。
- 未经授权改变可观察行为、写入超出 design write boundary、事实无法唯一确定时，停止相关部分并报告；不得用推断、临时兼容或默认值绕过。
- 制品漂移不阻塞代码实施和验证：draft 已澄清且不改变可观察行为的实现细节、spec 或 design 尚未重算、task 文本待更新、checkbox 与代码事实不一致时，继续执行并在报告中列为同步缺口；验证目标本身与现行 Requirement 冲突时停止并报告。`/opsx:archive` 要求当前事实与制品闭包成立，属归档动作自身判据。
- 轻量核对、渲染验证或文档动作不得表述为完整发布检查通过；发布检查只由 `/opsx:ck:publish` 承担。
- 命令级门禁只在各自命令文件中定义，本文件不重复。

## 上下文原则

- 命令定义、本工作流和适用规则属于控制上下文，所有命令均可读取。
- 业务上下文只来自当前命令输入、命令定义明确列出的当前文件和本轮真实工具结果；聊天历史仅在命令明确允许时作为理解材料，不能替代文件事实。
- 同一会话内重复执行文件动作时也必须重新从允许的当前文件建立事实；`/opsx:sync` 的写回授权来自本次执行本身，不依赖聊天历史或上一轮结论。

## 四向闭包

- draft ↔ spec：draft 的每项已确认意图映射到 spec；spec 的每项 Requirement、Scenario、失败边界和非目标都能追溯到 draft 或 `/opsx:sync` 依据的当前代码、测试事实；未确认 `[AI 推断]` 和阻塞性开放问题不得成为行为契约。
- spec ↔ design：每项行为映射到 design 的技术目标、设计决策或依赖契约；design 不新增或弱化行为；每个依赖都有确定的 availability、入参、返回边界和来源，或明确标记为当前未实现。
- design ↔ tasks：每项 write operation 和验证设计映射到 tasks；tasks 不引入新的行为、设计选择或文件。
- tasks ↔ 实现事实：已勾选任务必须有当前代码或实际命令结果；未完成或证据失效的任务保持未勾选。
- 跨制品一致性只在命令自身输出需要时检查；闭包是 `/opsx:spec` 的交付判据、`/opsx:archive` 的归档判据和 `/opsx:sync` 的回写报告内容，其他命令发现缺口时只报告事实，不作为执行前置条件。

## 下一步建议

- 命令正常完成时给出且只给出一条默认下一步建议；建议不是前置条件或状态转换，用户可以跳过。
- 存在阻塞缺口、未解决冲突或未达到自身完成条件时，只报告缺口和修复方向，不给出建议。

| 当前动作 | 正常完成后的建议 |
|---|---|
| `/opsx:new` | `/opsx:explore <change-id>` |
| `/opsx:explore` | 无阻塞开放问题 → `/opsx:spec <change-id>`；否则继续 `/opsx:explore <change-id>` |
| `/opsx:spec` | 闭包成立 → `/opsx:code <change-id>`；否则只报告缺口 |
| `/opsx:code` | 存在同步缺口 → `/opsx:sync <change-id>`；存在未验证模板或验证 task → `/opsx:verify <change-id>`；否则 `/opsx:archive <change-id>` |
| `/opsx:verify` | 同步缺口 → `/opsx:sync <change-id>`；场景全部通过且 tasks 已勾选 → `/opsx:archive <change-id>`；否则只报告缺口 |
| `/opsx:sync` | 实施未完成 → `/opsx:code <change-id>`；存在未验证模板或验证 task → `/opsx:verify <change-id>`；否则 `/opsx:archive <change-id>` |
| `/opsx:archive` | 归档成功 → `/opsx:docs`（不带 change-id） |
| `/opsx:docs` | 带 change-id 且闭包成立、tasks 已勾选 → `/opsx:archive <change-id>`；不带 change-id → `/opsx:ck:publish`；否则只报告缺口 |
| `/opsx:ck:publish` | 无默认下一步建议 |

## 参数与时间

- change-id 必须是 kebab-case，并精确对应 `openspec/changes/<change-id>/`；`/opsx:docs` 的 change-id 可选，`/opsx:ck:publish` 不接受 change-id。
- 正常执行直接访问确切路径，不模糊匹配、自动纠错或根据唯一活动 change 推断参数。
- 目标不存在或必要输入缺失时报告确切缺口，不创建替代 change，不推断用户意图，也不越权改写其他制品。
- `updated_at` 使用 UTC RFC 3339 时间，只在对应制品实际变化时更新。
