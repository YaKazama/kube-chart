---
change-id: rbac-rbac-groups
updated_at: "2026-12-17T16:38:06Z"
---

# rbac 组合资源组模板

## 目标

- 提供一次性创建 RBAC 资源组的模板入口，分别覆盖 namespace 级与 cluster 级场景。

## 需求

- 新增 `rbac.rbacNsd`：固定顺序渲染 `ServiceAccount`、`Role`、`RoleBinding` 三个命名空间级资源。
- 新增 `rbac.rbacCluster`：固定顺序渲染 `ServiceAccount`、`ClusterRole`、`ClusterRoleBinding` 三个集群级资源。
- 期望输入包含 `serviceAccount`、`role`、`roleBinding` 三个 map，省略了 `name` / `fullname` / `generateName` / `labels` / `annotations` / `helmLabels` / `justNameLabel` 等 metadata 通用字段。
- 子 map 缺失、为 `null` 或空对象 `{}` 时按空 map 处理并继续渲染，必填缺失由底层单资源模板中断。
- `serviceAccount` 复用 `core.serviceAccount`；`role` 在 `rbac.rbacNsd` 中复用 `rbac.role`、在 `rbac.rbacCluster` 中复用 `rbac.clusterRole`；`roleBinding` 在 `rbac.rbacNsd` 中复用 `rbac.roleBinding`、在 `rbac.rbacCluster` 中复用 `rbac.clusterRoleBinding`。
- **入口统一计算**：所有跨资源关联字段均在 `rbac.rbacNsd` / `rbac.rbacCluster` 入口一次性算完，再下发给底层单资源模板。
- **显式配置优先**：自动推导仅作默认值，子模块显式配置覆盖顶层及默认规则（强制锁定字段除外），遵循 `base.get` 的设计思路。
- **不可变处理**：预处理时对输入执行 `mustDeepCopy`，防止污染上下文。
- **资源标识强制锁定**：各模板渲染出的 K8s 资源顶层 `apiVersion` 与 `kind` 均由模板内置固定，不允许通过输入参数覆盖。
- **namespace 归属**：`rbac.rbacNsd` 的三个资源全部包含 `namespace`；`rbac.rbacCluster` 仅 `ServiceAccount` 包含 `namespace`，`ClusterRole` 与 `ClusterRoleBinding` 严禁包含 `namespace`。
- **Metadata 继承**：顶层通用元数据（`name`、`fullname`、`generateName`、`labels`、`annotations`、`helmLabels`、`justNameLabel` 等）作为三个子 map 的继承默认值，按 `base.get` 的上下文自身 > `.Context` > `.Values` > `.Values.global` 与同级 `<key>Alias` 优先级生效；子 map 显式字段覆盖顶层继承值。
- **跨资源关联取值**：`$saName`、`$saNamespace`、`$roleName` 不是独立定义的新输入字段，均由入口通过 `base.get` 取值并复用 `base.name` / `base.namespace` 的既有解析语义处理得到。
- **ServiceAccount 名称**：统一计算 `$saName`，同时写入 `ServiceAccount.metadata.name` 和 `RoleBinding` / `ClusterRoleBinding` 的 `subjects[*].name`。
- **ServiceAccount 命名空间**：统一取 `$saNamespace`，同时写入 `ServiceAccount.metadata.namespace` 和 `RoleBinding.subjects[*].namespace`（`ClusterRoleBinding` 中也必填）。
- **namespace 统一规则**：`rbac.rbacNsd` 三个资源共享同一个有效 namespace，优先级为 `serviceAccount.namespace` > 顶层继承 namespace > `default`；任一子 map 显式 namespace 与统一值冲突时中断报错。`rbac.rbacCluster` 仅 `ServiceAccount` 与 subjects 使用该 namespace。
- **角色名称对齐**：统一计算 `$roleName`，同时写入 `Role` / `ClusterRole` 的 `metadata.name` 和 `RoleBinding` / `ClusterRoleBinding` 的 `roleRef.name`。
- **角色类型对齐**：`roleBinding.roleRef.kind` 默认随作用域设为 `Role` 或 `ClusterRole`；仅接受 `Role` / `ClusterRole`（大小写不敏感归一化为官方值），其他值中断；`rbac.rbacNsd` 允许显式覆盖为 `ClusterRole`（跨级绑定存量集群角色）。
- **roleRef 默认注入**：`roleBinding.roleRef.apiGroup` 缺省补 `rbac.authorization.k8s.io`（显式值仍须通过 `definitions.roleRef` 校验）；`roleRef.name` 缺省为 `$roleName`，显式值优先。
- **Binding 名称对齐**：`RoleBinding` / `ClusterRoleBinding` 的名称未指定时，默认与 `$roleName` 保持一致，显式值优先。
- **subjects 生成规则**：`roleBinding.subjects` 缺失或为空时自动生成单个 `ServiceAccount` subject（`kind: ServiceAccount`、`name: $saName`、`namespace: $saNamespace`，不输出 `apiGroup`）；显式提供 subjects 时保留全部用户条目，仅对 `kind=ServiceAccount` 且缺失 `name` / `namespace` 的条目用 `$saName` / `$saNamespace` 补齐（显式值优先），`User` / `Group` 条目不受影响。
- **多组 SA 隔离**：同时调用 `rbacNsd` 和 `rbacCluster` 时，两组各自生成独立的 `ServiceAccount`（通过命名隔离防冲突），`rbac.rbacNsd` 增加 `-ns` 后缀、`rbac.rbacCluster` 增加 `-cluster` 后缀；后缀仅作用于顶层默认推导出的 SA 名称，`serviceAccount` 显式提供 `name` / `fullname` 时不追加后缀；后缀不作用于 Role / ClusterRole 名称及缺省的 Binding 名称。若需共用同一个 SA，则只调用一个组合模板，另一组直接独立调用单资源模板（`role` + `roleBinding`）绑定前者生成的 SA。
- **非法跨级拦截**：`rbac.rbacCluster` 模式下，严禁将 `roleBinding.roleRef.kind` 设为 `Role`，命中时中断报错。

