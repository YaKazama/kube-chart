# 修复 gateway-api.routing.udpRoute 约束问题设计

## 技术目标

- capability：Gateway API UDPRoute 模板链
- artifact-type：Helm library Chart 模板
- target：`extensions.gateway-api.udpRoute`

## 设计决策

### Decision: 模板命名与文件迁移

- requirements：`UDPRoute 模板命名`、`openspec/rules/helm-layout.md`
- choice：将 UDPRoute 资源与 UDPRouteSpec 迁移至 `templates/extensions/gateway-api/`，四个命名模板统一为 `extensions.gateway-api.*` 与 `extensions.gateway-api.definitions.*`，并移除旧名称引用。
- rationale：当前路径与命名缺少 `extensions.` 前缀且多出 `routing` 段，不符合扩展项目的目录与命名规则。

### Decision: 资源与规格字段标准渲染

- requirements：`UDPRoute 模板命名`、`UDPRoute 可选 parentRefs 空值`、`openspec/rules/helm-templates.md`、`openspec/rules/helm-resources.md`
- choice：`udpRoute` 原地设置 `_kind`、`_rkind` 并移除 `_pkind`，metadata 与 spec 校验解析错误及空输出后经 `base.field` 的 `base.map` 输出；`udpRouteSpec` 的 parentRefs 与 rules 经 `base.field` 的 `base.slice` 输出，并删除手工拼接与未使用 `_rkind` 参数。
- rationale：统一以 `base.field` 完成字段渲染，并恢复资源身份控制键与必填非空校验规则。

### Decision: 引用与规则校验复用公共能力

- requirements：`UDPRoute 可选 parentRefs 空值`、`openspec/rules/helm-templates.md`、`openspec/rules/helm-simplification.md`
- choice：`parentRefs` 空值按未设置省略；端口复用 `base.port`，权重复用 `base.int.range`，默认网关枚举复用 `base.string.enum` 与 `base.field` 允许值，删除 GATEWAY 端口、权重与默认网关常量及重复校验。
- rationale：避免在业务模板内重复实现基础能力与冗余枚举校验，并统一可选集合空值语义。

### Decision: base.get 契约校验与隔离

- requirements：`base.get mergeMode 校验`、`openspec/references/core-capabilities.md`
- choice：`base.get` 在求值前校验非空 `mergeMode` 是否属于 `left`、`right`、`concat`、`replace`；list 合并前对低优先级来源执行 `mustDeepCopy`。
- rationale：补齐契约规定的非法合并模式中断边界，并确保集合合并始终基于隔离副本。

### Decision: 基础模板契约与函数用法对齐

- requirements：`openspec/rules/helm-templates.md`、`openspec/rules/helm-regex.md`
- choice：`base.normalize.numbers` 改用 `mustAppend`；`base.int` 使用 `TYPES.ZERO` 常量折叠前导零；修正 `base.helmLabels`、`base.labels` 契约注释与 `base.rfc` 示例，不改变既有输出。
- rationale：使被调用基础模板的注释与实现符合 `must*` 优先、正则常量化及契约准确性要求。

### Decision: 示例同步新名称

- requirements：`UDPRoute 模板命名`
- choice：更新 `examples/UDPRoute.yaml` 中两处 `gateway-api.routing.udpRoute` 引用为 `extensions.gateway-api.udpRoute`。
- rationale：稳定样例必须反映当前正式模板名称，避免保留失效调用。

## 依赖契约

### Dependency: `gateway-api.routing.udpRoute`

- availability：`existing`
- source：`templates/extensions/gateway-api/Routing/_UDPRoute.tpl`
- operation：`rename`
- input：可写 map 上下文，包含 ObjectMeta 上下文字段与 `spec`
- output：UDPRoute YAML 字符串；metadata/spec 解析失败或为空时中断
- ownership：目标名称 `extensions.gateway-api.udpRoute`，目标路径 `templates/extensions/gateway-api/_UDPRoute.tpl`；本层负责资源身份、metadata 与 spec 字段渲染

