# definitions.podFailurePolicy 与 JobSpec 委托收束任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_PodFailurePolicy.tpl`：新增 `definitions.podFailurePolicy`，以 `base.get` 必填模式恢复 `rules`，校验 array 类型与 20 个元素上限，逐项门禁 map、委托 `definitions.podFailurePolicyRule` 并拒绝空输出或非法 YAML，最终以 `base.field` 与 `base.slice` 输出；对应 `rules 取值与数量边界`、`逐项委托与非空输出`。
- [x] T2 `templates/api-resources/Batch/_JobSpec.tpl`：删除 `podFailurePolicy`、`selector`、`successPolicy` 三段的 `_<field>Raw` 中间变量与解析前预检，改为 `fromYaml` 恢复后判定空 map 省略并委托子模板，同步整体契约注释与三个字段注释；对应 `三段委托改为解析后判定`、`空 map 省略字段`、`podFailurePolicy 依赖切换为真实实现`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 application Chart：加载两个 write boundary、真实 `base.*`、`definitions.labelSelector`、`core.podTemplateSpec` 与 `definitions.podFailurePolicyRule`、`definitions.successPolicy` 同名 fixture，渲染 `rules` 为 1、3、20 个元素，验证输出只含 `rules` 且顺序一致。
- [x] V2 `/tmp/sd-kube-chart/` 最小 application Chart：渲染 `rules` 缺失、`null`、`[]`、string、map、21 个元素、元素为 string、元素为 array、fixture 返回空输出、fixture 返回非法 YAML，验证全部以 `[definitions.podFailurePolicy] rules` 中断。
- [x] V3 `/tmp/sd-kube-chart/` 最小 application Chart：渲染 `selector`、`podFailurePolicy`、`successPolicy` 为 map、缺失、`null`、显式 `{}`，验证 map 输出对应子模板结果且其余情况省略字段、不失败。
- [x] V4 `/tmp/sd-kube-chart/` 最小 application Chart：渲染三个字段为 string 或 array，验证以 `[batch.jobSpec] <字段>` 中断；渲染 `selector`、`successPolicy` fixture 返回空输出与非法 YAML，验证省略与中断分支。
- [x] V5 静态检查两个 write boundary 的注释位置、空白、冲突标记与文件末尾换行；不声明完整 Chart 发布检查。
