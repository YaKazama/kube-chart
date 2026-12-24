# `/opsx:verify`

在最小 application Chart 中实际执行 `helm template`，验证当前 change。只可写入本 change 的临时目录及 [任务证据](../rules/tasks.md#任务证据) 允许的验证 checkbox。

```text
/opsx:verify <change-id>
```

## 上下文与门禁

- 读取当前已有的 spec、design、tasks、design 代码边界列出的目标模板与依赖契约 `source` 精确路径，按需读取 [模板规则](../rules/helm-templates.md) 和 [安全规则](../rules/security.md)。可用版本控制差异辅助定位，已提交的模板仍在验证范围内。不得读取其他 change、归档、样例或无关模板。
- 根据模板 write boundary、行为契约及当前代码确定目标、输入与预期。没有可验证模板、目标无法确定、Helm 不可用或版本不符合基线、必要依赖无法构造时停止并报告确切缺口。
- 依赖优先使用真实实现。仅 [依赖组合](../rules/designs.md#依赖组合) 中的 `unavailable + consume` 可按已锁定的最小契约提供同名 fixture。不得替代本次新增或修改的实现。

## 执行

- 在 `/tmp/sd-kube-chart/<change-id>/` 创建或复用 `type: application` 的最小 Chart。只装载本次目标及渲染所需依赖，隔离旧场景与其他 change 的模板、values 和 fixture。验证后保留目录供检查。
- 覆盖最小有效、较完整有效和关键失败输入。首次、明确要求重跑或无法确定影响范围时执行全部目标场景。局部变更可只重跑受影响或无有效证据的场景，其余按 [验证证据](../rules/tasks.md#验证证据) 复核。已有有效证据且目标与依赖源码摘要一致时，未要求重跑可按摘要级复核复用；摘要不一致或无有效证据时实际执行目标场景。
- 每个待跑场景实际执行 `/opt/homebrew/bin/helm template`，对照预期检查结果。单个场景失败、跳过或未覆盖时继续其他独立场景。按任务规则保存最新证据并更新进度。

## 输出

按共享格式报告临时路径、依赖与 fixture 边界、实跑与复用计数、失败或未覆盖场景、回滚状态和结论。区分实现偏差和契约缺口，不宣称 fixture 已通过真实集成。
