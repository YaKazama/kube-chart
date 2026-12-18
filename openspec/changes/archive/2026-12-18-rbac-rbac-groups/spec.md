---
updated_at: "2026-12-17T17:10:36Z"
---

# rbac 组合资源组模板规格

## Purpose

为父 Chart 提供一次性渲染 RBAC 资源组的命名模板入口，分别覆盖命名空间级与集群级场景，并保持组内资源跨资源关联字段一致。本能力作为既有「命名模板每次只渲染单个资源」约束的 RBAC 组合显式例外，一次输出 3 个以 `---` 分隔的资源文档。

## ADDED Requirements

### Requirement: 命名空间级 RBAC 资源组 rbac.rbacNsd

系统 MUST 提供 `rbac.rbacNsd` 命名模板，按固定顺序 `ServiceAccount`、`Role`、`RoleBinding` 渲染 3 个 YAML 文档，文档间以 `---` 分隔，首尾不输出 `---`。

#### Scenario: 渲染命名空间级资源组

- **WHEN** 父 Chart 以包含 `serviceAccount`、`role`、`roleBinding` 三个 map 的上下文调用 `rbac.rbacNsd`
- **THEN** 依次输出 `ServiceAccount`、`Role`、`RoleBinding` 三个 YAML 文档，三者顶层 `apiVersion` 与 `kind` 固定不可被输入覆盖，且三者均包含 `metadata.namespace`。

#### Scenario: 子 map 缺失、为 null 或空对象

- **WHEN** `serviceAccount`、`role`、`roleBinding` 任一子 map 缺失、为 `null` 或为空对象 `{}`
- **THEN** 该子 map 按空 map 处理并继续渲染，必填缺失由对应单资源模板中断。

### Requirement: 集群级 RBAC 资源组 rbac.rbacCluster

系统 MUST 提供 `rbac.rbacCluster` 命名模板，按固定顺序 `ServiceAccount`、`ClusterRole`、`ClusterRoleBinding` 渲染 3 个 YAML 文档，文档间以 `---` 分隔，首尾不输出 `---`。

#### Scenario: 渲染集群级资源组

- **WHEN** 父 Chart 以包含 `serviceAccount`、`role`、`roleBinding` 三个 map 的上下文调用 `rbac.rbacCluster`
- **THEN** 依次输出 `ServiceAccount`、`ClusterRole`、`ClusterRoleBinding` 三个 YAML 文档，仅 `ServiceAccount` 包含 `metadata.namespace`，`ClusterRole` 与 `ClusterRoleBinding` 严禁包含 `namespace`。

#### Scenario: 子 map 缺失、为 null 或空对象

- **WHEN** `serviceAccount`、`role`、`roleBinding` 任一子 map 缺失、为 `null` 或为空对象 `{}`
- **THEN** 该子 map 按空 map 处理并继续渲染，必填缺失由对应单资源模板中断。

### Requirement: ServiceAccount 名称与隔离后缀

系统 MUST 由组合入口通过 `base.get` 取值并复用 `base.name` 对 ServiceAccount 名称的解析与校验语义计算 `$saName`，同时写入 `ServiceAccount.metadata.name` 与 Binding `subjects[*].name`；顶层默认推导的 SA 名称在 `rbac.rbacNsd` 中追加 `-ns` 后缀、在 `rbac.rbacCluster` 中追加 `-cluster` 后缀；`serviceAccount` 显式提供 `name` / `fullname` 时不追加后缀。

#### Scenario: 顶层默认推导带后缀

- **WHEN** 仅提供顶层名称，未在 `serviceAccount` 中显式指定名称
- **THEN** `rbac.rbacNsd` 的 SA 名称带 `-ns` 后缀，`rbac.rbacCluster` 的 SA 名称带 `-cluster` 后缀，且后缀不作用于 Role / ClusterRole 名称及缺省 Binding 名称。

#### Scenario: 显式 ServiceAccount 名称不加后缀

