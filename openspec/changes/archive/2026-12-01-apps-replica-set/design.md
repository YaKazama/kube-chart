# ReplicaSet 与 DaemonSetSpec minReadySeconds 设计

## 技术目标

- capability：`apps.replicaSet`
- artifact-type：Helm named template
- target：`templates/api-resources/Apps/_ReplicaSet.tpl`

- capability：`apps.replicaSetSpec`
- artifact-type：Helm named template
- target：`templates/api-resources/Apps/_ReplicaSetSpec.tpl`

- capability：`apps.daemonSetSpec`
- artifact-type：Helm named template
- target：`templates/api-resources/Apps/_DaemonSetSpec.tpl` 的 `minReadySeconds` 契约注释与渲染段

## 设计决策

### Decision: 资源骨架复用 Deployment / DaemonSet

- requirements：`ReplicaSet 资源渲染`
- choice：`apps.replicaSet` 原地设置 `_kind` 为 `ReplicaSet`，固定输出 `apiVersion` 与 `kind`，将同一 `.` 传给 `definitions.objectMeta` 与 `apps.replicaSetSpec`，分别校验 `fromYaml` 错误与空输出，再用 `base.field` 以 `base.map` 渲染 `metadata` 与 `spec`。
- rationale：用户要求参考 Deployment / DaemonSet；该骨架与现有资源模板一致，并满足 `spec` 必填和 `.` 透传要求。

### Decision: ReplicaSetSpec 按官方顺序直接取值

- requirements：`ReplicaSetSpec 字段范围与顺序`
- choice：`apps.replicaSetSpec` 直接读取当前 map 上下文，按 `minReadySeconds`、`replicas`、`selector`、`template` 顺序输出；不解析 `spec` 外层，不输出未列出的键。
- rationale：用户要求字段按官方定义及顺序处理，且上下文 `.` 透传。

### Decision: 整数字段处理复用 DeploymentSpec 模式

- requirements：`ReplicaSetSpec minReadySeconds 取值`、`ReplicaSetSpec replicas 取值`
- choice：`minReadySeconds` 与 `replicas` 均通过 `base.get` 取值，使用 `base.env` 的 `SYS.YAML_QUOTED` 剥离外层引号，再交由 `base.int` 与 `base.int.range` 校验 `0..2147483647`；`minReadySeconds` 仅在值大于 `0` 时渲染，`replicas` 在原始值非空时渲染并保留显式 `0`。
- rationale：与 DeploymentSpec 的整数字段行为一致，满足显式 `0` 省略/保留和缺失不输出要求。

### Decision: selector 清洗与基础标签合并

- requirements：`ReplicaSetSpec selector 渲染`
- choice：从 `base.get` 恢复 `selector` 后只保留 `matchLabels`、`matchExpressions`、`matchLabelsAlias`、`matchExpressionsAlias`，用 `base.labels` 取得基础标签并以用户值优先合并，再委托 `definitions.labelSelector`；缺失、非 map、无效 YAML 或空输出均失败。
- rationale：复用 DeploymentSpec / DaemonSetSpec 的既有 selector 契约，保持标签合并与失败边界一致。

### Decision: template 透传 PodTemplateSpec

- requirements：`ReplicaSetSpec template 渲染`
- choice：以原始 `.` 调用 `core.podTemplateSpec`，用 `fromYaml` 恢复后检查解析错误和空输出，再通过 `base.field` 以 `base.map` 渲染。
- rationale：Pod 字段直接位于当前上下文，复用现有 PodTemplateSpec 能力即可覆盖容器、卷和亲和性等字段。

### Decision: DaemonSet minReadySeconds 统一省略 0

- requirements：`DaemonSetSpec minReadySeconds 取值`
- choice：将 `apps.daemonSetSpec` 的 `minReadySeconds` 渲染改为与 DeploymentSpec 相同的 `gt 0` 条件，并同步更新契约注释；取值范围仍为 `0..2147483647`。
- rationale：用户明确要求将 DaemonSet 的显式 `0` 渲染行为统一为省略。

### Decision: 上下文 `.` 透传

- requirements：`ReplicaSet 资源渲染`、`ReplicaSetSpec 字段范围与顺序`
- choice：`apps.replicaSet` 与 `apps.replicaSetSpec` 均不读取或设置 `Context`，父子模板之间只传递原始 `.`；仅按现有资源模板约定原地设置 `_kind`。
- rationale：用户明确要求上下文 `.` 透传，保持与 Deployment / DaemonSet 调用方式一致。

## 依赖契约

### Dependency: `apps.replicaSetSpec`

