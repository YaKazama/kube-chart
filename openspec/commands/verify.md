# `/opsx:verify`

## 职责

在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载当前 change 已变更 Helm 模板及必要依赖并实际执行 `helm template`；不复用或修改已有 Chart，不生成或修复正式代码，不执行完整发布检查。

```text
/opsx:verify <change-id>
```

## 门禁

- 验证场景和模板目标必须能从当前 spec、design 和代码事实唯一确定；缺少 spec 或 design 导致预期结果或 write boundary 无法确定时，报告确切缺失输入，不以静态推断替代。
- 制品漂移不阻塞验证：spec 或 design 尚未重算、task 文本待更新、checkbox 与代码事实不一致时继续执行，并在报告中列为同步缺口。验证目标本身与现行 Requirement 冲突时停止并报告。
- 除 `/tmp/sd-kube-chart/` 下新建临时 Chart 外，本动作唯一允许的写入是 `tasks.md` 中具有实际渲染证据的验证 checkbox（tasks 存在时）；禁止修改 task 文本，也禁止修改 draft、spec、design、正式代码、用户文档或任何其他文件。
- 验证目标由 design 的模板 write boundary、tasks（存在时）和当前文件事实共同确定；版本控制差异存在时作为变更证据，但不得因代码已经提交而丢失明确验证目标。没有可验证模板时停止并报告。
- Helm 可执行文件不存在、版本不满足项目基线或必要依赖契约无法构造时停止，不以静态推断替代实际渲染。

## 上下文

本动作只使用文件上下文，不使用聊天历史。读取当前 spec、design、存在的 tasks、design 中与验证直接相关的 write/read boundary、必要依赖、目标模板当前内容、可用的版本控制差异、[`../rules/helm-templates.md`](../rules/helm-templates.md) 和其他直接适用规则。当前未实现依赖只能按 design 已锁定的最小契约在新 Chart 中提供同名 fixture；不得读取无关实现，也不得把 fixture 结果表述为真实依赖集成通过。

## 输出

- 仅在 `/tmp/sd-kube-chart/` 下新建最小 `type: application` Chart，目录名以 `<change-id>` 开头；每次执行使用新的独立目录，不得复用、修改或混入其他 change 的模板、fixture 或 values；验证完成后保留临时目录供用户检查。
- 最小 Chart 只装载当前已变更模板和渲染所需的直接依赖，覆盖最小有效输入、较完整有效输入和关键失败输入。
- 对每个场景实际执行 `/opt/homebrew/bin/helm template`，记录命令、退出码、关键输出和预期是否满足。
- 仅当相关场景全部获得预期结果时，勾选 tasks 中精确对应的验证 checkbox；失败、跳过或 fixture 边界不清时不勾选。tasks 缺失时在报告中说明无法记录。
- 执行中发现失败、跳过、未覆盖、fixture 边界不清或验证目标无法唯一确定时，立即中断本轮验证，停止继续勾选，并把 `tasks.md` 恢复到本次执行前状态；只报告缺口。制品漂移不属于中断条件，只在报告中列为同步缺口。
- 上述缺口应按性质报告：代码或测试事实类缺口、意图或行为类缺口分别说明实际缺失事实；本动作不得代为修改任何制品。
- 会话报告临时 Chart 路径、真实依赖与 fixture 边界、通过项、失败项、未覆盖项、回滚状态和验证结论；不声明完整发布检查通过。
- 存在同步缺口时建议 `/opsx:sync <change-id>`；全部场景通过、无未勾选验证 task 且无同步缺口时建议 `/opsx:archive <change-id>`；存在失败、跳过、未覆盖或未勾选 task 时只报告缺口，不建议下一步。
