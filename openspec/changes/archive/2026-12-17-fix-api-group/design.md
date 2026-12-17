# 修正 apiGroup / apiGroups 处理设计

## 技术目标

- capability：`api-resources` 共享结构 `apiGroup` / `apiGroups` 字段校验
- artifact-type：Helm 模板
- target：`templates/api-resources/` 下 6 个共享结构模板的 `apiGroup` / `apiGroups` 字段

## 设计决策

### Decision: apiGroups 通配符校验

- requirements：`PolicyRule.apiGroups 语义`
- choice：在逐元素 trim 后，元素含 `*` 且不等于 `*` 时以 `[definitions.policyRule] apiGroups` 前缀中断，其余沿用保留空串与去重逻辑。
- rationale：仅独立 `*` 合法，前缀通配符需尽早失败。

### Decision: Subject.apiGroup 按 kind 校验

- requirements：`Subject.apiGroup 语义`
- choice：先拒绝含 `*` 的独立/非独立通配符；`ServiceAccount` 要求为空，`User`/`Group` 要求精确等于 `rbac.authorization.k8s.io`，否则以 `[old.subject] apiGroup` 前缀中断。
- rationale：与 API Server 对 Subject 的组约束一致。

### Decision: RoleRef.apiGroup 必填精确值

- requirements：`RoleRef.apiGroup 语义`
- choice：调用 `base.get` 必填模式并在 `base.string.normalize` 与 trim 后校验精确等于 `rbac.authorization.k8s.io`，不符时以 `[definitions.roleRef] apiGroup` 前缀中断。
- rationale：Role/ClusterRole 只属于 RBAC 组。

### Decision: 指针型 apiGroup 省略与通配符拒绝

- requirements：`指针型 ObjectReference.apiGroup 语义`
- choice：缺失或 trim 后为空时省略输出；非空值含 `*` 时以各自模板前缀中断；IngressClassParametersReference 移除 `allowEmpty: false` 以允许显式空串。
- rationale：`*string` 语义下空串等效未设置，禁止通配符。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：按 [`core-capabilities.md`](../references/core-capabilities.md) `base.get` 契约调用；RoleRef.apiGroup 传 `required=true`，其余按可选字段默认。
- output：按 `core-capabilities.md` `base.get` 契约。
- ownership：取值、别名与必填校验由 `base.get` 负责；字段语义与失败信息由本层负责。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：按模板契约注释传入 `base.get` 输出文本。
- output：解码后的 string，非 string 中断。
- ownership：YAML 标量还原与类型校验由 `base.string.normalize` 负责。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：按 `core-capabilities.md` `base.field` 契约调用，传递 key、值、`quote` 或 `base.slice`。
- output：按 `core-capabilities.md` `base.field` 契约。
- ownership：渲染与枚举校验由 `base.field` 负责。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：string list。
- output：YAML 列表；非 slice 中断。
- ownership：列表序列化由 `base.slice` 负责。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 解析结果。
- output：布尔字符串。
- ownership：解析错误判定由该模板负责。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [kind, kindAllows]`。
- output：官方枚举拼写或中断。
- ownership：`old.subject` 的 kind 归一化由该模板负责。

## 代码边界

### `templates/api-resources/Definitions/_PolicyRule.tpl`

- access：`write`
- operations：更新 `apiGroups` 契约注释与元素校验逻辑
- writable-scopes：`definitions.policyRule` 中 `apiGroups` 契约注释与字段块

### `templates/api-resources/Old/_Subject.tpl`

- access：`write`
- operations：更新 `apiGroup` 契约注释、字段块与 kind 分支校验
- writable-scopes：`old.subject` 中 `apiGroup` 契约注释、字段块与 `apiGroup` 相关校验分支

### `templates/api-resources/Definitions/_RoleRef.tpl`

- access：`write`
- operations：更新 `apiGroup` 契约注释与字段块
- writable-scopes：`definitions.roleRef` 中 `apiGroup` 契约注释与字段块

### `templates/api-resources/Definitions/_TypedLocalObjectReference.tpl`

- access：`write`
- operations：更新 `apiGroup` 契约注释与字段块
- writable-scopes：`definitions.typedLocalObjectReference` 中 `apiGroup` 契约注释与字段块

### `templates/api-resources/Definitions/_TypedObjectReference.tpl`

- access：`write`
- operations：更新 `apiGroup` 契约注释与字段块
- writable-scopes：`definitions.typedObjectReference` 中 `apiGroup` 契约注释与字段块

### `templates/api-resources/Definitions/_IngressClassParametersReference.tpl`

- access：`write`
- operations：更新 `apiGroup` 契约注释与字段块
- writable-scopes：`definitions.ingressClassParametersReference` 中 `apiGroup` 契约注释与字段块

## 验证设计

- 最小有效：`definitions.policyRule` 仅渲染 `apiGroups: [""]`；`old.subject` 的 `ServiceAccount` 省略 `apiGroup`；`definitions.roleRef` 提供 `rbac.authorization.k8s.io`；指针型模板省略 `apiGroup`。
- 较完整有效：`apiGroups` 含 `""`、`"apps"` 与 `"*"`；`User`/`Group` 提供 `rbac.authorization.k8s.io`；指针型模板提供非空组值。
- 关键失败：`apiGroups` 含 `"apps*"`；`Subject` 的 `User`/`Group` 缺失或错误组；`RoleRef` 缺失、空串、其他值；指针型模板传 `"*"` 或 `"a*b"`。
