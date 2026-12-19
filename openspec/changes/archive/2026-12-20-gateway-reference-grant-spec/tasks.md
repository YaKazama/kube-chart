# Gateway API ReferenceGrantSpec 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `GATEWAY` 下新增 `REFERENCE_GRANT.FROM` 与 `REFERENCE_GRANT.TO` 全量锚定简写常量，不修改既有常量；对应 `字符串简写归一化`。
- [x] T2 `templates/extensions/gateway-api/Definitions/_ReferenceGrantFrom.tpl`：新增 `gateway-api.definitions.referenceGrantFrom`，按 `group`、`kind`、`namespace` 顺序渲染，三个字段必填，`group` 允许显式空字符串，按 Gateway API 约束校验并归一化；对应 `from 子模板字段校验与渲染`。
- [x] T3 `templates/extensions/gateway-api/Definitions/_ReferenceGrantTo.tpl`：新增 `gateway-api.definitions.referenceGrantTo`，按 `group`、`kind`、`name` 顺序渲染，`group` 与 `kind` 必填，`name` 可选并按 ObjectName 约束校验；对应 `to 子模板字段校验与渲染`。
- [x] T4 `templates/extensions/gateway-api/PolicySecurity/_ReferenceGrantSpec.tpl`：新增 `gateway-api.policySecurity.referenceGrantSpec`，读取必填 `from` 与 `to` 且只接受数组，支持 object 与 string 元素混写，字符串简写归一化、空项跳过、委托 from/to 子模板、去重与 1～16 项校验，并按 `from`、`to` 顺序输出；对应 `ReferenceGrantSpec 渲染与字段顺序`、`from 与 to 输入形态与必填`、`字符串简写归一化`、`归一化去空、去重与数量边界`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/gateway-reference-grant-spec/evidence/` 最小与完整有效输入：最小 application Chart 装载真实 `templates/` 依赖，执行 `helm template` 渲染 object 与 string 混写的数组、空 `group`、`to.name`、大小写归一化、重复去重与空项丢弃输入；预期 `from` 在 `to` 之前，from 字段顺序为 `group`、`kind`、`namespace`，to 字段顺序为 `group`、`kind`、`name`，等价 object 与 string 渲染一致，去重保留首次出现，经顶层 `gateway-api.policySecurity.referenceGrant` 可渲染完整 `ReferenceGrant`。
- [x] V2 `/tmp/sd-kube-chart/gateway-reference-grant-spec/evidence/` 关键失败输入：缺失 `from`/`to`、非数组顶层输入与非法元素类型、非法简写、空数组或去空后为空、超过 16 项，以及 from/to 字段缺失与非法 `group`/`kind`/`namespace`/`name`，执行 `helm template`；预期渲染中断且错误信息包含对应模板前缀或字段路径。
- [x] V3 `/tmp/sd-kube-chart/gateway-reference-grant-spec/evidence/` 简写正则与回归：加载真实 `templates/base/_env.tpl`，执行 `helm template` 验证 `GATEWAY.REFERENCE_GRANT.FROM` 与 `TO` 的典型匹配、空首段、可选 `name` 捕获为空、不匹配与非法输入类型；预期与模板行为一致，既有 `gateway-api.policySecurity.referenceGrant` 渲染无回归。
