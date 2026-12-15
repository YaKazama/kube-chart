---
updated_at: "2026-12-14T15:44:07Z"
---

# RBAC 模板组规格

## Purpose

为 library Chart 提供 Kubernetes `rbac.authorization.k8s.io/v1` RBAC 资源及其共享结构的渲染能力：4 个顶层资源模板 `rbac.clusterRole`、`rbac.clusterRoleBinding`、`rbac.role`、`rbac.roleBinding`，以及字段片段模板 `definitions.aggregationRule`、`definitions.policyRule`、`definitions.roleRef`、`old.subject`；仅接受原生 Kubernetes map、array 与 string 结构。

## ADDED Requirements

### Requirement: 顶层 RBAC 资源固定头部与 metadata

系统 MUST 将 4 个顶层模板分别渲染为单个对应资源：`rbac.clusterRole` 为 `ClusterRole`、`rbac.clusterRoleBinding` 为 `ClusterRoleBinding`、`rbac.role` 为 `Role`、`rbac.roleBinding` 为 `RoleBinding`。

- `apiVersion` MUST 固定为 `rbac.authorization.k8s.io/v1`，`kind` MUST 为对应资源的固定值；两者 MUST 在输出中最先渲染。
- 其余字段 MUST 按各资源官方字段顺序渲染；MUST NOT 输出 `status`、文档分隔符 `---` 或其他资源。
- `metadata` MUST 以当前上下文委托既有 `definitions.objectMeta` 渲染；渲染结果 MUST 可解析、非空且包含 `name`；结果为空或无法解析时 MUST 中断并指出 `metadata`，名称缺失或不合法导致的中断 MUST 保留既有底层能力的失败信息。
- `ClusterRole` 与 `ClusterRoleBinding` 为 cluster-scoped，其 `metadata` MUST NOT 包含 `namespace`，即使输入提供 `namespace` 也不输出。
- `Role` 与 `RoleBinding` 的 `metadata` MUST 沿用 `definitions.objectMeta` 现有命名空间行为。

#### Scenario: 最小资源输入

- **WHEN** 分别以最小合法输入调用 4 个顶层模板
- **THEN** 各输出以固定 `apiVersion`、`kind` 开头，包含非空 `metadata`，且不输出 `status` 与 `---`

#### Scenario: cluster 层级资源不输出 namespace

- **WHEN** 调用 `rbac.clusterRole` 或 `rbac.clusterRoleBinding` 且输入包含 `namespace`
- **THEN** 输出的 `metadata` 不包含 `namespace`

#### Scenario: 命名空间级资源输出 namespace

- **WHEN** 调用 `rbac.role` 或 `rbac.roleBinding` 且输入提供 `namespace`
- **THEN** 输出的 `metadata` 按 `definitions.objectMeta` 现有行为包含 `namespace`

#### Scenario: metadata 缺失或不含 name

- **WHEN** 输入缺少可用名称，导致 `metadata` 为空或不包含 `name`
- **THEN** 渲染中断且不输出资源

#### Scenario: 忽略 status 输入

- **WHEN** 输入包含 `status`
- **THEN** 输出不包含 `status`

### Requirement: definitions.aggregationRule

系统 MUST 按 `clusterRoleSelectors` 渲染 `definitions.aggregationRule` 字段片段，只输出 `clusterRoleSelectors`，不输出父级键。

- `clusterRoleSelectors` MUST 为 LabelSelector array，可选；缺失、`null` 或空数组时 MUST 返回空内容（不输出该字段）。
- 非 array 或元素非 map 时 MUST 中断并指出 `clusterRoleSelectors`。
- 元素为空 map 时 MUST 输出空选择器 `{}`，表示匹配所有对象；不得将其作为空结果丢弃。
- 元素为非空 map 时 MUST 委托既有 `definitions.labelSelector` 渲染，并沿用其失败边界（包括 `matchLabels` 必填非空）。
- 收集的选择器 MUST 按完全相等去重，保留首次出现顺序。
- 去重后为空时 MUST 返回空内容。

#### Scenario: 渲染非空选择器

- **WHEN** `clusterRoleSelectors` 含多个非空 LabelSelector map
- **THEN** 输出 `clusterRoleSelectors` 列表，元素由 `definitions.labelSelector` 渲染并保持输入顺序

#### Scenario: 保留空选择器

- **WHEN** `clusterRoleSelectors` 含空 map `{}`
- **THEN** 输出对应元素为 `{}`，不丢弃该元素

#### Scenario: 选择器去重

- **WHEN** `clusterRoleSelectors` 含两个渲染结果完全相同的元素
- **THEN** 输出只保留首次出现的一个元素

