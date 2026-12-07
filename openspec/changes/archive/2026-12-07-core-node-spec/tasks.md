# core.nodeSpec 节点规格渲染任务

## 实施

- [x] T1 `templates/api-resources/Core/_NodeSpec.tpl`（writable-scopes：新文件全部内容）：新增 `core.nodeSpec` 契约注释与 `define`，按 `podCIDR`、`podCIDRs`、`providerID`、`taints`、`unschedulable` 顺序实现字段处理；`podCIDRs` 经 `base.slice.cleanup` 拆分、去空、去重并限制 2 个条目；对应 Decision `字段顺序与可选性`、`字符串字段渲染`、`podCIDRs 元素校验与去空`、`taints 委托、去空与去重`、`unschedulable 布尔`、`空输出`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 Chart：运行仅 `podCIDR` 与所有字段缺失两个场景，`helm template` 结果符合 `NodeSpec 字段顺序与可选性`。
- [x] V2 同一 Chart：运行五字段 + `podCIDRs` 空元素、重复项与逗号分隔值 + `taints` 重复项与空渲染项 + `unschedulable: false` 场景，验证顺序、拆分、去空、去重与显式 `false`。
- [x] V3 同一 Chart：逐项运行 `taints` 非数组、taint 项非对象、`podCIDR` 非 string、`podCIDRs` 非数组、`podCIDRs` 元素非 string、`podCIDRs` 去重后超过 2 个条目、`unschedulable` 非法布尔、`definitions.taint` 非法 YAML 的失败场景。
