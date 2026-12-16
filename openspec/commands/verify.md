# `/opsx:verify`

## 职责

在 `/tmp/sd-kube-chart/` 新建最小 application Chart 并实际执行 `helm template` 验证当前 change；不生成或修复正式代码，不执行完整发布检查。

```text
/opsx:verify <change-id>
```

## 门禁

- 验证场景和模板目标必须能从当前 spec、design、tasks（存在时）和代码事实唯一确定；缺少上述输入导致预期结果或 write boundary 无法确定时，报告确切缺失输入，不以静态推断替代。
- 除 `/tmp/sd-kube-chart/` 下创建或复用的临时 Chart 外，本动作唯一允许的写入是 `tasks.md` 中具有实际渲染证据的验证 checkbox（tasks 存在时）；禁止修改 task 文本，也禁止修改 draft、spec、design、正式代码、用户文档或任何其他文件。
- 验证目标由 design 的模板 write boundary、tasks（存在时）和当前文件事实共同确定；版本控制差异存在时作为变更证据，但不得因代码已经提交而丢失明确验证目标。没有可验证模板时停止并报告。
- Helm 可执行文件不存在、版本不满足项目基线或必要依赖契约无法构造时停止，不以静态推断替代实际渲染。

## 上下文

读取当前 spec、design、存在的 tasks、design 中与验证直接相关的 write/read boundary、必要依赖、目标模板当前内容、可用的版本控制差异、[`../rules/helm-templates.md`](../rules/helm-templates.md) 和其他直接适用规则。当前未实现依赖只能按 design 已锁定的最小契约在新 Chart 中提供同名 fixture；不得读取无关实现，也不得把 fixture 结果表述为真实依赖集成通过。

## 输出

- 仅在 `/tmp/sd-kube-chart/` 下创建最小 `type: application` Chart，目录名以 `<change-id>` 开头；同一 change 可复用既有目录并增量更新，不得混入其他 change 的模板、fixture 或 values；验证完成后保留临时目录供用户检查。
- 最小 Chart 只装载当前已变更模板和渲染所需的直接依赖，覆盖最小有效输入、较完整有效输入和关键失败输入。
- 对每个场景实际执行 `/opt/homebrew/bin/helm template`，记录命令、退出码、关键输出和预期是否满足。
- 仅当某个验证 task 相关的场景全部获得预期结果时，勾选该 task 的 checkbox；失败、跳过、fixture 边界不清或本轮未覆盖的 task 保持未勾选，本轮误勾选的恢复到执行前状态。tasks 缺失时在报告中说明无法记录。
- 验证目标无法唯一确定、Helm 不可用或依赖契约无法构造时立即停止本轮并报告；单个场景失败、跳过或未覆盖时继续执行其余独立场景并汇总报告，不中断整轮验证。
- 缺口按性质报告：代码或测试事实类、意图或行为类分别说明实际缺失事实；本动作不得代为修改任何制品。
- 会话按共享格式报告临时 Chart 路径、依赖与 fixture 边界、失败项、未覆盖项、回滚状态和验证结论；通过项按场景汇总计数。
