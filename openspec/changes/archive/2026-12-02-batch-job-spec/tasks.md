# batch.jobSpec 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `BATCH:` 下新增 `JOB.MANAGED_BY` 常量与注释；对应 `Decision: managedBy 校验`。
- [x] T2 `templates/api-resources/Batch/_JobSpec.tpl`：新增 `batch.jobSpec`，按 API 文档顺序实现全部字段、枚举与数值校验，委托现有 `core.podTemplateSpec`、`definitions.labelSelector` 与占位 `definitions.podFailurePolicy`、`definitions.successPolicy`，并对三个可选结构字段执行解析错误保护（非 map 输入中断）；对应 `Decision: 上下文与字段顺序`、`Decision: 枚举字段`、`Decision: 整数字段`、`Decision: 布尔字段`、`Decision: template 委托`、`Decision: selector、podFailurePolicy 与 successPolicy 委托`、`Decision: 不可用子模板占位`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 真实集成最小 Chart：`core.podTemplateSpec` 与 `definitions.labelSelector` 为真实实现，policy 为同名 fixture；输入含可渲染的最小 PodTemplateSpec（含 `containers`）→ 输出仅含 `template`。
- [x] V2 `/tmp/sd-kube-chart/` 真实集成全字段输入：提供全部字段、合法枚举大小写与显式 `0`，template 由真实 `core.podTemplateSpec` 渲染、selector 由真实 `definitions.labelSelector` 渲染，policy fixture 返回合法 map → 字段顺序与委托结果成立。
- [x] V3 `/tmp/sd-kube-chart/` 真实集成关键失败：非法枚举、非法数值、非法 `managedBy`、非法布尔、三个结构字段非 map、policy fixture 返回非法 YAML → 均中断。
- [x] V4 `/tmp/sd-kube-chart/` fixture 调用方边界：独立 Chart 中四个同名 fixture 受控返回空或非法 YAML → `template` 空输出中断，三个可选字段空输出省略，非法 YAML 中断。