## 期望输入格式

```yaml
serviceAccount: map
role: map
roleBinding: map
```

## 约束

- 上述资源关联与锁定规则均作为组合入口的强制语义。
- 组合模板一次输出 3 个 YAML 文档，文档间以 `---` 分隔，首尾不输出 `---`；作为 RBAC 组合模板的显式例外，需在 spec 中同步调整既有「library Chart 命名模板每次只渲染单个资源、不得拼接多个独立资源」约束。

## 非目标

## 验收

- `rbac.rbacNsd` 按固定顺序渲染 `ServiceAccount`、`Role`、`RoleBinding`，三者均带 `namespace`，跨资源名称与命名空间关联一致。
- `rbac.rbacCluster` 按固定顺序渲染 `ServiceAccount`、`ClusterRole`、`ClusterRoleBinding`，仅 `ServiceAccount` 带 `namespace`，跨资源关联一致。
- 输出 3 个以 `---` 分隔的 YAML 文档，首尾无 `---`。
- 顶层默认推导的 ServiceAccount 名称分别带 `-ns` / `-cluster` 后缀；`serviceAccount` 显式名称不追加后缀；Role / ClusterRole 与缺省 Binding 名称不带后缀。
- `rbac.rbacNsd` 共用统一 namespace，`serviceAccount.namespace` > 顶层继承 > `default`，子 map 显式冲突时中断。
- `subjects` 缺省自动生成单个 ServiceAccount subject；显式 subjects 仅补齐缺失的 `name` / `namespace`。
- `roleRef` 缺省补齐 `apiGroup` / `kind` / `name`，显式值优先且受校验约束。
- `rbac.rbacCluster` 下将 `roleBinding.roleRef.kind` 设为 `Role` 时中断报错。
- 子模块显式配置可覆盖自动推导默认值；强制锁定字段不可被覆盖。

## 开放问题