### Dependency: `gateway-api.routing.udpRouteSpec`

- availability：`existing`
- source：`templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`
- operation：`rename`
- input：包含 `spec` 的资源上下文 map
- output：不含 `spec` 键的 UDPRouteSpec YAML 字段片段；非法类型、数量、引用、选择组合或枚举中断
- ownership：目标名称 `extensions.gateway-api.udpRouteSpec`，目标路径 `templates/extensions/gateway-api/_UDPRouteSpec.tpl`；本层负责规格字段归一化与校验

### Dependency: `gateway-api.definitions.parentReference`

- availability：`existing`
- source：`templates/extensions/gateway-api/Definitions/_ParentReference.tpl`
- operation：`rename`
- input：局部 map，`ref` 为对象或字符串简写
- output：不含列表标记的 ParentReference YAML 字段片段；非法引用、类型或取值中断
- ownership：目标名称 `extensions.gateway-api.definitions.parentReference`；本层负责 ParentReference 解析、校验与字段渲染

### Dependency: `gateway-api.definitions.backendRef`

- availability：`existing`
- source：`templates/extensions/gateway-api/Definitions/_BackendRef.tpl`
- operation：`rename`
- input：局部 map，`ref` 为对象或字符串简写
- output：不含列表标记的 BackendRef YAML 字段片段；非法引用、类型或取值中断
- ownership：目标名称 `extensions.gateway-api.definitions.backendRef`；本层负责 BackendRef 解析、校验与字段渲染

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：任意占位值
- output：可由 `fromYaml` 解析的常量 Map
- ownership：基础层负责常量声明；本变更删除未使用的 `GATEWAY.UDP_ROUTE.DEFAULT_GATEWAYS`、`GATEWAY.PORT` 与 `GATEWAY.WEIGHT` 常量

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`update`
- input：`list [上下文, 路径, 选项]`
- output：YAML 字符串；非法选项、缺失必填或显式空值禁用时中断
- ownership：基础层负责取值与合并；本变更增加未知 `mergeMode` 的全局校验并在 list 合并前深拷贝来源

### Dependency: `base.normalize.numbers`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`update`
- input：含 `v` 的 dict
- output：无直接返回；原地更新 `v`
- ownership：基础层负责数值归一化；本变更在 slice 分支改用 `mustAppend`

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`update`
- input：int/int64、无小数 float64 或无符号十进制整数字符串
- output：十进制整数字符串；非法输入中断
- ownership：基础层负责整数归一化；本变更使用 `TYPES.ZERO` 替换内联前导零正则

### Dependency: `base.helmLabels`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`update`
- input：Helm 上下文
- output：含 `helm.sh/chart` 与 `app.kubernetes.io/managed-by` 的 YAML 字符串
- ownership：基础层负责标准标签输出；本变更仅修正契约注释以反映现有两标签实现

### Dependency: `base.labels`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`update`
- input：包含 `labels`、`helmLabels`、`justNameLabel`、`name`/`fullname` 的 map 上下文
- output：标签 YAML 字符串或空字符串；非法输入中断
- ownership：基础层负责标签合并与默认 name 标签派生；本变更仅修正契约注释，不再声明未使用的 `mustDeepCopy` 合并

### Dependency: `base.rfc`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`update`
- input：string 或 `list [value, mode]`
- output：校验通过的原字符串；非法输入中断
- ownership：基础层负责 RFC 校验；本变更仅修正示例中的 `1123sub` 模式

### Dependency: `base.port`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：int/int64、无小数 float64 或纯整数字符串
- output：校验通过的 int；非 1～65535 中断
- ownership：基础层负责端口范围校验；引用模板消费其返回值

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [数值, 最小值, 最大值]`
- output：校验通过的数值；越界中断
- ownership：基础层负责闭区间校验；BackendRef 模板消费其校验权重范围

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [键名, 值, 渲染模板, 允许值列表]`
- output：键值对 YAML 片段；类型或枚举非法中断
- ownership：基础层负责字段渲染与最终类型门禁；业务模板按字段生效条件调用

