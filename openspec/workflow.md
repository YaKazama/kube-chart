# kube-chart OPSX v0.3.0 工作流

本文件是制品关系、文件状态、共享闭包和命令上下文的唯一来源；命令职责见 [`commands/`](commands/)，变更文档规则见 [`rules/change-documents.md`](rules/change-documents.md)。

## 动作模型

- OPSX 命令可按需重复执行，不存在刚性阶段、状态枚举或状态转换；`/opsx:spec` 和 `/opsx:sync` 重复执行时必须先对比既有制品再更新或补全，不得盲目重生成。
- 每个命令只依赖当前命令输入和其允许的上下文即可执行，不得要求用户先在同一会话执行其他命令或引用上一轮会话结论。
- `draft.md` 保存意图、共识与开放问题；`spec.md` 保存可观察行为；`design.md` 保存技术目标、设计决策、依赖契约与代码边界；`tasks.md` 保存实施和验证 checkbox。
- spec、design、tasks 共同构成执行契约，必须保持 draft ↔ spec ↔ design ↔ tasks 闭包；任一制品不得替代其他职责。
- `design.md` 的代码边界按精确文件记录 `read | write`、operation 和 writable scope；`read` 只读，`write` 可读但只能修改声明的 writable scope。
- `/opsx:code` 只生成或修改代码并做明显静态错误检查；最小 Helm 渲染属于 `/opsx:verify`，完整发布检查属于 `/opsx:ck:publish`。

## 命令上下文类别

当前命令定义、工作流和适用规则属于控制上下文。业务事实按下表取用：

| 类别 | 命令 | 可用业务上下文 |
|---|---|---|
| 会话与文件 | `/opsx:new`、`/opsx:explore`、`/opsx:code` | 当前命令输入、相关聊天历史和完成职责所需的文件上下文。 |
| 仅文件 | `/opsx:spec`、`/opsx:verify`、`/opsx:docs`、`/opsx:archive`、`/opsx:ck:publish` | 只使用完成职责所需的当前文件和本轮真实工具结果；聊天历史不作为业务依据。 |
| 同步专用 | `/opsx:sync` | 不依赖聊天历史；允许使用当前命令输入中的简短同步说明，并以代码事实、测试事实和既有文档为准。执行即授权本轮回写。 |

仅文件动作即使在同一会话中执行，也必须重新从允许的当前文件建立事实。`/opsx:sync` 的授权来自本次命令执行本身，不得引用上一轮会话结论作为回写依据。

## 目录与制品

```text
openspec/changes/<change-id>/
  draft.md                  用户意图、共识与开放问题
  spec.md                   可观察行为
  design.md                 技术设计、依赖契约与代码边界
  tasks.md                  实施和验证进度
  notes/                    可选；/opsx:explore 指定的讨论笔记
```

活动 change 至少包含 `draft.md`。`notes/` 只保存讨论记录，不能替代任何正式制品。归档位于 `openspec/changes/archive/YYYY-MM-DD-<change-id>/`；旧归档可以保留创建时采用的历史结构。

frontmatter 和正文归属统一遵循 [`rules/change-documents.md`](rules/change-documents.md)。

## 文件即状态

| 事实 | 判断依据 |
|---|---|
| 是否已有草稿 | `openspec/changes/<change-id>/draft.md` 是否存在。 |
| 是否已有变更目录 | `openspec/changes/<change-id>/` 是否存在。 |
| 是否已有规格制品 | `spec.md`、`design.md`、`tasks.md` 各自是否存在；缺失文件是明确缺口，不映射为状态值。 |
| 任务进度 | `tasks.md` 中对应 checkbox 是否勾选，并由代码或验证事实支撑。 |
| 是否已实现 | 代码文件、测试结果、任务 checkbox 和版本控制变更共同证明，不由单个标记推断。 |
| 是否已归档 | change 是否位于 `openspec/changes/archive/YYYY-MM-DD-<change-id>/`。 |
| 文档是否完成 | `docs/` 和根 `README.md` 是否已按实际行为更新。 |

## 四向闭包

- draft ↔ spec：draft 的每项已确认意图映射到 spec；spec 的每项 Requirement、Scenario、失败边界和非目标都能追溯到 draft、同步说明或 `/opsx:sync` 的代码事实，且不含实现步骤。未确认 `[AI 推断]` 和阻塞性开放问题不得成为行为契约。
- spec ↔ design：每项行为映射到 design 的技术目标、设计决策或依赖契约，design 不新增或弱化行为；每个依赖都有确定的 availability、入参、返回边界和来源，或明确标记为当前未实现。
- design ↔ tasks：每项 write operation 和验证设计映射到 tasks，tasks 不引入新的行为、设计选择或文件。
- tasks ↔ 实现事实：已勾选任务必须有当前代码或实际命令结果；未完成或证据失效的任务保持未勾选。