- **WHEN** `serviceAccount` 显式提供 `name` 或 `fullname`
- **THEN** 该名称按 `base.name` 规则生效且不追加 `-ns` / `-cluster` 后缀，并与 subjects 中的 SA 名称保持一致。

#### Scenario: 后缀后名称校验

- **WHEN** 顶层默认名称追加 `-ns` / `-cluster` 后不满足 `base.name` 名称规则
- **THEN** 渲染中断。

### Requirement: 统一 namespace 规则

系统 MUST 为 `rbac.rbacNsd` 的 3 个资源共享同一个有效 namespace，由组合入口通过 `base.get` 取值并复用 `base.namespace` 语义，来源优先级为 `serviceAccount.namespace` > 顶层继承 namespace > `default`，同时写入三者 `metadata.namespace` 与 subjects；任一子 map 显式 namespace 与统一值冲突时中断报错；`rbac.rbacCluster` 仅 `ServiceAccount` 与 subjects 使用该 namespace。

#### Scenario: namespace 优先级

- **WHEN** `serviceAccount.namespace` 存在
- **THEN** 统一 namespace 取该值；缺失时回退顶层继承 namespace；仍缺失时为 `default`。

#### Scenario: 子 map namespace 冲突

- **WHEN** `rbac.rbacNsd` 下 `role` 或 `roleBinding` 显式配置的 `namespace` 与统一 namespace 不一致
- **THEN** 渲染中断并给出冲突错误；`rbac.rbacCluster` 下 `ClusterRole` 与 `ClusterRoleBinding` 输入中的 `namespace` 不输出。

### Requirement: 角色名称与 Binding 名称对齐

系统 MUST 通过 `base.get` 取值并复用 `base.name` 对角色名称的解析与校验语义计算 `$roleName`，写入 `Role` / `ClusterRole` 的 `metadata.name` 与缺省 `roleRef.name`；`role` 显式提供的 `name` / `fullname` 覆盖顶层继承值；Binding 名称未指定时默认与 `$roleName` 一致，显式值优先。

#### Scenario: 角色名称对齐

- **WHEN** `role` 未显式提供名称
- **THEN** Role / ClusterRole 的 `metadata.name` 取顶层继承名称并作为 `$roleName`；`role` 显式提供名称时以显式值为准。

#### Scenario: 角色与 Binding 名称对齐

- **WHEN** 未显式指定 `roleBinding` 名称
- **THEN** Binding 的 `metadata.name` 等于 `$roleName`，`roleRef.name` 也等于 `$roleName`，即使顶层 `name` 与 `$roleName` 不同。

#### Scenario: 显式 Binding 名称覆盖

- **WHEN** `roleBinding` 显式提供名称
- **THEN** 以显式名称为准，`roleRef.name` 仍为 `$roleName`。

### Requirement: roleRef 默认注入与跨级拦截

系统 MUST 为 `roleBinding.roleRef` 缺省补齐 `apiGroup: rbac.authorization.k8s.io` 与随作用域的 `kind`（`Role` 或 `ClusterRole`），`kind` 仅接受 `Role` / `ClusterRole` 并大小写不敏感归一化为官方值；`rbac.rbacNsd` 允许显式覆盖为 `ClusterRole`，`rbac.rbacCluster` 下设为 `Role` 时必须中断报错；显式 `roleRef` 字段优先且受 `definitions.roleRef` 校验约束。

#### Scenario: 缺省 roleRef

- **WHEN** `roleBinding.roleRef` 未完整提供
- **THEN** 缺省补齐 `apiGroup`、`kind`（随作用域）与 `name: $roleName`。

#### Scenario: 显式 roleRef 字段覆盖

- **WHEN** `roleBinding.roleRef` 显式提供 `kind`、`name` 或其他字段
- **THEN** 显式字段覆盖默认值并接受 `definitions.roleRef` 校验；`kind` 仅接受 `Role` / `ClusterRole`，其他值中断。