### Dependency: `base.scalar.int`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：原始字符串或 `list [raw, allowQuoted]`
- output：整数文本或空字符串；非法输入中断
- ownership：基础层负责 YAML 整数标量归一化

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：新字符串标量文本
- output：解码后的字符串或空字符串；非法标量中断
- ownership：基础层负责字符串 YAML 标量解码

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [待归一化字符串, 允许值列表]`
- output：官方拼写字符串；不在列表时中断
- ownership：基础层负责枚举大小写归一化

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：移除 `_pkind` 后的资源上下文 map
- output：ObjectMeta YAML 字段片段；名称等非法时中断
- ownership：共享结构层负责元数据字段；资源模板仅校验解析错误与空输出

## 代码边界

### `templates/extensions/gateway-api/Routing/_UDPRoute.tpl`

- access：`write`
- operations：`remove`（迁移至 `templates/extensions/gateway-api/_UDPRoute.tpl`）
- writable-scopes：整文件（移除）

### `templates/extensions/gateway-api/_UDPRoute.tpl`

- access：`write`
- operations：`create`、`rename`、`update`
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`

- access：`write`
- operations：`remove`（迁移至 `templates/extensions/gateway-api/_UDPRouteSpec.tpl`）
- writable-scopes：整文件（移除）

### `templates/extensions/gateway-api/_UDPRouteSpec.tpl`

- access：`write`
- operations：`create`、`rename`、`update`
- writable-scopes：整文件（新建）

### `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`

- access：`write`
- operations：`rename`、`update`
- writable-scopes：整文件

### `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`

- access：`write`
- operations：`rename`、`update`
- writable-scopes：整文件

### `templates/base/_env.tpl`

- access：`write`
- operations：`update`
- writable-scopes：`GATEWAY` 常量块

### `templates/base/_get.tpl`

- access：`write`
- operations：`update`
- writable-scopes：`base.get` 的 `mergeMode` 选项校验与 list 合并分支

### `templates/base/_scalar.tpl`

- access：`write`
- operations：`update`
- writable-scopes：`base.normalize.numbers` 的 slice 分支

### `templates/base/_types.tpl`

- access：`write`
- operations：`update`
- writable-scopes：`base.int` 的前导零归一化区段

### `templates/base/_k8s.tpl`

- access：`write`
- operations：`update`
- writable-scopes：`base.helmLabels`、`base.labels` 契约注释与 `base.rfc` 示例注释

### `examples/UDPRoute.yaml`

- access：`write`
- operations：`update`
- writable-scopes：模板名称引用行

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume`
- writable-scopes：无

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume`
- writable-scopes：无

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume`
- writable-scopes：无

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume`
- writable-scopes：无

## 验证设计

- 最小有效场景：在 `/tmp` 构建最小 application Chart，通过真实 `templates/` 加载新命名模板，分别以字符串简写和原生数组渲染 UDPRoute，期望输出完整 UDPRoute YAML，旧模板名称无法调用。
- 较完整有效场景：覆盖 parentRefs 默认与显式父引用、同一父资源选择组合去重、useDefaultGateways 大小写归一化、port/weight 边界值、显式空 group、rules 简写与对象形式。
- 关键失败场景：覆盖 parentRefs 空值省略、parentRefs 数量与选择组合冲突、rules/backendRefs 类型与数量非法、Service 缺少端口、端口与权重越界、非法枚举/类型/名称以及 `base.get` 非法 mergeMode，断言失败信息与预期原因一致。
- 基础能力回归：通过真实模板验证 `base.int` 前导零归一化、`base.normalize.numbers` 列表归一化、`base.labels`/`base.helmLabels` 输出及 `base.get` 合法 mergeMode 合并结果；不使用 fixture 替代被验证的基础模板。