移除聊天历史后，仅凭正式制品、其明确列出的当前文件、适用规则和对应工具事实仍不能唯一执行仅文件动作时，闭包检查失败并报告缺口。

## 共享动作约束

- 各动作的职责、门禁、上下文和输出以 [`commands/`](commands/) 中的唯一定义为准。
- `/opsx:spec` 不得修改 `draft.md`；`/opsx:sync` 执行即授权回写，但不得修改正式代码或用户文档。
- `/opsx:sync` 只用于按代码与测试事实校正制品漂移，不作为其他动作的强制收尾或默认下一步。
- `/opsx:docs` 以正式代码、values、Schema 和稳定样例的当前事实为主体，`openspec/changes` 只用于确认意图、范围和命名。
- `/opsx:verify` 只在新建临时 Chart 中实际渲染，唯一允许的制品写入是 `tasks.md` 中具有实际渲染证据的验证 checkbox；发现问题时必须中断并把 `tasks.md` 回滚到执行前状态，按缺口性质提示 `/opsx:sync` 或 `/opsx:explore` 回写。`/opsx:ck:publish` 不能复用局部验证、归档摘要或会话结论替代真实命令。
- 门禁只判定当前动作的授权与行为契约冲突，不要求全部制品预先互相重算对齐。以下情形阻塞：本次动作会使现行 Requirement、Scenario 或非目标为假，需要新增或改变用户可观察行为，目标超出 design write boundary，或依赖契约与代码事实不符。
- 制品漂移不阻塞实施与验证：draft 已澄清实现细节但 spec、design 或 tasks 尚未重算，task 文本待更新，或 checkbox 与代码事实不一致时，继续执行并在报告中列为同步缺口，由 `/opsx:sync <change-id>` 收尾；`/opsx:archive` 仍要求闭包成立。
- 阻塞项按性质路由：意图、行为或设计判断缺口提示 `/opsx:explore <change-id>`；已实现事实与契约不一致提示 `/opsx:sync <change-id>`。`/opsx:docs` 是独立文档动作，只按自身门禁处理可确认行为。

## 下一步提示

- 每个 `/opsx:*` 动作达到自身完成判据、且没有与之直接相关的阻塞性开放问题、未解决冲突或未覆盖验证项时，才在末尾提示下一步；未收口时只输出缺口、风险和建议修复动作。
- 收口门禁适用于全部动作，其中 `/opsx:new`、`/opsx:explore`、`/opsx:code`、`/opsx:verify` 和 `/opsx:archive` 必须逐次检查。
- 下一步只提示一条确定命令；不输出“如需……可用……”等条件性说明、替代命令清单或与完成判据无关的建议。
- 默认下一步只是建议顺序，不构成命令依赖；命令是否可执行只由各自门禁和当前文件事实决定。
- 默认下一步：

| 当前动作 | 收口后的下一步提示 |
|---|---|
| `/opsx:new` | `/opsx:explore <change-id>` |
| `/opsx:explore` | 未收口 → 继续 `/opsx:explore <change-id>`；收口 → `/opsx:spec <change-id>` |
| `/opsx:spec` | 闭包成立 → `/opsx:code <change-id>`；未闭包 → 只报告缺口与修复动作 |
| `/opsx:code` | 存在同步缺口 → `/opsx:sync <change-id>`；存在未勾选的验证 task 或待验证模板 → `/opsx:verify <change-id>`；否则 `/opsx:archive <change-id>` |
| `/opsx:sync` | 实施未完成 → `/opsx:code <change-id>`；存在未勾选的验证 task 或未验证模板 → `/opsx:verify <change-id>`；否则 `/opsx:archive <change-id>` |
| `/opsx:verify` | 场景全部通过且 tasks 已全部勾选，无同步缺口 → `/opsx:archive <change-id>`；存在同步缺口 → `/opsx:sync <change-id>`；场景失败或回滚 → 按缺口性质提示 `/opsx:sync <change-id>` 或 `/opsx:explore <change-id>` |
| `/opsx:archive` | 归档成功 → `/opsx:docs`（不带 change-id） |
| `/opsx:docs` | 带 change-id 且闭包成立、tasks 已全部勾选 → `/opsx:archive <change-id>`；带 change-id 未闭包或 tasks 未完成 → 只报告缺口；不带 change-id → `/opsx:ck:publish` |
| `/opsx:ck:publish` | 无下一步 |

## 参数与时间

- change-id 必须是 kebab-case，并精确对应 `openspec/changes/<change-id>/`；`/opsx:docs` 的 change-id 可选，`/opsx:ck:publish` 不接受 change-id。
- 正常执行直接访问确切路径，不模糊匹配、自动纠错或根据唯一活动 change 推断参数。无 change-id 的 `/opsx:docs` 和全 Chart 发布检查按各自命令定义列出所需范围。
- 目标不存在或必要制品缺失时报告确切缺口，不创建替代 change。
- `updated_at` 使用 UTC RFC 3339 时间，只在对应制品实际变化时更新。
