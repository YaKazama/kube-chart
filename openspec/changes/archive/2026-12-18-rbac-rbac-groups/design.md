# rbac 组合资源组模板设计

## 技术目标

- capability：`rbac.rbacNsd`、`rbac.rbacCluster`
- artifact-type：Helm 命名模板
- target：`templates/api-resources/Rbac/_RbacGroup.tpl`

## 设计决策

### Decision: 组合入口与输出组织

- requirements：`命名空间级 RBAC 资源组 rbac.rbacNsd`、`集群级 RBAC 资源组 rbac.rbacCluster`
- choice：在 `_RbacGroup.tpl` 新增两个组合入口与三段式数据辅助模板 `rbac.rbacGroup.compose`；compose 只返回归一化数据，入口按固定顺序渲染 3 个资源并用 `---` 连接，首尾不加 `---`。
- rationale：同属 RBAC 组合能力且共享关联计算，作为既有单资源输出规则的显式例外，避免侵入单资源模板。

### Decision: 输入归一化与上下文隔离

- requirements：`Metadata 继承与显式覆盖`
- choice：子 map 经 `base.get` 与 YAML 解析保护归一为空 map 或失败；顶层通用元数据按 `base.get` 优先级解析后作为默认值，与子 map 显式字段合并，深拷贝构造隔离上下文。
- rationale：复用 `base.get` 的优先级与别名语义，且不污染调用方上下文。

### Decision: 跨资源标识与 namespace 计算

- requirements：`ServiceAccount 名称与隔离后缀`、`统一 namespace 规则`、`角色名称与 Binding 名称对齐`
- choice：入口一次性计算 `$saName`、`$saNamespace`、`$roleName`；名称复用 `base.name`（SA 默认模式、角色 `rbac` 模式），namespace 复用 `base.namespace`；仅默认推导的 SA 名称追加 `-ns` / `-cluster`。
- rationale：跨资源引用集中闭合，避免子模板分散推导产生不一致。

### Decision: namespace 优先级与冲突拦截

- requirements：`统一 namespace 规则`
- choice：`rbac.rbacNsd` 统一 namespace 优先级为 `serviceAccount.namespace` > 顶层继承 > `default`，`role`/`roleBinding` 显式不同即中断；`rbac.rbacCluster` 仅 SA 与 subjects 使用该 namespace。
- rationale：保证三资源位于同一命名空间且不向集群级资源输出 namespace。

### Decision: Binding 关联默认值与 subjects

- requirements：`roleRef 默认注入与跨级拦截`、`subjects 生成规则`
- choice：在隔离副本上仅对缺失键补齐 `roleRef` 的 `apiGroup`、`kind`（经 `base.string.enum` 归一，集群模式拒绝 Role）、`name` 与 Binding 名称；subjects 缺省生成单个 SA subject，显式条目仅补缺失 `name`/`namespace`；显式字段校验仍委托底层 roleBinding 模板。
- rationale：显式配置优先且跨级拦截集中在入口，底层模板继续完成校验渲染。

### Decision: 底层复用与资源标识锁定

- requirements：`复用底层单资源模板与资源标识锁定`
- choice：按作用域委托 `core.serviceAccount`、`rbac.role`/`rbac.clusterRole`、`rbac.roleBinding`/`rbac.clusterRoleBinding`；写入计算字段时清理冲突的 `fullname` 与别名键，`apiVersion`/`kind` 由底层模板固定。
- rationale：复用既有单资源实现与失败边界，确保固定身份不可被输入覆盖。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：遵循 `openspec/references/core-capabilities.md` 的 `base.get` 契约；入口用于读取子 map、元数据、name/namespace 相关字段与 subjects 条目。
- output：YAML 字符串；调用方按 `fromYaml`/`fromYamlArray` 与错误 helper 恢复。
- ownership：`base.get` 负责四层来源、别名、合并与必填；入口负责集合归一与业务规则。

### Dependency: `base.name`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：遵循 `base.name` 契约；入口以 map 上下文调用默认模式（SA）与 `list [context, rbac]` 模式（角色名称）。
- output：标准化并校验后的名称字符串；缺失或不合规中断。
- ownership：`base.name` 负责名称解析、标准化与格式校验；入口负责后缀拼接与下发。

