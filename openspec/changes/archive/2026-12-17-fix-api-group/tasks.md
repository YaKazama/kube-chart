# 修正 apiGroup / apiGroups 处理任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_PolicyRule.tpl`：更新 `apiGroups` 契约注释与字段块，在逐元素 trim 后中断含 `*` 且不等于 `*` 的元素。
- [x] T2 `templates/api-resources/Old/_Subject.tpl`：更新 `apiGroup` 契约注释、字段块与 kind 分支校验，使 `ServiceAccount` 仅允许省略或空串，`User`/`Group` 必须精确等于 `rbac.authorization.k8s.io`，并拒绝任何含 `*` 的值。
- [x] T3 `templates/api-resources/Definitions/_RoleRef.tpl`：更新 `apiGroup` 契约注释与字段块，使 `apiGroup` 必填且精确等于 `rbac.authorization.k8s.io`。
- [x] T4 `templates/api-resources/Definitions/_TypedLocalObjectReference.tpl`：更新 `apiGroup` 契约注释与字段块，在非空时拒绝含 `*` 的值。
- [x] T5 `templates/api-resources/Definitions/_TypedObjectReference.tpl`：更新 `apiGroup` 契约注释与字段块，在非空时拒绝含 `*` 的值。
- [x] T6 `templates/api-resources/Definitions/_IngressClassParametersReference.tpl`：更新 `apiGroup` 契约注释与字段块，允许显式空串省略输出并拒绝含 `*` 的值。

## 验证

- [x] V1 `/tmp/sd-kube-chart/fix-api-group/` 最小 Chart（加载真实 `templates/base/*`、`templates/api-resources/Definitions/*` 与 `templates/api-resources/Old/_Subject.tpl`）：执行 `/opt/homebrew/bin/helm template fix-api-group /tmp/sd-kube-chart/fix-api-group`，验证 6 个模板的最小有效、较完整有效和关键失败场景：`apiGroups` 的 `""`、独立 `"*"`、`"apps*"`；`Subject` 的 `ServiceAccount` 省略/空串/非空中断与 `User`/`Group` 的缺失、`""`、`"*"`、错误值、`rbac.authorization.k8s.io`；`RoleRef` 的缺失、`""`、`"*"`、错误值、`rbac.authorization.k8s.io`；指针型模板缺失、`""`、非空值与含 `*` 值；对应 `Requirement: PolicyRule.apiGroups 语义`、`Requirement: Subject.apiGroup 语义`、`Requirement: RoleRef.apiGroup 语义`、`Requirement: 指针型 ObjectReference.apiGroup 语义`。