#### Scenario: 选择器缺失或为空

- **WHEN** `clusterRoleSelectors` 缺失、为 `null` 或为空数组
- **THEN** `definitions.aggregationRule` 返回空内容

#### Scenario: 选择器类型非法

- **WHEN** `clusterRoleSelectors` 不是 array，或包含非 map 元素
- **THEN** 渲染中断并指出 `clusterRoleSelectors`

#### Scenario: 沿用 labelSelector 失败

- **WHEN** 某个非空选择器缺少必需的 `matchLabels` 或取值非法
- **THEN** 渲染中断并保留 `definitions.labelSelector` 的失败信息

### Requirement: definitions.policyRule

系统 MUST 按 `apiGroups`、`nonResourceURLs`、`resourceNames`、`resources`、`verbs` 的官方字段顺序渲染 PolicyRule 字段片段，只输出上述字段，不输出 `rules` 父键或 `status`。

- 五个字段 MUST 均为可选 string array；缺失、`null`、空数组或清洗后为空时 MUST NOT 输出对应字段。
- 字段不是 array，或任一元素不是 string 时 MUST 中断并指出对应字段名。
- `apiGroups` 元素 MUST 去除首尾空白，去除后为空字符串的项 MUST 保留并按完全相等去重；显式 `""` 表示 core API group，MUST 显式渲染为列表元素 `""`，不得因去空而省略；清洗后列表非空（含仅由 `""` 组成的情况）时 MUST 输出。
- `nonResourceURLs`、`resourceNames`、`resources`、`verbs` 元素 MUST 去除首尾空白、丢弃空字符串并去重；清洗后为空时 MUST 省略对应字段。
- `nonResourceURLs` 清洗后非空时，`apiGroups`、`resourceNames`、`resources` 中任一清洗后非空 MUST 中断并指出 `nonResourceURLs`。
- `nonResourceURLs` 元素中的 `*` MUST 仅作为完整最后一段出现（元素等于 `*`，或以 `/*` 结尾且此前不含 `*`）；出现于其他位置 MUST 中断并指出 `nonResourceURLs`。
- 五个字段均无有效内容时 MUST 返回空内容。

#### Scenario: 官方字段顺序

- **WHEN** 分别提供资源规则（`apiGroups`、`resourceNames`、`resources`、`verbs`）与非资源规则（`nonResourceURLs`、`verbs`）
- **THEN** 资源规则输出顺序为 `apiGroups`、`resourceNames`、`resources`、`verbs`，非资源规则输出顺序为 `nonResourceURLs`、`verbs`

#### Scenario: apiGroups 显式空字符串

- **WHEN** `apiGroups` 为 `["", "", "apps"]`
- **THEN** 输出 `apiGroups` 列表包含显式项 `""` 与 `apps`，且重复的 `""` 被去除

#### Scenario: 其他数组去空去重

- **WHEN** `resources` 为 `["", "  ", "pods", "pods"]`
- **THEN** 输出 `resources` 只包含单个 `pods`

#### Scenario: 字段为空时省略

- **WHEN** 某字段缺失、为 `null`、为空数组或清洗后为空
- **THEN** 输出不包含该字段

#### Scenario: 全部字段为空

- **WHEN** 五个字段均缺失或均为空
- **THEN** `definitions.policyRule` 返回空内容

#### Scenario: 字段类型非法

- **WHEN** 任一字段不是 array，或其元素不是 string
- **THEN** 渲染中断并指出对应字段名

#### Scenario: nonResourceURLs 与资源规则互斥

- **WHEN** `nonResourceURLs` 清洗后非空，且 `apiGroups`、`resourceNames`、`resources` 中任一清洗后非空
- **THEN** 渲染中断并指出 `nonResourceURLs`

#### Scenario: nonResourceURLs 通配符合法位置

- **WHEN** `nonResourceURLs` 含 `/healthz/*` 或 `*`
- **THEN** 渲染成功并输出对应元素

#### Scenario: nonResourceURLs 通配符非法位置

- **WHEN** `nonResourceURLs` 含 `/api/*/pods` 或 `/api*`
- **THEN** 渲染中断并指出 `nonResourceURLs`

### Requirement: definitions.roleRef

系统 MUST 按 `apiGroup`、`kind`、`name` 的官方字段顺序渲染 RoleRef 字段片段，只输出上述字段，不输出父级键。

- 字段值 MUST 为 string 标量；非 string MUST 中断渲染。
- `apiGroup` MUST 可选；缺失、`null`、空字符串或仅空白时不输出，不补默认值，也不校验格式。
- `kind` 与 `name` MUST 必填；缺失、`null`、为空或仅空白时 MUST 中断并指出对应字段名。
- 非空 string 字段 MUST 以带引号字符串输出。