### Dependency: `base.namespace`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：遵循 `base.namespace` 契约；入口传入上下文 map 或字符串。
- output：标准化 namespace 字符串，缺失回退 `default`；非法中断。
- ownership：`base.namespace` 负责标准化与格式校验；入口负责来源优先级、冲突判定与下发。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：遵循 `base.string.normalize` 契约；用于解码子 map 索引、kind 与名称候选的标量文本。
- output：解码后的字符串；非标量或非字符串中断。
- ownership：`base.string.normalize` 只负责 YAML 标量解码；入口负责判空与业务分支。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [roleRef.kind 值, (list "Role" "ClusterRole")]`。
- output：官方拼写 `Role` 或 `ClusterRole`；未命中中断并给出允许值。
- ownership：`base.string.enum` 负责大小写不敏感归一化；入口负责跨级拒绝与默认值。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：布尔字符串 `true`/`false`，不解析错误文本。
- ownership：仅判定解析错误形态；入口决定失败或空集合分支。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 返回值。
- output：布尔字符串 `true`/`false`，不解析错误文本。
- ownership：仅判定数组解析错误形态；入口决定失败或回落分支。

### Dependency: `core.serviceAccount`

- availability：`existing`
- source：`templates/api-resources/Core/_ServiceAccount.tpl`
- operation：`consume`
- input：遵循该模板契约的 map 上下文，包含注入的 name、namespace 与继承后的 metadata 及 SA 字段。
- output：单个 core/v1 ServiceAccount YAML 字符串；必填或类型非法中断。
- ownership：ServiceAccount 字段校验与渲染由该模板负责；入口提供一致名称、namespace 与元数据。

### Dependency: `rbac.role`

- availability：`existing`
- source：`templates/api-resources/Rbac/_Role.tpl`
- operation：`consume`
- input：遵循该模板契约的 map 上下文，包含注入的 name、namespace 与继承后的 metadata 及 rules。
- output：单个 Role YAML 字符串；必填或类型非法中断。
- ownership：Role 字段校验与渲染由该模板负责；入口提供一致角色名与元数据。

### Dependency: `rbac.clusterRole`

- availability：`existing`
- source：`templates/api-resources/Rbac/_ClusterRole.tpl`
- operation：`consume`
- input：遵循该模板契约的 map 上下文，包含注入的 name、无 namespace 与继承后的 metadata 及 rules/aggregationRule。
- output：单个 ClusterRole YAML 字符串；必填或类型非法中断。
- ownership：ClusterRole 字段校验与渲染由该模板负责；入口提供一致角色名与元数据。

### Dependency: `rbac.roleBinding`

- availability：`existing`
- source：`templates/api-resources/Rbac/_RoleBinding.tpl`
- operation：`consume`
- input：遵循该模板契约的 map 上下文，包含注入的 Binding 名称、namespace、roleRef、subjects 与继承元数据。
- output：单个 RoleBinding YAML 字符串；必填或类型非法中断。
- ownership：RoleBinding 字段校验与渲染由该模板负责；入口提供一致的 roleRef 与 subjects 默认值。

### Dependency: `rbac.clusterRoleBinding`

- availability：`existing`
- source：`templates/api-resources/Rbac/_ClusterRoleBinding.tpl`
- operation：`consume`
- input：遵循该模板契约的 map 上下文，包含注入的 Binding 名称、无 namespace、roleRef、subjects 与继承元数据。
- output：单个 ClusterRoleBinding YAML 字符串；必填或类型非法中断。
- ownership：ClusterRoleBinding 字段校验与渲染由该模板负责；入口提供一致的 roleRef 与 subjects 默认值。

## 代码边界

### `templates/api-resources/Rbac/_RbacGroup.tpl`

- access：`write`
- operations：`add define "rbac.rbacNsd"`、`add define "rbac.rbacCluster"`、`add define "rbac.rbacGroup.compose"`、`add 紧邻各 define 之前的中文整体契约注释`
- writable-scopes：整文件（新建）

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume base.get`

### `templates/base/_k8s.tpl`

- access：`read`
- operations：`consume base.name`、`consume base.namespace`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume base.string.normalize`、`consume base.string.enum`、`consume base.isFromYamlError`、`consume base.isFromYamlArrayError`

### `templates/api-resources/Core/_ServiceAccount.tpl`

- access：`read`
- operations：`consume core.serviceAccount`

### `templates/api-resources/Rbac/_Role.tpl`

- access：`read`
- operations：`consume rbac.role`

### `templates/api-resources/Rbac/_ClusterRole.tpl`

- access：`read`
- operations：`consume rbac.clusterRole`

### `templates/api-resources/Rbac/_RoleBinding.tpl`

- access：`read`
- operations：`consume rbac.roleBinding`

### `templates/api-resources/Rbac/_ClusterRoleBinding.tpl`

- access：`read`
- operations：`consume rbac.clusterRoleBinding`

## 验证设计

- 最小有效输入：仅顶层 `name` 与空子 map，验证 `rbac.rbacNsd` / `rbac.rbacCluster` 输出顺序、3 文档 `---` 分隔、SA 后缀与自动 subjects/roleRef。
- 较完整输入：顶层元数据继承与子 map 显式覆盖、`serviceAccount` 显式名称不加后缀、角色显式名称驱动 Binding 默认名、显式 subjects 仅补齐 SA 缺失字段、namespace 优先级、`rbac.rbacNsd` 跨级 `ClusterRole` 绑定与 `rbac.rbacCluster` 显式 roleRef。
- 关键失败：`rbac.rbacCluster` roleRef.kind 为 Role、非法 roleRef.kind、`rbac.rbacNsd` 子 map namespace 冲突、子 map 非 map、缺失名称、后缀后名称超限。
- 依赖边界：`core.serviceAccount`、`rbac.*` 与 `base.*` 均为真实既有模板，无需 fixture；使用 `/tmp/sd-kube-chart/rbac-rbac-groups` 最小 application Chart 执行 `/opt/homebrew/bin/helm template`。