- availability：`existing`
- source：`templates/api-resources/Apps/_ReplicaSetSpec.tpl`
- operation：`add`
- input：与 `apps.replicaSet` 相同的 `.` 上下文。
- output：非空 ReplicaSetSpec YAML map；必填字段缺失、非法输入或子依赖失败时中断。
- ownership：本 change 新增该模板；字段取值、校验与顺序由 `apps.replicaSetSpec` 负责，`apps.replicaSet` 只校验解析错误和空输出。

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> <键名>`。
- output：YAML 字符串；缺失时为空输出。
- ownership：数据源优先级、同级别名与跨来源合并由 `base.get` 负责。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：`""`。
- output：包含 `SYS.YAML_QUOTED` 的常量 map。
- ownership：固定正则常量由 `base.env` 统一维护。

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：整数、无小数 `float64` 或整数字符串。
- output：十进制整数字符串；非法输入中断。
- ownership：整数归一化与基础范围校验由 `base.int` 负责。

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list <整数> <最小值> <最大值>`。
- output：范围内的数值；越界中断。
- ownership：业务范围校验由调用方传入，区间判断由 `base.int.range` 负责。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <键名> <值> <渲染模板>`。
- output：YAML 键值片段；渲染结果为空时不输出。
- ownership：字段渲染格式由 `base.field` 负责，字段是否生效由调用方判断。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map。
- output：YAML map；非 map 输入中断。
- ownership：最终 map 类型门禁由 `base.map` 负责。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：布尔字符串。
- ownership：YAML 解析错误识别由该模板负责。

### Dependency: `base.labels`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：当前上下文。
- output：标签 map；非法输入中断。
- ownership：基础标签合并与 name 兜底由 `base.labels` 负责。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：含 `_kind`、名称、标签、注解与命名空间字段的上下文。
- output：metadata YAML map；非法输入中断。
- ownership：资源身份对应的名称、标签、注解与命名空间规则由 `definitions.objectMeta` 负责。

### Dependency: `definitions.labelSelector`

- availability：`existing`
- source：`templates/api-resources/Definitions/_LabelSelector.tpl`
- operation：`consume`
- input：含 `matchLabels` 与 `matchExpressions` 的 map。
- output：selector YAML map；非法输入或空 `matchLabels` 中断。
- ownership：selector 结构与表达式归一化由 `definitions.labelSelector` 负责。

### Dependency: `core.podTemplateSpec`

- availability：`existing`
- source：`templates/api-resources/Core/_PodTemplateSpec.tpl`
- operation：`consume`
- input：当前上下文。
- output：PodTemplateSpec YAML map；非法 YAML 中断，空输出由调用方判断。
- ownership：Pod metadata 与 PodSpec 字段由 `core.podTemplateSpec` 及其依赖负责。

## 代码边界

### `templates/api-resources/Apps/_ReplicaSet.tpl`

- access：`write`
- operations：`add` `apps.replicaSet`
- writable-scopes：整个新文件中的 `apps.replicaSet` 定义块

### `templates/api-resources/Apps/_ReplicaSetSpec.tpl`

- access：`write`
- operations：`add` `apps.replicaSetSpec`
- writable-scopes：整个新文件中的 `apps.replicaSetSpec` 定义块

### `templates/api-resources/Apps/_DaemonSetSpec.tpl`

- access：`write`
- operations：`update` `apps.daemonSetSpec` 的 `minReadySeconds` 契约注释与渲染段
- writable-scopes：`minReadySeconds` 的注释块与 `base.get`、`base.int.range`、`base.field` 渲染段

### `templates/api-resources/Apps/_Deployment.tpl`

- access：`read`
- operations：`consume` 资源骨架与失败边界

### `templates/api-resources/Apps/_DaemonSet.tpl`

- access：`read`
- operations：`consume` 资源骨架与失败边界

### `templates/api-resources/Apps/_DeploymentSpec.tpl`

- access：`read`
- operations：`consume` 整数字段、selector 与 template 的既有处理模式

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume` metadata 输入输出契约

### `templates/api-resources/Definitions/_LabelSelector.tpl`

- access：`read`
- operations：`consume` selector 输入输出契约

### `templates/api-resources/Core/_PodTemplateSpec.tpl`

- access：`read`
- operations：`consume` PodTemplateSpec 输入输出契约

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` 取值与别名规则

### `templates/base/_env.tpl`

- access：`read`
- operations：`consume` `SYS.YAML_QUOTED` 常量

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` `base.int` 与 `base.map`

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume` `base.int.range`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` 字段渲染契约

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.isFromYamlError`

### `templates/base/_k8s.tpl`

- access：`read`
- operations：`consume` `base.labels`

## 验证设计

- 最小有效输入：只提供 `name`、`selector`、`containers`，确认 ReplicaSet 输出顺序、`kind`、metadata 与 spec，并在不构造 `Context` 的情况下成功。
- 较完整有效输入：提供 `minReadySeconds: 30`、`replicas: 0`、`selector.matchExpressions`、Pod 注解与容器字段，确认 `minReadySeconds` 输出、`replicas: 0` 保留、selector 与 template 内容正确。
- 关键失败输入：缺少 `selector`、缺少容器或 Pod 模板、`selector` 非 map、`minReadySeconds`/`replicas` 负数或越界、非整数输入。
- DaemonSet 回归：`minReadySeconds: 0` 不输出、正值输出、缺失不输出，其余字段保持现有行为。
- 依赖边界：所有依赖均使用仓库内真实模板，不使用 fixture；在临时最小 application Chart 中执行 `helm template`。