#### Scenario: 完整字段顺序

- **WHEN** 同时提供 `apiGroup`、`kind`、`name`
- **THEN** 输出顺序为 `apiGroup`、`kind`、`name`

#### Scenario: apiGroup 省略且不补默认值

- **WHEN** 只提供 `kind` 与 `name`
- **THEN** 输出只包含 `kind` 与 `name`，不包含 `apiGroup`

#### Scenario: kind 或 name 缺失

- **WHEN** `kind` 或 `name` 缺失、为 `null`、为空或仅空白
- **THEN** 渲染中断并指出对应字段名

#### Scenario: 字段非 string

- **WHEN** 任一字段不是 string
- **THEN** 渲染中断

#### Scenario: 忽略未知键

- **WHEN** 上下文包含 `apiGroup`、`kind`、`name` 以外的键
- **THEN** 输出不包含这些键且不中断渲染

### Requirement: old.subject

系统 MUST 按 `apiGroup`、`kind`、`name`、`namespace` 的官方字段顺序渲染 Subject 字段片段，只输出上述字段，不输出父级键。

- 所有字段值 MUST 为 string 标量；非 string MUST 中断渲染。
- `kind` MUST 必填，并 MUST 大小写不敏感归一化为 `User`、`Group` 或 `ServiceAccount`；缺失、`null`、为空、仅空白或不在枚举内时 MUST 中断，未命中时 MUST 给出合法范围。
- `name` MUST 必填；缺失、`null`、为空或仅空白时 MUST 中断。
- `apiGroup` MUST 可选；缺失、`null`、为空或仅空白时不输出，不自动补默认 `apiGroup`。
- `kind` 为 `ServiceAccount` 时：`namespace` MUST 必填且非空，否则 MUST 中断；`apiGroup` MUST 为空或未提供，提供非空 `apiGroup` 时 MUST 中断。
- `kind` 为 `User` 或 `Group` 时：`namespace` MUST 为空或未提供，提供非空 `namespace` 时 MUST 中断；非空 `apiGroup` 合法并 MUST 输出。
- 除 `kind`、`name` 外，仅当字段生效时输出对应字段：`apiGroup` 非空时输出，`namespace` 仅在 `ServiceAccount` 时输出。

#### Scenario: kind 大小写归一化

- **WHEN** `kind` 为 `user`、`GROUP` 或 `serviceaccount`
- **THEN** 输出分别为 `User`、`Group` 或 `ServiceAccount`

#### Scenario: User 或 Group 显式 apiGroup

- **WHEN** `kind` 为 `User`，`apiGroup` 为 `rbac.authorization.k8s.io`，且提供 `name`
- **THEN** 输出顺序为 `apiGroup`、`kind`、`name`

#### Scenario: ServiceAccount 输出 namespace

- **WHEN** `kind` 为 `ServiceAccount`，提供 `name` 与 `namespace`
- **THEN** 输出顺序为 `kind`、`name`、`namespace`，不输出 `apiGroup`

#### Scenario: 不自动补默认 apiGroup

- **WHEN** `User` 或 `Group` 未提供 `apiGroup`
- **THEN** 输出不包含 `apiGroup`

#### Scenario: ServiceAccount 缺少 namespace

- **WHEN** `kind` 为 `ServiceAccount` 且 `namespace` 缺失、为 `null`、为空或仅空白
- **THEN** 渲染中断并指出 `namespace`

#### Scenario: ServiceAccount 带非空 apiGroup

- **WHEN** `kind` 为 `ServiceAccount` 且 `apiGroup` 非空
- **THEN** 渲染中断并指出 `apiGroup`

#### Scenario: User 或 Group 带非空 namespace

- **WHEN** `kind` 为 `User` 或 `Group` 且 `namespace` 非空
- **THEN** 渲染中断并指出 `namespace`

#### Scenario: kind 缺失或非法

- **WHEN** `kind` 缺失、为 `null`、为空、仅空白或不属于 `User`、`Group`、`ServiceAccount`
- **THEN** 渲染中断并给出合法范围

#### Scenario: name 缺失

- **WHEN** `name` 缺失、为 `null`、为空或仅空白
- **THEN** 渲染中断并指出 `name`

#### Scenario: 字段非 string

- **WHEN** 任一字段不是 string
- **THEN** 渲染中断

#### Scenario: 忽略未知键

- **WHEN** 上下文包含上述字段以外的键
- **THEN** 输出不包含这些键且不中断渲染

### Requirement: rbac.clusterRole

