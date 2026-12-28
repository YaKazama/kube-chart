# 数据合并

多个来源提供同一目标时统一采用新值覆盖旧值，不得让低优先级来源覆盖高优先级来源。

- object 默认使用 `mustMergeOverwrite`；仅当参数顺序等价且仍由高优先级来源覆盖低优先级来源时，才可使用 `mustMerge`。数组按 Kubernetes 官方 patch merge key 转 dict 合并后再转回 list；string 及其他基本类型由新值覆盖旧值。
- `<key>FileRefs` 与原生字段的 array 合并由 `base.fileRefs` 统一处理，使用整体元素去重，不使用 patch merge key；该例外只适用于显式声明的 FileRefs 合并。
- 合并前按「状态隔离」对不允许修改的来源执行 `mustDeepCopy`；合并方向必须让高优先级来源作为覆盖方。
- 数据合并发生在字段渲染之前；除显式声明的 FileRefs 合并外，array 的 patch merge key 由消费该字段的模板在调用 `base.field` 之前完成。
- 调用方显式选择取值能力的合并模式时以该能力契约为准；实现模式见 [`template-snippets.md`](../references/template-snippets.md#数据合并)。
- `base.get` 的默认集合合并属于既有公共契约。当前 `map` 的 `left`/`right` 与 `list` 的 `concat`/`replace` 语义继续保持，不能把本规则直接解释为修改 `base.get` 的默认行为；需要改变该入口时必须单独修改其规格并提供迁移边界。
- 抽象输入的投影遵循 [Helm 模板规则](helm-templates.md#设计原则)，进入合并前必须已经归一化。