#### Scenario: 命名空间级跨级绑定

- **WHEN** `rbac.rbacNsd` 下 `roleBinding.roleRef.kind` 显式设为 `ClusterRole`
- **THEN** 允许渲染，`roleRef.kind` 输出 `ClusterRole`，`roleRef.name` 仍默认取 `$roleName` 或显式值。

#### Scenario: 集群级模式非法跨级

- **WHEN** `rbac.rbacCluster` 下 `roleBinding.roleRef.kind` 为 `Role`（任意大小写）
- **THEN** 渲染中断报错。

### Requirement: subjects 生成规则

系统 MUST 在 `roleBinding.subjects` 缺失或为空时自动生成单个 `ServiceAccount` subject（`kind: ServiceAccount`、`name: $saName`、`namespace: $saNamespace`，不输出 `apiGroup`）；显式提供 subjects 时保留全部用户条目，仅对 `kind=ServiceAccount` 且缺失 `name` / `namespace` 的条目补齐 `$saName` / `$saNamespace`（显式值优先），`User` / `Group` 条目不受影响。

#### Scenario: 缺省自动生成 subjects

- **WHEN** `roleBinding.subjects` 缺失或为空数组
- **THEN** 输出包含单个 ServiceAccount subject 的 `subjects`。

#### Scenario: 显式 subjects 补齐

- **WHEN** 显式 subjects 中存在 kind 为 ServiceAccount 且缺少 name 或 namespace 的条目
- **THEN** 仅补齐缺失字段，已有显式值保持不变，User / Group 条目原样保留。

### Requirement: Metadata 继承与显式覆盖

系统 MUST 将顶层通用元数据（`name`、`fullname`、`generateName`、`labels`、`annotations`、`helmLabels`、`justNameLabel` 等）作为三个子 map 的继承默认值，按 `base.get` 的上下文自身 > `.Context` > `.Values` > `.Values.global` 及同级 `<key>Alias` 优先级生效；子 map 显式字段覆盖顶层继承值；对象类元数据（`labels`、`annotations`）按子 map 键优先于顶层继承值合并；Binding 名称按角色名称对齐规则处理，顶层 `name` / `fullname` 通过 `$roleName` 生效；渲染过程不得修改调用方传入的上下文。

#### Scenario: 顶层 metadata 继承

- **WHEN** 顶层提供 `labels` / `annotations` 等元数据且子 map 未显式配置
- **THEN** 三个资源继承该元数据。

#### Scenario: 子 map 显式覆盖

- **WHEN** 子 map 显式配置同名元数据字段或对象字段键
- **THEN** 以子 map 的显式值或键为准，覆盖顶层继承值。

#### Scenario: 顶层元数据来源优先级

- **WHEN** 同一顶层元数据字段在多个来源中存在
- **THEN** 按上下文自身 > `.Context` > `.Values` > `.Values.global` 及同级 `<key>Alias` 优先解析。

### Requirement: 复用底层单资源模板与资源标识锁定

系统 MUST 复用 `core.serviceAccount`、`rbac.role`、`rbac.clusterRole`、`rbac.roleBinding`、`rbac.clusterRoleBinding` 渲染各资源，所有跨资源关联字段在组合入口一次性计算后下发；每个资源顶层 `apiVersion` 与 `kind` 由模板内置固定，不允许通过输入覆盖。

#### Scenario: 强制锁定字段不可覆盖

- **WHEN** 输入中提供 `apiVersion` 或 `kind`
- **THEN** 输出仍为固定值，不接受覆盖。

#### Scenario: 底层模板失败传播

- **WHEN** 输入缺少底层单资源模板要求的必填字段或字段类型非法
- **THEN** 渲染中断并保留对应模板的失败语义。

## 非目标

- 不提供 `rbac.rbacCluster` 下绑定 `Role` 的跨级能力。
- 不在组合模板内提供两组共用同一个 ServiceAccount 的自动能力；需共用时由父 Chart 手动采用单资源模板组合。
