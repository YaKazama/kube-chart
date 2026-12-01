# `/opsx:code`

## 职责

按 `spec.md` 的行为契约和 `design.md` 的代码边界生成或局部修改正式代码，更新具有当前实现证据的实施 task，并报告本次修改对规格、设计和任务的影响。不执行 Helm 渲染或完整 Chart 检查。

```text
/opsx:code <change-id> [实现说明]
```

## 门禁

- spec、design、tasks 必须存在；缺少任一文件时停止并报告确切缺口，提示先执行 `/opsx:spec <change-id>`。
- 本次修改的每个符号与文件必须落在 design 的 `access: write` 边界与 writable scope 内；越界部分停止实施，报告缺口并提示 `/opsx:spec <change-id>` 扩展边界。
- 本次修改 MUST NOT 使现行 Requirement、Scenario 或非目标为假，也 MUST NOT 新增或改变用户可观察行为。需要改变行为时停止并报告：意图或行为缺口提示 `/opsx:explore <change-id>`，契约缺口提示 `/opsx:spec <change-id>`。
- 影响验收、接口、行为和任务边界的决策必须已写入制品；聊天历史只用于理解和实施。用户意图类缺口提示 `/opsx:explore <change-id>`，已实现事实类缺口提示 `/opsx:sync <change-id>`。
- 制品漂移不阻塞实施：draft 已澄清且不改变可观察行为的实现细节、spec 或 design 尚未重算、task 文本待更新、checkbox 与代码事实不一致时，继续实施并在报告中列为同步缺口，由 `/opsx:sync <change-id>` 收尾。
- 依赖契约的 availability、operation 和代码边界由 `/opsx:spec` 基于公共模板现状闭合，本动作只消费该结论，不重新分析公共模板能力。
- 实施中观察到 design 记录的依赖可用性、能力、入参/返回边界或 source 与当前事实不符时，停止相关修改并报告，提示先执行 `/opsx:spec <change-id>` 修正依赖契约与代码边界。

## 上下文

读取当前命令输入、与当前实现直接相关的聊天历史、当前 draft、spec、design、tasks、design 代码边界列出的精确文件、[`../rules/change-documents.md`](../rules/change-documents.md)，以及按 write boundary 文件类型路由的工程规则。只沿 design 明确列出的直接依赖读取必要实现，不以聊天历史或相邻代码扩张 capability、行为或 write boundary。

## 重复执行

1. 先对比当前代码、已勾选 task 与 spec、design，只实施未完成或证据失效的部分。
2. 已由当前代码满足且证据有效的 task 不重复修改，保持 checkbox。
3. 再次修改同一文件前重新读取当前内容，不整文件重写。

## 输出

- 按 tasks 的依赖顺序实施，只修改 design 中 `access: write` 的文件和 writable scope；`access: read` 文件不得修改。
- 已由公共模板提供的能力只能复用，不得在本次修改中内联或重复实现；未经 design 以 `add | update | remove | rename` 授权，不得新增、改写或占位公共模板（`base.*`、`definitions.*` 和同 API 组既有模板）。
- 每个文件写入后确认目标存在、内容已生成，并对本次已变更精确文件执行冲突标记、文件末尾换行和明显语法结构检查。
- 不在本动作执行 `helm template`、全 Chart lint 或发布检查；需要实际渲染的验证 task 保持未勾选，验证由 `/opsx:verify` 承担。
- 实施 task 的代码结果和对应静态检查均完成后，才把 checkbox 从 `[ ]` 改为 `[x]`；不得改写 task 文本或顺序。
- 需要扩大 write boundary，或需要新增、改变用户可观察行为时停止越界部分，不用临时推断补齐；仅更新制品以消除漂移不属于本动作，报告后由 `/opsx:sync` 或 `/opsx:spec` 承担。
- 会话报告修改文件、已完成与未完成 task、明显静态检查结果、同步缺口，以及 `规格影响`、`设计影响`、`任务影响`。每项明确为“无”“已有制品已覆盖”或“需要先沉淀”；`设计影响` 为“需要先沉淀”时必须点名与当前事实不符的依赖契约项及实际缺口，由 `/opsx:spec` 重新复核公共模板后修正。
- 存在未完成 task、未解决冲突或需要先沉淀的影响 → 只报告缺口和修复动作，不提示下一步；否则存在同步缺口 → 提示 `/opsx:sync <change-id>`；否则存在未勾选的验证 task 或待验证模板 → 按工作流「下一步提示」提示 `/opsx:verify <change-id>`；否则 → 提示 `/opsx:archive <change-id>`。
- 本动作不改动 spec frontmatter，不声明 Helm 验证、归档核对或发布检查通过。