系统 MUST 按 `apiVersion`、`kind`、`aggregationRule`、`metadata`、`rules` 顺序渲染 ClusterRole。

- `aggregationRule` MUST 可选；缺失、`null` 或空 map 时不输出；非 map 时 MUST 中断并指出 `aggregationRule`。
- `aggregationRule` 为非空 map 时 MUST 委托 `definitions.aggregationRule` 渲染，解析其结果后输出；委托结果为空时 MUST NOT 输出该字段；子模板失败 MUST 保留其自身失败信息。
- `rules` MUST 可选 PolicyRule array；缺失、`null` 或空数组时不输出；非 array 时 MUST 中断并指出 `rules`。
- `rules` 元素 MUST 为 map，非 map 时 MUST 中断并指出 `rules`；每个元素 MUST 委托 `definitions.policyRule` 渲染，子模板失败 MUST 保留其自身失败信息。
- 回收的规则 MUST 移除空结果、按完全相等去重并保持首次出现顺序；去重后为空时不输出 `rules`。

#### Scenario: 完整字段顺序

- **WHEN** 同时提供 `aggregationRule`、`metadata` 与 `rules`
- **THEN** 输出顺序为 `apiVersion`、`kind`、`aggregationRule`、`metadata`、`rules`

#### Scenario: 最小输入省略可选字段

- **WHEN** 只提供合法 `name`
- **THEN** 输出只包含 `apiVersion`、`kind` 与 `metadata`，不输出 `aggregationRule` 与 `rules`

#### Scenario: aggregationRule 为空或缺失

- **WHEN** `aggregationRule` 缺失、为 `null` 或为空 map
- **THEN** 不输出 `aggregationRule`

#### Scenario: aggregationRule 类型非法

- **WHEN** `aggregationRule` 不是 map
- **THEN** 渲染中断并指出 `aggregationRule`

#### Scenario: aggregationRule 委托结果为空

- **WHEN** `aggregationRule` 为非空 map，但其 `clusterRoleSelectors` 缺失或为空数组
- **THEN** 不输出 `aggregationRule`

#### Scenario: rules 去重去空

- **WHEN** `rules` 含重复规则或渲染结果为空的内容
- **THEN** 重复规则只保留首次出现，空结果不输出；全部为空时不输出 `rules`

#### Scenario: rules 类型非法

- **WHEN** `rules` 不是 array，或元素不是 map
- **THEN** 渲染中断并指出 `rules`

#### Scenario: 透传子模板失败

- **WHEN** `definitions.policyRule` 因规则字段非法而中断
- **THEN** 渲染中断并保留其字段信息

### Requirement: rbac.role

系统 MUST 按 `apiVersion`、`kind`、`metadata`、`rules` 顺序渲染 Role；`metadata` MUST 沿用 `definitions.objectMeta` 现有命名空间行为。

- `rules` MUST 可选 PolicyRule array；处理规则与 ClusterRole 一致：非 array 或元素非 map 时中断，逐项委托 `definitions.policyRule`，移除空结果、按完全相等去重并保持首次出现顺序，清洗后为空时不输出。

#### Scenario: 完整字段顺序

- **WHEN** 提供合法 `name`、`namespace` 与 `rules`
- **THEN** 输出顺序为 `apiVersion`、`kind`、`metadata`、`rules`，且 `metadata` 包含 `namespace`

#### Scenario: rules 为空或缺失

- **WHEN** `rules` 缺失、为 `null` 或为空数组
- **THEN** 不输出 `rules`

#### Scenario: rules 去重去空

- **WHEN** `rules` 含重复规则或渲染结果为空的内容
- **THEN** 重复规则只保留首次出现，空结果不输出

#### Scenario: rules 类型非法

- **WHEN** `rules` 不是 array，或元素不是 map
- **THEN** 渲染中断并指出 `rules`

### Requirement: rbac.clusterRoleBinding 与 rbac.roleBinding

系统 MUST 使 `rbac.clusterRoleBinding` 与 `rbac.roleBinding` 分别按 `apiVersion`、`kind`、`metadata`、`roleRef`、`subjects` 顺序渲染，`kind` 分别为 `ClusterRoleBinding` 与 `RoleBinding`。

- `roleRef` MUST 必填；缺失、`null`、空 map 或非 map 时 MUST 中断并指出 `roleRef`。
- `roleRef` 为非空 map 时 MUST 委托 `definitions.roleRef` 渲染，解析结果后输出；子模板失败 MUST 保留其自身失败信息。
- `subjects` MUST 可选 Subject array；缺失、`null` 或空数组时不输出；非 array 时 MUST 中断并指出 `subjects`。
- `subjects` 元素 MUST 为 map，非 map 时 MUST 中断并指出 `subjects`；每个元素 MUST 委托 `old.subject` 渲染，子模板失败 MUST 保留其自身失败信息。
- 回收的 subjects MUST 按完全相等去重并保持首次出现顺序；`subjects` 缺失、`null` 或为空数组时不输出。
- `ClusterRoleBinding` 的 `metadata` MUST NOT 包含 `namespace`；`RoleBinding` 的 `metadata` MUST 沿用 `definitions.objectMeta` 现有命名空间行为。

#### Scenario: 最小绑定输入

- **WHEN** 只提供合法 `name` 与 `roleRef`
- **THEN** ClusterRoleBinding 与 RoleBinding 输出均包含 `apiVersion`、`kind`、`metadata`、`roleRef`，不输出 `subjects`

#### Scenario: 完整绑定字段顺序

- **WHEN** 同时提供 `roleRef` 与 `subjects`
- **THEN** 输出顺序为 `apiVersion`、`kind`、`metadata`、`roleRef`、`subjects`

#### Scenario: roleRef 缺失或为空

- **WHEN** `roleRef` 缺失、为 `null` 或为空 map
- **THEN** 渲染中断并指出 `roleRef`

#### Scenario: roleRef 类型非法

- **WHEN** `roleRef` 不是 map
- **THEN** 渲染中断并指出 `roleRef`

#### Scenario: roleRef 子字段非法

- **WHEN** `roleRef` 缺少 `kind`、`name` 或字段类型非法
- **THEN** 渲染中断并指出对应子字段

#### Scenario: subjects 缺失或为空

- **WHEN** `subjects` 缺失、为 `null` 或为空数组
- **THEN** 不输出 `subjects`

#### Scenario: subjects 去重去空

- **WHEN** `subjects` 含渲染结果完全重复的元素
- **THEN** 只保留首次出现的一个元素

#### Scenario: subjects 类型非法

- **WHEN** `subjects` 不是 array，或元素不是 map
- **THEN** 渲染中断并指出 `subjects`

#### Scenario: 透传 subject 校验失败

- **WHEN** `old.subject` 因 `kind`、`name`、`apiGroup` 或 `namespace` 非法而中断
- **THEN** 渲染中断并保留其字段信息

### Requirement: 数组清洗与显式空字符串

系统 MUST 对 RBAC 数组字段的回收结果按完全相等去重，并保留首次出现顺序；清洗后的输出 MUST 保持输入顺序。无内容的结果 MUST 丢弃，空选择器 `{}` 为合法 LabelSelector MUST 保留；清洗后为空的数组字段 MUST NOT 输出。

- 适用字段包括：`rules`、`subjects`、`clusterRoleSelectors` 以及 `definitions.policyRule` 的五个 string array 字段。
- `definitions.policyRule.apiGroups` 的显式空字符串 `""` MUST 保留并参与去重，不得被去空移除；其他 string array 字段的空字符串 MUST 移除。

#### Scenario: 重复项去重

- **WHEN** 数组字段包含完全相同的重复项
- **THEN** 输出只保留首次出现的项

#### Scenario: 空项移除

- **WHEN** string array 字段包含空字符串项
- **THEN** 除 `apiGroups` 外的该字段输出移除这些空字符串项

#### Scenario: 全空省略

- **WHEN** 数组字段清洗后为空列表
- **THEN** 不输出该字段

#### Scenario: apiGroups 空字符串保留

- **WHEN** `apiGroups` 含显式 `""` 与重复 `""`
- **THEN** 输出保留一个显式 `""` 列表项且不省略该字段

## 非目标

- 不输出 `status`，输入 `status` 静默忽略。
- 不支持抽象字符串简写；各模板仅接受原生 map、array 与 string 结构。
- 不新增或修改 `base.*`；不修改 `definitions.labelSelector`、`definitions.objectMeta` 的现有行为，包括 `definitions.labelSelector` 的 `matchLabels` 必填语义；二者仅作为既有能力复用。
- 不新增第 5 个顶层模板，不抽取额外公共或辅助命名模板。
- 不校验 `roleRef.kind` 枚举、`roleRef.apiGroup` 与 `roleRef.name` 的格式或引用目标是否存在；不校验 `old.subject.name` 与 `old.subject.namespace` 的格式。
- 不校验 `nonResourceURLs` 是否仅用于 ClusterRole 或 ClusterRoleBinding 的引用关系。
- 不为 `roleRef.apiGroup`、`old.subject.apiGroup` 等字段自动补默认值，不生成未提供的 `rules`、`subjects` 或 `aggregationRule` 占位。
